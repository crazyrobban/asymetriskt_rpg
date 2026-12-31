extends SceneTree
## Compare the same trip in two builds. Run with a graphics driver, fixed
## simulation rate and VSync off. See docs/environment.md for examples.

const Slots := preload("res://characters/slots.gd")
const Road := preload("res://levels/world/north_road/north_road.tscn")
const Valley := preload("res://levels/world/valley.tscn")
const DRAW_CALLS := RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME
const PRIMITIVES := RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME

var saves := DirAccess.create_temp("outdoors")
var destination := ""
var frames := 120
var warmup := 36
var number := 681
var modes := PackedStringArray(["high"])
var size := Vector2i(1280, 720)
var screenshots := false
var sprint := false
var results := {}
var level
var actor
var failed := false


func _initialize() -> void:
	run.call_deferred()


func options() -> bool:
	for arg in OS.get_cmdline_user_args():
		var s := arg.get_slice("=", 1)
		match arg.get_slice("=", 0):
			"out": destination = s
			"samples": frames = int(s)
			"warmup": warmup = int(s)
			"seed": number = int(s)
			"modes": modes = s.split(",")
			"pictures": screenshots = true
			"sprint": sprint = true
			"width": size = Vector2i(int(s), roundi(float(s) * 9.0 / 16.0))
			_: return false
	for mode in modes:
		if mode not in ["high", "low", "bare"]:
			return false
	if frames < 1 or warmup < 2 or number < 1 or size.x < 640 or modes.is_empty():
		return false
	if destination.is_empty():
		return not screenshots
	return DirAccess.make_dir_recursive_absolute(destination) == OK


func run() -> void:
	if DisplayServer.get_name() == "headless" or not saves or not options():
		push_error("Use a graphics driver and valid profile options. See docs/environment.md.")
		quit(1)
		return
	await process_frame
	var prefs := root.get_node("Preferences")
	root.borderless = true
	prefs.set_display("Windowed", size)
	Slots.directory = saves.get_current_dir()
	var look := {"gender": "Female", "hair": "LongBraid", "hair_color": 2}
	if Slots.create(0, "Ingrid", "Rogue", look) != OK or not Slots.select(0):
		push_error("Could not create temporary character")
		quit(1)
		return
	await wait(5)
	if root.size != size or not is_equal_approx(root.scaling_3d_scale, 1.0):
		push_error("Requested render resolution unavailable")
		quit(1)
		return
	results = {
		"adapter": RenderingServer.get_video_adapter_name(),
		"renderer": RenderingServer.get_current_rendering_method(),
		"version": Engine.get_version_info().string, "size": str(size),
		"seed": number, "warmup": warmup, "samples": frames, "views": [],
	}
	print(results)
	for world in ["road", "valley"]:
		# Switching to bare after high preserves the same resident assets.
		prefs.values.grass = modes[0] != "bare"
		prefs.values.shadows = modes[0] != "bare"
		prefs.values.high_quality = modes[0] == "high"
		prefs.values.compact_hud = true
		var start := Time.get_ticks_usec()
		level = (Road if world == "road" else Valley).instantiate()
		level.world_seed = number
		root.add_child(level)
		current_scene = level
		if "arriving" in level:
			while level.arriving:
				await process_frame
		actor = level.player
		results[world + "_ms"] = (Time.get_ticks_usec() - start) * 0.001
		print("GEN ", world, " ", results[world + "_ms"], " ms")
		for item in ["Shirt", "Gloves", "Pants", "Shoes", "Cape", "Sword"]:
			level.inventory._toggle(item)
		await wait(10)
		for mode in modes:
			prefs.values.grass = mode != "bare"
			prefs.values.shadows = mode != "bare"
			prefs.values.high_quality = mode == "high"
			prefs.applied.emit()
			if world == "road":
				await road(mode)
			else:
				await valley(mode)
		await preload("res://tests/audio_cleanup.gd").drain(self)
	if destination:
		var file := FileAccess.open(destination.path_join("results.json"), FileAccess.WRITE)
		if not file or not file.store_string(JSON.stringify(results, "\t")):
			push_error("Could not write measurements")
			failed = true
	quit(1 if failed else 0)


func wait(count: int) -> void:
	for i in count:
		await process_frame


