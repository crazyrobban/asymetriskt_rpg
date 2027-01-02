extends "res://tests/road_encounters.gd"
## Use the real North Road encounter loop, player input and physics. Move a
## single wolf to a clear stretch for repeatable metre and timing checks.

const Wolf := preload("res://enemies/road/dire_wolf.gd")
var den: Patrol
var wolf: Wolf
var centre: Vector3
var results: Array[String] = []


func run() -> void:
	await visit()
	for p: Patrol in road.encounters.patrols:
		if p.sleeping():
			den = p
			break
	check(den != null, "Seed 681 has no sleeping wolf")
	if den:
		wolf = den.actor
		wolf.strike.connect(func(result: String): results.append(result))
		await Visit.at(road, road.plan.route_point(den.home.z))
		await frames(24)
		await check_sleep()
		centre = road.plan.route_point(-297.0)
		await Visit.at(road, centre)
		await frames(24)
		await check_sight()
		await check_leap(false, false)
		await check_leap(true, false)
		await check_leap(false, true)
		await check_distances()
	road.queue_free()
	await process_frame
	await preload("res://tests/audio_cleanup.gd").drain(self)
	if not failed:
		print("PASS: sleeping wolf, stealth, waking, pounce, sidestep, blocked shove, wall and pursuit")
	quit(1 if failed else 0)


func check_sleep() -> void:
	var rig := wolf.motion.rig
	var head := rig.find_bone(&"Head")
	check(den.here and wolf.motion.player.current_animation == &"Sleep", "Missing sleep loop")
	var start := rig.get_bone_global_pose(head).origin
	await frames(50)
	check(start.y < 0.53 and rig.get_bone_global_pose(head).origin.distance_to(start) > 0.002,
			"Sleeping head should rest near the paws and breathe")
	Input.action_press("sneak")
	await frames(2)
	Input.action_release("sneak")
	await pass_den("sneak")
	check(player.sneaking and not den.driver and den.sleeping(), "Sneaking woke a sleeping wolf")
	await Visit.at(road, approach(road, den, 5.0))
	Input.action_press("sneak")
	await frames(3)
	Input.action_release("sneak")
	await pass_den("walk")
	check(den.driver == 1 and not den.sleeping(), "Walking beside the wolf failed to wake it")
	await frames(28)
	check(rig.get_bone_global_pose(head).origin.y > 0.68, "Woken wolf stayed on the ground")
	# Repeat the approach at a sprint from the same starting position.
	await Visit.at(road, approach(road, den, 5.0))
	den.assign(0, 1, player)
	wolf.position = den.home
	wolf.rest(0.0)
	await pass_den("sprint")
	check(den.driver == 1 and not den.sleeping(), "Running beside the wolf failed to wake it")


func pass_den(pace: String) -> void:
	await Visit.at(road, approach(road, den, 5.0))
	var toward := den.home - player.position
	player.orbit.rotation.y = atan2(-toward.x, -toward.z)
	player.slow_walk_enabled = pace == "walk"
	if pace == "sprint":
		Input.action_press("sprint")
	Input.action_press("move_forward")
	for tick in 160:
		await physics_frame
		if player.position.distance_to(den.home) < 3.2:
			break
	Input.action_release("move_forward")
	Input.action_release("sprint")
	player.slow_walk_enabled = false
	await frames(8)
	check(player.position.distance_to(den.home) < 3.4, "Failed to approach the den at " + pace)


func check_sight() -> void:
	den.assign(0, 1, player)
	den.alerted = 0.0
	player.position = centre
	var encounters: Node = road.encounters
	den.home = centre + Vector3.FORWARD * 22.0
	wolf.position = den.home
	encounters._watch()
	check(den.here and not den.driver, "Sight checks need an awake, unengaged wolf")
	for stealth in [false, true]:
		player.sneaking = stealth
		var distance := 8.6 if stealth else 17.2
		for heading in [0.0, 72.0, -89.0, 90.0, -90.0, 91.0, -114.0, 180.0]:
			wolf.rotation.y = PI + deg_to_rad(heading)
			var limit := distance if absf(heading) <= 90 else distance * 0.5
			for margin in [-0.08, 0.08]:
				wolf.position = centre + Vector3.FORWARD * (limit + margin)
				check((encounters._choose(den) == 1) == (margin < 0.0),
						"Sight at %.1f degrees, %.2f m, stealth %s" % [heading, limit + margin, stealth])
	player.sneaking = false
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(3.0, 3.0, 0.2)
	wall.add_child(shape)
	wall.position = centre + Vector3(0, 1.0, -5.0)
	road.add_child(wall)
	wolf.position = centre + Vector3.FORWARD * 12.0
	wolf.rotation.y = PI
	check(encounters._choose(den) == 0, "Increased sight saw through cover")
	wall.queue_free()
	await frames(2)


