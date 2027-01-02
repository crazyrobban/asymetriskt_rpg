extends "res://tests/playtest_world.gd"
## Walk through the generated portal in both directions. 667 and 669
## mirror every church, including the two rotated priory buildings.

const TOWNS := {"market": "highhaven", "abbey": "ashwick", "citadel": "dunmourn"}


func _initialize() -> void:
	run.call_deferred()
	Visit.time_limit(self, 290, "Church routes")


func _walk(church: Node3D, action: String, goal: float) -> void:
	var direction := -1 if action == "move_forward" else 1
	Input.action_press(action)
	for tick in 345:
		await physics_frame
		var point := church.to_local(road.player.global_position)
		if (point.z - goal) * direction > 0.0:
			break
	Input.action_release(action)
	for tick in 19:
		await physics_frame
	var point := church.to_local(road.player.global_position)
	check((point.z - goal) * direction > -0.02 and absf(point.y) < 0.14,
			"%s %s blocked at %s" % [church.get_path(), action, point])


# Measure rendered triangles rather than the simple collision boxes.
func _layers(faces: PackedVector3Array, eye: Vector3, direction: Vector3) -> Array[float]:
	var layers: Array[float] = []
	for i in range(0, faces.size(), 3):
		var hit = Geometry3D.ray_intersects_triangle(eye, direction, faces[i], faces[i+1], faces[i+2])
		if hit != null:
			layers.append(eye.distance_to(hit))
	layers.sort()
	return layers


func _check_stonework(church: MeshInstance3D, tower: bool) -> void:
	var nave: MeshInstance3D = church.get_node("Nave")
	var glass := nave.mesh.get_faces()
	for i in 16:
		# Just off each spoke, where the old rectangular panes overlapped.
		var sample_point := Vector3(0, 3.979, -4.85)
		sample_point += Vector3.UP.rotated(Vector3.BACK, TAU * (i + 0.13) / 16) * 0.709
		var panes := _layers(glass, sample_point, Vector3.FORWARD)
		check(panes.size() == 1, "Overlapping glass or hole near spoke %d" % i)
	if tower:
		var shell := church.mesh.get_faces()
		for angle in [0.57, 0.96, 1.53, 1.84, 2.67]:
			var layers := _layers(shell, Vector3(0, 2.83, 9.83), Vector3.RIGHT.rotated(Vector3.BACK, angle))
			check(layers.size() >= 2 and layers[0] < 1.38 and layers[1] - layers[0] > 0.04,
					"Arch trim touches the tunnel lining")


func _visit(site: Dictionary, label: String) -> void:
	await Visit.at(road, road.plan.route_point(site.point.y))
	var town: Node = road.get_node("Valley/" + label)
	var church := town.find_child("Belfry" if label == "highhaven" else "Priory", true, false) as MeshInstance3D
	check(church and church.has_node("Nave"), "No walkable church in " + label)
	if not church:
		return
	_check_stonework(church, label == "highhaven")
	var porch: float = church.get_meta(&"porch")
	await Visit.at(road, church.to_global(Vector3(0, 0, porch + 1.15)))
	for tick in 15:
		await physics_frame
	var doorway := church.to_global(Vector3(0, 1.63, porch + 1.2))
	var inside := church.to_global(Vector3(0, 1.63, -2.6))
	check(hit(doorway, inside).is_empty(), "Blocked door in " + label)
	for side: int in [-1, 1]:
		var wall := hit(inside, inside + church.global_basis.x * side * 6.0)
		check(not wall.is_empty(), "Missing side wall in " + label)
	var pew := church.to_global(Vector3(2.07, 0, 1.07))
	check(not hit(pew + Vector3.UP * 1.26, pew + Vector3.UP * 0.22).is_empty(), "Missing pew in " + label)
	check(not hit(inside, inside + Vector3.UP * 15).is_empty(), "Open roof in " + label)
	var aisle := church.to_global(Vector3(0.13, 1.59, 4.12))
	if camera:
		var eye := church.to_global(Vector3(0.45, 1.71, porch + 4.41))
		await capture(label + "-porch", eye, church.to_global(Vector3(0, 2.19, porch - 1.87)))
		await capture(label + "-nave", aisle, church.to_global(Vector3(0, 2.09, -3.54)))
		await capture(label + "-out", inside, doorway)
		if label == "highhaven":
			camera.fov = 58.0
			await capture("church-arch", church.to_global(Vector3(0.61, 0.89, 11.86)),
					church.to_global(Vector3(0, 2.77, 9.87)))
			await capture("church-glass", church.to_global(Vector3(0.5, 2.63, -1.7)),
					church.to_global(Vector3(0, 3.8, -6.5)))
			camera.fov = 69.0
		return
	road.player.orbit.rotation.y = church.global_rotation.y
	road.set_street_time(road.weather.ends[1] + 35.0, true)
	await _walk(church, "move_forward", -2.45)
	check(road.weather.sheltered and not road.player.in_rain, "Wet aisle in " + label)
	await _walk(church, "move_back", porch + 0.84)
	check(not road.weather.sheltered and road.player.in_rain, "Stayed sheltered outside " + label)
	print(label, " side ", site.side, " checked")


func run() -> void:
	Slots.directory = saves.get_current_dir()
	check(Slots.create(0, "Soren", "Warrior") == OK, "Could not create church tester")
	road = Road.instantiate()
	road.world_seed = 667
	road.sanctuary = "highhaven"
	root.add_child(road)
	current_scene = road
	while road.arriving:
		await process_frame
	await Visit.settled(road)
	if DisplayServer.get_name() != "headless":
		camera = Camera3D.new()
		camera.far = 550
		camera.fov = 69
		road.add_child(camera)
		camera.make_current()
		road.player.model.hide()
		RenderingServer.frame_pre_draw.connect(func():
			if is_instance_valid(road):
				road.get_node("HUD").hide()
				road.player.show_game_hud(false))
	for seed_value in [667, 669]:
		if seed_value != road.world_seed:
			if camera:
				break
			await road.generate(seed_value)
		var visited := 0
		for site in road.plan.sites:
			if TOWNS.has(site.kind):
				await _visit(site, TOWNS[site.kind])
				visited += 1
		check(visited == 3, "Missing a town")
	if not failed:
		print("PASS: Highhaven, Ashwick and Dunmourn church ", "renders" if camera else "entry and exit on both layouts")
	road.queue_free()
	await process_frame
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit(1 if failed else 0)
