extends "res://tests/party.gd"
## Real lobby, player rigs and ENet clients. Withhold one final ready report
## to check that completed machines wait without starting the simulation.

var _seen := {}
var _original_seat := -1
var _nickname := ""
var _failed := false


func fail(message: String) -> void:
	if not _failed:
		_failed = true
		super(_nickname + " " + message)


func host() -> void:
	_nickname = NAMES[0]
	session.host(Slots.active, false)
	for i in range(1, count):
		spawn_guest(NAMES[i])
	while session.players.size() < count:
		await process_frame
	if count == 2:
		session.launch(true, "dunmourn")
		while session.state == Session.State.LOADING:
			await process_frame
		await _check_cleanup()
		if session.state != Session.State.WAITING or session.tavern_seed or not session.sanctuary.is_empty():
			fail("Cannot relaunch after the only guest left")
			return
		spawn_guest("Astrid")
		while session.players.size() < 2:
			await process_frame
	session.launch(count == 2, "ashwick" if count == 2 else "")
	var size := count
	await _exercise()
	if _failed:
		return
	for pid in children:
		while OS.is_process_running(pid):
			await process_frame
		if OS.get_process_exit_code(pid) != 0:
			fail("A loading client failed")
			return
	print("PASS: %d players, %s" % [size, {
		2: "only guest left, replacement joined, host cancelled during terrain generation",
		3: "stalled guest removed, remaining party entered together",
		4: "per-player loading, duplicate names, departure and stable spawn seats",
	}[size]])
	await _finish()


func guest(nickname: String, invite: String) -> void:
	_nickname = nickname
	var hero := Slots.active.duplicate()
	if nickname == "Björn":
		hero.name = "Paul"
	session.join(hero, invite)
	await session.preparing
	if count == 2 and nickname == "Paul":
		while session.progress.values().min() < 40:
			await process_frame
		_leave()
		await _check_cleanup()
	else:
		await _exercise()
	await _finish()


func _observe() -> void:
	for id in session.progress:
		var value := session.progress[id]
		if value < _seen.get(id, 0) or value > 100:
			fail("Progress regressed or exceeded 100%")
			return
		_seen[id] = value


func _exercise() -> void:
	var local_id := session.multiplayer.get_unique_id()
	_original_seat = session.players.keys().find(local_id)
	var screen: CanvasLayer = lobby.get_node("Arrival")
	if session.state != Session.State.LOADING or screen._local != local_id or not paused \
			or session.progress.size() != count or screen._faces.size() != count:
		fail("Missing party screen or unlocked game")
		return
	session.progress_changed.connect(_observe)
	if count == 2:
		while session.state == Session.State.LOADING and session.progress.values().min() < 15:
			await process_frame
		if session.hosting:
			_leave()
		while session.state != Session.State.IDLE:
			await process_frame
		await _check_cleanup()
		return
	# Hold Paul at the last draw. No network mock and no wall-clock race.
	if _nickname == "Paul":
		screen.advanced.disconnect(session.report_progress)
		screen.advanced.connect(func(value):
			if value < 100:
				session.report_progress(value))
	while screen.percent < 100 or session.progress.values().count(100) < count - 1:
		await process_frame
	# Another peer's reliable Ready can arrive before Paul's last update.
	# Check the actual delayed value, independent of inter-peer ordering.
	var deadline := create_timer(3.0)
	while not session.progress.values().has(75):
		if deadline.time_left <= 0.0:
			fail("Did not receive the slow guest's update: %s" % session.progress)
			return
		await process_frame
	var slow: Variant = session.progress.find_key(75)
	if not slow or session.players[slow].base_class != "Rogue":
		fail("The slow guest's progress was credited to another seat")
		return
	if _nickname == "Paul":
		# Only the reliable completion message can mark a guest ready.
		session._report.rpc_id(1, 100)
		session._report.rpc_id(1, 150)
		session._report.rpc_id(1, -1)
		session._report.rpc_id(1, 15)
	if not await sync_pose("waiting"):
		return
	var before: Vector3 = lobby.level.player.position
	Input.action_press("move_forward")
	for key in [KEY_I, KEY_SPACE]:
		var event := InputEventKey.new()
		event.keycode = key
		event.pressed = true
		root.push_input(event)
		event.pressed = false
		root.push_input(event)
	for i in 6:
		await process_frame
	Input.action_release("move_forward")
	if not paused or not screen.visible or lobby.level.player._controls_enabled \
			or session.progress.get(slow) != 75 or session._pose_serial != 0 \
			or lobby.level.player.position != before or lobby.level.inventory.screen.visible:
		fail("Player or clock advanced before all clients were ready")
		return
	if not await sync_pose("locked"):
		return
	if count == 4 and _nickname == "Astrid":
		_leave()
		await _check_cleanup()
		return
	if count == 3 and session.hosting:
		session._last_progress[slow] -= Session.LOAD_TIMEOUT_MS + 1
	if count == 3 and _nickname == "Paul":
		# The host can time us out during sync_pose's final physics tick.
		# In that case the disconnect signal has already been delivered.
		if session.state != Session.State.IDLE:
			await session.ended
		await _check_cleanup()
		return
	if _nickname == "Paul":
		while session.players.size() == count:
			await process_frame
		session.report_progress(100)
	if session.state == Session.State.LOADING:
		await session.started
	count -= 1
	if session.state != Session.State.PLAYING or paused or lobby.level.player.position != lobby.SPAWNS[_original_seat] \
			or not lobby.level.player._controls_enabled or root.disable_3d or session.players.size() != count \
			or lobby.companions.size() != count - 1:
		fail("Missing controls, camera, spawn or party member after loading")
		return
	while not session._loading.is_empty():
		await process_frame
	if not await sync_pose("playing"):
		return
	if session.hosting:
		while session.state == Session.State.PLAYING:
			await process_frame
		if session.state != Session.State.WAITING:
			fail("Host did not return to lobby")
			return
		session.close()
	else:
		if _nickname == "Paul":
			while session.players.size() > 2:
				await process_frame
		session.close()
	await _check_cleanup()


func _leave() -> void:
	var cancel := InputEventKey.new()
	cancel.keycode = KEY_ESCAPE
	cancel.pressed = true
	root.push_input(cancel)


func _check_cleanup() -> void:
	for i in 3:
		await process_frame
	if paused or root.disable_3d or lobby.level or not lobby.get_node("Screen").visible \
			or not session.progress.is_empty() or lobby.has_node("Arrival") or is_physics_interpolation_enabled():
		fail("Leaked level, controls or loading state")


func _finish() -> void:
	if _failed:
		return
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit()
