extends "res://tests/wildfire.gd"
## Follow the actual route, players, enemy rigs and contacts. Check the
## geography separately so changes in terrain load order cannot mask a reroll.

const Posts := preload("res://levels/world/north_road/encounters/posts.gd")
const Patrol := preload("res://levels/world/north_road/encounters/patrol.gd")
const Route := Visit.Route
var arrows := 0


func run() -> void:
	check_posts()
	await visit()
	await check_wolf()
	await check_camps()
	await check_hillside()
	road.queue_free()
	await process_frame
	await preload("res://tests/audio_cleanup.gd").drain(self)
	if not failed:
		print("PASS: seeded roadside wolves and camps, sneak, chase, retreat, melee, bow, magic, defeat and return")
	quit(1 if failed else 0)


func check_posts() -> void:
	check(Posts.MIN_ROAD >= 42.0, "Dens are too close to the track")
	var seen := [0, 0, 0, 0]
	var locations := {}
	var regions := {}
	var sleeping := 0
	for seed_value in range(1, 97):
		var route := Route.new(seed_value)
		var a := Posts.new(route)
		var b := Posts.new(route)
		var camps := {}
		for i in route.sites.size():
			if route.sites[i].kind == "camp":
				camps[i] = 0
		check(camps.size() == 2, "Wrong number of Reedford sites")
		check(a.posts.size() == b.posts.size(), "Roster size changed on the same road")
		for i in a.posts.size():
			var post := a.posts[i]
			var p := post.point
			check(post.kind == b.posts[i].kind and post.camp == b.posts[i].camp and p == b.posts[i].point,
					"Roster changed between peers")
			check(not Route.is_safe(p.z, p.x) and not route.is_field(p.x, p.z), "Enemy in a town or a crop")
			if post.kind == Posts.Kind.WOLF:
				var distance := minf(route.trail_distance(p.x, p.z), absf(p.x - route.road_x(p.z)) / route.road_stretch(p.z))
				check(distance >= Posts.MIN_ROAD - 0.01 and distance <= Posts.MAX_ROAD + 0.01, "Wolf outside den range at %s, distance %.2f" % [p, distance])
				check(post.asleep == b.posts[i].asleep, "Peers disagreed about a sleeping wolf")
				sleeping += int(post.asleep)
				locations[p] = true
				regions[Route.area_at(p.x, p.z)] = true
			else:
				check(camps.has(post.camp) and p.distance_to(route.destination(route.sites[post.camp])) < 2.8,
						"Guard not by a campfire")
				camps[post.camp] += 1
		for n: int in camps.values():
			check(n <= 3, "Too many bandits")
			seen[n] += 1
		if failed:
			return
	print("Camp counts for 0/1/2/3 occupants ", seen, ", wolf locations ", locations.size())
	check(sleeping > locations.size() / 5.0 and sleeping < locations.size() / 2.0, "Missing sleep variation")
	check(seen.min() >= 10 and regions.size() == 7 and locations.size() > 900, "Repetitive journeys or missing byway")


static func first_wolf(level: Node) -> Patrol:
	for p: Patrol in level.encounters.patrols:
		if p.post.kind == Posts.Kind.WOLF and not p.post.asleep:
			return p
	return null


static func approach(level: Node, p: Patrol, meters: float, flank := 0.0) -> Vector3:
	var road_point: Vector3 = level.plan.route_point(p.home.z)
	var at := p.home.move_toward(road_point, meters) + Vector3.BACK * flank
	at.y = level.plan.height(at.x, at.z)
	return at


