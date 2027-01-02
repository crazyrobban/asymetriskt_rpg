extends "res://tests/weather_party.gd"
## With two players, Robert watches Paul draw a wolf. With four, the
## host travels to Ashwick and a visiting Mage fights on Paul's flank.

const Hunt := preload("res://tests/road_encounters.gd")
const Staff := preload("res://spells/firebolt_staff.gd")
const Strike := preload("res://player/melee.gd")


func start_destination() -> void:
	seed(329244) # Seed 681, matching the solo hunt.
	session.launch(true, Session.Biomes.TRAILHEAD)


func report_success() -> void:
	print("PASS: %d players, one wolf, guest pursuit, punch, Stasis, three casts and one shared defeat" % count)


func _cast() -> void:
	Input.action_press("attack")
	await physics_frame
	await physics_frame
	Input.action_release("attack")


func check_world() -> void:
	while not session._loading.is_empty():
		await process_frame
	var road: Road = lobby.level
	var player := road.player
	var xp: int = player.progression.total_xp
	var guard := Hunt.first_wolf(road)
	var wolf := guard.actor
	var id := session.multiplayer.get_unique_id()
	var paul := 0
	for peer: int in session.players:
		if session.players[peer].name == "Paul":
			paul = peer
	var casting: bool = session.players[id].name == ("Robert" if count == 2 else "Björn")
	var distant := session.hosting and count == 4
	var edge := road.plan.route_point(guard.home.z)
	if not await sync_pose("posts %s %d" % [guard.post.point, road.encounters.patrols.size()], 31):
		return
	if distant:
		await Visit.section(road, 6)
	else:
		await Visit.at(road, edge)
	if casting:
		road.inventory._toggle("FireboltStaff")
	await create_timer(0.65).timeout
	if not await sync_pose("ready for the hunt", 30):
		return
	if distant == guard.here or guard.driver != 0:
		fail("Opponent visible in the wrong section or already chasing")
		return
	if paul == id:
		await Visit.at(road, Hunt.approach(road, guard, 5.3))
		press(KEY_TAB)
	var wait := create_timer(4.0)
	while guard.driver != paul or wolf.position.distance_to(guard.home) < 3.0:
		if wait.time_left <= 0.0:
			fail("Guest pursuit missing on %d. Target %d, position %s" % [id, guard.driver, wolf.position])
			return
		await process_frame
	# Circling can cross the three-metre marker before takeoff.
	# Wait for the contact on the target peer, then compare all views.
	if id == paul:
		var strike := create_timer(3.0)
		while player.health == player.MAX_HEALTH and strike.time_left > 0.0:
			await physics_frame
	if not await sync_pose("first contact", 5):
		return
	if (id == paul) != (player.health < player.MAX_HEALTH):
		fail("Bite hit the wrong peer on %d, health %d" % [id, player.health])
		return
	if id == paul:
		var bar: Control = road.encounters._bar
		var factor: float = root.get_node("Preferences").window_factor()
		if not bar.visible or bar.get_node("Frame").get_global_rect().position.y < 150.0 * factor:
			fail("Encounter readout missing or covering the travel panel")
			return
	if not await sync_pose("first bite"):
		return
	if casting:
		# Enter the wider sight arc only after Paul has drawn the wolf.
		await Visit.at(road, Hunt.approach(road, guard, 10.8, -4.1))
		press(KEY_TAB)
		if not player.is_on_floor() or not player.stasis._reachable(wolf):
			fail("The Mage needs solid ground and a clear line to the wolf")
			return
		press(KEY_2)
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		root.push_input(click)
	await create_timer(0.49).timeout
	if not wolf.in_stasis or player.focusing != casting:
		fail("Shared hold failed on %d" % id)
		return
	if not await sync_pose("held"):
		return
	if id == paul:
		# A flank lands at a different angle on each run. Face the actual
		# landing point and step within reach before throwing a punch.
		var offset := wolf.position - player.position
		player.orbit.rotation.y = atan2(-offset.x, -offset.z)
		Input.action_press("move_forward")
		for tick in 14:
			await physics_frame
			if player.position.distance_to(wolf.position) < 1.1:
				break
		Input.action_release("move_forward")
		await _cast()
	await create_timer(1.0).timeout
	if wolf.health != wolf.max_health - Strike.DAMAGE:
		fail("Guest punch on %d, enemy health %d at distance %.2f" % [id, wolf.health, wolf.position.distance_to(player.position)])
		return
	if casting:
		press(KEY_2)
		Input.action_release("attack")
	await create_timer(0.39).timeout
	if wolf.in_stasis or not await sync_pose("released"):
		fail("The hold survived release")
		return
	for i in 3:
		if casting:
			await _cast()
		await create_timer(1.05).timeout
		var expect := maxi(0, wolf.max_health - Strike.DAMAGE - (i + 1) * Staff.DAMAGE)
		if wolf.health != expect:
			fail("Cast %d on %d, health %d vs %d, shooter %s" % [i, id, wolf.health, expect, casting])
			return
		if not await sync_pose("spell %d" % i):
			return
	if distant:
		await create_timer(wolf.motion.fall_length + 0.21).timeout
		if wolf._fall_time < wolf.motion.fall_length:
			fail("A distant kill left the wolf standing until the host came back")
			return
		await Visit.at(road, edge)
	if not await sync_pose("return", 32):
		return
	var record: Dictionary = lobby._checkpoint().encounters
	var saved := preload("res://characters/progression.gd").new(player.character)
	if player.progression.total_xp != xp + 25 or saved.total_xp != xp + 25:
		fail("Missing or repeated party reward on %d" % id)
		return
	if not guard.here or guard.driver or wolf.is_in_group("enemies") or record.revision != 4 \
			or record.wounds.size() != 1 or record.wounds.values()[0][0] != 0:
		fail("Stale defeat or duplicate hit on %d, checkpoint %s" % [id, record])
		return
	await sync_pose("one corpse")
