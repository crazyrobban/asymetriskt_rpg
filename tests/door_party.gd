extends "res://tests/party.gd"
## Run with -- 2. Use real loopback seats and each player's own controller.


func check_world() -> void:
	var player: CharacterBody3D = lobby.level.player
	var host := session.hosting
	var mage: Node = player if host else lobby.companions[1]
	var guest: Node = lobby.companions.values()[0] if host else player
	var door: Node = mage.door
	var start: Vector3 = mage.global_position
	await create_timer(0.35).timeout
	if not door or guest.door:
		fail("Wrong caster class")
		return
	press(KEY_B)
	var panel = lobby.level.inventory
	var ready: Button = panel.screen.spell_book.get_node("Ready")
	if paused or not panel.screen.visible or ready.is_visible_in_tree() != host:
		fail("The live spell book showed the wrong class or paused the party")
		return
	if host:
		ready.pressed.emit()
	else:
		press(KEY_B)
	await create_timer(0.13).timeout
	if panel.screen.visible or door.channeling or not player._controls_enabled or player.spell_ready != host:
		fail("Returning from the book did not isolate the Mage's spell")
		return
	if not await sync_pose("prepared from book"):
		return
	if host:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		root.push_input(click)
	await create_timer(0.4).timeout
	if not door.channeling or door.linked or door.exit.visible:
		fail("First door was missing or paired while overlapping")
		return
	if host:
		player.orbit.rotation.y = -0.75
	await create_timer(0.4).timeout
	if not door.linked or not door.exit.visible:
		fail("The doorway pair was not shared")
		return
	var a: Vector3 = door.entrance.global_position
	var b: Vector3 = door.exit.global_position
	if not host:
		player.position = a + Vector3.BACK
		player.position.y = 0
		Input.action_press("move_forward")
		while not player.in_door and player.position.z > a.z - 0.6:
			await physics_frame
		Input.action_release("move_forward")
		if not player.in_door or player.position.distance_to(b) > 0.35:
			fail("Guest could not enter the Mage's first door")
			return
		player.velocity = Vector3.ZERO
	if not await sync_pose("first crossing"):
		return
	await create_timer(0.4).timeout
	if guest.global_position.distance_to(b) > 0.3:
		fail("Traveler bounced back or host did not see the crossing")
		return
	if not host:
		player.orbit.rotation.y = -0.75
		Input.action_press("move_forward")
		await create_timer(0.4).timeout
		Input.action_release("move_forward")
		Input.action_press("move_back")
		for i in 55:
			await physics_frame
			if player.in_door:
				break
		Input.action_release("move_back")
		player.velocity = Vector3.ZERO
	if not await sync_pose("return crossing"):
		return
	await create_timer(0.4).timeout
	if guest.global_position.distance_to(a) > 0.35 or mage.global_position.distance_to(start) > 0.05:
		fail("Failed return trip or caster moved")
		return
	# Move the exit up without moving the traveler. The next crossing
	# should arrive above ground and then fall under ordinary gravity.
	if host:
		player.shoulder.rotation.x = 0.33
	await create_timer(0.35).timeout
	var sky: Vector3 = door.exit.global_position
	if sky.y < 1.8 or guest.global_position.distance_to(a) > 0.35:
		fail("The raised exit was missing or moved a stationary traveler")
		return
	if not host:
		player.orbit.rotation.y = 0.0
		player.position = a + Vector3.BACK * 1.1
		await physics_frame
		await physics_frame
		Input.action_press("move_forward")
		for i in 45:
			await physics_frame
			if player.in_door:
				break
		Input.action_release("move_forward")
		if player.global_position.distance_to(sky) > 0.25:
			fail("Guest did not emerge at the hovering exit")
			return
		player.velocity = Vector3.ZERO
	if not await sync_pose("air crossing"):
		return
	await create_timer(1.0).timeout
	if absf(guest.global_position.y) > 0.1 or guest.global_position.distance_to(Vector3(sky.x, 0, sky.z)) > 0.3:
		fail("Gravity did not return the traveler to the ground")
		return
	if host:
		var release := InputEventMouseButton.new()
		release.button_index = MOUSE_BUTTON_LEFT
		release.pressed = false
		root.push_input(release)
	await create_timer(0.4).timeout
	if door.channeling or door.entrance.visible or door.exit.visible or root.get_camera_3d() != player.shoulder.get_child(0):
		fail("Channel release or local camera state did not survive a round trip")
		return
	if host:
		press(KEY_1)
		var anchor := InputEventMouseButton.new()
		anchor.button_index = MOUSE_BUTTON_LEFT
		anchor.pressed = true
		root.push_input(anchor)
	await create_timer(0.35).timeout
	if not door.channeling:
		fail("Could not cast again from the shortcut")
		return
	if host:
		press(KEY_K)
	await create_timer(0.35).timeout
	if door.channeling or door.entrance.visible or paused:
		fail("Browsing skills did not stop the cast for everyone")
		return
	if host:
		press(KEY_ESCAPE)
	print("PASS: live spell book, guest round trip, airborne exit, release and menu cancellation")