func check_wolf() -> void:
	var p := first_wolf(road)
	var wolf := p.actor
	await Visit.at(road, road.plan.route_point(p.post.point.z))
	await frames(36)
	check(p.here and wolf.visible and not p.driver, "Wolf missing or already chasing down the road")
	await Visit.at(road, approach(road, p, 21.5))
	Input.action_press("sneak")
	await frames(3)
	Input.action_release("sneak")
	var toward := p.home - player.position
	player.orbit.rotation.y = atan2(-toward.x, -toward.z)
	Input.action_press("move_forward")
	for i in 485:
		await physics_frame
		if player.position.distance_to(p.home) < 12.35:
			break
	Input.action_release("move_forward")
	await frames(35)
	check(player.sneaking and not p.driver and player.position.distance_to(p.home) < 12.6, "Sneaking into sight did not reduce detection")
	Input.action_press("sneak")
	await frames(2)
	Input.action_release("sneak")
	# The wolf may be looking away on this leg of its patrol. In that case
	# close to rear detection range before waiting for the strike.
	Input.action_press("move_forward")
	for i in 106:
		if p.driver or player.position.distance_to(p.home) < 4.5:
			break
		await physics_frame
	Input.action_release("move_forward")
	for i in 240:
		await physics_frame
		if player.health < player.MAX_HEALTH:
			break
	check(p.driver == 1 and player.health == player.MAX_HEALTH - wolf.damage, "Wolf failed to pursue and bite")
	var bar: Control = road.encounters._bar
	check(bar.visible, "No combat readout")
	check(bar.size.y < bar.get_node("Status").position.y, "Health meter overlaps the attack hint")
	var factor: float = root.get_node("Preferences").window_factor()
	check(bar.get_node("Frame").get_global_rect().position.y > 66.0 * factor, "Readout covers seed")
	await Visit.at(road, road.plan.route_point(p.home.z + 38.0))
	await frames(730)
	check(not p.driver and wolf.position.distance_to(p.home) < 4.5, "Wolf kept chasing after a retreat")
	var rested := false
	var walked := false
	var start := wolf.position
	for tick in 1190:
		await physics_frame
		if wolf.motion.player.current_animation == &"Walk" and wolf.position.distance_to(start) > 1.6:
			walked = true
		if wolf.motion.player.current_animation == &"Idle" and wolf.velocity.is_zero_approx():
			rested = true
		if wolf.position.distance_to(p.home) > 4.5 or p.driver:
			check(false, "Roaming wolf left its home ground")
			break
	check(rested and walked, "Unengaged wolf should pause and patrol")
	var health: int = player.health
	var xp: int = player.progression.total_xp
	# Wait for the sniff at home. Firebolts travel in a straight line and
	# a walking wolf can leave the line of fire before the bolt arrives.
	for tick in 1190:
		if wolf.motion.player.current_animation == &"Idle" and wolf.position.distance_to(p.home) < 0.3:
			break
		await physics_frame
	await Visit.at(road, approach(road, p, 9.65, 4.3))
	road.inventory._toggle("FireboltStaff")
	await frames(12)
	player.target_lock.cycle()
	await frames(30)
	check(player.target_lock.target == wolf, "Cannot lock onto the wolf")
	if not player._window_focused:
		root.focus_entered.emit()
	await shoot()
	for tick in 56:
		await physics_frame
		if wolf.health < wolf.max_health and p.driver == 1:
			break
	check(wolf.health == wolf.max_health - Staff.DAMAGE and p.driver == 1, "Shot left %d HP, driver %d, distance %.2f" % [wolf.health, p.driver, player.position.distance_to(wolf.position)])
	wolf.hold_stasis(player, true)
	var held := wolf.position
	await frames(26)
	check(wolf.in_stasis and wolf.position == held, "Stasis failed to stop a charge")
	wolf.hold_stasis(player, false)
	for i in 2:
		await shoot()
		await frames(26)
	await frames(35)
	check(wolf.health == 0 and not wolf.is_in_group("enemies") and player.target_lock.target == null,
			"Three firebolts did not down the wolf and release Tab")
	check(player.progression.total_xp == xp + 25, "Wolf should pay 25 XP once")
	print("After the hunt the wolf has ", wolf.health, " HP and the Mage has ", player.health, " (was ", health, ")")
	await frames(80)
	check(not wolf.is_physics_processing(), "The fallen wolf is still updating")
	await Visit.section(road, 6)
	check(not p.here and not wolf.visible, "The wolf outlived its terrain")
	await Visit.at(road, road.plan.route_point(p.home.z))
	await frames(20)
	check(p.here and wolf.health == 0 and not p.driver, "Leaving and returning revived the wolf")
	var saved := preload("res://characters/progression.gd").new(player.character)
	check(saved.total_xp == xp + 25, "Wolf XP was lost or paid twice on return")


