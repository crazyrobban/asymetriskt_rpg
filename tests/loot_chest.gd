extends SceneTree
## Exercise the preview input and inspect the imported meshes in gameplay space.

var failed := false


func _initialize() -> void:
	run.call_deferred()
	create_timer(12.0).timeout.connect(func(): quit(1))


func check(ok: bool, message: String) -> void:
	if not ok and not failed:
		push_error(message)
		failed = true


func toggle() -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_L
	event.pressed = true
	root.push_input(event)


func run() -> void:
	change_scene_to_file("res://levels/loot_chest_preview.tscn")
	await scene_changed
	for i in 6:
		await process_frame
	var chest: StaticBody3D = current_scene.get_node("LootChest")
	var base: MeshInstance3D = chest.get_node("Model/Base")
	var lid: MeshInstance3D = chest.get_node("Model/Lid")
	var dust: CPUParticles3D = chest.get_node("PixieDust")
	var light: OmniLight3D = chest.get_node("GoldenLight")
	var body := base.global_transform
	var closed := lid.global_transform
	var box := base.get_aabb()
	var height := lid.position.y + lid.get_aabb().end.y
	check(absf((body * box.position).y) < 0.001, "Chest feet must sit on the grid")
	check(box.size.x > 0.9 and box.size.x < 1.2 and height > 0.6 and height < 0.8, "Unexpected scale")
	var camera := root.get_camera_3d()
	check(camera.is_position_in_frustum(chest.global_position + Vector3.UP * 0.4), "Chest outside camera")
	check(light.is_visible_in_tree() and light.light_energy > 0.0, "Missing glow")
	check(dust.emitting and dust.mesh != null and dust.direction.y > 0.9 and dust.spread < 45.0
			and dust.initial_velocity_min > 0.0 and dust.gravity.y >= 0.0, "Dust must rise")
	check(lid.position.z < -0.29 and is_equal_approx(lid.position.y, 0.448), "Missing rear hinge")
	var front := Vector3(0, 0, 0.60)
	toggle()
	for i in 50:
		await process_frame
		check(base.global_transform.is_equal_approx(body), "Base moved")
		check(lid.global_position.is_equal_approx(closed.origin), "Hinge moved")
		check((lid.global_transform * front).y >= closed.origin.y - 0.001, "Lid swung down")
	check((lid.global_transform * front).y > 1.0 and lid.rotation_degrees.x < -90.0, "Lid did not clear chest")
	toggle()
	for i in 12:
		await process_frame
	var halfway := lid.rotation_degrees.x
	check(halfway > -105.0 and halfway < 0.0, "Expected animated closing")
	toggle()
	await process_frame
	check(absf(lid.rotation_degrees.x - halfway) < 6.0, "Reversing the lid caused a snap")
	toggle()
	for i in 50:
		await process_frame
	check(lid.global_transform.is_equal_approx(closed) and not chest.is_processing(), "Lid failed to settle")
	if not failed:
		print("PASS: chest scale, ground, camera, glow, rising dust, fixed hinge, reversal and closure")
	quit(1 if failed else 0)
