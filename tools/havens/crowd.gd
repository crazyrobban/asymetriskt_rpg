extends SceneTree
## Collapse the body, work clothes, boots and armor into one skinned draw
## per distant resident. Hair and beard stay interchangeable. See distant.gd.

const Model := preload("res://player/class_model.gd")
const Fitting := preload("res://tools/havens/fitting.gd")
const Kit := preload("res://inventory/gear.gd").ITEMS
const Tailor := preload("res://levels/world/north_road/havens/tailor.gd")
const Finish := preload("res://player/armor/finish.gd")
const Livery := preload("res://player/armor/livery.gd")
const PATH := "res://assets/havens/crowd.res"
# Approximate the field dyes from armory.gdshader in the single distant draw.
const PIGMENT := ["572e19", "401b13", "301e15", "734c2a", "120f0c", "a27d49", "754f2a",
		"", "", "ad8f63", "3e3d39", "", "", "", "575652", ""]

var _library := MeshLibrary.new()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var work: int = Kit.Shirt | Kit.Pants | Kit.Shoes
	for gender in ["Male", "Female"]:
		var person := _model(gender, "Bald", "None", work)
		person.human.outer_mesh("Shirt").hide()
		person.human.outer_mesh("Pants").hide()
		_store(gender, person, "body")
		person.free()
	var maren := Model.new("Rogue", preload("res://levels/world/north_road/havens/maren.gd").LOOK)
	maren.human.get_node("Rig/Skeleton3D/Face").mesh = load("res://assets/havens/maren.res")
	root.add_child(maren)
	_store("Grief", maren, "exposed")
	maren.free()
	for chest: String in ["IronChain", "IronScale"]:
		for helmet: bool in [true, false]:
			var kit: int = Kit[chest] | Kit.ChainPants | Kit.ChainBoots
			if helmet:
				kit |= Kit.ChainHelm | Kit.ChainGloves
			var soldier := _model("Male", "Bald", "None", kit)
			_store(chest + ("Watch" if helmet else "Wounded"), soldier, "body")
			soldier.free()
	for hair: String in Tailor.LOCKS + Tailor.PLAITS:
		if hair == "Bald" or _library.find_item_by_name(hair) >= 0:
			continue
		var person := _model("Female" if hair in Tailor.PLAITS else "Male", hair, "None", 0)
		_store(hair, person, "hair")
		if hair == "Bun":
			person.human.skeleton.get_node("Bun").hide()
			_store("Tucked", person, "hair")
		person.free()
	for beard: String in Model.Appearance.OPTIONS.beard.slice(1):
		var person := _model("Male", "Bald", beard, 0)
		_store(beard, person, "hair")
		person.free()
	quit(ResourceSaver.save(_library, PATH, ResourceSaver.FLAG_COMPRESS))


func _model(gender: String, hair: String, beard: String, mask: int) -> Model:
	var person := Model.new("Rogue", {"gender": gender, "hair": hair, "beard": beard,
			"fit": 42, "fat": 20, "breast_size": 33})
	root.add_child(person)
	person.human.wear(mask)
	person.human.pose_details(1.0, 0.0, 0.22)
	return person


func _store(label: String, actor: Model, group: String) -> void:
	var batch := Batch.new()
	for part in actor.human.skeleton.get_children():
		if not part is MeshInstance3D or not part.visible or not part.mesh:
			continue
		var hair: bool = part.name in [&"Tucked", &"Parted", &"Tied", &"Forelocks", &"Fringe"] \
				or part.name in Model.Appearance.OPTIONS.hair or part.name in Model.Appearance.OPTIONS.beard
		if hair != (group == "hair") or part.name == &"Lashes":
			continue
		if group == "exposed" and part.name not in [&"Hands", &"Face", &"Neck", &"Eyes", &"Brows"]:
			continue
		for i in part.mesh.get_surface_count():
			batch.include(part, i, hair, label.begins_with("Iron"))
	var id := _library.get_last_unused_item_id()
	_library.create_item(id)
	_library.set_item_name(id, label)
	_library.set_item_mesh(id, batch.finish())
	print(label, ": ", batch.positions.size(), " vertices, ", batch.indices.size()/3, " triangles")


