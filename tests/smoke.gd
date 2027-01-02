extends SceneTree

const Slots := preload("res://characters/slots.gd")
var saves := DirAccess.create_temp("smoke")
var failed := false


func _initialize() -> void:
	run.call_deferred()
	create_timer(12.0).timeout.connect(func(): quit(1))


func check(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		failed = true


func tap(key: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.pressed = down
		root.push_input(event)
		await process_frame


func check_blocking(player: CharacterBody3D) -> void:
	var shield: TextureRect = player.get_node("BlockShield")
	var start_health: int = player.health
	check(not shield.visible, "Shield should start hidden")
	player.take_damage(10)
	check(player.health == start_health - 10, "Unblocked hit should deal full damage")

	var button := InputEventMouseButton.new()
	button.button_index = MOUSE_BUTTON_RIGHT
	button.pressed = true
	Input.parse_input_event(button)
	Input.flush_buffered_events()
	for i in 12:
		await process_frame
		player.take_damage(10)
	check(player.health == start_health - 10 - 12 * 5, "An ordinary block should halve every hit")
	var feet := root.get_camera_3d().unproject_position(player.global_position)
	check(shield.visible and shield.position.y > feet.y, "Shield should appear below the player")

	button.pressed = false
	Input.parse_input_event(button)
	Input.flush_buffered_events()
	player.take_damage(10)
	await process_frame
	check(player.health == start_health - 20 - 12 * 5, "Releasing right mouse should restore damage")
	check(not shield.visible, "Shield should hide after release")


func check_menu_layout() -> void:
	# Reproduce the editor-saved scene with Help visible and picker anchors cleared.
	var menu := preload("res://menu/main_menu.tscn").instantiate()
	var picker: Control = menu.get_node("Picker")
	menu.get_node("Help").show()
	picker.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	picker.size = Vector2.ZERO
	root.add_child(menu)
	check(menu.get_node("Actions").visible and not menu.get_node("Help").visible,
			"Controls text overlaps main menu actions at startup")
	menu.get_node("Actions/Characters").pressed.emit()
	check(picker.visible and picker.get_rect().is_equal_approx(Rect2(Vector2.ZERO, menu.size)),
			"Character picker must cover the menu")
	menu.free()


func run() -> void:
	Slots.directory = saves.get_current_dir()
	check_menu_layout()
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	# Let the menu container lay out its keyboard focus neighbours.
	await process_frame
	await process_frame
	var menu := current_scene
	check(menu.get_node("Actions/Play").has_focus(), "Play should have initial focus")
	var steps := menu.get_node("Actions/Controls").get_index() - menu.get_node("Actions/Play").get_index()
	for i in steps:
		await tap(KEY_DOWN)
		if i == 0:
			check(menu.get_node("Actions/NorthRoad").has_focus(), "North Road should follow Play")
	await tap(KEY_ENTER)
	check(menu.get_node("Help").visible and not menu.get_node("Actions").visible,
			"Controls should replace the menu actions")
	await tap(KEY_ESCAPE)
	check(menu.get_node("Actions").visible and not menu.get_node("Help").visible,
			"Escape should close controls")
	for i in steps:
		await tap(KEY_UP)
	await tap(KEY_ENTER)
	var picker := menu.get_node("Picker")
	check(picker.visible, "Play should prompt for a character")
	await tap(KEY_ENTER)
	picker.get_node("Name").text = "Astrid"
	await tap(KEY_ENTER)
	await tap(KEY_RIGHT)
	await tap(KEY_ENTER)
	check(not picker.get_node("Continue").disabled, "Choosing Rogue should enable review")
	await tap(KEY_DOWN)
	await tap(KEY_ENTER)
	check(picker.get_node("Preview").visible, "Review must precede permanent creation")
	await tap(KEY_DOWN)
	await tap(KEY_ENTER)
	for i in 10:
		await physics_frame
	if not current_scene or not current_scene.has_node("Player"):
		push_error("Enter should launch the level")
		quit(1)
		return

	var player: CharacterBody3D = current_scene.get_node("Player")
	check(player.character.get("name") == "Astrid" and player.character.get("base_class") == "Rogue",
		"Solo character should match selection")
	check(player.model.base_class == "Rogue" and player.model.rig.scene_file_path == "res://player/human.glb", "Solo Rogue model missing")
	check(player.is_on_floor(), "Player should stand on the plane")
	check(root.get_camera_3d() != null, "Player camera should be active")
	await check_blocking(player)
	Input.action_press("move_forward")
	for i in 24:
		await physics_frame
	var walk_speed := player.velocity.length()
	check(player.position.z < -0.5 and walk_speed > 0.0, "Forward movement failed")
	Input.action_press("sprint")
	for i in 16:
		await physics_frame
	check(player.velocity.length() > walk_speed, "Sprint should be faster")
	Input.action_release("sprint")
	Input.action_release("move_forward")
	for i in 24:
		await physics_frame
	check(player.velocity.is_zero_approx(), "Player should stop after releasing input")

	# Turn the camera right by a quarter turn, then verify camera-relative movement.
	var orbit: Node3D = player.get_node("Orbit")
	if DisplayServer.get_name() == "headless":
		orbit.rotation.y = -PI / 2.0
	else:
		# Ignore any physical mouse movement since the window captured the pointer.
		orbit.rotation.y = 0.0
		var motion := InputEventMouseMotion.new()
		motion.screen_relative = Vector2(PI / (2.0 * player.sensitivity), 0)
		root.push_input(motion)
		check(is_equal_approx(orbit.rotation.y, -PI / 2.0), "Mouse orbit failed")
	Input.action_press("move_forward")
	for i in 24:
		await physics_frame
	Input.action_release("move_forward")
	check(player.position.x > 0.5, "Movement should follow camera yaw")

	player.position = Vector3(52, 0, 0)
	for i in 90:
		await physics_frame
	check(player.is_on_floor() and player.position.length() < 0.1, "Edge reset failed")
	await tap(KEY_ESCAPE)
	check(paused and current_scene.escape_menu.visible, "Solo should pause on Escape")
	await tap(KEY_DOWN)
	await tap(KEY_ENTER)
	var help: Control = current_scene.escape_menu.get_node("Overlay/Help")
	check(help.visible and help._bindings == player.skill_slots, "Controls should show active bindings")
	await tap(KEY_ESCAPE)
	await tap(KEY_DOWN)
	check(current_scene.escape_menu.get_node("%Settings").has_focus(), "Settings should follow Controls")
	await tap(KEY_ENTER)
	check(is_instance_valid(current_scene.escape_menu.settings), "Keyboard could not open Settings")
	await tap(KEY_ESCAPE)
	check(current_scene.escape_menu.get_node("%Settings").has_focus(), "Settings lost return focus")
	await tap(KEY_DOWN)
	check(current_scene.escape_menu.get_node("%Quit").has_focus(), "Quit should follow Settings")
	await tap(KEY_ENTER)
	for i in 4:
		await process_frame
	check(current_scene != null and current_scene.has_node("Actions/Play"), "Menu return failed")
	if not failed:
		print("PASS: menu, controls, blocking, movement, camera, edge reset and return")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit(1 if failed else 0)
