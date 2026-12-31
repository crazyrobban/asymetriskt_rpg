extends SceneTree
## Wall-clock benchmark. Use a real renderer and the same resolution, settings
## and seed on both revisions. Instant jumps deliberately stress first sight.

const Slots := preload("res://characters/slots.gd")
const STOPS := ["highhaven", "ashwick", "dunmourn", "bridge", "woodland", "fields", "mountains"]

var _saves := DirAccess.create_temp("road_pacing")
var _road: Node3D
var _player: CharacterBody3D
var _last_us := 0
var _phase := ""
var _samples := PackedInt64Array()
var _rows := PackedStringArray(["phase,us,draws,primitives,video_bytes"])
var _output := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless" or not RenderingServer.is_render_loop_enabled() or not _saves:
		push_error("Use a real renderer and a temporary save directory")
		quit(1)
		return
	await process_frame
	for arg in OS.get_cmdline_user_args():
		if arg == "--full-hd":
			root.borderless = true
			# Let Wayland finish configuring the borderless window first.
			if DisplayServer.get_name().to_lower() == "wayland":
				await create_timer(0.35).timeout
			root.get_node("Preferences").set_display("Windowed", Vector2i(1920, 1080))
		elif arg.begins_with("--csv="):
			_output = arg.trim_prefix("--csv=")
	Slots.directory = _saves.get_current_dir()
	if Slots.create(0, "Walker", "Rogue") != OK or not Slots.select(0):
		quit(1)
		return
	await process_frame
	var start := Time.get_ticks_msec()
	change_scene_to_file("res://levels/world/north_road/north_road.tscn")
	await scene_changed
	_road = current_scene
	_player = _road.player
	while _road.arriving:
		await process_frame
	await RenderingServer.frame_post_draw
	print("%s, %s. Seed %d at %s. First view %d ms" % [RenderingServer.get_video_adapter_name(),
			RenderingServer.get_current_rendering_method(), _road.world_seed, root.size, Time.get_ticks_msec() - start])
	RenderingServer.frame_post_draw.connect(_sample)
	for lap in [1, 2]:
		for stop in STOPS:
			await _visit(stop, "%d %s " % [lap, stop])
	RenderingServer.frame_post_draw.disconnect(_sample)
	var result := OK
	if not _output.is_empty():
		var file := FileAccess.open(_output, FileAccess.WRITE)
		if file:
			file.store_string("\n".join(_rows))
			file.close()
		else:
			push_error("Cannot save frame timings to " + _output)
			result = FAILED
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit(result)


func _visit(stop: String, label: String) -> void:
	var start: Vector3
	match stop:
		"bridge": start = _road.plan.route_point(_road.plan.crossings[0].y + 13.0)
		"woodland": start = _road.plan.route_point(_road.plan.crossings[1].y + 230.0)
		"fields": start = _road.plan.route_point(-115.0)
		"mountains": start = _road.plan.route_point(-4060.0)
		_: start = _road.plan.sanctuary_approach(stop)
	# These deliberate long-distance jumps need a new window. Time the
	# complete transfer separately from the settled character and view.
	_phase = label + "stream"
	_player.position = start + Vector3.UP * 0.12
	_player.velocity = Vector3.ZERO
	_player.orbit.rotation.y = 0.0
	_player.reset_physics_interpolation()
	await preload("res://tests/road_visit.gd").settled(_road)
	_report()
	_phase = label + "arrival"
	for i in 45:
		await process_frame
	_report()
	_phase = label + "run"
	Input.action_press("move_forward")
	Input.action_press("sprint")
	for i in (214 if stop in ["highhaven", "ashwick", "dunmourn"] else 95):
		await physics_frame
	Input.action_release("move_forward")
	Input.action_release("sprint")
	_report()
	_phase = label + "turn"
	for i in 124:
		await physics_frame
		_player.orbit.rotation.y = TAU * (i + 1) / 124.0
	_report()


func _sample() -> void:
	var now := Time.get_ticks_usec()
	if _last_us:
		var us := now - _last_us
		_samples.append(us)
		if not _output.is_empty():
			_rows.append("%s,%d,%d,%d,%d" % [_phase, us,
					RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
					RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
					RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)])
	_last_us = now


func _report() -> void:
	if _samples.is_empty():
		return
	_samples.sort()
	var slow := 0
	for us in _samples:
		if us > 33333:
			slow += 1
	print("%s (%d frames) p95 %.2f ms, worst %.2f ms, %d over 33.3 ms" % [_phase, _samples.size(),
			_samples[floori(_samples.size() * 0.95)] * 0.001, _samples[-1] * 0.001, slow])
	_samples.clear()
