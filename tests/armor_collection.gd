extends "res://tests/fitted_armor.gd"
## Follow corresponding points on the imported garment and its lining.
## A flared cuff and skirt have more ease than a fitted metal guard.

const Cloak := preload("res://player/cloak.gd")
const TRIM := [Vector3(-28, 510, 0), Vector3(28, 510, 0), Vector3(-42, 680, 0), Vector3(42, 680, 0)]
const Livery := preload("res://player/armor/livery.gd")
# Set index (head to toe), lining, ray, minimum and maximum gap in mm.
const FIT := [
	[1, "Shirt", Vector3(4, 1293, 0), Vector3.FORWARD, 31, 82],
	[1, "Shirt", Vector3(-58, 1345, 0), Vector3.FORWARD, 12, 49],
	[1, "Shirt", Vector3(53, 1142, 0), Vector3.FORWARD, 12, 39],
	[1, "Shirt", Vector3(-37, 1307, 0), Vector3.BACK, 12, 57],
	[1, "Shirt", Vector3(-111, 1045, 0), Vector3.BACK, 19, 51],
	[1, "Shirt", Vector3(67, 1041, 0), Vector3.FORWARD, 21, 61],
	[1, "Shirt", Vector3(229, 1359, 3), Vector3.RIGHT, 5, 70],
	[1, "Shirt", Vector3(211, 1367, 4), Vector3.UP, 3, 45],
	[2, "Shirt", Vector3(276, 973, -25), Vector3.RIGHT, 6, 32, 63],
	[2, "Shirt", Vector3(262, 1063, -19), Vector3.BACK, 3, 21, 48],
	[2, "Shirt", Vector3(259, 1072, -20), Vector3.FORWARD, 2, 24, 37],
	[2, "Gloves", Vector3(282, 816, -52), Vector3.RIGHT, 3, 17],
	[3, "Pants", Vector3(104, 811, -9), Vector3.RIGHT, 7, 36, 67],
	[3, "Pants", Vector3(105, 802, -6), Vector3.FORWARD, 5, 34, 79],
	[3, "Pants", Vector3(-105, 794, -6), Vector3.FORWARD, 5, 34, 79],
	[3, "Pants", Vector3(103, 522, 0), Vector3.FORWARD, 6, 41, 118],
	[3, "Pants", Vector3(105, 590, 0), Vector3.BACK, 2, 12, 165],
	[4, "Pants", Vector3(112, 300, 16), Vector3.RIGHT, 4, 26, 132],
	[4, "Pants", Vector3(111, 347, 16), Vector3.FORWARD, 6, 46, 143],
	[4, "Pants", Vector3(110, 363, 16), Vector3.BACK, 3, 24, 151],
	[0, "Face", Vector3(0, 1661, -18), Vector3.RIGHT, 12, 70],
	[0, "Face", Vector3(16, 1717, 0), Vector3.FORWARD, 14, 67],
	[0, "Face", Vector3(20, 1725, 0), Vector3.BACK, 7, 29],
]


