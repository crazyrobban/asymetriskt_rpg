extends SceneTree
## Exercise the imported skin, including the weights of the moving tips.

const Companion := preload("res://multiplayer/companion.gd")
const Model := preload("res://player/class_model.gd")
const Hair := preload("res://player/hair_motion.gd")
const Appearance := preload("res://characters/appearance.gd")
const Gear := preload("res://inventory/gear.gd")
const OUTFIT := Gear.ITEMS.Shirt | Gear.ITEMS.Pants
const TIPS := {
	"LongBraid": "HairBack5", "TwinBraids": "HairLeftCurl5", "LooseWaves": "HairRightFall5",
	"Ringlets": "HairBack3", "Ponytail": "HairBack5", "Bob": "HairLeftFall3",
}

var failed := {}


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	if not ok and not failed.has(label):
		push_error(label)
		failed[label] = true


func run() -> void:
	var carrier := Node3D.new()
	root.add_child(carrier)
	var model := Model.new("Rogue", {"gender": "Female", "hair": "Bald"})
	carrier.add_child(model)
	var rig := model.human.skeleton
	for style in Appearance.OPTIONS.hair:
		model.appearance.hair = style
		model.human.apply(model.base_class, model.appearance)
		check_styles(rig, style)
		if style in TIPS:
			var marker: String = TIPS[style]
			check(weighted(rig.get_node(style), marker), style + " has an unbound tip")
			var peak := impulse(model, marker, 60)
			if style == "LongBraid":
				for hz in [30, 120]:
					var other := impulse(model, marker, hz)
					check(absf(peak - other) < 0.003, "Braid sway changed with frame rate")
			check_walk(model, marker)
		model.human.wear(OUTFIT | Gear.ITEMS.Hat)
		model.animate_motion(0.0, 0.0, false, false)
		for name in Appearance.OPTIONS.hair + ["Parted", "Forelocks", "Fringe", "Tied"]:
			if name != "Bald":
				check(not rig.get_node(name).visible, name + " protrudes through the hat")
		for i in rig.get_bone_count():
			if rig.get_bone_name(i).begins_with("Hair"):
				check(rig.get_bone_pose_rotation(i).is_equal_approx(Quaternion.IDENTITY),
						"Hidden hair retained a bend")
		model.human.wear(OUTFIT)
		check_styles(rig, style)
		check_collar(rig, style, 0.0)
	check_armor(model)
	carrier.free()
	check_ponytail()
	await check_controller()
	if failed.is_empty():
		print("PASS: hairstyles, hat, weights, cloak clearance, inertia, frame rates, walking and teleports")
	quit(0 if failed.is_empty() else 1)


func check_ponytail() -> void:
	var look := {"hair": "Ponytail", "gender": "Female"}
	var carrier := Node3D.new()
	root.add_child(carrier)
	var model := Model.new("Rogue", look)
	carrier.add_child(model)
	var guest := Companion.new({"base_class": "Rogue", "appearance": look}, Vector3.ZERO)
	root.add_child(guest)
	var worn: int = Gear.ITEMS.Cutthroat | Gear.ITEMS.Cape | Gear.ITEMS.CutthroatBoots
	model.human.wear(worn)
	for remote in [false, true]:
		var actor := guest.model if remote else model
		var rig := actor.human.skeleton
		var lock := lock_tip(rig)
		var base := Vector3.ZERO
		var lift := 0.0
		var sway := Vector2.ZERO
		var position := Vector3.ZERO
		for i in range(-60, 300):
			var jump := i >= 0 and i < 46
			var speed := 3.4 if i >= 150 else 0.0
			var velocity := Vector3(0, 6.6 - 17.08 * i / 60.0 if jump else 0.0, -speed)
			position += velocity / 60.0
			if not jump:
				position.y = 0.0
			if remote:
				# The network only supplies a fresh position every third tick.
				if i % 3 == 0:
					guest.update_target(position, 0, speed, jump, false, false, worn, 0, 0.0)
				guest._physics_process(1.0 / 60)
			else:
				carrier.position = position
				model.animate_motion(speed, 1.0 / 60, jump, false, 1.0, false, 0, velocity)
			var head := rig.find_bone("Head")
			var cuff := rig.find_bone("HairBack1")
			var guide := rig.get_bone_global_rest(head) * rig.get_bone_global_pose(head).affine_inverse()
			var root_pos := guide * rig.get_bone_global_pose(cuff).origin
			check(root_pos.distance_to(rig.get_bone_global_rest(cuff).origin) < 0.0001, "Ponytail tie slipped")
			var end: Vector3 = guide * lock.call()
			if i == -1:
				base = end
			if jump and velocity.y < 0.0:
				lift = maxf(lift, end.y - base.y)
			if i == 149:
				check(end.distance_to(base) < 0.004, "Ponytail did not settle on landing")
			if i > 200:
				sway = Vector2(minf(sway.x, end.x), maxf(sway.y, end.x))
		check(lift > 0.10 and lift < 0.26, "Missing or excessive ponytail lift, remote=%s" % remote)
		check(sway.y - sway.x > 0.085, "Ponytail was rigid while jogging, remote=%s" % remote)
	guest.free()
	carrier.free()


