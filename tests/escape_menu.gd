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


func run() -> void:
	change_scene_to_file("res://levels/block_practice.tscn")
	await scene_changed
	var level := current_scene
	var menu: CanvasLayer = level.escape_menu
	var overlay := menu.get_node("Overlay") as Control
	var player: CharacterBody3D = level.player
	var raider: CharacterBody3D = level.raider
	player.position = raider.position + Vector3.BACK * 5.0
	await create_timer(0.15).timeout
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