func run() -> void:
	var outfits := 0
	for style: String in Livery.OUTFITS:
		if style == "Shirt":
			continue # Ranger and hood have dedicated probes in fitted_armor.
		outfits += 1
		var probes: Array = []
		var robe := style == "Robes"
		var pieces: Array = Gear.SETS.get(style, [style])
		var kit := 0
		for item in pieces:
			kit |= Gear.ITEMS[item]
		for point in FIT:
			if robe and (point[0] == 0 or point[1] == "Gloves"):
				continue
			var shell: String = style if robe else pieces[point[0]]
			var limit: int = point[6] if robe and point.size() > 6 else point[5]
			probes.append([shell, point[1], point[2], point[3], point[4], limit])
		if style == "Brigandine":
			for side in [-1, 1]:
				probes.append(["HalfVambraces", "Shirt", Vector3(side * 269, 1000, -23),
						Vector3.RIGHT * side, 12, 32])
		if robe:
			# The split skirts change from thigh to pelvis weights here.
			probes.append_array([
				# The inner troughs of the pleats sit over the quadriceps.
				["Robes", "Pants", Vector3(128, 731, -9), Vector3.FORWARD, 4, 69],
				["Robes", "Pants", Vector3(128, 761, -9), Vector3.FORWARD, 4, 66],
				["Robes", "Pants", Vector3(-139, 761, -9), Vector3.FORWARD, 4, 67],
				["Robes", "Pants", Vector3(-139, 798, -9), Vector3.FORWARD, 4, 67],
				["Robes", "Pants", Vector3(104, 835, -9), Vector3.RIGHT, 8, 41],
				["Robes", "Pants", Vector3(87, 875, -9), Vector3.BACK, 16, 47],
				["Robes", "Pants", Vector3(105, 912, -9), Vector3.FORWARD, 7, 52],
				["Robes", "Pants", Vector3(87, 912, -9), Vector3.BACK, 15, 44],
				["Robes", "Pants", Vector3(105, 972, -9), Vector3.FORWARD, 10, 43],
				["Robes", "Pants", Vector3(87, 972, -9), Vector3.BACK, 12, 31],
			])
		surfaces.clear()
		for role in ["Warrior", "Rogue", "Mage"]:
			for gender in ["Male", "Female"]:
				for build in BUILDS:
					var actor := Model.new(role, {"height": 160 if build.x == 0 else 205,
							"gender": gender, "fat": build.x, "fit": build.y, "breast_size": build.z,
							"hair": "Bun", "beard": "FullBeard" if gender == "Male" else "None",
							"ears": build.x, "nose": build.x, "nose_width": build.y,
							"eye_spacing": build.y, "eye_size": build.x, "eye_tilt": build.x})
					root.add_child(actor)
					if surfaces.is_empty():
						check_fit(actor.human.skeleton, probes)
						if style == "Brigandine":
							check_half_plates(actor.human.skeleton)
						if robe:
							var arm := Vector3(269, 1000, -23)
							var fold := extent(style, arm, Vector3.RIGHT, "Tuck", 0)
							var sleeve := extent("Shirt", arm, Vector3.RIGHT, "", 0)
							check(absf(fold - sleeve) < 3.0, "Robe still flares through the guard")
							for origin in TRIM:
								check(extent(style, origin, Vector3.BACK, "", 0) > 0.0, "Missing robe trim")
					if role == "Rogue" and (style in ["Cutthroat", "Nightjar", "IronPlate", "SteelPlate"]
							or style in Gear.RELICS):
						check_mask(actor.human.skeleton, pieces[0])
					if robe and role == "Mage":
						check_hem(actor)
					check_layers(actor, kit, style)
					if not failed:
						check_motion(actor, kit, probes)
					actor.free()
					if failed:
						quit(1)
						return
	print("PASS: %d clearances across %d poses, %d outfits, mix-and-match and visors"
			% [measurements, samples, outfits])
	quit()


# Track the actual braid on both skirt panels. It sits behind the
# calves, so contact with just the legs can leave a hole at the hem.
func check_hem(actor: Model) -> void:
	actor.human.wear(Gear.ITEMS.Robes | Gear.ITEMS.Cape)
	var robe := actor.human.outer_mesh("Shirt")
	var cloth := actor.human.cloak
	var overlaps := 0
	for tick in 154:
		var speed := 6.5 if tick >= 52 and tick < 93 else 0.0
		actor.position -= actor.basis.z * speed / 60.0
		actor.animate_motion(speed, 1.0 / 60, false, false)
		if tick < 36 or tick % 5 != 0:
			continue
		var bones := skin_pose(actor)
		for origin in TRIM:
			var seam := sample(robe, origin, Vector3.BACK, bones)[0]
			var margin := hem_clearance(cloth.points, seam)
			# The hem can lift clear of the braid during a sprint.
			if is_finite(margin):
				overlaps += 1
				check(margin > 0.004, "Skirt through cloak at %s on frame %d" % [origin, tick])
	check(overlaps > 16, "Cloak failed to cover the skirt at rest")
	actor.position = Vector3.ZERO


func hem_clearance(points: PackedVector3Array, seam: Vector3) -> float:
	var from := seam - Vector3.BACK
	for i in range(Cloak.COLS + 1, Cloak.COUNT):
		if i % Cloak.COLS == 0:
			continue
		var a := points[i - Cloak.COLS]
		var b := points[i - 1]
		for c in [points[i], points[i - Cloak.COLS - 1]]:
			var hit = Geometry3D.ray_intersects_triangle(from, Vector3.BACK, a, b, c)
			if hit != null:
				return hit.z - seam.z
	return INF


func check_layers(actor: Model, kit: int, style: String) -> void:
	var human := actor.human
	var rig := human.skeleton
	human.wear(kit)
	for bit: int in Wardrobe.LAYERS:
		var layer: MeshInstance3D = rig.get_node(Wardrobe.LAYERS[bit].node_name)
		check(layer.visible == Gear.equipped(kit, bit), "Stale layer " + layer.name)
		if not layer.visible:
			continue
		var material := layer.get_active_material(0) as ShaderMaterial
		check(material.get_shader_parameter("family") == Livery.OUTFITS[style], "Wrong dye " + layer.name)
		check(layer.skin == human._shirt.skin and layer.get_skin_reference() != null, "Skin " + layer.name)
	var closed := style in ["IronPlate", "SteelPlate", "Cutthroat", "Nightjar"] or style in Gear.RELICS
	var beard: bool = actor.appearance.beard != "None"
	for part in ["FullBeard", "Mustache"]:
		check(rig.get_node(part).visible == (beard and not closed), "Visor fit " + part)
	if style == "Robes":
		check(human.outer_mesh("Pants") == rig.get_node("Robes") and human._pants.visible, "Skirt lining")
		check_sleeves(human)
	human.wear(Gear.ITEMS.IronScale | Gear.ITEMS.SteelPants | Gear.ITEMS.OrientalGloves
			| Gear.ITEMS.ChainBoots | Gear.ITEMS.Cape)
	check(rig.get_node("FullBeard").visible == beard and rig.get_node("Mustache").visible == beard,
			"Beard did not return")
	for pair in [["Shirt", "IronScale"], ["Pants", "SteelPants"], ["Gloves", "OrientalGloves"],
			["Shoes", "ChainBoots"]]:
		var part := human.outer_mesh(pair[0])
		check(part.name == pair[1] and part.visible, "Wrong impact surface on " + pair[0])
		var lining: MeshInstance3D = rig.get_node(pair[0])
		var dye := part.get_active_material(0) as ShaderMaterial
		for i in lining.mesh.get_surface_count():
			var inner := lining.get_active_material(i) as ShaderMaterial
			check(inner.get_shader_parameter("family") == dye.get_shader_parameter("family"), "Mixed lining")
	human.wear(0)
	check(not human._pants.visible and not human._shirt.visible, "Stale lining")


