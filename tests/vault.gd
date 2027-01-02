extends "res://tests/movement.gd"
## Real field meshes against a level floor, including obstructed approaches.

const Motion := preload("res://player/climbing/motion.gd")
const Village := preload("res://levels/world/settlement.gd")
const Geo := preload("res://levels/world/geometry.gd")


func run() -> void:
	Slots.directory = saves.get_current_dir()
	var index := 0
	for role in ["Warrior", "Mage", "Rogue"]:
		check(Slots.create(index, role, role) == OK, "Could not create " + role)
		index += 1
		change_scene_to_file("res://levels/test_level.tscn")
		await scene_changed
		var field := Node3D.new()
		current_scene.add_child(field)
		field.position.y = -3
		var village := Village.new()
		village.prepare(field, 681)
		village.fence_at(Rect2(-5, 0, 10, 12))
		var player: CharacterBody3D = current_scene.player
		if role == "Rogue":
			await place(player, 0.55)
			await tap()
			check(player.jumping and not player.climb.active, "Rogue lost normal jump")
			continue
		for z in [0.43, -0.91, 0.74]:
			await place(player, z)
			await tap()
			var pose: Motion = player.climb.pose
			check(pose.move == Motion.VAULT, "Space missed the fence at %.2f" % z)
			var ticks := 0
			while pose.active and ticks < 75:
				var state := pose.snapshot()
				check(Motion.allowed(state, role) and not Motion.allowed(state, "Rogue"), "Vault packet rejected or sent as Rogue")
				if ticks == 22:
					await inspect(player, role, z)
				ticks += 1
				await physics_frame
			await frames(9)
			check(ticks < 60 and player.is_on_floor() and player.position.z * signf(z) < -0.74
					and not player.jumping and not pose.active, "Vault did not finish on the other side")
		for obstacle in [Vector3(0,0.65,-0.87), Vector3(0,2.52,0), Vector3(0,0.84,0.33)]:
			var wall := Geo.solid(current_scene, obstacle, Vector3(5,0.46,0.26), "Blocker")
			await place(player, 0.93)
			await tap()
			check(not player.climb.active and not player.jumping, "Vaulted through " + str(obstacle))
			wall.queue_free()
		await place(player, 2.0)
		await tap()
		check(player.is_on_floor() and not player.climb.active and not player.jumping, "Vault in open terrain")
	if not failed:
		print("PASS: both classes vault farm rails in either direction, obstruction, headroom and Rogue jump")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit(1 if failed else 0)


func tap() -> void:
	key(KEY_SPACE, true)
	await frames(2)
	key(KEY_SPACE, false)


func place(player: CharacterBody3D, z: float) -> void:
	player.reset_traversal()
	player.position = Vector3(0, 0.05, z)
	player.velocity = Vector3.ZERO
	player.orbit.rotation.y = 0.0 if z > 0 else PI
	player.model.rotation.y = player.orbit.rotation.y
	player.reset_physics_interpolation()
	await frames(9)


func inspect(player: CharacterBody3D, role: String, z: float) -> void:
	var skeleton: Skeleton3D = player.model.human.skeleton
	for joint in ["LeftFoot", "RightFoot", "LeftHand"]:
		var p := skeleton.to_global(skeleton.get_bone_global_pose(skeleton.find_bone(joint)).origin)
		if joint == "LeftHand":
			check(absf(p.z) < 0.08 and absf(p.y - 0.96) < 0.085, "Supporting hand missed the rail " + str(p))
		else:
			check(p.y > 1.07, "Ankle hit the rail " + str(p))
	if not OS.has_environment("RPG_CAPTURES") or DisplayServer.get_name() == "headless" or z != 0.43:
		return
	var camera := Camera3D.new()
	current_scene.add_child(camera)
	camera.global_position = Vector3(-2.23,1.66,-2.14)
	camera.look_at(Vector3.UP * 1.24)
	camera.fov = 40
	camera.make_current()
	await RenderingServer.frame_post_draw
	var filename := OS.get_environment("RPG_CAPTURES").path_join("vault-" + role + ".png")
	check(root.get_texture().get_image().save_png(filename) == OK, "Could not capture vault")
	camera.queue_free()
