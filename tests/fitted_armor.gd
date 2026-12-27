extends SceneTree
## Check the imported surfaces, not just the presence of shape names.

const Model := preload("res://player/class_model.gd")
const Gear := preload("res://inventory/gear.gd")
const Wardrobe := preload("res://player/armor/wardrobe.gd")
const KIT := Gear.ITEMS.Shirt | Gear.ITEMS.Gloves | Gear.ITEMS.Pants | Gear.ITEMS.Shoes
const FULL := KIT | Gear.ITEMS.LeatherHelm
# Shell, lining, origin in bind-pose millimetres, direction and allowed
# clearance at that point. Raised badges and knee cups have more depth.
const PROBES := [
	["LeatherVest", "Shirt", Vector3(49, 1343, 0), Vector3.FORWARD, 10, 39],
	["LeatherVest", "Shirt", Vector3(-60, 1126, 0), Vector3.FORWARD, 6, 32],
	["LeatherVest", "Shirt", Vector3(-41, 1303, 0), Vector3.BACK, 10, 39],
	["LeatherBracers", "Shirt", Vector3(278, 971, -21), Vector3.RIGHT, 5, 23],
	["LeatherKnees", "Pants", Vector3(101, 809, -8), Vector3.RIGHT, 4, 25],
	["LeatherKnees", "Pants", Vector3(104, 523, 0), Vector3.FORWARD, 17, 45],
	["LeatherGaiters", "Pants", Vector3(112, 300, 16), Vector3.RIGHT, 3, 15],
	["LeatherGaiters", "Pants", Vector3(111, 347, 16), Vector3.FORWARD, 8, 29],
	["LeatherHelm", "Face", Vector3(0, 1661, -18), Vector3.RIGHT, 9, 36],
	["LeatherHelm", "Face", Vector3(16, 1717, 0), Vector3.FORWARD, 6, 30],
	["Hat", "Face", Vector3(13, 1725, 0), Vector3.BACK, 17, 52],
]
var failed := false
var surfaces := {}


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)


func run() -> void:
	for role in ["Warrior", "Rogue", "Mage"]:
		for gender in ["Male", "Female"]:
			for size in [0, 100]:
				var actor := Model.new(role, {"height": 160 if size == 0 else 205,
						"gender": gender, "fat": size, "fit": size, "breast_size": size,
						"hair": "Bun", "ears": size})
				root.add_child(actor)
				if surfaces.is_empty():
					check_fit(actor.human.skeleton)
					check_splatter(actor)
				check_outfit(actor)
				actor.free()
	if not failed:
		print("PASS: fitted armor clearances, all classes, joint motion, impact marks, cloak and independent slots")
	quit(1 if failed else 0)


func check_fit(rig: Skeleton3D) -> void:
	for probe in PROBES:
		for name in [probe[0], probe[1]]:
			if surfaces.has(name):
				continue
			var layer: MeshInstance3D = rig.get_node(name)
			var mesh := layer.mesh as ArrayMesh
			var arrays := mesh.surface_get_arrays(0)
			var shapes := mesh.surface_get_blend_shape_arrays(0)
			var skin: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
			var vertices := {"": arrays[Mesh.ARRAY_VERTEX]}
			for i in shapes.size():
				vertices[String(mesh.get_blend_shape_name(i))] = shapes[i][Mesh.ARRAY_VERTEX]
			surfaces[name] = {"poses": vertices, "triangles": arrays[Mesh.ARRAY_INDEX]}
			for i in range(0, skin.size(), 4):
				var sum := skin[i] + skin[i + 1] + skin[i + 2] + skin[i + 3]
				check(absf(sum - 1.0) < .001, "Invalid skin weights on " + name)
	for physique in ["", "Fit", "Fat", "Soft", "Female", "Female_Fit", "Female_Fat", "Female_Soft"]:
		for bust in (2 if physique.begins_with("Female") else 1):
			for p in PROBES:
				var shell := extent(p[0], p[2], p[3], physique, bust)
				var lining := extent(p[1], p[2], p[3], physique, bust)
				var gap := shell - lining
				check(lining > 0 and gap >= p[4] and gap <= p[5],
						"%s at %s on %s/%d has %.2f mm clearance" % [p[0], p[2], physique, bust, gap])