func check_sleeves(human: Node3D) -> void:
	var robe: MeshInstance3D = human.skeleton.get_node("Robes")
	var tuck := robe.find_blend_shape_by_name("Tuck")
	for set_name in Gear.SETS:
		var hand_bit: int = Gear.ITEMS[Gear.SETS[set_name][2]]
		var gloves: MeshInstance3D = human.skeleton.get_node(Wardrobe.LAYERS[hand_bit].node_name)
		var cinch := gloves.find_blend_shape_by_name("Cinch")
		human.wear(hand_bit)
		check(gloves.get_blend_shape_value(cinch) == 1, "Loose guard on bare arm")
		human.wear(Gear.ITEMS.Robes | hand_bit)
		check(gloves.get_blend_shape_value(cinch) == 0 and robe.get_blend_shape_value(tuck) == 1,
				"Sleeve wasn't tucked under " + gloves.name)
		human.wear(Gear.ITEMS.Robes)
		check(robe.get_blend_shape_value(tuck) == 0, "Sleeve stayed tucked")


# Use the actual face sliders and hood morphs in the rig's neutral pose.
# Rays forward from the eyes must be clear. A ray from the nose hits the wrap.
func check_mask(rig: Skeleton3D, piece: String) -> void:
	var hood: MeshInstance3D = rig.get_node(piece)
	var shell := millimetres(hood.bake_mesh_from_current_blend_shape_mix())
	var lashes: MeshInstance3D = rig.get_node("Lashes")
	var face: MeshInstance3D = rig.get_node("Face")
	var edge := lashes.bake_mesh_from_current_blend_shape_mix().surface_get_arrays(0)
	for v: Vector3 in edge[Mesh.ARRAY_VERTEX]:
		var p := v * 1000.0
		if not shell.intersect_segment(p, p + 180 * Vector3.FORWARD).is_empty():
			check(false, piece + " blocks the eyes at " + str(p))
			break
	var tip := Vector3.ZERO
	for v: Vector3 in face.bake_mesh_from_current_blend_shape_mix().surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		if v.z < tip.z:
			tip = v
	tip *= 1000.0
	var reach := 36 if piece in ["CutthroatHood", "NightjarHood"] else 90
	var hit := shell.intersect_segment(tip, tip + reach * Vector3.FORWARD)
	check(not hit.is_empty() and tip.z - hit.position.z > 1, "Nose outside " + piece)


# The narrow triangles of straps are below the ray tolerance in metres.
func millimetres(mesh: Mesh) -> TriangleMesh:
	var faces := mesh.get_faces()
	for i in faces.size():
		faces[i] *= 1000.0
	var surface := TriangleMesh.new()
	surface.create_from_faces(faces)
	return surface


func check_half_plates(rig: Skeleton3D) -> void:
	var forearm := Vector3(260, 1067, -11)
	var full := extent("HalfVambraces", forearm, Vector3.BACK, "", 0)
	var bare := extent("HalfVambraces", forearm, Vector3.BACK, "Cinch", 0)
	check(bare > 0 and full - bare > 10 and full - bare < 17, "Loose upper strap")
	var guards := rig.get_node("HalfVambraces") as MeshInstance3D
	# Cast finite segments so they do not cross the opposite arm.
	var surface := millimetres(guards.mesh)
	for side in [-1, 1]:
		var origin := Vector3(269 * side, 1000, -23)
		var reach := Vector3(130 * side, 0, 0)
		check(not surface.intersect_segment(origin, origin + reach).is_empty(), "Missing outer plate")
		check(surface.intersect_segment(origin, origin - reach).is_empty(), "Inner forearm is closed")
		for height in [938, 1067]:
			origin.y = height
			check(not surface.intersect_segment(origin, origin - reach).is_empty(), "Missing wrist or elbow strap")
