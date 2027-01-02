extends SceneTree
## Inspect the actual camp and pass at night and track a moving hand light.

const Sites := preload("res://levels/world/north_road/landmarks.gd")
const Torch := preload("res://levels/world/north_road/torch.gd")
var failed := false
var camera := Camera3D.new()


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func capture(label: String, eye: Vector3, aim: Vector3) -> void:
	if DisplayServer.get_name() == "headless":
		return
	camera.global_position = eye
	camera.look_at(aim)
	for frame in 6:
		await RenderingServer.frame_post_draw
	if OS.has_environment("RPG_CAPTURES"):
		var path := OS.get_environment("RPG_CAPTURES").path_join(label + ".png")
		check(root.get_texture().get_image().save_png(path) == OK, "Could not capture " + label)


func check_cloth() -> void:
	# Count the changing red silhouette at the split tips. The distant
	# tower fires, sparks and sky lie outside this patch of the frame.
	var before := root.get_texture().get_image()
	for i in 26:
		await process_frame
	await RenderingServer.frame_post_draw
	var after := root.get_texture().get_image()
	var changed := 0
	for y in range(24, 73):
		for x in range(53, 70):
			var pixel := before.get_size() * Vector2i(x, y) / 100
			var a := before.get_pixelv(pixel)
			var b := after.get_pixelv(pixel)
			if (a.r > a.b + 0.13) != (b.r > b.b + 0.13):
				changed += 1
	check(changed > 5, "Cairn flag remained rigid")


func run() -> void:
	var land := Node3D.new()
	root.add_child(land)
	current_scene = land
	var night := Environment.new()
	night.background_mode = Environment.BG_COLOR
	night.background_color = Color("10192e")
	night.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	night.ambient_light_color = Color("55597b")
	night.ambient_light_energy = 0.6
	camera.environment = night
	camera.fov = 52.0
	land.add_child(camera)
	var moon := DirectionalLight3D.new()
	moon.rotation = Vector3(-0.9, 0.76, 0)
	moon.light_color = Color("a1bcfc")
	moon.light_energy = 0.38
	land.add_child(moon)
	var field := MeshInstance3D.new()
	field.mesh = PlaneMesh.new()
	field.mesh.size = Vector2(160,160)
	land.add_child(field)
	var sites := Sites.new()
	sites._root = land
	sites._camp(Vector3.ZERO)
	sites._cairn(Vector3(-5, 0, 0))
	var pennant := land.get_node("CairnPennant") as MeshInstance3D
	check(pennant and pennant.mesh.subdivide_width >= 15 and pennant.mesh.subdivide_depth >= 8,
			"The summit flag needs enough fabric to bend")
	sites._summit(Vector3(0,0,-38))
	var torch := Torch.new()
	land.add_child(torch)
	torch.position = Vector3(3.0,0.82,1.05)
	torch.show()
	var lamps := land.find_children("*", "OmniLight3D", true, false)
	var batches := land.find_children("Embers*", "MultiMeshInstance3D", true, false)
	check(lamps.size() == 4 and batches.size() == 4, "Expected fire and light at every source")
	for batch in batches:
		check(batch.multimesh.instance_count == 34 and batch.multimesh.use_custom_data,
				"Missing fire batch or custom data")
		# Godot's dummy renderer doesn't retain per-instance GPU buffers.
		if DisplayServer.get_name() != "headless":
			for i in batch.multimesh.instance_count:
				if batch.get_parent() == torch and i < 11:
					var wick: Transform3D = batch.multimesh.get_instance_transform(i)
					check(wick.origin.length() + wick.basis.x.length() * 0.16 < 0.076,
							"Fire base extends beyond the metal cup")
				check((batch.multimesh.get_instance_custom_data(i).b > 0.5) == (i >= 11),
						"Expected 11 tongues of fire and 23 sparks")
	await physics_frame
	var space := land.get_world_3d().direct_space_state
	for x in [-0.73, 0.0, 0.73]:
		var ray := PhysicsRayQueryParameters3D.create(Vector3(x, 4, -3.2), Vector3(x, 0, -3.2), 1)
		var canvas := space.intersect_ray(ray)
		check(not canvas.is_empty() and absf(canvas.position.y - (2.58 - absf(x) * 1.69)) < 0.10,
				"Collision missed the tent canvas")
	var flap := PhysicsRayQueryParameters3D.create(Vector3(0, 1.3, -0.5), Vector3(0, 1.3, -5.2), 1)
	var back := space.intersect_ray(flap)
	check(not back.is_empty() and back.position.z < -4.65, "Tent entrance blocked or rear panel open")
	var initial := lamps.map(func(lamp): return lamp.light_energy)
	for frame in 22:
		torch.position.x += 0.044
		torch.rotation.z -= 0.014
		await process_frame
	for i in lamps.size():
		check(not is_equal_approx(lamps[i].light_energy, initial[i]), "Light did not flicker")
	check(torch.get_node("Embers").global_position.is_equal_approx(torch.to_global(Torch.WICK))
			and torch._trail.x < -0.02, "Torch does not follow the hand")
	await capture("torch", Vector3(4.12,1.42,2.1), torch.to_global(Torch.WICK))
	torch.hide()
	check(not torch.light.is_visible_in_tree() and not torch.is_processing(), "Stowed torch is still lit")
	await capture("campfire", Vector3(1.7,1.36,3.54), Vector3(0,0.78,-0.36))
	await capture("bonfire", Vector3(6.75,11.86,-31.2), Vector3(5.16,12.1,-38))
	moon.light_energy = 1.64
	moon.rotation = Vector3(-0.49, 0.5, 0.0)
	await capture("pennant", Vector3(-4.3, 3.06, 1.55), Vector3(-4.55, 3.22, 0))
	if DisplayServer.get_name() != "headless":
		await check_cloth()
	if not failed:
		print("PASS: night camp, tower bonfires, moving hand torch, sparks and flowing pennant")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit(1 if failed else 0)
