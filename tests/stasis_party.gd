extends "res://tests/party.gd"
## Run with -- 2 or -- 4. A guest should see the hold without losing control.


func cast() -> void:
	press(KEY_TAB)
	press(KEY_2)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	root.push_input(click)


func check_world() -> void:
	var player: CharacterBody3D = lobby.level.player
	var practice: Node = lobby.level.get_node("Practice")
	var foe: CharacterBody3D = practice.raider
	await create_timer(0.35).timeout
	if not player.stasis:
		# A Rogue cannot request a hold directly from the host.
		practice._request_hold.rpc_id(1, true, 0)
	await create_timer(0.25).timeout
	if foe.in_stasis:
		fail("Non-Mage froze the shared raider")
		return
	if not await sync_pose("ready"):
		return
	var initial := player.position
	if session.hosting:
		cast()
	await create_timer(0.45).timeout
	if not foe.in_stasis or player.focusing != session.hosting:
		fail("The hold or the caster lock did not replicate correctly")
		return
	var phase: float = foe.model._raider_phase
	Input.action_press("move_forward")
	await create_timer(0.4).timeout
	Input.action_release("move_forward")
	if foe.model._raider_phase != phase or (initial.distance_to(player.position) < 0.1) != session.hosting:
		fail("Frozen pose changed or the wrong player moved")
		return
	if not await sync_pose("held"):
		return
	# Seat four is another Mage. One release must not undo the other hold.
	if count == 4:
		if player.stasis and not session.hosting:
			cast()
		await create_timer(0.35).timeout
		if not await sync_pose("second caster"):
			return
	if session.hosting:
		press(KEY_B)
	if count == 4:
		await create_timer(0.35).timeout
		if not foe.in_stasis or foe.model._raider_phase != phase:
			fail("Another Mage's release ended the guest's hold")
			return
		if not await sync_pose("guest only"):
			return
		if player.stasis and not session.hosting:
			press(KEY_2)
	await create_timer(0.4).timeout
	if foe.in_stasis or foe.model._raider_phase == phase or paused:
		fail("Opening the live book did not release Stasis on both peers")
		return
	if session.hosting:
		press(KEY_ESCAPE)
	await sync_pose("released")


func report_success() -> void:
	print("PASS: shared Stasis, class validation, independent controls and menu release")