func stage() -> void:
	den.assign(0, 1, player)
	den.home = centre + Vector3.FORWARD * (Wolf.LEAP + Wolf.BITE_GAP)
	wolf.position = den.home
	wolf.rotation.y = PI
	wolf._cooldown = 0.0
	wolf._waking = 0.0
	player.position = centre
	player.velocity = Vector3.ZERO
	player.health = player.MAX_HEALTH
	player.orbit.rotation.y = 0.0
	results.clear()
	road.encounters._watch()


func check_leap(wall: bool, evade: bool) -> void:
	var solid: StaticBody3D
	if wall:
		solid = StaticBody3D.new()
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = Vector3(3.0, 3.0, 0.12)
		solid.add_child(shape)
		road.add_child(solid)
		solid.position = centre + Vector3(0, 1.0, 0.88)
	stage()
	if not evade:
		Input.action_press("block")
	var before := wolf.position
	for tick in 90:
		await physics_frame
		if wolf.combat_hint() == "Pounce":
			break
		check(results.is_empty(), "Wolf attacked before circling")
	check(absf(wolf.position.x - before.x) > 1.8, "Missing lateral flank before pounce")
	var launch := wolf.position
	check(wolf.combat_hint() == "Pounce", "No warning before the pounce")
	if evade:
		Input.action_press("move_right")
	await frames(31)
	check(wolf.motion.player.current_animation == &"Pounce" and results.is_empty(), "Missing airborne windup")
	var rig := wolf.motion.rig
	check(rig.get_bone_global_pose(rig.find_bone("Paw.L")).origin.y > 0.31, "Paw did not lift")
	await frames(36)
	Input.action_release("block")
	Input.action_release("move_right")
	var pushed := Vector2(player.position.x - centre.x, player.position.z - centre.z).length() if not evade else player.position.z - centre.z
	print("Pounce result ", results, " wall ", wall, " sidestep ", evade, " push ", pushed)
	check(absf(wolf.position.distance_to(launch) - 6.66) < 0.1,
			"Pounce length %.2f should double 3.33 metres" % wolf.position.distance_to(launch))
	check(results.size() == 1, "The leap must resolve once")
	if evade:
		check(results == ["Miss"] and player.health == player.MAX_HEALTH and absf(pushed) < 0.1,
				"A sidestep should avoid the locked pounce")
	else:
		var expected := 0.5 if wall else 1.0
		check(absf(pushed - expected) < 0.06 and player.health > player.MAX_HEALTH - wolf.damage,
				"Blocked pounce travelled the wrong distance or ignored the guard")
	if solid:
		solid.queue_free()
	await frames(3)


func check_distances() -> void:
	stage()
	# The enemy is still in its territory even though the runner has a lead.
	player.position = centre + Vector3.BACK * 14.0
	check(road.encounters._choose(den) == 1, "Gave up on distance from player alone")
	# Stay a metre apart past the original leash and the old visibility cutoff.
	den.home = centre + Vector3.FORWARD * 132.0
	wolf.position = centre + Vector3.FORWARD
	player.position = centre
	await frames(16)
	check(den.driver == 1 and den.here and wolf.visible and wolf.position.distance_to(centre) < 2.0,
			"Enemy disappeared or abandoned a nearby player far from its den")
	player.position = centre + Vector3.BACK * 19.0
	await frames(9)
	check(den.driver == 0 and wolf.position.distance_to(centre) < 3.0, "Retreat did not start on foot")
