extends SceneTree
## Check Combat Practice with actual mouse input in a window or viewport events headlessly.

var failed := false


func _initialize() -> void:
	run.call_deferred()
	create_timer(12.0).timeout.connect(func(): quit(1))


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func pointer(mode: Input.MouseMode) -> void:
	if DisplayServer.get_name() != "headless":
		check(Input.mouse_mode == mode, "Unexpected mouse capture state")


func switch_windows(expected: Input.MouseMode) -> void:
	root.focus_exited.emit()
	pointer(Input.MOUSE_MODE_VISIBLE)
	root.focus_entered.emit()
	pointer(expected)


func key(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		root.push_input(event)
		await process_frame


func click(position: Vector2) -> void:
	# Input.parse_input_event takes window pixels, even after a display preview.
	if DisplayServer.get_name() != "headless":
		position = root.get_stretch_transform() * position
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = position
		event.global_position = position
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		if DisplayServer.get_name() == "headless":
			root.push_input(event, true)
		else:
			Input.parse_input_event(event)
			Input.flush_buffered_events()
		await process_frame


func capture(label: String) -> void:
	if DisplayServer.get_name() != "headless" and OS.has_environment("RPG_CAPTURES"):
		await RenderingServer.frame_post_draw
		var path := OS.get_environment("RPG_CAPTURES").path_join(label + ".png")
		check(root.get_texture().get_image().save_png(path) == OK, "Could not capture menu")


func run() -> void:
	var prefs := root.get_node("Preferences")
	var temporary := DirAccess.create_temp("pause_settings")
	prefs.path = temporary.get_current_dir().path_join("settings.cfg")
	prefs.load_settings()
	change_scene_to_file("res://levels/block_practice.tscn")
	await scene_changed
	var level := current_scene
	var menu: CanvasLayer = level.escape_menu
	var overlay := menu.get_node("Overlay") as Control
	var player: CharacterBody3D = level.player
	var raider: CharacterBody3D = level.raider
	player.position = raider.position + Vector3.BACK * 5.0
	await create_timer(0.15).timeout
	# An unattended test window can start behind another X11 window.
	if DisplayServer.get_name() == "X11" and not root.has_focus():
		pointer(Input.MOUSE_MODE_VISIBLE)
		root.focus_entered.emit()
	pointer(Input.MOUSE_MODE_CAPTURED)
	switch_windows(Input.MOUSE_MODE_CAPTURED)
	await key(KEY_I)
	check(level.inventory.get_node("Screen").visible, "Inventory did not open")
	pointer(Input.MOUSE_MODE_VISIBLE)
	switch_windows(Input.MOUSE_MODE_VISIBLE)
	await key(KEY_I)
	# The inventory restores controls two physics ticks after closing.
	# Losing focus during that delay must keep the cursor free.
	root.focus_exited.emit()
	await physics_frame
	await physics_frame
	await process_frame
	pointer(Input.MOUSE_MODE_VISIBLE)
	root.focus_entered.emit()
	pointer(Input.MOUSE_MODE_CAPTURED)
	await key(KEY_ESCAPE)
	var frozen := raider.position
	check(menu.visible and paused, "Esc should open and pause practice")
	check(overlay.modulate.a > 0.0 and overlay.modulate.a < 1.0, "Opening should fade")
	pointer(Input.MOUSE_MODE_VISIBLE)
	switch_windows(Input.MOUSE_MODE_VISIBLE)
	await key(KEY_R)
	await click(Vector2(50, 450))
	await create_timer(0.25).timeout
	check(current_scene == level and raider.position == frozen, "Practice should stay frozen")
	check(menu.get_node("%Resume").has_focus(), "Resume should have focus")
	await capture("game-menu")
	var settings: Button = menu.get_node("%Settings")
	await click(settings.get_global_rect().get_center())
	check(menu.settings and paused and not player._controls_enabled, "Settings lost pause")
	var ui: Control = menu.settings
	await capture("game-settings")
	ui.form.get_node("ui_scale").stepped.emit(-1)
	await key(KEY_ESCAPE)
	check(menu.visible and not menu.settings and settings.has_focus() and prefs.values.ui_scale == 125, "Esc saved draft")
	settings.pressed.emit()
	ui = menu.settings
	var before := root.size
	ui.form.get_node("resolution").stepped.emit(-1)
	ui.form.get_node("Apply").pressed.emit()
	check(ui.deadline and paused, "Missing display countdown during pause")
	await create_timer(0.1).timeout
	ui.deadline = Time.get_ticks_msec() - 1
	await create_timer(0.15).timeout
	check(not ui.deadline and ui.form.visible, "Confirmation froze while paused")
	check(root.size == before, "The timed out preview did not restore the window size")
	# Simulate a co-op level disappearing while the confirmation is open.
	var interrupt := preload("res://menu/settings/settings.gd").new()
	root.add_child(interrupt)
	interrupt.form.get_node("resolution").stepped.emit(-1)
	interrupt.form.get_node("Apply").pressed.emit()
	check(interrupt.deadline > 0, "Display change did not request confirmation")
	await create_timer(0.1).timeout
	interrupt.free()
	await create_timer(0.15).timeout
	check(root.size == before, "An interrupted preview left the temporary resolution active")
	ui.form.get_node("ui_scale").stepped.emit(-1)
	await key(KEY_PAGEDOWN)
	var world: WorldEnvironment = level.get_node("WorldEnvironment")
	var sfx := AudioServer.get_bus_index("SFX")
	check(ui.form.get_node("bloom").is_visible_in_tree() and ui.preview, "Missing in-game effects page")
	ui.form.get_node("bloom").stepped.emit(1)
	ui.form.get_node("sfx").value = 0
	check(world.environment.glow_enabled and not AudioServer.is_bus_mute(sfx), "Draft altered the live session")
	ui.form.get_node("compact_hud").stepped.emit(1)
	ui.form.get_node("Apply").pressed.emit()
	await process_frame
	check(not world.environment.glow_enabled and AudioServer.is_bus_mute(sfx), "Live effects or audio ignored Apply")
	check(not menu.settings and settings.has_focus() and paused and player.hud.compact
			and player.hud.scale.is_equal_approx(Vector2.ONE * 0.8), "Settings did not apply to the live HUD")
	check(raider.position == frozen, "Settings unpaused the game")
	menu.get_node("%Controls").pressed.emit()
	check(menu.get_node("Overlay/Help").visible and paused, "Controls should keep solo paused")
	await key(KEY_ESCAPE)
	check(menu.visible and paused and menu.get_node("%Controls").has_focus(), "Esc should return to game menu")
	await click(menu.get_node("%Resume").get_global_rect().get_center())
	await create_timer(0.25).timeout
	check(not paused and not menu.visible and raider.position != frozen, "Resume should restart practice")
	check(player.attack.progress == 1.0, "Menu click triggered a punch")
	pointer(Input.MOUSE_MODE_CAPTURED)

	await key(KEY_ESCAPE)
	await create_timer(0.25).timeout
	await key(KEY_ESCAPE)
	check(overlay.modulate.a > 0.0 and overlay.modulate.a < 1.0, "Closing should fade")
	await create_timer(0.25).timeout
	check(not paused and not menu.visible, "Esc should resume")
	pointer(Input.MOUSE_MODE_CAPTURED)

	# Reverse an unfinished fade before quitting with a mouse click.
	await key(KEY_ESCAPE)
	await key(KEY_ESCAPE)
	await key(KEY_ESCAPE)
	await create_timer(0.25).timeout
	check(menu.visible and paused and menu.get_node("%Resume").has_focus(), "Interrupted fade failed")
	await click(menu.get_node("%Quit").get_global_rect().get_center())
	await create_timer(0.15).timeout
	check(not paused and current_scene.has_node("Actions/Play"), "Quit should return to main menu")
	pointer(Input.MOUSE_MODE_VISIBLE)
	switch_windows(Input.MOUSE_MODE_VISIBLE)
	if not failed:
		print("PASS: focus changes, inventory, Escape menu fades, pause, resume and main menu return")
	quit(1 if failed else 0)
