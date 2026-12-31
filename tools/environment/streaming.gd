extends SceneTree
## Use a real renderer, --fixed-fps 60 and --disable-vsync. By default run
## through each gate in both directions. --full walks the connecting road
## too. --laps=2 repeats the trip. --csv=/path/to/frames.csv saves raw data.
## Use --watch without --fixed-fps to play manually with a live section list.
## Use --baseline only with --path pointing to the pre-streaming project.

const Slots := preload("res://characters/slots.gd")
const Route := preload("res://levels/world/north_road/route.gd")
const Road := preload("res://levels/world/north_road/north_road.gd")
const MIB := 1048576.0
const APPROACH := 16.0
const BEYOND := 68.0

var _saves := DirAccess.create_temp("road_stream")
var _road: Road
var _stream: Node
var _actor: CharacterBody3D
var _data: FileAccess
var _full := false
var _laps := 1
var _lap := 0
var _heading := 1
var _last_us := 0
var _times := PackedInt64Array()
var _slow := 0
var _peak_nodes := 0
var _peak_mem := 0
var _peak_gpu := 0
var _margin := INF
var _failed := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless" or not RenderingServer.is_render_loop_enabled() or not _saves:
		push_error("Use a renderer and a temporary save directory")
		quit(1)
		return
	var watch := "--watch" in OS.get_cmdline_user_args()
	var baseline := "--baseline" in OS.get_cmdline_user_args()
	for arg in OS.get_cmdline_user_args():
		if arg == "--full":
			_full = true
		elif arg.begins_with("--laps="):
			_laps = maxi(1, arg.get_slice("=", 1).to_int())
		elif not watch and arg.begins_with("--csv="):
			_data = FileAccess.open(arg.trim_prefix("--csv="), FileAccess.WRITE)
			if not _data:
				push_error("Cannot write " + arg)
				quit(1)
				return
			_data.store_line("lap,heading,x,z,us,center,resident,sections,nodes,bytes,video_bytes,draws,clearance_m")
	Slots.directory = _saves.get_current_dir()
	if Slots.create(0, "Walker", "Rogue") != OK or not Slots.select(0):
		quit(1)
		return
	await process_frame
	if not watch:
		root.borderless = true
		root.get_node("Preferences").set_display("Windowed", Vector2i(1920, 1080))
	await process_frame
	var start := Time.get_ticks_msec()
	change_scene_to_file("res://levels/world/north_road/north_road.tscn")
	await scene_changed
	_road = current_scene
	while _road.arriving:
		await process_frame
	_actor = _road.player
	# The same probe can be run from its absolute path on both revisions.
	# Require an explicit opt-in before accepting all eight loaded sections.
	_stream = _road.get_node_or_null("Streaming")
	if baseline != (_stream == null) or (baseline and watch):
		push_error("Use --baseline only with an earlier revision, and --watch only with streaming")
		quit(1)
		return
	if watch:
		for item in ["Shirt", "Gloves", "Pants", "Shoes", "Cape", "Sword"]:
			_road.inventory._toggle(item)
		_road.get_node("HUD/Travel").add_child(load("res://tools/environment/stream_monitor.gd").new(_road))
		return
	for tick in 24:
		await physics_frame
	print("%s %s at %s. Seed %d, first view %d ms, %d nodes, %.1f MiB allocated, %.1f MiB video" % [
			RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_method(),
			root.size, _road.world_seed, Time.get_ticks_msec() - start, get_node_count(),
			OS.get_static_memory_usage() / MIB, _video() / MIB])
	RenderingServer.frame_post_draw.connect(_sample)
	for lap in range(1, _laps + 1):
		_lap = lap
		for heading in [1, -1]:
			_heading = heading
			if _full:
				var end := Route.TOTAL - Route.START if heading == 1 else Route.START
				await _run_to(end)
			else:
				for i in range(1, Route.ZONES.size()):
					var index: int = i if heading == 1 else Route.ZONES.size() - i
					var seam := index * Route.LENGTH
					var point := _road.plan.route_point(-seam + heading * APPROACH)
					_actor.position = point + Vector3.UP * 0.06
					_actor.velocity = Vector3.ZERO
					_steer()
					_actor.reset_physics_interpolation()
					for tick in 16:
						await physics_frame
					await _run_to(seam + heading * BEYOND)
					if _failed:
						break
			if _failed:
				break
		_report()
		if _failed:
			break
	RenderingServer.frame_post_draw.disconnect(_sample)
	if _data:
		_data.close()
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit(1 if _failed else 0)


