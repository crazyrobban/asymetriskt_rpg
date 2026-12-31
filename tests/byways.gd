extends SceneTree
## Exercise the alternative routes with the same controller that follows the trunk.

const Visit := preload("res://tests/road_visit.gd")
const Level := preload("res://levels/world/north_road/north_road.tscn")
const Route := preload("res://levels/world/north_road/route.gd")
const Byway := preload("res://levels/world/north_road/byway.gd")
const Slots := preload("res://characters/slots.gd")
var saves := DirAccess.create_temp("byways")
var failed := false


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok and not failed:
		failed = true
		push_error(message)


func run() -> void:
	Slots.directory = saves.get_current_dir()
	check(Slots.create(0, "Walker", "Rogue") == OK, "Could not create a traveller")
	for n in 64:
		check_layout(Route.new(n + 1), Route.new(n + 1), Route.new(n + 2))
		if failed:
			quit(1)
			return
	var level := Level.instantiate()
	level.world_seed = 681
	root.add_child(level)
	current_scene = level
	while level.arriving:
		await process_frame
	for id in [681, 42, 91273, 3451]:
		if level.world_seed != id:
			await level.generate(id)
		for frame in 10:
			await physics_frame
		await check_connections(level)
		await check_directions(level)
		if failed:
			break
		for trail: Byway in level.plan.byways:
			# The middle exit has both ends of this branch in range.
			await Visit.section(level, Route.zone_at(trail.fork.y))
			for sight in trail.sights:
				var owner: String = Route.ZONES[Route.zone_at(sight.point.y)].id
				check(level.get_node("Valley/" + owner).has_node(sight.kind.capitalize()), "Missing wayside model")
				check_footpath(level, trail, sight)
			for curve: Curve2D in [trail.road, trail.spur]:
				check_surface(level, trail, curve)
				if failed:
					break
				if id == 681:
					await follow(level, trail, curve)
			if failed:
				break
		if failed:
			break
		print("Checked byway collisions on seed ", id)
	if not failed:
		print("PASS: branching routes, three exits per byway, terrain, safety and return travel")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit(1 if failed else 0)


func check_layout(plan: Route, replay: Route, other: Route) -> void:
	check(plan.byways.size() == 2, "Missing side region")
	check(plan.junctions.size() == 8, "Missing junction")
	check(plan.sites == replay.sites, "Harvest or building plots changed on replay")
	for site in plan.sites:
		check(site.fields.size() == site.crops.size(), "Field without a harvest")
		if site.kind == "market":
			for junction in plan.junctions:
				var p := junction.position
				if not Route.is_safe(p.z, p.x):
					check(junction.market_direction == Vector2.ZERO, "Market marked outside sanctuary")
					continue
				var arrow := Vector2.UP if site.point.y < p.z else Vector2.DOWN
				check(junction.market_direction == arrow and junction.caption(arrow).contains("Market"),
						"Market sign points away from the square")
	for i in plan.byways.size():
		var trail := plan.byways[i]
		var points := trail.road.get_baked_points()
		check(points == replay.byways[i].road.get_baked_points(), "Route changed on replay")
		check(trail.spur.get_baked_points() == replay.byways[i].spur.get_baked_points(), "Spur changed on replay")
		check(points != other.byways[i].road.get_baked_points(), "Route identical across seeds")
		check(trail.sights == replay.byways[i].sights and trail.sights != other.byways[i].sights,
				"Scenery does not follow the seed")
		var placed := {}
		for sight in trail.sights:
			var q: Vector2 = sight.point
			placed[sight.kind] = true
			check(trail.distance_to_road(q.x, q.y) > 10, "Landmark too close to the track")
			check(Route.area_at(q.x, q.y) == 6 + i, "Landmark outside its area")
			check(absf(plan.height(q.x, q.y) - sight.height) < 0.01, "Unlevel plot")
			var previous := float(sight.height)
			for j in 17:
				var step := q.lerp(sight.approach, j / 16.0)
				var y := plan.height(step.x, step.y)
				check(absf(previous - y) < 0.46, "Steep footpath to %s on seed %d" % [sight.kind, plan.seed_value])
				check(plan.footstep_surface(Vector3(step.x, y, step.y), Vector3.UP) == &"dirt", "Lost the footpath")
				previous = y
		check(placed.size() == trail.profile.sights.size(), "A landmark was never placed")
		check(trail.road.get_closest_point(trail.fork).distance_to(trail.fork) < 0.05, "Detached spur")
		var neighbors := {}
		for exit_point in trail.exits:
			var zone := Route.zone_at(exit_point.y)
			neighbors[zone] = true
			check(exit_point.x == plan.road_x(exit_point.y), "Misaligned junction")
			check(Route.area_at(exit_point.x, exit_point.y) == zone, "Wrong zone at exit")
			var door := Vector2(trail.side * Byway.BORDER, exit_point.y)
			check(Route.area_at(door.x, door.y) == 6 + i, "Missing mountain door")
			check(not Route.is_safe(door.y, door.x), "Sanctuary leaked through a side exit")
			check(Route.is_safe(door.y, door.x - trail.side) == (zone == 3), "Incorrect safe side")
		check(neighbors.keys() == ([0, 1, 2] if i == 0 else [2, 3, 4]), "Exit leads to the wrong zone")
		for path: Curve2D in [trail.road, trail.spur]:
			for d in range(0, int(path.get_baked_length()), 5):
				var p := path.sample_baked(d)
				check(not plan.is_field(p.x, p.y) and plan.bank_distance(p.x, p.y) > 10, "Flooded or planted route")
				check(absf(plan.height(p.x, p.y) - trail.elevation(p.x, p.y)) < 0.01,
						"Bank on route at %s on seed %d" % [p, plan.seed_value])


