extends "res://tests/party.gd"
## Real ENet peers through the lobby. Use -- 3 to simulate a slow first draw.

const Visit := preload("res://tests/road_visit.gd")
const Road := preload("res://levels/world/north_road/north_road.gd")
const Inn := preload("res://levels/world/tavern/inn.gd")
const Tab := preload("res://levels/world/tavern/tab.gd")

var inn: Inn
var player: CharacterBody3D
var mine: int
var index: int
var buyer: int


func start_destination() -> void:
	if not lobby.get_node("%Tavern").is_visible_in_tree() or not lobby.get_node("%Action").visible:
		fail("The host lost a destination")
		return
	lobby.get_node("%Tavern").pressed.emit()


func report_success() -> void:
	if not auto_accept_quit:
		fail("The road still owns window close after returning to the lobby or menu")
		return
	print("PASS: %d Highhaven players, common road, independent cameras and movement, chair contention, guest round, individual pickups, seated toast and departures" % count)


func _place(point: Vector3) -> void:
	player.global_position = inn.to_global(point) + Vector3.UP * 0.045
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	await create_timer(0.26).timeout


func check_world() -> void:
	# World generation and first-time shader compilation can stall a host.
	# Suppress its ENet activity while the other two clients keep polling.
	if count == 3 and session.hosting:
		multiplayer_poll = false
		lobby.set_physics_process(false)
		await create_timer(11.2).timeout
		multiplayer_poll = true
		lobby.set_physics_process(true)
	var deadline := create_timer(25.0)
	while session.state == Session.State.PLAYING and deadline.time_left > 0.0 \
			and (lobby.level.arriving or not session._loading.is_empty()):
		await process_frame
	if session.state != Session.State.PLAYING or lobby.level.arriving or not session._loading.is_empty() \
			or session.players.size() != count or not lobby.level.player._controls_enabled:
		fail("The party did not survive the first draw")
		return
	await physics_frame
	if session.tavern_seed == 0 or not lobby.level is Road:
		fail("Wrong destination")
		return
	if auto_accept_quit or not root.close_requested.is_connected(lobby.level._close_window):
		fail("Missing window cleanup inside the lobby")
		return
	inn = lobby.level.tavern
	var service := inn.service
	var tab := service.tab
	mine = session.multiplayer.get_unique_id()
	index = session.players.keys().find(mine)
	player = lobby.level.player
	buyer = session.players.find_key(session.players.values().filter(func(profile): return profile.name == "Paul")[0])
	var camera := root.get_camera_3d()
	if not camera.is_physics_interpolated_and_enabled():
		fail("Shoulder camera lost interpolation")
		return
	for companion: Node3D in lobby.companions.values():
		if not companion.is_physics_interpolated_and_enabled():
			fail("Companion lost interpolation")
			return
	if lobby.level.world_seed != session.tavern_seed or service.local_id != mine \
			or camera != player.get_node("Orbit/Shoulder/Camera3D") or lobby.level.has_node("Practice") \
			or lobby.companions.size() != count - 1 or player.position.distance_to(inn.arrival(index)) > 0.38:
		fail("Wrong camera, position, scene, seed or roster")
		return
	press(KEY_R)
	if not await sync_pose("same street %d" % lobby.level.world_seed):
		return
	if lobby.level.tavern != inn:
		fail("Rerolled the world in co-op")
		return
	# Guest requests across the street must not cost anything.
	if mine == buyer:
		service._request(Tab.Action.ROUND)
	var start := player.position
	var yaw: float = player.orbit.rotation.y
	if session.hosting:
		player.look(Vector2(51, 8))
		Input.action_press("move_forward")
	await create_timer(0.47).timeout
	Input.action_release("move_forward")
	# Pose updates are interpolated on a different channel from test RPCs.
	# Everyone must observe the walk before anyone moves on to the doors.
	if not session.hosting:
		var wait := create_timer(2.0)
		while lobby.companions[1].position.distance_to(inn.arrival(0)) < 0.56:
			if wait.time_left <= 0.0:
				fail("Peer %d never saw the host walk on seed %d" % [index, lobby.level.world_seed])
				return
			await process_frame
	var moved := player.position.distance_to(start)
	if session.hosting != (moved > 0.72) or session.hosting == is_equal_approx(yaw, player.orbit.rotation.y):
		fail("Coupled input on seed %d, peer %d moved %.3f m and turned %.3f" % [
				lobby.level.world_seed, index, moved, player.orbit.rotation.y - yaw])
		return
	if not await sync_pose("independent walk"):
		return
	if tab.coins[mine] != Tab.PURSE or not tab.mugs.is_empty():
		fail("Sale outside the tavern")
		return
	await _place(Vector3(0, 0, 6.56))
	if not await sync_pose("at the doors"):
		return
	if mine == buyer:
		press(KEY_F)
	await create_timer(1.35).timeout
	if inn._opening != 1.0 or tab.doors.get("highhaven", 0) != 1:
		fail("Guest door did not open for everyone")
		return
	await _place(Vector3(-1.91, 0, 2.1))
	if not await sync_pose("race"):
		return
	service._request(Tab.Action.SIT, 1)
	await create_timer(0.37).timeout
	if tab.seats.size() != 1 or not tab.seats.values().has(1) or player.seated != tab.seats.has(mine):
		fail("Duplicate or missing seat after simultaneous requests")
		return
	if not await sync_pose("won by %d" % tab.seats.keys()[0]):
		return
	if player.seated:
		press(KEY_F)
	await create_timer(0.23).timeout
	await _place(Vector3(inn.serving_place(tab.coasters[mine]).x, 0, -0.83))
	if not tab.seats.is_empty() or not await sync_pose("at bar"):
		return
	# On the two-player run Paul stays at the bar while the host
	# unloads the entire sanctuary. The same RPC path must still serve him.
	var old_room: WeakRef = weakref(inn.room)
	var inventory: Node = lobby.level.inventory
	var hat := Vector3.INF
	if count == 2:
		if session.hosting:
			# The order belongs to the party. A pouch at the same bar
			# belongs only to the traveller who dropped it.
			if not inventory.gear.drop("Hat", player.position, 0.0):
				fail("Could not drop a private item at the bar")
				return
			inventory.refresh_drops()
			hat = inventory.gear.ground.Hat
			var bundle: WeakRef = weakref(lobby.level.get_node("Drops/Hat"))
			await Visit.section(lobby.level, 0)
			if bundle.get_ref() or inventory.gear.ground.get("Hat") != hat:
				fail("Unloading Highhaven kept the pouch or lost its location")
				return
			if old_room.get_ref() or inn.keeper or inn.room or lobby.level.has_node("Valley/highhaven"):
				fail("Host retained the distant taproom")
				return
		if not await sync_pose("host in the fields", 15.0):
			return
		if lobby.level.has_node("Drops/Hat") or (not session.hosting and inventory.gear.ground.has("Hat")):
			fail("A private pouch appeared on a distant or guest screen")
			return
	if mine == buyer:
		press(KEY_F)
		if not service.ordering or service.counter.rounds.disabled or root.get_camera_3d() == camera:
			fail("Guest could not order a round")
			return
		press(KEY_2)
	while tab.mugs.size() != count:
		await process_frame
	if mine != buyer and not service.counter._note.contains("Paul"):
		fail("Missing round notification")
		return
	if mine != buyer and (service.ordering or root.get_camera_3d() != camera):
		fail("A remote order took over this player's camera")
		return
	if session.hosting:
		service._request(Tab.Action.ONE)
	if not await sync_pose("one order"):
		return
	for id: int in session.players:
		var price := count * Tab.PRICE if id == buyer else 0
		if tab.coins[id] != Tab.PURSE - price:
			fail("Wrong payer or duplicate charge")
			return
	while service.glasses.size() != count:
		await process_frame
	for id: int in session.players:
		var expected := inn.to_global(inn.serving_place(tab.coasters[id]))
		if not service.glasses[id].is_physics_interpolated_and_enabled():
			fail("Tankard and hand move on different frames")
			return
		if tab.mug(id) != Tab.Mug.SERVED or expected.distance_to(service.glasses[id].global_position) > 0.002:
			fail("Missing or misplaced tankard")
			return
	if not await sync_pose("served"):
		return
	if count == 2:
		if session.hosting:
			if service.glasses[mine].visible or inn.room:
				fail("Serving a guest brought back the distant room")
				return
			var bar := inn.to_global(Vector3(inn.serving_place(tab.coasters[mine]).x, 0, -0.83))
			await Visit.at(lobby.level, bar)
			await create_timer(0.35).timeout
			if not inn.keeper or not service.glasses[mine].visible or inn.service.tab != tab:
				fail("Guest round did not survive reloading Highhaven")
				return
			var pouch := lobby.level.get_node_or_null("Drops/Hat") as Node3D
			if not pouch or pouch.position != hat or not inventory.gear.pickup("Hat", player.position):
				fail("Could not recover the private item after a shared round")
				return
			inventory.refresh_drops()
		if not await sync_pose("host back at bar", 15.0):
			return
	if not service.counter._coaster.is_finite() or service.counter._coaster.distance_to(service.glasses[mine].global_position) > 0.32:
		fail("Wrong personal marker")
		return
	press(KEY_F)
	while tab.mugs.values().count(Tab.Mug.HELD) != count:
		await process_frame
	if not player.hands_busy or service.ordering or root.get_camera_3d() != camera:
		fail("Could not take the ale and recover the camera")
		return
	await _place(inn.chairs[index] * Vector3(0, 0, 0.814))
	press(KEY_F)
	while tab.seats.size() < count:
		await process_frame
	await create_timer(0.46).timeout
	for id: int in session.players:
		var slot: int = session.players.keys().find(id)
		var actor: Node3D = player if mine == id else lobby.companions[id]
		var seat := inn.to_global(inn.chairs[slot].origin)
		if tab.seats.get(id, -1) != slot or actor.global_position.distance_to(seat) > 0.01 \
				or not actor.seated or actor.model.position.y >= -0.21 \
				or service.glasses[id].global_position.distance_to(seat) > 1.36:
			fail("Peer did not sit and hold their ale")
			return
	if not await sync_pose("seated toast"):
		return
	press(KEY_G)
	await create_timer(0.46).timeout
	if tab.mugs.values().count(Tab.Mug.DRINKING) != count:
		fail("Party did not see each drink")
		return
	await create_timer(0.52).timeout
	for glass in service.glasses.values():
		if not glass.has_node("Gulp") or glass.get_node("Gulp").bus != &"SFX":
			fail("A seated drink was silent")
			return
	while not tab.mugs.is_empty():
		await process_frame
	if not service.glasses.is_empty() or not player.seated or get_nodes_in_group("empty_tankards").size() != count:
		fail("Unfinished mug or unexpected stand")
		return
	if not await sync_pose("empty"):
		return
	if session.hosting:
		press(KEY_F)
		await _place(Vector3(0, 0, -0.83))
		press(KEY_F)
		press(KEY_2)
		press(KEY_ESCAPE)
	while tab.mugs.size() != count:
		await process_frame
	if not await sync_pose("departure mid-round"):
		return
	if count > 2 and mine != buyer:
		# Check the first authoritative roster before a second RPC can
		# hide a stale seat or glass within the same frame.
		session.changed.connect(_first_roster, CONNECT_ONE_SHOT)


func _first_roster() -> void:
	if session.state == Session.State.PLAYING and not session.players.has(buyer):
		_check_tab()


func check_departure() -> void:
	super()
	_check_tab()


func _check_tab() -> void:
	var tab := inn.service.tab
	if tab.seats.has(buyer) or tab.coins.has(buyer) or tab.mugs.has(buyer) \
			or tab.line.has(buyer) or tab.coasters.has(buyer) or tab.mugs.size() != count - 1:
		fail("Departing player retained a chair, a tab or a mug")
