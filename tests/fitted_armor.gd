extends SceneTree
## Check the imported surfaces, not just the presence of shape names.

const Model := preload("res://player/class_model.gd")
const Gear := preload("res://inventory/gear.gd")
const Blade := preload("res://player/one_handed_blade.gd")
const Wardrobe := preload("res://player/armor/wardrobe.gd")
const KIT := Gear.ITEMS.Shirt | Gear.ITEMS.Gloves | Gear.ITEMS.Pants | Gear.ITEMS.Shoes
const FULL := KIT | Gear.ITEMS.LeatherHelm
# Shell, lining, origin in bind-pose millimetres, direction and allowed
# clearance at that point. Raised badges and knee cups have more depth.
const PROBES := [
	["LeatherVest", "Shirt", Vector3(4, 1293, 0), Vector3.FORWARD, 27, 56],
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
# Body fat, fitness and chest size. Cover the corners and two interpolated builds.
const BUILDS := [
	Vector3i(0, 0, 0), Vector3i(100, 0, 100), Vector3i(0, 100, 0),
	Vector3i(100, 100, 100), Vector3i(26, 88, 45), Vector3i(41, 63, 82),
]
# Action, movement speed, weapon and attack direction.
const MOTION := [
	["walk", 1.9, 0, Blade.Move.LEFT],
	["run", 6.2, 0, Blade.Move.LEFT],
	["sneak", 1.55, 0, Blade.Move.LEFT],
	["block", 0.0, 0, Blade.Move.LEFT],
	["overhead", 0.0, Gear.ITEMS.Greatsword, Blade.Move.OVERHEAD],
	["slash", 0.0, Gear.ITEMS.Sword, Blade.Move.RIGHT],
	["stab", 0.0, Gear.ITEMS.Dagger, Blade.Move.STAB],
]
var samples := 0
var measurements := 0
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
			for build in BUILDS:
				var actor := Model.new(role, {"height": 160 if build.x == 0 else 205,
						"gender": gender, "fat": build.x, "fit": build.y, "breast_size": build.z,
						"hair": "Bun", "ears": build.x})
				root.add_child(actor)
				if surfaces.is_empty():
					check_fit(actor.human.skeleton)
					check_splatter(actor)
				check_outfit(actor)
				if not failed:
					check_motion(actor)
				actor.free()
	if not failed:
		print("PASS: %d clearances across %d poses, impact marks, cloak and independent slots" % [measurements, samples])
	quit(1 if failed else 0)


func cache_surface(layer: MeshInstance3D, surface := 0) -> void:
	var name := String(layer.name)
	if surfaces.has(name):
		return
	var mesh := layer.mesh as ArrayMesh
	var arrays := mesh.surface_get_arrays(surface)
	var shapes := mesh.surface_get_blend_shape_arrays(surface)
	var skin: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var vertices := {"": arrays[Mesh.ARRAY_VERTEX]}
	for i in shapes.size():
		vertices[String(mesh.get_blend_shape_name(i))] = shapes[i][Mesh.ARRAY_VERTEX]
	surfaces[name] = {"poses": vertices, "triangles": arrays[Mesh.ARRAY_INDEX],
			"bones": arrays[Mesh.ARRAY_BONES], "weights": skin, "anchors": {}}
	for i in range(0, skin.size(), 4):
		var sum := skin[i] + skin[i + 1] + skin[i + 2] + skin[i + 3]
		check(absf(sum - 1.0) < .001, "Invalid skin weights on " + name)


func check_fit(rig: Skeleton3D, probes := PROBES) -> void:
	for probe in probes:
		for name in [probe[0], probe[1]]:
			cache_surface(rig.get_node(name))
	for physique in ["", "Fit", "Fat", "Soft", "Female", "Female_Fit", "Female_Fat", "Female_Soft"]:
		for bust in (2 if physique.begins_with("Female") else 1):
			for p in probes:
				var origin: Vector3 = p[2]
				if physique != "":
					origin += morph_shift(p[1], origin, physique, bust)
				var shell := extent(p[0], origin, p[3], physique, bust)
				var lining := extent(p[1], origin, p[3], physique, bust)
				var gap := shell - lining
				check(lining > 0 and gap >= p[4] and gap <= p[5],
						"%s at %s on %s/%d has %.2f mm clearance" % [p[0], p[2], physique, bust, gap])


# Move the ray with its point on the lining. In particular, the band
# behind the knee travels farther than its own width between physiques.
func morph_shift(name: String, origin: Vector3, key: String, bust: int) -> Vector3:
	var data: Dictionary = surfaces[name]
	var anchor: Array = data.anchors[origin]
	var base: PackedVector3Array = data.poses[""]
	if not data.poses.has("Female_Soft"):
		key = "Female" if key.begins_with("Female") else ""
	var shift := Vector3.ZERO
	for i in 3:
		var j: int = data.triangles[anchor[0] + i]
		var delta: Vector3 = data.poses[key][j] - base[j]
		if bust and data.poses.has("Breast_Size"):
			delta += data.poses.Breast_Size[j] - base[j]
		shift += delta * anchor[1][i]
	return shift * 1000.0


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
		if direction.y == 0.0 and (origin.y < minf(a.y, minf(b.y, c.y))
				or origin.y > maxf(a.y, maxf(b.y, c.y))):
			continue
		if direction.x == 0.0 and (origin.x < minf(a.x, minf(b.x, c.x))
				or origin.x > maxf(a.x, maxf(b.x, c.x))):
			continue
		var hit = Geometry3D.ray_intersects_triangle(origin, direction, a, b, c)
		if hit != null and origin.distance_to(hit) > far:
			far = origin.distance_to(hit)
			if key == "":
				data.anchors[origin] = [i, Geometry3D.get_triangle_barycentric_coords(hit, a, b, c)]
	return far


# Follow the exact pair of triangles hit in the bind pose. An ordinary
# world-space ray could hit the other arm when a player crosses their arms.
func sample(layer: MeshInstance3D, origin: Vector3, outward: Vector3, bones: Array[Transform3D]) -> Array[Vector3]:
	var data: Dictionary = surfaces[layer.name]
	var anchor: Array = data.anchors[origin]
	var point := Vector3.ZERO
	var direction := Vector3.ZERO
	for corner in 3:
		var vertex: int = data.triangles[anchor[0] + corner]
		var base: Vector3 = data.poses[""][vertex]
		var pos := base
		for i in layer.get_blend_shape_count():
			var weight := layer.get_blend_shape_value(i)
			if weight != 0.0:
				var key: StringName = layer.mesh.get_blend_shape_name(i)
				pos += (data.poses[key][vertex] - base) * weight
		for j in range(vertex * 4, vertex * 4 + 4):
			var pose := bones[data.bones[j]]
			var amount: float = data.weights[j] * anchor[1][corner]
			point += (pose * pos) * amount
			direction += (pose.basis * outward) * amount
	return [point, direction.normalized()]


func skin_pose(actor: Model) -> Array[Transform3D]:
	var rig := actor.human.skeleton
	var skin := actor.human._shirt.skin
	var bones: Array[Transform3D] = []
	for i in skin.get_bind_count():
		var bone := rig.find_bone(skin.get_bind_name(i))
		bones.append(rig.get_bone_global_pose(bone) * skin.get_bind_pose(i))
	return bones


func check_motion(actor: Model, kit := FULL, probes := PROBES) -> void:
	var rig := actor.human.skeleton
	for motion in MOTION:
		var action: String = motion[0]
		var gear := KIT | Gear.ITEMS.Hat if kit == FULL and action == "sneak" else kit
		actor.human.wear(gear | motion[2])
		for frame in 58:
			var swing := frame / 58.0 if motion[2] else 1.0
			actor.animate_motion(motion[1], 1.0 / 60, false, action == "sneak", swing,
					action == "block", motion[3])
			if frame not in [9, 16, 22, 28, 34, 41, 46, 53]:
				continue
			samples += 1
			var bones := skin_pose(actor)
			for p in probes:
				var layer: MeshInstance3D = rig.get_node(p[0])
				if not layer.visible:
					continue
				var shell := sample(layer, p[2], p[3], bones)
				var lining := sample(rig.get_node(p[1]), p[2], p[3], bones)
				var gap := (shell[0] - lining[0]).dot(lining[1]) * 1000.0
				measurements += 1
				check(gap > 1.0 and gap < p[5] + 5.0, "%s at %s during %s frame %d has %.2f mm clearance"
						% [p[0], p[2], action, frame, gap])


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
	var mantle: MeshInstance3D = rig.get_node("CloakYoke")
	human.wear(Gear.ITEMS.Cape)
	check(cape.visible and cape.layers != 0 and not mantle.visible and human.cloak.is_visible_in_tree(),
			"Plain cape should have an independent shoulder wrap")
	check(cape.get_active_material(0) is ShaderMaterial and cape.skin == human._shirt.skin,
			"Plain cape lost its fitted finish")
	for key in ["Fit", "Fat", "Female", "Soft", "Breast_Size", "Lift_Left", "Lift_Right",
			"Overhead_Left", "Overhead_Right"]:
		check(cape.find_blend_shape_by_name(key) >= 0, "Plain cape lost " + key)
	human.wear(FULL | Gear.ITEMS.Cape)
	check(mantle.visible and cape.layers == 0 and human.cloak.is_visible_in_tree(), "Missing cape yoke")
	check(Gear.armor_rating(human.equipment) == 25, "Leather rating changed")
	for bit: int in Wardrobe.LAYERS:
		var part: MeshInstance3D = rig.get_node(Wardrobe.LAYERS[bit].node_name)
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
				if key == &"Cinch":
					check(part.name == &"LeatherBracers" and part.get_blend_shape_value(i) == 0,
							"Leather bracers tightened over a shirt")
					continue
				if part.name == &"LeatherBracers" and String(key).get_slice("_", 0) in ["Reach", "Flex"]:
					source = human._shirt
				var j := source.find_blend_shape_by_name(key)
				check(j >= 0 and is_equal_approx(part.get_blend_shape_value(i), source.get_blend_shape_value(j)),
						"%s lost %s" % [part.name, key])
	human.wear(Gear.ITEMS.IronPlate | Gear.ITEMS.Gloves | Gear.ITEMS.Hat | Gear.ITEMS.Cape)
	check(mantle.visible and cape.layers == 0 and human.cloak.is_visible_in_tree(), "Missing plate mantle")
	check(rig.get_node("Hat").visible and not rig.get_node("LeatherHelm").visible, "Stale helmet")
	check(rig.get_node("LeatherBracers").visible and not rig.get_node("LeatherVest").visible, "Mixed set")
	human.wear(Gear.ITEMS.Cape)
	check(cape.layers != 0 and not mantle.visible, "Removing armor left the plain cape hidden")
	human.wear(0)
	for layer in Wardrobe.LAYERS.values():
		check(not rig.get_node(layer.node_name).visible, "Still wearing " + layer.node_name)
	check(human._shirt.get_active_material(0) == human._complexion, "Stale dye")