func check_camps() -> void:
	var empty: Vector3 = road.plan.destination(road.plan.sites[13])
	await Visit.at(road, empty + Vector3.BACK * 4.5)
	await frames(32)
	for p: Patrol in road.encounters.patrols:
		check(not p.driver and p.post.camp != 13, "Empty camp acquired a bandit")
	await road.generate(33)
	await Visit.settled(road)
	check(first_wolf(road).actor.health > 0, "Previous kill carried into a new journey")
	var watch: Array[Patrol] = []
	for p: Patrol in road.encounters.patrols:
		if p.post.camp != 14:
			continue
		watch.append(p)
		if p.post.kind == Posts.Kind.ARCHER:
			p.actor.fired.connect(func(_shot): arrows += 1)
	check(watch.size() == 3, "Expected the three-guard camp at seed 33")
	var firepit: Vector3 = road.plan.destination(road.plan.sites[14])
	await Visit.at(road, road.plan.route_point(firepit.z))
	await frames(30)
	for p in watch:
		check(p.here and not p.driver and p.actor.position.distance_to(p.post.point) < 0.21, "Guard off post")
	player.health = player.MAX_HEALTH
	await Visit.at(road, firepit + Vector3.BACK * 6.91)
	await frames(136)
	var melee := 0
	for p in watch:
		check(p.driver == 1, "An alert guard ignored the player")
		if p.post.kind == Posts.Kind.BANDIT and p.actor.position.distance_to(player.position) < 2.1:
			melee += 1
	print("Close opponents ", melee, ", arrows ", arrows, ", remaining health ", player.health)
	check(melee > 0 and arrows > 0 and player.health < player.MAX_HEALTH, "No coordinated melee and bow attack")
	player.health = 1
	for i in 180:
		await physics_frame
		if not player.health:
			break
	check(player.health == 0, "Bandits could not finish the fight")
	await frames(130)
	await Visit.settled(road)
	check(player.health == player.MAX_HEALTH and player.position.distance_to(road.spawn.origin) < 0.32,
			"Defeat did not return to the start")
	for p in watch:
		check(not p.driver, "A guard chased into the spawn")


func check_hillside() -> void:
	# The post above the west fork sits on a steep bank. Walking
	# uphill used to trigger a sidestep on each of the last few strides.
	await road.generate(1024)
	await Visit.settled(road)
	var path: Curve2D = road.plan.byways[0].road
	for p: Patrol in road.encounters.patrols:
		if p.post.kind != Posts.Kind.WOLF or p.home.x > -140 or p.home.z < -800:
			continue
		var point := p.home
		var trail: Vector3 = road.plan.byways[0].point(path.get_closest_point(Vector2(point.x, point.z)))
		await Visit.at(road, trail)
		await frames(24)
		check(p.here and not p.driver, "Wolf already chasing from the centre of Briar Glen")
		var near := p.home.move_toward(trail, 5.25)
		near.y = road.plan.height(near.x, near.z)
		await Visit.at(road, near)
		await frames(90)
		check(p.driver == 1 and p.actor.position.distance_to(p.home) > 2.0, "Wolf stayed on the bank")
		await Visit.at(road, trail + Vector3.BACK * 29.0)
		await frames(730)
		check(p.actor.state == Patrol.State.IDLE and p.actor.position.distance_to(p.home) < 0.2,
				"Wolf failed to stop on the slope")
		return
	check(false, "Missing hillside post")