func check_connections(level: Node) -> void:
	var plan: Route = level.plan
	check(level.has_node("Valley/goldfields/Trailhead"), "Missing trailhead")
	# The three windows are disjoint, so every owner contributes once.
	# Count live groups to detect both missing and stale registrations.
	var links := {}
	var gates := 0
	var signs := 0
	for center in [0, 3, 6]:
		if level.stream.center != center:
			await Visit.section(level, center)
		gates += collect_gates(links)
		signs += get_nodes_in_group("junction_signs").size()
		if center == 3:
			check_town(level)
	check(level.has_node("Valley/dunmourn/RoadEnd"), "Missing road end")
	check(gates == 13, "Missing or duplicate border crossing")
	check(signs == plan.junctions.size(), "Missing or stale signpost")
	for area in Route.AREAS:
		check(links.has(area.name), "Isolated area " + area.name)
	check(links.Highhaven.size() == 3 and links.Highhaven.has("Thornwood") and links.Highhaven.has("Reedford")
			and links.Highhaven.has("Ember Ridge"), "Highhaven entrances")
	check(links.Ashwick.size() == 2 and links.Ashwick.has("Frostgate Pass")
			and links.Dunmourn == ["Ashwick"], "The northern towns must be connected")
	check(links.Reedford.size() == 4, "Missing choice of routes at Reedford")


func collect_gates(links: Dictionary) -> int:
	var gates := get_nodes_in_group("road_passes")
	for gate in gates:
		var names: Array = gate.get_meta("destinations")
		check(names[0] != names[1], "Pass leads back to the same zone")
		var faces := []
		for label in gate.get_children():
			if label is Label3D:
				faces.append(label.text)
		check(faces == [names[1], names[0]], "Incorrect two-sided sign at %s" % gate.position)
		for i in 2:
			if not links.has(names[i]):
				links[names[i]] = []
			links[names[i]].append(names[1 - i])
	return gates.size()


