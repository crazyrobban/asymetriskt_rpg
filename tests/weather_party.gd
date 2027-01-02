extends "res://tests/party.gd"
## Only the host moves the town clock. Guests should see the same seeded
## precipitation through the real clock RPC, including partial showers.

const Visit := preload("res://tests/road_visit.gd")
const Road := preload("res://levels/world/north_road/north_road.gd")


func start_destination() -> void:
	lobby.get_node("%Tavern").pressed.emit()


func report_success() -> void:
	print("PASS: %d peers share rain, shelter stays local and only the wader drips" % count)


func check_world() -> void:
	while not session._loading.is_empty():
		await process_frame
	var road: Road = lobby.level
	var forecast := road.weather
	var inn := road.tavern
	var id := session.multiplayer.get_unique_id()
	var inside: bool = session.players[id].name == "Paul"
	if session.hosting:
		road.inventory.gear.tailor({"Cape": 6, "Hat": 3}, 2)
		road.inventory._toggle("Cape")
		road.inventory._toggle("Hat")
	await Visit.at(road, inn.to_global(Vector3(0, 0, 1 if inside else 10)))
	# The forecast barrier is separate from the 20 Hz pose stream. Each
	# participant must actually see the new equipment before we advance time.
	var host = road.player if session.hosting else lobby.companions[1]
	var ready := create_timer(2.0)
	while not host.model.human.cloak:
		if ready.time_left <= 0.0:
			fail("Peer %d never received the host's cape" % id)
			return
		await process_frame
	if not await sync_pose("forecast %s" % [forecast.ends], 20):
		return
	for i in 4:
		for transition in [true, false]:
			var sample_time := forecast.ends[i] - (forecast.fades[i] * 0.54 if transition else -0.5)
			if session.hosting:
				road.set_street_time(sample_time, true)
				inn.service._next_chime = 0.0
			var deadline := create_timer(2.0)
			while road.street_time < sample_time - 0.025 and deadline.time_left > 0.0:
				await process_frame
			await process_frame
			await process_frame
			if absf(road.street_time - sample_time) > 0.54:
				fail("Peer %d showed %.3f at %.3f for front %d" % [id, road.street_time, sample_time, i])
				return
			var blend := 0.44 if transition else 1.0
			var expected: Vector2 = forecast.PHASES[i].lerp(forecast.PHASES[(i + 1) % 4], blend)
			if expected.distance_to(Vector2(forecast.clouds, forecast.rain)) > 0.125:
				fail("Party disagreed on a weather transition")
				return
			if forecast.sheltered != inside or road.shower.drops.visible != (expected.y > 0 and not inside):
				fail("Weather crossed the inn threshold incorrectly")
				return
			if road.player.soaked != (expected.y > 0 and not inside and not session.hosting):
				fail("Wrong peer received the rain penalty")
				return
			var cloth = host.model.human.cloak
			if not cloth or cloth.length != 2 or cloth.material_override.get_shader_parameter("wool") \
					!= Livery.Tailoring.COLORS[6] or Livery.Tailoring.read(host.model.human.tailoring, "Hat") % Livery.Tailoring.DYES.size() != 3:
				fail("Cloak cut or dyes absent on a party member")
				return
			if i == 1 and not transition:
				await create_timer(0.66).timeout
				if host.model.human.wetness < 0.075 or (inside and road.player.model.human.wetness > 0.01):
					fail("Wetness leaked between the outdoor host and a sheltered party member")
					return
				var covered: Vector2 = host.model.human._skin_film
				var local: Vector2 = road.player.model.human._skin_film
				if covered.x < 0.06 or covered.y != 0.0:
					fail("The host's hood should shelter the face independently on every peer")
					return
				if (inside and local != Vector2.ZERO) or (not inside and not session.hosting and local.y < 0.06):
					fail("Skin exposure did not match the guest's own shelter")
					return
			if not await sync_pose("front %d %s" % [i, transition], 4):
				return
	await check_ford(road, host)


func check_ford(road: Road, host: Node3D) -> void:
	# All clients should derive the same immersion from the shared river.
	# A guest on the bridge stays dry even when next to the wading host.
	var crossing: Vector2 = road.plan.crossings[0]
	var bridge: Vector3 = road.plan.route_point(crossing.y)
	await Visit.at(road, bridge)
	if not await sync_pose("on bridge", 20.0):
		return
	if session.hosting:
		var x := crossing.x + 9.0
		var z: float = road.plan.river_z(x, crossing)
		await Visit.at(road, Vector3(x, road.plan.height(x, z), z))
	var soak = host.model.human.wading
	var waiting := create_timer(5.0)
	while soak.wetness == 0.0 or soak.waterline < 0.46:
		if waiting.time_left <= 0.0:
			fail("A peer saw a dry host in the ford")
			return
		await process_frame
	if not session.hosting and road.player.model.human.wading.wetness != 0.0:
		fail("The host soaked a guest on the bridge")
		return
	if not await sync_pose("in ford", 6.0):
		return
	if session.hosting:
		await Visit.at(road, road.plan.route_point(bridge.z - 12.0))
	waiting = create_timer(5.0)
	while soak.wetness >= 1.0 or soak.drips.size() != 2 or not soak.drips[0].emitting:
		if waiting.time_left <= 0.0:
			fail("Another player could not see the host drip on shore")
			return
		await process_frame
	await sync_pose("on shore", 6.0)
