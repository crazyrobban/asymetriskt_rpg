extends "res://tests/weather_party.gd"
## With two players, cast on the host. With four, a visiting Mage fires
## while the host is several kilometres away and has no local field mesh.

const Burn := preload("res://tests/wildfire.gd")


func report_success() -> void:
	print("PASS: %d players, shared ignitions, personal burns, remote flames, retained ash and rain cutoff" % count)


func check_world() -> void:
	while not session._loading.is_empty():
		await process_frame
	var road: Road = lobby.level
	var player := road.player
	var fire := road.wildfire
	var field := Burn.first_field(road)
	var id := session.multiplayer.get_unique_id()
	var paul: int = 0
	for peer in session.players:
		if session.players[peer].name == "Paul":
			paul = peer
	var distant: bool = session.hosting and count == 4
	var casting: bool = session.players[id].name == ("Robert" if count == 2 else "Björn")
	var start := Burn.firing_point(field)
	var outside: Vector3 = road.plan.route_point(start.z) + Vector3.UP * 0.1
	if distant:
		await Visit.section(road, 6)
		if road.stream.contains(start):
			fail("Expected the field to be outside the host window")
			return
	else:
		await Visit.at(road, start if casting else outside)
	if casting:
		road.inventory._toggle("FireboltStaff")
		Burn.aim_at_field(player)
	await create_timer(0.65).timeout
	if not await sync_pose("first field", 33):
		return
	if casting:
		Input.action_press("attack")
		await physics_frame
		await physics_frame
		Input.action_release("attack")
	var waiting := create_timer(3.0)
	while fire.roots.is_empty() and waiting.time_left > 0.0:
		await process_frame
	if fire.roots.size() != 1:
		fail("No unique ignition in %s at seed %d" % [session.players[id].name, road.world_seed])
		return
	var key: Vector2i = fire.roots.keys()[0]
	if not await sync_pose("shared %s %s" % [key, fire.roots[key]]):
		return
	if fire.fuel.plants.has(key) == distant:
		fail("Fire in the wrong streaming window")
		return
	if id == paul:
		player.position = fire.fuel.plants[key].point
		player.velocity = Vector3.ZERO
	elif casting:
		player.position = outside
		player.velocity = Vector3.ZERO
	await create_timer(2.42).timeout
	var victim = player if id == paul else lobby.companions[paul]
	if not fire._scorched.has(victim) or not victim.model.has_node("Enflamed") \
			or (player.enflamed > 0.0) != (id == paul) or (player.health < 100) != (id == paul):
		fail("Peer %d did not see Paul as the only burning character" % id)
		return
	if fire.roots.size() != 1 or lobby._checkpoint().fires != fire.roots:
		fail("Expected one shared ignition. Found %s vs %s" % [fire.roots, lobby._checkpoint().fires])
		return
	if not await sync_pose("shared flames"):
		return
	if session.hosting:
		road.set_street_time(road.street_time + 120.0, true)
		road.tavern.service._next_chime = 0.0
	if distant:
		await Visit.at(road, outside)
	if not await sync_pose("returned", 33):
		return
	await create_timer(0.48).timeout
	if not is_finite(fire.fuel.plants[key].start) or not fire.fuel.active.is_empty() \
			or fire.blaze.visible or not fire._scorched.is_empty():
		fail("Stale flames or regrown wheat on peer %d" % id)
		return
	if await sync_pose("cooled field"):
		await _next_plot(road, casting)


func _next_plot(road: Road, casting: bool) -> void:
	var fire := road.wildfire
	var field := Rect2()
	for site in road.plan.sites:
		var index: int = site.crops.find("Barley" if count == 2 else "Flax")
		if index >= 0:
			field = site.fields[index]
			break
	var start := Burn.firing_point(field)
	var outside: Vector3 = road.plan.route_point(start.z) + Vector3.UP * 0.1
	await Visit.at(road, start if casting else outside)
	if casting:
		Burn.aim_at_field(road.player)
	await create_timer(0.44).timeout
	if not await sync_pose("at next harvest", 24):
		return
	var rain := road.weather.next_rain(0.0)
	if session.hosting:
		road.set_street_time(rain - 8.0, true)
		road.tavern.service._next_chime = 0.0
	await create_timer(0.42).timeout
	if not await sync_pose("shower approaching"):
		return
	if casting:
		Input.action_press("attack")
		await physics_frame
		await physics_frame
		Input.action_release("attack")
	var waiting := create_timer(3.0)
	while fire.fuel.active.size() < 5 and waiting.time_left > 0.0:
		await process_frame
	if fire.roots.size() != 2 or fire.fuel.active.size() < 5:
		fail("The next field did not catch")
		return
	var event: Vector3 = fire.roots.values()[-1]
	if absf(event.z - rain) > 0.01 or not await sync_pose("second field %s" % event):
		fail("The party did not share the same rain deadline")
		return
	road.player.position = outside
	if session.hosting:
		road.set_street_time(rain + 3.0, true)
		road.tavern.service._next_chime = 0.0
	await create_timer(0.63).timeout
	if not road.weather.exposed() or not fire.fuel.active.is_empty() or fire.fuel.pending() or fire.blaze.visible:
		fail("The storm left a burning field")
		return
	var scorched := 0
	for plant: Burn.Fuel.Plant in fire.fuel.plants.values():
		if is_finite(plant.start) and field.has_point(Vector2(plant.point.x, plant.point.z)):
			scorched += 1
	await sync_pose("rain stopped spread at %d" % scorched)