func check_town(level: Node) -> void:
	var plan: Route = level.plan
	var town := level.get_node("Valley/highhaven")
	for feature in ["VillageWell", "Belfry", "FountainWater", "Guardhouse", "Windmill", "Streetlight"]:
		check(town.has_node(feature), "Missing Highhaven landmark " + feature)
	var fruit_trees := 0
	for node in town.get_children():
		if node is MultiMeshInstance3D and node.name.begins_with("Apple"):
			fruit_trees += node.multimesh.instance_count
	# Headless rendering does not retain the instance transforms. Check
	# positions on the physical trunks and compare against the visual count.
	var planted := 0
	for p in Visit.trunks(town):
		if plan.is_orchard(p.x, p.z, 0):
			planted += 1
			check(not plan.reserved(p.x, p.z, 2), "Fruit tree on a fence or in the yard at %s" % p)
	check(fruit_trees == 36 and planted == fruit_trees, "Missing orchard rows")
	for slot in ["Outfitter", "Provisions"]:
		var stall := town.get_node(slot)
		check(stall.has_node("Vendor") and absf(stall.position.x - plan.road_x(stall.position.z)) > 5.2,
				"Vendor on route")
	# Footsteps and safe boundaries must agree with the east gate from each side.
	var east := plan.byways[1]
	for delta in [-4, 4, 26]:
		var door := east.point(Vector2(Byway.BORDER + delta, east.fork.y))
		var surface := plan.footstep_surface(door, Vector3.UP)
		check(surface == (&"stone" if delta < 10 else &"dirt"), "Wrong ground at the east gate")
		check(Route.is_safe(door.z, door.x) == (delta < 0), "Misplaced sanctuary boundary")


func check_footpath(level: Node, trail: Byway, sight: Dictionary) -> void:
	var space: PhysicsDirectSpaceState3D = level.player.get_world_3d().direct_space_state
	var origin := trail.point(sight.approach)
	var target := Vector3(sight.point.x, sight.height, sight.point.y)
	var direction := origin.direction_to(target)
	# Stop outside the structure's own footprint, including the stone circle.
	var end := target - direction * 4.9
	var ray := PhysicsRayQueryParameters3D.create(origin, end, 1, [level.player.get_rid()])
	for x: float in [-0.5, 0.0, 0.5]:
		var offset := direction.cross(Vector3.UP) * x + Vector3.UP * 0.76
		ray.from = origin + offset
		ray.to = end + offset
		check(space.intersect_ray(ray).is_empty(), "Blocked footpath to %s at %s on seed %d" % [
				sight.kind, sight.point, level.world_seed])


func check_directions(level: Node) -> void:
	var plan: Route = level.plan
	var player: CharacterBody3D = level.player
	for choice in plan.junctions:
		var directions: Control = level.directions
		check(choice.names.size() == 3, "Missing turn at a fork")
		for axis in choice.names:
			# Leave the sign's range before approaching from the next road.
			var side := Vector3(axis.x, 0, axis.y)
			player.position = choice.position + side * 32 + Vector3.UP * 18
			await process_frame
			await process_frame
			check(not directions.visible, "Directions lingered after leaving a fork")
			player.position = choice.position + side * 5 + Vector3.UP * 0.02
			player.velocity = Vector3.ZERO
			var yaw := atan2(axis.x, axis.y)
			player.orbit.rotation.y = yaw
			await process_frame
			await process_frame
			check(directions.visible and directions.junction == choice, "Wrong directions at a fork")
			var order: Array = directions.columns.duplicate()
			var last := -1.0
			for bearing: Vector2 in order:
				var right := bearing.rotated(yaw).x
				check(right + 0.001 >= last and bearing in choice.names, "Exits swapped on approach")
				last = right
			player.orbit.rotation.y = PI * 0.5
			await process_frame
			await process_frame
			check(order.size() == 3 and directions.columns == order and is_equal_approx(directions.heading, PI * 0.5),
					"Rotating the camera should turn the arrows and keep labels in place")
	var travel: Control = level.get_node("HUD/Travel")
	check(is_equal_approx(travel.bearing, 270.0), "Compass should point west when looking down -X")
	player.orbit.rotation.y = -PI * 0.5
	await process_frame
	await process_frame
	check(is_equal_approx(travel.bearing, 90.0), "Compass east is reversed")
	var key := InputEventKey.new()
	key.keycode = KEY_M
	key.pressed = true
	Input.parse_input_event(key)
	Input.flush_buffered_events()
	await process_frame
	await process_frame
	check(not level.player.hud.visible and not travel.visible, "Map should hide the player HUD")
	check(level.route_map.visible and level.route_map.plan == plan and not level.directions.visible,
			"Hold M did not show the current map")
	key.pressed = false
	Input.parse_input_event(key)
	Input.flush_buffered_events()
	await process_frame
	await process_frame
	check(level.player.hud.visible and travel.visible, "Closing map should restore player HUD")
	check(not level.route_map.visible and level.directions.visible, "Directions did not return after releasing M")