# Skin the lowest actual vertex, including its body morph and both
# neighbouring bones. The old guide extended past the visible hair.
func lock_tip(rig: Skeleton3D) -> Callable:
	var hair := rig.get_node("Ponytail") as MeshInstance3D
	var arrays := hair.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var tip_index := 0
	var tip_position := Vector3.INF
	var shapes := hair.mesh.surface_get_blend_shape_arrays(0)
	for i in vertices.size():
		var vertex := vertices[i]
		for shape in shapes.size():
			var morph: Vector3 = shapes[shape][Mesh.ARRAY_VERTEX][i]
			vertex += (morph - vertices[i]) * hair.get_blend_shape_value(shape)
		if vertex.y < tip_position.y:
			tip_position = vertex
			tip_index = i
	check(tip_position.y < 1.41, "Missing ponytail")
	return func() -> Vector3:
		var point := Vector3.ZERO
		for k in range(tip_index * 4, tip_index * 4 + 4):
			if weights[k] > 0.0:
				var bone := rig.find_bone(hair.skin.get_bind_name(bones[k]))
				var local := hair.skin.get_bind_pose(bones[k]) * tip_position
				point += (rig.get_bone_global_pose(bone) * local) * weights[k]
		return point


func check_controller() -> void:
	var slots := preload("res://characters/slots.gd")
	var saves := DirAccess.create_temp("rogue_hair")
	slots.directory = saves.get_current_dir()
	for slot in 2:
		var look := {"hair": "Ponytail", "gender": "Female" if slot else "Male", "height": 165 + slot * 33}
		check(slots.create(slot, "Rowan", "Rogue", look) == OK, "Rogue slot")
		change_scene_to_file("res://levels/test_level.tscn")
		await scene_changed
		var hero: CharacterBody3D = current_scene.player
		if slot:
			current_scene.inventory._toggle("Cutthroat")
			current_scene.inventory._toggle("Cape")
		hero.position = Vector3(0, 0.1, 10)
		var rig: Skeleton3D = hero.model.human.skeleton
		var head := rig.find_bone("Head")
		var lock := lock_tip(rig)
		var eye := root.get_camera_3d()
		var range_x := Vector2(INF, -INF)
		var height := Vector2(INF, -INF)
		for i in 200:
			if i == 30:
				Input.action_press("move_forward")
				Input.action_press("sprint")
			if i == 122:
				Input.action_press("jump")
			if i == 124:
				Input.action_release("jump")
			await physics_frame
			var end: Vector3 = lock.call()
			var frame := rig.get_bone_global_pose(head) * rig.get_bone_global_rest(head).affine_inverse()
			var point := frame.affine_inverse() * end
			if i >= 65 and i < 118:
				var tie := rig.global_transform * (frame * Vector3(0, 1.745, 0.094))
				var x := eye.unproject_position(rig.global_transform * end).x - eye.unproject_position(tie).x
				range_x = Vector2(minf(x, range_x.x), maxf(x, range_x.y))
			if hero.jumping and hero.velocity.y > 0.0:
				height.x = minf(height.x, point.y)
			if hero.jumping and hero.velocity.y < -2.0:
				height.y = maxf(height.y, point.y)
		Input.action_release("move_forward")
		Input.action_release("sprint")
		var sway := (range_x.y - range_x.x) / root.get_visible_rect().size.y
		var rise := height.y - height.x
		print("Running Rogue %s, projected sway %.2f%%, fall lift %.0f mm" % [look.gender, 100 * sway, 1000 * rise])
		check(sway > 0.021, "No visible sprint swing")
		check(rise > 0.105 and rise < 0.30, "Running jump failed to lift the actual tail")
	unload_current_scene()
	await process_frame
	await preload("res://tests/audio_cleanup.gd").drain(self)


func check_styles(rig: Skeleton3D, style: String) -> void:
	for name in Appearance.OPTIONS.hair:
		if name == "Bald":
			continue
		var shown: bool = name == style or (name == "Crop" and style == "Sweep")
		check(rig.get_node(name).visible == shown, style + " has incorrect visibility for " + name)
	check(rig.get_node("Tucked").visible == (style != "Bald"), style + " scalp visibility")
	var plait := style in ["LongBraid", "TwinBraids", "CrownBraid"]
	var parted := plait or style in ["LooseWaves", "Ringlets"]
	check(rig.get_node("Parted").visible == parted, style + " parting visibility")
	check(rig.get_node("Forelocks").visible == plait, style + " forelock visibility")