func extent(name: String, origin: Vector3, direction: Vector3, key: String, bust: int) -> float:
	var data: Dictionary = surfaces[name]
	var poses: Dictionary = data.poses
	var base: PackedVector3Array = poses[""]
	var shape := key
	if not poses.has("Female_Soft"):
		shape = "Female" if key.begins_with("Female") else ""
	var points: PackedVector3Array = poses[shape]
	if bust and poses.has("Breast_Size"):
		var large: PackedVector3Array = poses.Breast_Size
		points = points.duplicate()
		for i in points.size():
			points[i] += large[i] - base[i]
	var indices: PackedInt32Array = data.triangles
	var far := 0.0
	for i in range(0, indices.size(), 3):
		var a := points[indices[i]] * 1000
		var b := points[indices[i + 1]] * 1000
		var c := points[indices[i + 2]] * 1000
		if origin.y < minf(a.y, minf(b.y, c.y)) or origin.y > maxf(a.y, maxf(b.y, c.y)):
			continue
		var hit = Geometry3D.ray_intersects_triangle(origin, direction, a, b, c)
		if hit != null:
			far = maxf(far, origin.distance_to(hit))
	return far


func check_splatter(actor: Model) -> void:
	var human := actor.human
	var rig := human.skeleton
	human.wear(FULL)
	human.add_to_group("blood_targets")
	var head := rig.get_bone_global_pose(rig.find_bone("Head")).origin
	var torso := rig.get_bone_global_pose(rig.find_bone("Torso")).origin
	var spray := preload("res://enemies/gore/splatter.gd").new(human.global_position)
	spray.update(self)
	for point: Vector3 in [head + Vector3.UP * 0.065, torso.lerp(head, 0.6)]:
		var center := rig.to_global(point)
		check(spray.intercept(center + Vector3.FORWARD, center), "Missed armor impact")
	human.remove_from_group("blood_targets")
	var portrait := Model.new(actor.base_class, actor.appearance)
	root.add_child(portrait)
	portrait.human.wear(FULL)
	preload("res://enemies/gore/wounds.gd").preview(rig, portrait.human.skeleton)
	for name in ["LeatherHelm", "LeatherVest"]:
		check(rig.get_node(name).material_overlay != null, "Missing splash on " + name)
		check(portrait.human.skeleton.get_node(name).material_overlay != null, "Portrait " + name)
	portrait.free()
	human.wear(Gear.ITEMS.Hat)
	check(human.outer_mesh("Hat") == rig.get_node("Hat"), "Hood did not replace helmet")
	check(human.outer_mesh("Shirt") == rig.get_node("Body"), "Stale vest target")
	check(not rig.get_node("Face").material_overlay and not rig.get_node("Shirt").material_overlay,
			"Stain went through leather")


func check_outfit(actor: Model) -> void:
	var human := actor.human
	var rig := human.skeleton
	var cape: MeshInstance3D = rig.get_node("Cape")
	var mantle: MeshInstance3D = rig.get_node("LeatherMantle")
	human.wear(FULL | Gear.ITEMS.Cape)
	check(mantle.visible and cape.layers == 0 and human.cloak.is_visible_in_tree(), "Missing cape yoke")
	check(Gear.armor_rating(human.equipment) == 25, "Leather rating changed")
	for bit: int in Wardrobe.LAYERS:
		var part: MeshInstance3D = rig.get_node(Wardrobe.LAYERS[bit][0])
		check(part.visible == bool(FULL & bit), "Wrong layer " + part.name)
		check(part.skin == human._shirt.skin and part.get_skin_reference() != null, "Skin " + part.name)
		check(part.get_active_material(0) is ShaderMaterial, "Finish " + part.name)
	for guard in [true, false]:
		actor.animate_motion(2.0, .35, false, not guard, 1.0, guard)
		for pair in [["LeatherVest", "Shirt"], ["LeatherBracers", "Gloves"], ["LeatherKnees", "Pants"]]:
			var part: MeshInstance3D = rig.get_node(pair[0])
			for i in part.get_blend_shape_count():
				var key: StringName = part.mesh.get_blend_shape_name(i)
				var source: MeshInstance3D = rig.get_node(pair[1])
				if part.name == &"LeatherBracers" and String(key).get_slice("_", 0) in ["Reach", "Flex"]:
					source = human._shirt
				var j := source.find_blend_shape_by_name(key)
				check(j >= 0 and is_equal_approx(part.get_blend_shape_value(i), source.get_blend_shape_value(j)),
						"%s lost %s" % [part.name, key])
	human.wear(Gear.ITEMS.IronPlate | Gear.ITEMS.Gloves | Gear.ITEMS.Hat | Gear.ITEMS.Cape)
	check(not mantle.visible and cape.layers != 0 and human.cloak.is_visible_in_tree(), "Stale mantle")
	check(rig.get_node("Hat").visible and not rig.get_node("LeatherHelm").visible, "Stale helmet")
	check(rig.get_node("LeatherBracers").visible and not rig.get_node("LeatherVest").visible, "Mixed set")
	human.wear(0)
	for layer in Wardrobe.LAYERS.values():
		check(not rig.get_node(layer[0]).visible, "Still wearing " + layer[0])
	check(human._shirt.get_active_material(0) == human._complexion, "Stale dye")
