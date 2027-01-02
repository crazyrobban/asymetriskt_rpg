extends "res://tests/weather_party.gd"
## Walk a guest into an occupied camp, follow the arrow on each peer,
## break pursuit and hand the fight over to the host.

const Posts := preload("res://levels/world/north_road/encounters/posts.gd")
const Patrol := preload("res://levels/world/north_road/encounters/patrol.gd")
const Bolt := preload("res://enemies/warband/bolt.gd")


func start_destination() -> void:
	seed(2694787) # Seed 33, both sword and bow at the second fire.
	session.launch(true, Session.Biomes.TRAILHEAD)


func report_success() -> void:
	print("PASS: %d players, shared three-bandit camp, one damaging arrow, retreat and pursuit handoff" % count)


func check_world() -> void:
	while not session._loading.is_empty():
		await process_frame
	var road: Road = lobby.level
	var player := road.player
	var id := session.multiplayer.get_unique_id()
	var paul := 0
	for peer: int in session.players:
		if session.players[peer].name == "Paul":
			paul = peer
	var fire: Vector3 = road.plan.destination(road.plan.sites[14])
	var watch: Array[Patrol] = []
	var archer: Patrol
	for p: Patrol in road.encounters.patrols:
		if p.post.camp == 14:
			watch.append(p)
			if p.post.kind == Posts.Kind.ARCHER:
				archer = p
	if watch.size() != 3 or not archer:
		fail("Missing the archer or camp guards")
		return
	var safe := road.plan.route_point(fire.z + 24.0)
	var clearing := fire + Vector3(-1.28, 0, 6.73)
	await Visit.at(road, safe)
	if not await sync_pose("at the second camp", 30.0):
		return
	if paul == id:
		await Visit.at(road, clearing)
	var timeout := create_timer(5.0)
	while not has_group("flying_bolts"):
		if timeout.time_left <= 0.0:
			fail("Missing arrow on peer %d, chasing %d" % [id, archer.driver])
			return
		await physics_frame
	var arrows := get_nodes_in_group("flying_bolts")
	var shot := arrows[0] as Bolt
	if arrows.size() != 1 or shot.get_parent() != road.encounters or shot._visual_only == (id == paul):
		fail("Wrong arrow count, lifetime or damage owner on %d" % id)
		return
	for p in watch:
		if p.driver != paul:
			fail("A guard did not join the fight")
			return
	var result: String = await shot.strike
	if id == paul and result != "-%d HP" % archer.actor.damage:
		fail("Guest arrow result " + result)
		return
	if id != paul and (result != "Miss" or player.health != player.MAX_HEALTH):
		fail("Spectator took the guest's damage")
		return
	if not await sync_pose("saw the arrow"):
		return
	if id == paul:
		await Visit.at(road, safe)
	if session.hosting:
		await Visit.at(road, clearing)
	timeout = create_timer(3.0)
	for p in watch:
		while p.driver != 1:
			if timeout.time_left <= 0.0:
				fail("Bandit failed to change targets")
				return
			await physics_frame
	if session.hosting:
		while player.health == player.MAX_HEALTH:
			if timeout.time_left <= 0.0:
				fail("The host could not be hit after the pursuit changed")
				return
			await physics_frame
	await sync_pose("changed targets")
