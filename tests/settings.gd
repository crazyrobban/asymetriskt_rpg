extends SceneTree
## Use a disposable configuration, including in the restart process.

var saves: DirAccess
var prefs: Node
var failed := false


func _initialize() -> void:
	run.call_deferred()
	create_timer(30.0).timeout.connect(func(): quit(1))


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func tap(key: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.pressed = down
		root.push_input(event)
		await process_frame


func open_settings() -> Control:
	current_scene.get_node("Actions/Settings").pressed.emit()
	return current_scene.get_node("Settings")


func run() -> void:
	prefs = root.get_node("Preferences")
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		saves = DirAccess.create_temp("settings")
		prefs.path = saves.get_current_dir().path_join("settings.cfg")
	else:
		prefs.path = args[0]
	prefs.load_settings()
	change_scene_to_file("res://menu/main_menu.tscn")
	await scene_changed
	if saves:
		await edit()
		var child := OS.create_process(OS.get_executable_path(), [
			"--headless", "--path", ProjectSettings.globalize_path("res://"),
			"--script", "tests/settings.gd", "--", prefs.path])
		while child > 0 and OS.is_process_running(child):
			await process_frame
		check(child > 0 and OS.get_process_exit_code(child) == 0, "Restart check failed")
		if not failed:
			print("PASS: apply, cancel, display confirmation, rollback and preference restart")
	else:
		await verify_restart()
	quit(1 if failed else 0)


func edit() -> void:
	var ui := open_settings()
	check(ui.draft.gore and not ui.draft.compact_hud and ui.form.get_node("display").has_focus(),
			"Full HUD should be the default")
	check(ui.draft.vsync and ui.draft.fps_limit == 0 and ui.form.get_node("fps_limit").text == "Unlimited",
			"Expected VSync and no frame limit by default")
	await tap(KEY_UP)
	await tap(KEY_RIGHT)
	await tap(KEY_ENTER)
	await tap(KEY_DOWN)
	check(ui.form.get_node("grass").has_focus(), "Could not reach graphics settings with arrow keys")
	await tap(KEY_PAGEUP)
	ui.form.get_node("vsync").pressed.emit()
	ui.form.get_node("fps_limit").pressed.emit()
	await tap(KEY_PAGEDOWN)
	check(ui.form.get_node("music").is_visible_in_tree() and not ui.form.get_node("display").is_visible_in_tree(),
			"Page Down did not open Effects & audio")
	ui.form.get_node("music").value = 0
	ui.form.get_node("Cancel").pressed.emit()
	await process_frame
	check(prefs.values.music == 100 and prefs.values.vsync and prefs.values.fps_limit == 0
			and not FileAccess.file_exists(prefs.path), "Cancel saved edits")
	check(current_scene.get_node("Actions/Settings").has_focus(), "Did not return focus")
	ui = open_settings()
	await tap(KEY_RIGHT)
	check(ui.draft.display == "Fullscreen", "Display arrow did not work")
	await tap(KEY_DOWN)
	await tap(KEY_LEFT)
	check(ui.draft.resolution == Vector2i(960, 540), "Failed to select resolution")
	ui.form.get_node("vsync").pressed.emit()
	ui.form.get_node("fps_limit").grab_focus()
	await tap(KEY_LEFT)
	check(ui.draft.fps_limit == 240, "Left from Unlimited should wrap")
	await tap(KEY_RIGHT)
	await tap(KEY_RIGHT)
	check(ui.form.get_node("fps_limit").text == "30 FPS", "Frame limit label did not update")
	ui.tabs[1].pressed.emit()
	ui.form.get_node("gore").pressed.emit()
	await tap(KEY_PAGEUP)
	check(ui.form.get_node("display").is_visible_in_tree() and not ui.form.get_node("music").is_visible_in_tree(),
			"Page Up did not return to Display")
	ui.form.get_node("Apply").pressed.emit()
	check(ui.dialog.visible and not ui.form.visible and ui.countdown.text.contains("10 seconds"),
			"Missing ten-second countdown")
	check(not FileAccess.file_exists(prefs.path), "Preview was saved before confirmation")
	await tap(KEY_ESCAPE)
	check(ui.form.visible and ui.draft.display == "Windowed" and not ui.draft.gore,
			"Escape must revert display only")
	check(prefs.values.vsync and prefs.values.fps_limit == 0 and not ui.draft.vsync and ui.draft.fps_limit == 30,
			"Revert must leave frame pacing edits pending")
	ui.form.get_node("resolution").pressed.emit()
	ui.form.get_node("Apply").pressed.emit()
	ui.deadline = Time.get_ticks_msec() - 1
	await process_frame
	await process_frame
	check(ui.form.visible and ui.draft.resolution == Vector2i(1280, 720), "Timeout did not revert")
	ui.form.get_node("display").pressed.emit()
	ui.form.get_node("Apply").pressed.emit()
	ui.dialog.get_node("Revert").pressed.emit()
	check(ui.form.visible and ui.draft.display == "Windowed", "Revert did not restore window")
	ui.tabs[1].pressed.emit()
	ui.form.get_node("high_quality").pressed.emit()
	ui.form.get_node("shadows").pressed.emit()
	check(ui.form.get_node("high_quality").disabled, "Quality should be disabled without shadows")
	ui.form.get_node("grass").pressed.emit()
	ui.form.get_node("compact_hud").pressed.emit()
	ui.form.get_node("sfx").value = 0
	ui.form.get_node("music").value = 37
	ui.tabs[0].pressed.emit()
	ui.form.get_node("resolution").pressed.emit()
	ui.form.get_node("display").pressed.emit()
	ui.form.get_node("Apply").pressed.emit()
	ui.dialog.get_node("Keep").pressed.emit()
	await process_frame
	check(current_scene.get_node("Actions").visible and FileAccess.file_exists(prefs.path),
			"Keep did not save and close")


func verify_restart() -> void:
	var ui := open_settings()
	check(ui.draft.display == "Fullscreen" and ui.draft.resolution == Vector2i(1600, 900),
			"Display settings did not persist")
	check(not ui.draft.vsync and ui.draft.fps_limit == 30, "VSync and frame limit did not persist")
	ui.tabs[1].pressed.emit()
	check(not ui.draft.grass and not ui.draft.gore and not ui.draft.high_quality,
			"Graphics preferences did not persist")
	var sfx := AudioServer.get_bus_index("SFX")
	var music := AudioServer.get_bus_index("Music")
	check(AudioServer.is_bus_mute(sfx) and not AudioServer.is_bus_mute(music)
			and is_equal_approx(AudioServer.get_bus_volume_linear(music), 0.37), "Incorrect bus levels")
	var level := preload("res://levels/test_level.tscn").instantiate()
	root.add_child(level)
	var sun: DirectionalLight3D = level.get_node("Sun")
	check(not sun.shadow_enabled, "New scene ignored disabled shadows")
	check(ui.draft.compact_hud and level.player.hud.compact, "Compact HUD did not survive a restart")
	ui.form.get_node("shadows").pressed.emit()
	ui.form.get_node("sfx").value = 50
	ui.form.get_node("Apply").pressed.emit()
	check(sun.shadow_enabled and sun.directional_shadow_mode == DirectionalLight3D.SHADOW_ORTHOGONAL,
			"Low shadow quality did not apply")
	check(not AudioServer.is_bus_mute(sfx) and is_equal_approx(AudioServer.get_bus_volume_linear(sfx), 0.5),
			"Effects did not unmute")
	await process_frame
	ui = open_settings()
	ui.tabs[1].pressed.emit()
	ui.form.get_node("high_quality").pressed.emit()
	ui.form.get_node("Apply").pressed.emit()
	check(sun.directional_shadow_mode == DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
			and sun.directional_shadow_max_distance == 42.0, "High shadows did not restore scene range")
	level.free()
	var config := ConfigFile.new()
	config.set_value("settings", "vsync", 1)
	config.set_value("settings", "fps_limit", -12)
	config.set_value("settings", "music", 55)
	check(config.save(prefs.path) == OK, "Could not write malformed settings")
	prefs.load_settings()
	check(prefs.values.vsync and prefs.values.fps_limit == 0 and prefs.values.music == 55,
			"Invalid frame settings should reset independently")
	if not failed:
		print("PASS: saved display, graphics, light quality and independent audio buses")