func check_collar(rig: Skeleton3D, style: String, expected: float) -> void:
	if style in ["Bob", "Ringlets", "LooseWaves", "Bun", "Ponytail"]:
		var part := rig.get_node("Fringe" if style in ["Bun", "Ponytail"] else style) as MeshInstance3D
		var key := part.find_blend_shape_by_name("Collar")
		check(key >= 0 and is_equal_approx(part.get_blend_shape_value(key), expected),
				style + " collar did not follow equipment")


func check_armor(model: Model) -> void:
	var human := model.human
	var rig := human.skeleton
	model.appearance.hair = "TwinBraids"
	human.apply(model.base_class, model.appearance)
	model.animate_motion(0.0, 0.0, false, false)
	var normal := tip(rig, "HairLeftCurl5")
	for style in Gear.SETS:
		var pieces: Array = Gear.SETS[style]
		human.wear(Gear.ITEMS[style] | Gear.ITEMS[pieces[0]])
		check(not rig.get_node("TwinBraids").visible and not rig.get_node("Parted").visible,
				style + " helmet left the braids visible")
		human.wear(Gear.ITEMS[style])
		model.animate_motion(0.0, 0.0, false, false)
		check_styles(rig, "TwinBraids")
		if style != "Shirt":
			check(tip(rig, "HairLeftCurl5").z < normal.z - 0.025, style + " needs room for braids")
	human.wear(0)
	model.animate_motion(0.0, 0.0, false, false)
	check(tip(rig, "HairLeftCurl5").distance_to(normal) < 0.002, "Still draped over removed armor")


func weighted(part: MeshInstance3D, name: String) -> bool:
	for surface in part.mesh.get_surface_count():
		var arrays := part.mesh.surface_get_arrays(surface)
		var ids: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		for i in ids.size():
			if weights[i] > 0.25 and part.skin.get_bind_name(ids[i]) == name:
				return true
	return false


func tip(rig: Skeleton3D, name: String) -> Vector3:
	# Measure the end relative to the moving head, in unscaled rig metres.
	var head := rig.find_bone("Head")
	var to_head := rig.get_bone_global_rest(head) * rig.get_bone_global_pose(head).affine_inverse()
	var pose := to_head * rig.get_bone_global_pose(rig.find_bone(name))
	return pose * (Vector3.DOWN * 0.077)


func impulse(model: Model, marker: String, hz: int) -> float:
	var rig := model.human.skeleton
	var spring: Hair = model.human.hair_motion
	var carrier := model.get_parent() as Node3D
	spring.reset()
	spring.advance(0.0, 0.0)
	var rest := tip(rig, marker)
	var dt := 1.0 / hz
	var peak := 0.0
	var rebound := 0.0
	for i in hz * 2:
		if i < hz / 4.0:
			carrier.position.x += 2.0 * dt
		spring.advance(dt, 0.0)
		var shift := tip(rig, marker) - rest
		check(shift.is_finite() and shift.length() < 0.10, marker + " became unstable")
		peak = minf(peak, shift.x)
		rebound = maxf(rebound, shift.x)
	check(peak < -0.01 and rebound > 0.01, marker + " should lag then swing forward")
	check(tip(rig, marker).distance_to(rest) < 0.001, marker + " did not settle")
	carrier.position += Vector3(12, 0, -6)
	for i in 8:
		spring.advance(dt, 0.0)
		check(tip(rig, marker).distance_to(rest) < 0.001, marker + " retained teleport velocity")
	return peak


func check_walk(model: Model, marker: String) -> void:
	var rig := model.human.skeleton
	var carrier := model.get_parent() as Node3D
	var rest := tip(rig, marker)
	var sway := 0.0
	for i in 120:
		carrier.position.z -= 3.4 / 60.0
		model.animate_motion(3.4, 1.0 / 60.0, false, false)
		if i >= 60:
			sway = maxf(sway, absf(tip(rig, marker).x - rest.x))
	check(sway > 0.002, marker + " did not respond to the gait")
	model.human.wear(OUTFIT | Gear.ITEMS.Cape)
	check_collar(rig, model.appearance.hair, 1.0)
	for i in 70:
		model.animate_motion(0.0, 1.0 / 60.0, false, false)
	var depth := tip(rig, marker).z
	if model.appearance.hair == "LongBraid":
		check(depth > 0.23 and depth < 0.33, "Long braid must clear the cape")
	if marker == "HairLeftCurl5":
		check(depth < -0.207 and depth > -0.30, "Twin braids must clear the mantle")
