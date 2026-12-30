extends SceneTree
## Wall-clock measurements need a real window. Run without --fixed-fps or a forced frame cap.
## godot --path . --audio-driver Dummy --script tests/frame_limits.gd

var prefs: Node
var failed := false


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func run() -> void:
	if DisplayServer.get_name() == "headless":
		print("SKIP: measuring FPS requires a display")
		quit()
		return
	var saves := DirAccess.create_temp("frame_limits")
	prefs = root.get_node("Preferences")
	prefs.path = saves.get_current_dir().path_join("settings.cfg")
	prefs.load_settings()
	var physics := Engine.physics_ticks_per_second
	change_scene_to_file("res://levels/test_level.tscn")
	await scene_changed
	var baseline := await measure(false, 0)
	check(baseline > 35, "The scene must exceed 30 FPS with VSync off to test the cap")
	for limit in [30, 60, 120]:
		if baseline > limit * 1.1:
			var fps := await measure(false, limit)
			check(absf(fps - limit) < limit * 0.1, "The %d FPS cap did not hold" % limit)
	var synced := await measure(true, 30)
	check(synced <= 33, "VSync bypassed the lower frame limit")
	await measure(true, 0)
	check(Engine.physics_ticks_per_second == physics, "The render cap changed the physics tick rate")
	if not failed:
		print("PASS: frame pacing and VSync in the solo test level")
	quit(1 if failed else 0)


func measure(sync: bool, limit: int) -> float:
	var draft: Dictionary = prefs.values.duplicate()
	draft.vsync = sync
	draft.fps_limit = limit
	check(prefs.save_settings(draft) == OK, "Could not apply frame settings")
	check(Engine.max_fps == limit, "Runtime frame limit does not match the saved value")
	var expected := DisplayServer.VSYNC_ENABLED if sync else DisplayServer.VSYNC_DISABLED
	check(DisplayServer.window_get_vsync_mode() == expected, "The window did not switch VSync")
	for i in 12:
		await process_frame
	var start := Time.get_ticks_usec()
	var frames := 0
	while Time.get_ticks_usec() - start < 1000000:
		await process_frame
		frames += 1
	var fps := 1000000.0 * frames / (Time.get_ticks_usec() - start)
	print("VSync %s, limit %d, measured %.2f FPS" % [sync, limit, fps])
	return fps