func _steer() -> void:
	var ahead := _road.plan.route_point(_actor.position.z - _heading * 1.05)
	_actor.orbit.rotation.y = atan2(_actor.position.x - ahead.x, _actor.position.z - ahead.z)


func _run_to(distance: float) -> void:
	var timeout := Time.get_ticks_msec() + (1600000 if _full else 45000)
	_last_us = Time.get_ticks_usec()
	Input.action_press("move_forward")
	Input.action_press("sprint")
	while not _failed and (-_actor.position.z - distance) * _heading < 0:
		_steer()
		await physics_frame
		var point := _actor.position
		if not _actor.is_on_floor() or absf(point.y - _road.plan.road_height(point.z)) > 0.15 \
				or _road.arriving or (_stream and not _stream.contains(point)) or Time.get_ticks_msec() > timeout:
			push_error("Interrupted travel at %s" % point)
			_failed = true
			break
	Input.action_release("move_forward")
	Input.action_release("sprint")
	while not _failed and _stream and not _stream.settled():
		if Time.get_ticks_msec() > timeout:
			push_error("Stream did not settle")
			_failed = true
			break
		await process_frame
	_last_us = 0


func _video() -> int:
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)


func _sample() -> void:
	if not _last_us:
		return
	var now := Time.get_ticks_usec()
	var us := now - _last_us
	_last_us = now
	_times.append(us)
	if us > 33333:
		_slow += 1
	var count := _road.get_node("Valley").get_child_count()
	var nodes := get_node_count()
	var mem := OS.get_static_memory_usage()
	var gpu := _video()
	_peak_nodes = maxi(_peak_nodes, nodes)
	_peak_mem = maxi(_peak_mem, mem)
	_peak_gpu = maxi(_peak_gpu, gpu)
	var ready: int = _stream.resident.size() if _stream else count
	var center: int = _stream.center if _stream else Route.zone_at(_actor.position.z)
	var margin := _clearance() if _stream else float(Route.TOTAL)
	_margin = minf(_margin, margin)
	if _data:
		var calls := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		_data.store_line("%d,%d,%.3f,%.3f,%d,%d,%d,%d,%d,%d,%d,%d,%.2f" % [
				_lap, _heading, _actor.position.x, _actor.position.z, us, center,
				ready, count, nodes, mem, gpu, calls, margin])
	var outside := (count > 3 or ready > count or margin <= 0.0) if _stream else count != Route.ZONES.size()
	if not _failed and outside:
		push_error("Window exceeded its bounds at %s, clearance %.2f m" % [_actor.position, margin])
		_failed = true


# Measure the actual projected corners, including the player's pitch and
# the bends in the road. An axial far distance alone misses these.
func _clearance() -> float:
	var camera := root.get_camera_3d()
	var eye := -camera.get_camera_transform().origin.z
	var size := root.get_visible_rect().size
	var reach := 0.0
	for corner: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]:
		var tip := camera.project_position(corner * size, camera.far)
		reach = maxf(reach, absf(tip.z + eye))
	var margin := float(Route.TOTAL)
	for i in Route.ZONES.size():
		if not _stream.resident.has(i):
			var edge := absf(eye - (i + 0.5) * Route.LENGTH) - Route.LENGTH * 0.5
			margin = minf(margin, edge - reach)
	return margin


func _report() -> void:
	if _times.is_empty():
		return
	_times.sort()
	var n := _times.size()
	print("Lap %d, %d frames. p95 %.2f ms, p99 %.2f ms, worst %.2f ms, %d over 33.3 ms" % [
			_lap, n, _times[floori(n * 0.95)] * 0.001, _times[floori(n * 0.99)] * 0.001,
			_times[-1] * 0.001, _slow])
	print("Peak %d nodes, %.1f MiB allocated, %.1f MiB video" % [
			_peak_nodes, _peak_mem / MIB, _peak_gpu / MIB])
	if _stream:
		print("Closest unfinished section %.1f m beyond view" % _margin)
	_times.clear()
	_slow = 0
	_peak_nodes = 0
	_peak_mem = 0
	_peak_gpu = 0
	_margin = INF
	if _data:
		_data.flush()
