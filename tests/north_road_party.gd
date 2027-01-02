extends "res://tests/party.gd"
## Host and guests take the main route from the same seed, in separate lanes.

const Road := preload("res://levels/world/north_road/north_road.gd")


func start_destination() -> void:
	var button: Button = lobby.get_node("%NorthRoad")
	if not button.is_visible_in_tree() or button.disabled or button.get_global_rect().intersects(
			lobby.get_node("%Tavern").get_global_rect()):
		fail("Invalid North Road destination button")
		return
	if count == 4 and OS.has_environment("RPG_CAPTURES") and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		if not lobby.get_node("%Sharing").is_visible_in_tree():
			var path := OS.get_environment("RPG_CAPTURES").path_join("lobby.png")
			if root.get_texture().get_image().save_png(path) != OK:
				fail("Could not save the full lobby")
				return
	var practice: Button = lobby.get_node("%Action")
	practice.grab_focus()
	press(KEY_RIGHT)
	await process_frame
	if not button.has_focus():
		fail("The host could not navigate from practice to The North Road")
		return
	# Hit the rendered position, including when a partial party still has
	# invite controls above the destination buttons.
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = button.get_global_rect().get_center()
		event.global_position = event.position
		root.push_input(event, true)
		await process_frame
	if session.state != Session.State.LOADING and not lobby.level:
		fail("Clicking The North Road did not launch the party")


func check_world() -> void:
	while not session._loading.is_empty():
		await process_frame
	var road: Road = lobby.level
	var local_id := session.multiplayer.get_unique_id()
	var seat := session.players.keys().find(local_id)
	if road.sanctuary != Session.Biomes.TRAILHEAD or road.party_seed <= 0 or road.has_node("Practice") \
			or not road.spawn.origin.is_equal_approx(road.arrival(seat) + Vector3.UP * 0.12) \
			or not is_equal_approx(road.spawn.origin.z, -float(Road.Route.START)):
		fail("Incorrect shared trailhead")
		return
	if not await sync_pose("trailhead %d" % road.party_seed, 20.0):
		return
	var menu := road.escape_menu
	var camera := root.get_camera_3d()
	press(KEY_ESCAPE)
	menu.get_node("%Settings").pressed.emit()
	if paused or not is_instance_valid(menu.settings) or not menu.settings.is_visible_in_tree():
		fail("Settings interrupted the online session")
		return
	press(KEY_ESCAPE)
	menu.get_node("%Resume").pressed.emit()
	await create_timer(0.35).timeout
	if paused or menu.visible or not road.player.hud.visible or root.get_camera_3d() != camera:
		fail("Did not return to live play")
		return
	if not await sync_pose("ready", 10.0):
		return
	if session.hosting:
		Input.action_press("move_forward")
	await create_timer(0.85).timeout
	Input.action_release("move_forward")
	var host: Node3D = road.player if session.hosting else lobby.companions[1]
	if host.global_position.z > -Road.Route.START - 1.0 or (not session.hosting and
			absf(road.player.global_position.z + Road.Route.START) > 0.4):
		fail("The host and guests did not move independently")
		return
	await sync_pose("moved", 10.0)


func report_success() -> void:
	print("PASS: %d players, shared road seed, separate controls, live Settings and departure" % count)