func road(mode: String) -> void:
	var plan = level.plan
	await place("fields", mode, -24.0)
	var barn := false
	for site in plan.sites:
		var z: float = site.point.y
		match site.kind:
			"market": await place("market", mode, z + 22.0)
			"barn":
				if not barn:
					await place("barn", mode, z + 15.0, -0.47 * site.side)
					barn = true
			"river":
				if z > -2400:
					await place("bridge", mode, z + 14.0)
				else:
					await place("brook", mode, z + 8.0, -0.18)
			"gate": await place("snow", mode, z + 22.0)
	await place("wood", mode, -3266.0)
	for byway in plan.byways:
		var dist: float = byway.road.get_closest_offset(byway.fork) - 24.0
		var p: Vector2 = byway.road.sample_baked(dist)
		var heading: Vector2 = p - byway.road.sample_baked(dist + 3.0)
		await record("briar" if byway.side < 0 else "ember", mode,
				byway.point(p), atan2(heading.x, heading.y), -0.125)


func valley(mode: String) -> void:
	var z: float = level.plan.crossings[0].y
	await place("valley", mode, z + 17.0)
	await place("valley_water", mode, z, 1.28, -0.26)
	await place("valley_field", mode, 107.0, 0.12)


func place(label: String, mode: String, z: float, pan := 0.0, tilt := -0.125) -> void:
	var point: Vector3 = level.plan.route_point(z)
	var angle := atan2(point.x - level.plan.road_x(z - 3.0), 3.0)
	await record(label, mode, point, angle + pan, tilt)


func record(label: String, mode: String, point: Vector3, yaw: float, pitch: float) -> void:
	if sprint:
		# Six northbound runs follow the centre line, including both decks.
		if label not in ["fields", "bridge", "market", "wood", "snow", "valley"]:
			return
		label += "-sprint"
	actor.position = point + Vector3.UP * 0.095
	actor.orbit.rotation.y = yaw
	actor.model.rotation.y = yaw
	actor.shoulder.rotation.x = pitch
	actor.velocity = Vector3.ZERO
	actor.reset_physics_interpolation()
	if "stream" in level:
		# The same probe also runs on archives without the streaming helper.
		await load("res://tests/road_visit.gd").settled(level)
	# The arm writes a global transform each tick. Start every warmup
	# with the camera aligned to the arm, free of accumulated roundoff.
	actor.shoulder.get_node("Camera3D").basis = Basis.IDENTITY
	await wait(warmup)
	# Count the entire frame, including shadow maps and any active reflection.
	# Fixed simulation deltas do not represent elapsed rendering time.
	var times := PackedFloat64Array()
	var calls := 0.0
	var primitives := 0.0
	if sprint:
		Input.action_press("move_forward")
		Input.action_press("sprint")
	var start := Time.get_ticks_usec()
	for i in frames:
		if sprint:
			var p: Vector3 = actor.position
			var ahead: Vector3 = level.plan.route_point(p.z - 1.05)
			actor.orbit.rotation.y = atan2(p.x - ahead.x, p.z - ahead.z)
		await process_frame
		var end := Time.get_ticks_usec()
		times.append((end - start) * 0.001)
		start = end
		calls += RenderingServer.get_rendering_info(DRAW_CALLS)
		primitives += RenderingServer.get_rendering_info(PRIMITIVES)
	if sprint:
		Input.action_release("sprint")
		Input.action_release("move_forward")
		print("TRAVEL ", label, " ", actor.position.distance_to(point), " metres")
	times.sort()
	var middle := (times[floori((frames - 1) * 0.5)] + times[floori(frames * 0.5)]) * 0.5
	var p95 := times[ceili(frames * 0.95) - 1]
	var memory := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)
	results.views.append({
		"name": label, "mode": mode, "camera": str(root.get_camera_3d().global_transform),
		"median": middle, "p95": p95, "calls": calls / frames,
		"primitives": primitives / frames, "vram": memory,
	})
	print("%-14s %5s %6.2f ms  p95 %6.2f  %5d calls  %8d prims %.1f MiB" % [
			label, mode, middle, p95, calls / frames, primitives / frames, memory / 1048576.0])
	if screenshots:
		var path := destination.path_join(label + "-" + mode + ".jpg")
		if root.get_texture().get_image().save_jpg(path, 0.935) != OK:
			push_error("Could not save " + path)
			failed = true
