extends "res://tests/weather_party.gd"
## Follow a guest-led pursuit past the old 25 m replication limit. Stage
## the den on a clear lane so tree placement can't change the distances.

const Hunt := preload("res://tests/road_encounters.gd")
const START := -272.0


func start_destination() -> void:
	seed(329244)
	session.launch(true, Session.Biomes.TRAILHEAD)


func report_success() -> void:
	print("PASS: guest kites past 30 m, host takes over, both escape and see a wolf wake and pounce")


func check_world() -> void:
	while not session._loading.is_empty():
		await process_frame
	var road: Road = lobby.level
	var player := road.player
	var guard := Hunt.first_wolf(road)
	var wolf := guard.actor
	var guest := 0
	for peer: int in session.players:
		if session.players[peer].name == "Paul":
			guest = peer
	await Visit.at(road, road.plan.route_point(START - (38.0 if session.hosting else 8.0)))
	if not await sync_pose("clear stretch", 25):
		return
	guard.home = road.plan.route_point(START)
	wolf.position = guard.home
	wolf.reset_physics_interpolation()
	var timeout := create_timer(5.0)
	while guard.driver != guest or not guard.here:
		if timeout.time_left <= 0.0:
			fail("Guest failed to draw pursuit")
			return
		await physics_frame
	# Maintain a lead without losing the target to an obstacle or a turn.
	for tick in 365:
		if not session.hosting:
			player.position = road.plan.route_point(START - 8.0 - 0.1 * tick)
		if guard.driver != guest or not guard.here:
			fail("Lost pursuit at %s on tick %d" % [wolf.position, tick])
			return
		await physics_frame
	var distance := wolf.position.distance_to(guard.home)
	print("Chase distance ", distance, " guest ", guest, " driver ", guard.driver)
	if distance < 30.0:
		fail("Chase stalled at %.1f metres" % distance)
		return
	if not await sync_pose("across the boundary"):
		return
	if not session.hosting:
		await Visit.at(road, road.plan.route_point(START - 69.0))
	timeout = create_timer(3.0)
	while guard.driver != 1:
		if timeout.time_left <= 0.0 or not guard.driver:
			fail("Wolf left the remaining player")
			return
		await physics_frame
	if not await sync_pose("host took over"):
		return
	if session.hosting:
		await Visit.at(road, road.plan.route_point(START - 71.0))
	timeout = create_timer(2.0)
	while guard.driver != 0:
		if timeout.time_left <= 0.0:
			fail("The wolf did not release the party")
			return
		await physics_frame
	if wolf.position.distance_to(guard.home) < 26.0:
		fail("Wolf teleported home when both players escaped")
		return
	if await sync_pose("returned on foot"):
		await check_shared_wake(road, guest)


func check_shared_wake(road: Road, guest: int) -> void:
	var den: Hunt.Patrol
	for watch: Hunt.Patrol in road.encounters.patrols:
		if watch.sleeping():
			den = watch
			break
	if not den:
		fail("Missing sleeping wolf")
		return
	await Visit.at(road, road.plan.route_point(den.home.z))
	if not await sync_pose("at den"):
		return
	if not session.hosting:
		Input.action_press("sneak")
	await create_timer(0.45).timeout
	Input.action_release("sneak")
	var walker: Node3D = road.encounters.traveller(guest)
	if not walker.sneaking:
		fail("Guest could not approach quietly")
		return
	if not await sync_pose("guest sneaking"):
		return
	if not session.hosting:
		# Visit.at places the player above the floor, briefly cancelling the
		# crouch. Cross the actual wake boundary on foot.
		await Visit.at(road, Hunt.approach(road, den, 5.0))
		await create_timer(0.32).timeout
		var offset := den.home - walker.position
		walker.orbit.rotation.y = atan2(-offset.x, -offset.z)
		Input.action_press("move_forward")
		for tick in 140:
			await physics_frame
			if walker.position.distance_to(den.home) < 3.68:
				break
		Input.action_release("move_forward")
	if not await sync_pose("approached on foot", 6.0):
		return
	await create_timer(0.38).timeout
	if not den.sleeping() or den.driver or walker.position.distance_to(den.home) >= 4.0:
		fail("Guest stealth failed at %.2f m with driver %d" % [walker.position.distance_to(den.home), den.driver])
		return
	if not await sync_pose("inside wake radius"):
		return
	if not session.hosting:
		Input.action_press("sneak")
		await physics_frame
		await physics_frame
		Input.action_release("sneak")
	var timeout := create_timer(3.0)
	while den.actor.combat_hint() != "Pounce":
		if timeout.time_left <= 0.0:
			fail("Did not see the guest wake a wolf and trigger a pounce")
			return
		await physics_frame
	if den.driver != guest or den.sleeping():
		fail("Wolf chased the wrong player after waking")
		return
	await sync_pose("shared pounce")
