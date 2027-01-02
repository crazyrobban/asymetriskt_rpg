extends SceneTree
## Kill actual skinned wolves on a plane and a hillside. Compare mirrored
## impulses, joint motion and the cost of the sleeping poses.

const Wolf := preload("res://enemies/road/dire_wolf.gd")
const Scene := preload("res://enemies/road/dire_wolf.tscn")
var failed := false


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)


func bone(wolf: Wolf, key: StringName) -> Vector3:
	var rig := wolf.motion.rig
	return rig.to_global(rig.get_bone_global_pose(rig.find_bone(key)).origin)


func floor_at(point: Vector3, tilt: float) -> void:
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(14, 0.4, 12)
	shape.shape = box
	shape.position.y = -0.2
	floor_body.add_child(shape)
	floor_body.rotation.z = tilt
	floor_body.position = point
	current_scene.add_child(floor_body)


func run() -> void:
	var world := Node3D.new()
	root.add_child(world)
	current_scene = world
	var pack: Array[Wolf] = []
	var starts: Array[Vector3] = []
	for i in 4:
		var at := Vector3((i - 1) * 17, 7.0 if i == 2 else 0.0, 0)
		floor_at(at, 0.26 if i == 2 else 0.0)
		var wolf: Wolf = Scene.instantiate()
		wolf.position = at
		world.add_child(wolf)
		pack.append(wolf)
		starts.append(at)
	for i in 5:
		await physics_frame
	var rig := pack[0].motion.rig
	var neck := rig.find_bone("Neck")
	var original := rig.get_bone_pose_rotation(neck)
	for i in 3:
		pack[i].take_damage(100, Vector3.RIGHT * [-86.0, 86.0, 0.0][i])
		var remains := pack[i].get_node_or_null("Ragdoll")
		check(remains and remains._bodies.size() == 28 and remains._joints.size() == 27,
				"Missing jointed wolf")
		check(not pack[i].is_in_group("enemies"), "Dead wolf can be targeted")
	for t in 36:
		await physics_frame
	check(original.angle_to(rig.get_bone_pose_rotation(neck)) > 0.03, "Rigid neck in tumble")
	check(bone(pack[0], "Hips").x < starts[0].x - 0.4 and bone(pack[1], "Hips").x > starts[1].x + 0.4,
			"Impulse did not affect throw direction")
	paused = true
	var still := bone(pack[0], &"Head")
	for t in 10:
		await process_frame
	check(still.is_equal_approx(bone(pack[0], &"Head")), "Paused corpse moved")
	paused = false
	for t in 320:
		await physics_frame
	for i in 3:
		var wolf := pack[i]
		var point := bone(wolf, &"Chest") - starts[i]
		var height := point.y - (point.x * tan(0.26) if i == 2 else 0.0)
		print("Final wolf ", i, " at ", point, " clearance ", height)
		check(height > 0.08 and height < 0.46, "Torso failed to rest against terrain")
		check(not wolf.has_node("Ragdoll") and not wolf.is_physics_processing(), "Active physics after rest")
		var head := bone(wolf, &"Head")
		for t in 15:
			await physics_frame
		check(bone(wolf, &"Head").is_equal_approx(head), "Settled pose drifted")
	check(pack[3].is_in_group("enemies") and bone(pack[3], &"Chest").y > 0.76,
			"Ragdoll changed a live wolf")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	if not failed:
		print("PASS: directional wolf falls, joints, terrain, pause, retirement and live rig isolation")
	quit(1 if failed else 0)
