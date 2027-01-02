extends RefCounted
## Dress fixed residents without giving them a player slot or inventory.
## The role and the local seed determine both the face and the fabric.

const Model := preload("res://player/class_model.gd")
const Gear := preload("res://inventory/gear.gd")
const FINISH := preload("res://assets/havens/carried.tres")
const Harvest := preload("res://levels/world/north_road/havens/harvest.gd")
const PAIRS := [
	["97412f", "482e34"], ["315152", "a17132"], ["305273", "672c34"],
	["b78134", "394532"], ["86516a", "323546"], ["567441", "672a21"],
	["763339", "29404b"], ["d6b485", "4b4134"], ["38564b", "c0a376"],
]
const SOLDIERS := [&"guard", &"patrol", &"wounded", &"limp"]
const LOCKS := ["Crop", "Sweep", "Bun", "Bald", "Ponytail"]
const PLAITS := ["LongBraid", "Bob", "Bun", "CrownBraid", "TwinBraids"]


static func profile(job: StringName, seed_value: int) -> Dictionary:
	if job == &"mourner":
		return {"class": "Rogue", "look": preload("res://levels/world/north_road/havens/maren.gd").LOOK, "dye": 0}
	var dice := RandomNumberGenerator.new()
	dice.seed = seed_value
	var woman := job in [&"supper", &"herbalist", &"mend", &"rake", &"basket"]
	if job in [&"walk", &"talk", &"sweep", &"water", &"draw", &"cook", &"sheaf", &"flax"]:
		woman = dice.randi() % 2 == 1
	var stout := job in SOLDIERS or job == &"smith"
	var options := {
		"gender": "Female" if woman else "Male",
		"hair": PLAITS[dice.randi()%5] if woman else LOCKS[dice.randi()%5],
		"beard": "None" if woman else Model.Appearance.OPTIONS.beard[dice.randi()%5],
		"skin": dice.randi_range(0, 4), "eyes": dice.randi_range(0, 5),
		"hair_color": dice.randi_range(0, 6), "freckles": dice.randi_range(0, 79),
		"height": dice.randi_range(162, 178) if woman else dice.randi_range(172, 190),
		"face_shape": Model.Appearance.OPTIONS.face_shape[dice.randi()%4],
		# These three fixed measurements match the bound outer layers.
		"fit": 42, "fat": 20, "breast_size": 33,
	}
	for key in ["jaw", "chin", "cheeks", "nose", "nose_width", "brow_height", "eye_size", "lips"]:
		options[key] = dice.randi_range(21, 76)
	if job in [&"wounded", &"limp"]:
		options.merge({"hair": "Bald" if job == &"wounded" else "Crop",
				"scar": "LeftCheek", "flush": 71}, true)
	elif job == &"herbalist":
		options.hair = "Bun"
	elif job in Harvest.TOOLS:
		options.hair = "Bun" if woman else "Crop"
	elif job == &"mend":
		options.merge({"hair": "Bun", "hair_color": 5}, true)
	elif job == &"bearer":
		options.merge({"height": dice.randi_range(171, 183), "hair": "Crop"}, true)
	elif job == &"sexton":
		options.merge({"hair": "Crop", "beard": "FullBeard", "hair_color": 5}, true)
	elif job == &"cobbler":
		options.merge({"hair": "Bald", "beard": "ShortBeard", "hair_color": 5}, true)
	return {"class": "Warrior" if stout else "Rogue", "look": options, "dye": dice.randi() % PAIRS.size()}


static func layer(actor: Model, label: String, mesh: ArrayMesh, material: Material = FINISH) -> MeshInstance3D:
	var rig := actor.human.skeleton
	var piece := MeshInstance3D.new()
	piece.name = label
	piece.mesh = mesh
	piece.skin = rig.get_node("Shirt").skin
	piece.skeleton = NodePath("..")
	piece.material_override = material
	piece.lod_bias = 0.44
	rig.add_child(piece)
	return piece


static func dress(actor: Model, job: StringName, index: int, hardship: int) -> void:
	var human := actor.human
	var rig := human.skeleton
	var kit := Gear.ITEMS
	if job == &"mourner":
		for part in ["Body", "Legs", "Feet"]:
			rig.get_node(part).hide()
		layer(actor, "Dirndl", preload("res://assets/havens/mourning.res"))
	elif job in SOLDIERS:
		var arms: int = kit.IronChain if index % 2 == 0 else kit.IronScale
		var mask: int = arms | kit.ChainPants | kit.ChainBoots
		if job in [&"guard", &"patrol"]:
			mask |= kit.ChainHelm | kit.ChainGloves
		human.wear(mask)
	else:
		human.wear(kit.Shirt | kit.Pants | kit.Shoes)
		human.outer_mesh("Shirt").hide()
		human.outer_mesh("Pants").hide()
		var clothes := ShaderMaterial.new()
		clothes.shader = preload("res://assets/havens/garb.gdshader")
		clothes.set_shader_parameter("fibres", preload("res://player/skin/relief.png"))
		var dyestuff: Array = PAIRS[index]
		if job == &"smith":
			dyestuff = ["c4af93", "754836"]
		elif job == &"bearer":
			dyestuff = ["3f454e", "b19a65"]
		elif job == &"sexton":
			dyestuff = ["665849", "5a462f"]
		elif job == &"herbalist":
			dyestuff = ["595b52", "7c2d31"]
		clothes.set_shader_parameter("dye", Color(dyestuff[0]))
		clothes.set_shader_parameter("trim", Color(dyestuff[1]))
		clothes.set_shader_parameter("worn", 0.13 + hardship * 0.42)
		var sleeves := clothes.duplicate() as ShaderMaterial
		sleeves.set_shader_parameter("sleeves", true)
		rig.get_node("Shirt").material_override = sleeves
		var mesh := preload("res://assets/havens/kirtle.res") if actor.appearance.gender == "Female" \
				else preload("res://assets/havens/coat.res")
		if job in [&"smith", &"sexton"]:
			mesh = preload("res://assets/havens/smith.res")
		layer(actor, "Livery", mesh, clothes)
		if job in Harvest.TOOLS:
			rig.get_node(actor.appearance.hair).hide()
			layer(actor, "StrawHat", preload("res://assets/havens/strawhat.res"))
		elif job in [&"sexton", &"bearer"]:
			rig.get_node("Crop").hide()
			layer(actor, "Cap", preload("res://assets/havens/sexton_cap.res"))
		elif job == &"herbalist":
			rig.get_node("Bun").hide()
			layer(actor, "Apron", preload("res://assets/havens/apothecary.res"))
	# Keep the correction drivers, release unused hair and equipment buffers.
	for part in rig.get_children():
		if part is MeshInstance3D:
			part.lod_bias = 0.42
			if not part.visible and part.name not in [&"Shirt", &"Pants", &"Hands"]:
				part.mesh = null