# Keep seams between panels of armour and clothing. Hair cards have
# thousands of tiny disconnected strips, so weld only those on a grid.
class Batch:
	var positions := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var weights := PackedFloat32Array()
	var bones := PackedInt32Array()
	var indices := PackedInt32Array()

	func include(part: MeshInstance3D, slot: int, hair: bool, armor: bool) -> void:
		var attr := Fitting.surface(part, slot)
		var src: PackedVector3Array = attr[Mesh.ARRAY_VERTEX]
		var normal: PackedVector3Array = attr[Mesh.ARRAY_NORMAL]
		var bone: PackedInt32Array = attr[Mesh.ARRAY_BONES]
		var weight: PackedFloat32Array = attr[Mesh.ARRAY_WEIGHTS]
		var ink: PackedColorArray = attr[Mesh.ARRAY_COLOR] if attr[Mesh.ARRAY_COLOR] != null else PackedColorArray()
		var faces: PackedInt32Array = attr[Mesh.ARRAY_INDEX]
		var reduce_cards := hair or part.name == &"Brows"
		if part.name in [&"IronChain", &"IronScale"]:
			faces = Fitting.coat(src, normal, faces, ink, attr[Mesh.ARRAY_TEX_UV2])
		elif not reduce_cards and faces.size() > 990:
			faces = Fitting.simplify(src, normal, faces, 0.114 if armor else 0.078)
		var remap := {}
		var size := 0.019 if hair else 0.007
		var emitted := {}
		for t in range(0, faces.size(), 3):
			var tri := Vector3i()
			for k in 3:
				var i := faces[t + k]
				var cell := Vector3i((src[i]/size).round()) if reduce_cards else Vector3i(i, 0, 0)
				if not remap.has(cell):
					remap[cell] = positions.size()
					positions.append(src[i])
					normals.append(normal[i].normalized())
					var tint := ink[i] if not ink.is_empty() else Color.WHITE
					colors.append(_color(part.name, hair, armor, tint))
					for j in range(4*i, 4*i+4):
						bones.append(bone[j])
						weights.append(weight[j])
				tri[k] = remap[cell]
			if tri.x == tri.y or tri.x == tri.z or tri.y == tri.z:
				continue
			if reduce_cards:
				var lo := mini(tri.x, mini(tri.y,tri.z))
				var hi := maxi(tri.x, maxi(tri.y,tri.z))
				var key := Vector3i(lo, tri.x + tri.y + tri.z - lo - hi, hi)
				if emitted.has(key):
					continue
				emitted[key] = true
			indices.append(tri.x)
			indices.append(tri.y)
			indices.append(tri.z)

	func _color(id: StringName, hair: bool, armor: bool, ink: Color) -> Color:
		# Alpha selects the skin, hair and tunic swatches in crowd.gdshader.
		var ao := Color.WHITE * (0.32 + ink.r*0.68)
		if hair or id == &"Brows":
			return Color(ao * (0.49 if id == &"Tucked" else 0.72), 2.0/255.0)
		if id in [&"Face", &"Neck", &"Hands"]:
			return Color(ao * 0.93, 1.0/255.0)
		if id == &"Eyes":
			return Color("46352d", 0)
		if id == &"Shirt":
			return Color("414048", 0) if armor else Color(1,1,1,3.0/255.0)
		if id in [&"Shoes", &"Gloves", &"Pants"]:
			return Color("302625", 0)
		if id == &"LeatherGaiters":
			return Color("562b1f", 0)
		var colorset: Array = Livery.SWATCHES[Livery.SCALE if id == &"IronScale" else Livery.CHAIN]
		var code := ink.a8 % 16
		var hex: String = PIGMENT[code]
		if hex.is_empty():
			hex = colorset[{7:2,8:3,11:2,12:0,13:1,15:4}[code]]
		var light := .69 + .31 * ink.r
		var pigment := 4 if code in [Finish.BRASS, Finish.BRONZE, Finish.IRON, Finish.PLATE, Finish.EDGE] else 0
		if code == Finish.MAIL:
			pigment = 5
		return Color(Color(hex) * light, pigment / 255.0)

	func finish() -> ArrayMesh:
		var mesh := ArrayMesh.new()
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = positions
		a[Mesh.ARRAY_NORMAL] = normals
		a[Mesh.ARRAY_COLOR] = colors
		a[Mesh.ARRAY_BONES] = bones
		a[Mesh.ARRAY_WEIGHTS] = weights
		a[Mesh.ARRAY_INDEX] = indices
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		return mesh