func check_surface(level: Node, trail: Byway, path: Curve2D) -> void:
	var space: PhysicsDirectSpaceState3D = level.player.get_world_3d().direct_space_state
	for step in int(path.get_baked_length()):
		# Avoid sampling every junction at a grid corner.
		var d := step + 0.173
		var p := trail.point(path.sample_baked(d))
		var ray := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 3, p + Vector3.DOWN * 2,
				1, [level.player.get_rid()])
		var tangent := path.sample_baked(d + 0.5) - path.sample_baked(d)
		var normal := Vector3(-tangent.y, 0, tangent.x).normalized()
		for sign_value in [-1, 0, 1]:
			var q: Vector3 = p + normal * (1.25 * sign_value)
			ray.from = q + Vector3.UP * 3
			ray.to = q + Vector3.DOWN * 2
			var hit := space.intersect_ray(ray)
			if hit.is_empty():
				# A vertical ray can miss at the seam of two heightmap cells
				# (seed 3451, Ember Ridge, x = 151.99998). Cross that same
				# point at a slight angle and still require the correct height.
				var slope := Vector3(0.05, 0, 0.02)
				ray.from -= slope * 3
				ray.to += slope * 2
				hit = space.intersect_ray(ray)
			if hit.is_empty() or absf(hit.position.y - trail.elevation(q.x, q.z)) > 0.10:
				check(false, "Obstacle on %s at %s on seed %d, hit %s" % [trail.profile.name, q, level.world_seed, hit])
				return


func follow(level: Node, trail: Byway, path: Curve2D) -> void:
	var player: CharacterBody3D = level.player
	var start := path.sample_baked(0)
	var finish := path.sample_baked(path.get_baked_length())
	player.position = trail.point(start) + Vector3.UP * 0.08
	player.velocity = Vector3.ZERO
	for i in 12:
		await physics_frame
	var visited: Array[int] = []
	Input.action_press("move_forward")
	Input.action_press("sprint")
	for direction in [1, -1]:
		var remaining := path.get_baked_length()
		var target := 0.0 if direction == 1 else remaining
		for tick in ceili(remaining * 12):
			var pos := Vector2(player.position.x, player.position.z)
			if pos.distance_to(finish if direction == 1 else start) < 0.22:
				break
			if pos.distance_to(path.sample_baked(target)) < 1:
				target = clampf(target + 0.5 * direction, 0, path.get_baked_length())
			var next := path.sample_baked(target)
			player.orbit.rotation.y = atan2(pos.x - next.x, pos.y - next.y)
			await physics_frame
			if visited.is_empty() or visited.back() != level.current_zone:
				visited.append(level.current_zone)
			if not Visit.uninterrupted(level):
				check(false, "Interrupted %s at %s" % [trail.profile.name, player.position])
				break
			if not player.is_on_floor():
				check(false, "Left ground at %s" % player.position)
				break
		var goal := trail.point(finish if direction == 1 else start)
		check(player.position.distance_to(goal) < 0.32, "Blocked on %s at %s" % [trail.profile.name, player.position])
		if failed:
			break
	Input.action_release("move_forward")
	Input.action_release("sprint")
	var a := Route.area_at(start.x, start.y)
	var b := Route.area_at(finish.x, finish.y)
	var via := Route.area_at(trail.fork.x, trail.fork.y)
	var expected := [a, via, b, via, a] if path == trail.road else [a, via, a]
	print("Walked ", trail.profile.name, " ", visited)
	check(visited == expected, "Wrong travel order %s, expected %s" % [visited, expected])
