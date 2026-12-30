extends SceneTree
## Exercise driver selection without touching the player's profile. On a real
## display also run the same hardware checks as the game.

const Drivers := preload("res://menu/settings/graphics_drivers.gd")

var failed := false
var prefs: Node


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func open_settings() -> Control:
	current_scene.get_node("Actions/Settings").pressed.emit()
	return current_scene.get_node("Settings")


func run() -> void:
	check(Drivers.candidates("Windows") == ["opengl3", "vulkan", "d3d12"], "Windows candidate list")
	check(Drivers.candidates("Linux") == ["opengl3", "vulkan"], "DirectX must be Windows-only")
	check(Drivers.candidates("Web").is_empty(), "Unsupported platform should not launch checks")
	check(ProjectSettings.get_setting("application/config/project_settings_override") == "user://settings.cfg",
			"Godot must read the override before choosing a renderer")
	var saves := DirAccess.create_temp("drivers")
	prefs = root.get_node("Preferences")
	prefs.path = saves.get_current_dir().path_join("settings.cfg")
	prefs.load_settings()
	change_scene_to_file("res://menu/main_menu.tscn")
	await scene_changed
	var drivers: Drivers = prefs.drivers
	if DisplayServer.get_name() == "headless":
		var headless := open_settings()
		check(headless.driver_button.disabled, "No display should mean no driver picker")
		headless.form.get_node("Cancel").pressed.emit()
		await process_frame
		# Simulate a Windows machine with working OpenGL and Vulkan but no DirectX.
		drivers.current = "opengl3"
		drivers.available.assign(["opengl3", "vulkan"])
		drivers.scanned = true
		prefs.load_settings()
	else:
		var first := open_settings()
		first.driver_button.pressed.emit()
		first._cancel()
		check(first.form.visible, "Back should not wait for hardware checks")
		if not drivers.scanned:
			await drivers.checked
		first._cancel()
		await process_frame
		check(drivers.current == Drivers.active_driver() and drivers.current in drivers.available,
				"Running backend must be listed")
		print("Running %s, verified %s" % [drivers.current, drivers.available])
	await picker(drivers)
	if DisplayServer.get_name() == "headless":
		await fallback(drivers)
	if not failed:
		print("PASS: verified drivers, pending changes, startup configuration and recovery")
	quit(1 if failed else 0)


func picker(drivers: Drivers) -> void:
	var ui := open_settings()
	ui.driver_button.pressed.emit()
	for key in Drivers.LABELS:
		var listed: bool = ui.driver_panel.has_node(Drivers.LABELS[key])
		check(listed == (key in drivers.available), "Picker mismatch for " + key)
	var bad: Dictionary = prefs.values.duplicate()
	bad.driver = "unverified"
	check(prefs.save_settings(bad) == ERR_INVALID_PARAMETER, "Unverified renderer accepted")
	if drivers.available.size() < 2:
		ui._cancel()
		ui._cancel()
		return
	var candidate: String = drivers.available[1]
	var label: String = Drivers.LABELS[candidate]
	ui.driver_panel.get_node(label).pressed.emit()
	check(ui.draft.driver == candidate and prefs.values.driver == drivers.current,
			"Driver selection should be pending")
	var fsr: Button = ui.form.get_node("fsr")
	check(fsr.disabled == (candidate == "opengl3"), "FSR did not follow the verified driver choice")
	if not fsr.disabled:
		fsr.pressed.emit()
		check(ui.draft.fsr == "Quality" and prefs.values.fsr == "Off", "Pending FSR applied early")
	ui.form.get_node("Cancel").pressed.emit()
	await process_frame
	check(not FileAccess.file_exists(prefs.path), "Cancel changed the startup configuration")
	ui = open_settings()
	ui.driver_button.pressed.emit()
	ui.driver_panel.get_node(label).pressed.emit()
	ui.form.get_node("resolution").pressed.emit()
	ui.form.get_node("Apply").pressed.emit()
	check(ui.dialog.name == "Confirm" and not FileAccess.file_exists(prefs.path),
			"Window preview wrote the new driver before confirmation")
	ui.dialog.get_node("Revert").pressed.emit()
	check(ui.draft.driver == candidate and not FileAccess.file_exists(prefs.path),
			"Revert should keep the selected driver pending")
	await process_frame
	ui.form.get_node("Apply").pressed.emit()
	check(ui.dialog.name == "Restart" and prefs.values.driver == candidate, "Missing restart prompt")
	ui._cancel()
	await process_frame
	ui = open_settings()
	check(ui.draft.driver == candidate and ui.display_help.text.contains("Restart"),
			"Reopening Settings lost the saved driver awaiting restart")
	ui._cancel()
	await process_frame
	var config := ConfigFile.new()
	check(config.load(prefs.path) == OK, "Missing driver settings")
	check(config.get_value("rendering", "renderer/rendering_method", "gl_compatibility") == Drivers.method(candidate),
			"Saved the wrong renderer")
	check(config.get_value("settings", "driver") == candidate, "Driver did not persist")


func fallback(drivers: Drivers) -> void:
	# Continue in the fallback backend when the saved choice no longer starts.
	drivers.available.assign(["opengl3"])
	prefs.load_settings()
	var ui := open_settings()
	check(drivers.previous == "vulkan" and ui.draft.driver == "opengl3", "Failed to recover on OpenGL")
	check(ui.display_help.text.contains("Vulkan"), "Missing fallback notice")
	ui.form.get_node("Apply").pressed.emit()
	await process_frame
	var config := ConfigFile.new()
	check(config.load(prefs.path) == OK and not config.has_section("rendering"),
			"Keeping OpenGL must remove the stale override")
	drivers.available.append("d3d12")
	var draft: Dictionary = prefs.values.duplicate()
	draft.driver = "d3d12"
	check(prefs.save_settings(draft) == OK, "Failed to save a verified DirectX driver")
	config.load(prefs.path)
	check(config.get_value("rendering", "rendering_device/driver.windows") == "d3d12",
			"DirectX must use the Windows override")
