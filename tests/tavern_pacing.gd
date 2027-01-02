extends "res://tests/tavern.gd"
## Use a real renderer and wall-clock time for performance comparisons.
## Headless runs check the same interactions and cleanup, without timing gates.

var _timings := {}
var _phase := ""
var _last_us := 0


func _initialize() -> void:
	preload("res://tests/road_visit.gd").time_limit(self, 120, "Tavern approach")
	run.call_deferred()


func run() -> void:
	var culling := root.use_occlusion_culling
	var interpolating := is_physics_interpolation_enabled()
	var graphical := DisplayServer.get_name() != "headless"
	if graphical and "--full-hd" in OS.get_cmdline_user_args():
		root.borderless = true
		# Wayland can apply the initial decorated size after the first frame.
		if DisplayServer.get_name().to_lower() == "wayland":
			await create_timer(0.35).timeout
		root.get_node("Preferences").set_display("Windowed", Vector2i(1920, 1080))
		await process_frame
	var rendering := [root.scaling_3d_mode, root.scaling_3d_scale, root.msaa_3d]
	Slots.directory = saves.get_current_dir()
	check(Slots.create(0, "Walker", "Warrior") == OK and Slots.select(0), "Cannot create test slot")
	var start := Time.get_ticks_msec()
	var from_street := "--from-street" in OS.get_cmdline_user_args()
	change_scene_to_file("res://levels/world/north_road/north_road.tscn" if from_street \
			else "res://levels/world/tavern/visit.tscn")
	await scene_changed
	var road := current_scene
	player = road.player
	var camera := root.get_camera_3d()
	if graphical and RenderingServer.is_render_loop_enabled():
		check(road.arriving and road.has_node("Arrival"), "Skipped the room preview")
		await key(KEY_ESCAPE)
		check(not road.escape_menu.visible, "Opened the game menu during arrival")
	else:
		check(not road.arriving, "Waiting on a disabled renderer")
	while road.arriving:
		check(not player._controls_enabled, "Walked behind the arrival screen")
		await process_frame
	inn = road.inn_at(player.global_position) if from_street else road.tavern
	if from_street:
		if not road.sanctuary.is_empty():
			check(inn.town == road.sanctuary, "Approach led to a tavern in a different town")
		if player.global_position.distance_to(inn.global_position) > 74.0:
			check(not inn.keeper, "Kept distant tavern actors after the preview")
		_place(Vector3(0, 0.12, 10.35), inn.rotation.y)
		player.model.rotation.y = inn.rotation.y
		await preload("res://tests/road_visit.gd").settled(road)
	await create_timer(0.5).timeout
	check(player._controls_enabled and camera == root.get_camera_3d(), "No control after arrival")
	check([root.scaling_3d_mode, root.scaling_3d_scale, root.msaa_3d] == rendering,
			"Arrival changed the player's upscaling or anti-aliasing")
	check(not road.has_node("Arrival"), "Arrival screen remained after opening")
	check(camera.is_physics_interpolated_and_enabled(), "No interpolation on shoulder camera")
	check(not inn.is_physics_interpolated(), "Interpolating the already animated room")
	check(root.use_occlusion_culling, "Tavern walls cannot occlude the street")
	check(inn._opening == 0.0 and not inn.room.visible, "Preparation left the door open")
	if graphical:
		print("%s. Seed %d at %s. Load and settle %d ms" % [
				inn.title, road.world_seed, root.size, Time.get_ticks_msec() - start])
		process_frame.connect(_sample)
	_phase = "Street"
	await create_timer(1.0).timeout
	_phase = "Approach"
	Input.action_press("move_forward")
	for tick in 270:
		await physics_frame
		var z := inn.to_local(player.position).z
		if z < 6.69 and not inn.door_target:
			Input.action_release("move_forward")
			await frames(9)
			check(inn._opening == 0.0, "Door opened without input")
			await key(KEY_F)
			await frames(20)
			check(inn._opening > 0.0 and inn._opening < 0.59, "Door opened too quickly")
			await frames(43)
			Input.action_press("move_forward")
		if z < -0.61:
			break
		if z < 5.06:
			_phase = "Crossing"
	Input.action_release("move_forward")
	await create_timer(0.5).timeout
	check(inn.at_bar(inn.to_local(player.position)) and inn.room.visible, "Cannot enter the taproom")
	var heading: float = player.orbit.rotation.y
	_phase = "Look around"
	for tick in 120:
		await physics_frame
		player.orbit.rotation.y = heading + TAU * float(tick + 1) / 120.0
	_phase = "Order"
	await key(KEY_F)
	check(inn.service.ordering and camera != root.get_camera_3d(), "No view of the bartender")
	await key(KEY_1)
	await create_timer(2.1).timeout
	check(inn.service.tab.mug(1) == Mug.SERVED, "Ale never reached the counter")
	await key(KEY_F)
	check(player.hands_busy and camera == root.get_camera_3d(), "Did not return to the player")
	_phase = "Seat and drink"
	_place(Vector3(-1.91, 0.04, 2.1), heading)
	await frames(15)
	await key(KEY_F)
	await create_timer(0.6).timeout
	await key(KEY_G)
	await create_timer(2.7).timeout
	check(player.seated and inn.service.tab.mug(1) == Mug.NONE, "Unfinished toast")
	await key(KEY_F)
	_phase = "Exit"
	_place(Vector3(0, 0.04, 0.2), heading + PI)
	await frames(12)
	Input.action_press("move_forward")
	for tick in 270:
		await physics_frame
		if inn.to_local(player.position).z > 10.1:
			break
	Input.action_release("move_forward")
	await create_timer(0.5).timeout
	check(inn.to_local(player.position).z > 9.5 and inn.room.visible and inn._opening == 1.0, "Door closed without input")
	if graphical:
		process_frame.disconnect(_sample)
		_report()
	# Walk-away cleanup is separate from changing scenes. Never switch off
	# culling that the viewport already had when the player came into range.
	_place(Vector3(0, 0.1, 52), heading)
	await frames(3)
	check(root.use_occlusion_culling == culling, "Kept street culling away from the tavern")
	root.use_occlusion_culling = true
	_place(Vector3(0, 0.1, 10.35), heading)
	await frames(3)
	_place(Vector3(0, 0.1, 52), heading)
	await frames(3)
	check(root.use_occlusion_culling, "Disabled pre-existing culling")
	root.use_occlusion_culling = culling
	_place(Vector3(0, 0.1, 10.35), heading)
	await frames(3)
	check(root.use_occlusion_culling, "Did not restore culling on return")
	change_scene_to_file("res://menu/main_menu.tscn")
	await scene_changed
	check(root.use_occlusion_culling == culling, "Leaked occlusion setting into the menu")
	check([root.scaling_3d_mode, root.scaling_3d_scale, root.msaa_3d] == rendering,
			"Returning from the tavern changed upscaling or anti-aliasing")
	check(is_physics_interpolation_enabled() == interpolating, "Leaked interpolation into the menu")
	if not failed:
		print("PASS: arrival, movement, camera, service, seating and viewport cleanup")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit(1 if failed else 0)


func _place(point: Vector3, yaw: float) -> void:
	player.position = inn.to_global(point)
	player.velocity = Vector3.ZERO
	player.orbit.rotation.y = yaw
	player.reset_physics_interpolation()


func _sample() -> void:
	var now := Time.get_ticks_usec()
	if _last_us:
		if not _timings.has(_phase):
			_timings[_phase] = []
		_timings[_phase].append(now - _last_us)
	_last_us = now


func _report() -> void:
	for phase: String in _timings:
		var times: Array = _timings[phase]
		times.sort()
		var slow := times.filter(func(us): return us > 33333).size()
		print("%s (%d frames) p95 %.2f ms, worst %.2f ms, %d over 33.3 ms" % [
				phase, times.size(), times[floori(times.size() * 0.95)] * 0.001, times.back() * 0.001, slow])
