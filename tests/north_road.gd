extends SceneTree
## Validate the actual generated surface, including collision on both sides of each pass.

const Route := preload("res://levels/world/north_road/route.gd")
const Slots := preload("res://characters/slots.gd")
var saves := DirAccess.create_temp("north_road")
var failed := false


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok and not failed:
		failed = true
		push_error(message)


func run() -> void:
	Slots.directory = saves.get_current_dir()
	check(Slots.create(0, "Rook", "Warrior") == OK, "Could not create test character")
	change_scene_to_file("res://menu/main_menu.tscn")
	await scene_changed
	current_scene.get_node("Actions/NorthRoad").pressed.emit()
	await scene_changed
	var level := current_scene
	var original: Route = level.plan
	check(not Route.is_safe(-2399) and Route.is_safe(-2400), "Sanctuary boundary moved")
	for n in 64:
		var sample := Route.new(n + 1)
		for site in sample.sites:
			for field: Rect2 in site.fields:
				for x in [field.position.x, field.end.x]:
					for z in [field.position.y, field.end.y]:
						check(is_equal_approx(sample.height(x, z), 3.0), "Uneven field on seed %d" % (n + 1))
	check(original.sites == Route.new(original.seed_value).sites, "Session seed did not replay")
	for id in [681, 42, 91273]:
		level.generate(id)
		for i in 12:
			await physics_frame
		var plan: Route = level.plan
		check(plan.sites == Route.new(id).sites and plan.sites != Route.new(id + 1).sites,
				"Layout must replay and change with the seed")
		var land := level.get_node("Valley")
		check(land.get_child_count() == 4, "Expected four zones")
		for index in 4:
			var zone := land.get_child(index)
			check(zone.name == Route.ZONES[index].id, "Zone identity changed")
			check(zone.has_node("Terrain") and zone.has_node("Wheat"), "Missing terrain or crops")
			check(zone.has_node("Cottage") == (index == 3), "Unexpected village placement")
			check(zone.has_node("River") == (index == 2), "Unexpected river placement")
			check(zone.has_node("Barn") == (index == 1), "Unexpected barn placement")
		check(land.has_node("alder_downs/Wagon"), "Missing wagon")
		check(get_nodes_in_group("encounter_sites").size() == 2, "Wrong number of camps")
		for marker in get_nodes_in_group("encounter_sites"):
			check(Route.zone_at(marker.global_position.z) == 2, "Camp outside Reedford")
		check(get_nodes_in_group("vendor_sites").size() == 2, "Missing vendor sites")
		for marker in get_nodes_in_group("vendor_sites"):
			check(Route.is_safe(marker.global_position.z), "Vendor outside sanctuary")
		var prefs := root.get_node("Preferences")
		prefs.values.grass = false
		prefs.applied.emit()
		check(not land.get_node("goldfields/Verge").visible, "Grass toggle ignored")
		prefs.values.grass = true
		prefs.applied.emit()
		check(land.get_node("goldfields/Verge").visible, "Grass did not return")
		check_road(level)
		if id == 681 and not failed:
			await traverse(level)
		if failed:
			break
	if not failed:
		print("PASS: North Road identities, seed replay, landmarks, terrain, bridge and return journey")
	quit(1 if failed else 0)


func check_road(level: Node) -> void:
	var plan: Route = level.plan
	var space: PhysicsDirectSpaceState3D = level.player.get_world_3d().direct_space_state
	for d in range(Route.START, Route.TOTAL - Route.START):
		var p := plan.route_point(-d)
		var ray := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 4, p + Vector3.DOWN * 2,
				1, [level.player.get_rid()])
		var hit := space.intersect_ray(ray)
		if hit.is_empty() or absf(hit.position.y - p.y) > 0.1:
			check(false, "Road gap or obstacle at %s on seed %s, hit %s" % [p, plan.seed_value, hit])
			return
		if absf(p.z - plan.crossing.y) < 6:
			check(hit.collider.name == "Deck", "Missing bridge deck")
	print("Checked road collision for seed ", plan.seed_value)


func traverse(level: Node) -> void:
	var p: CharacterBody3D = level.player
	var plan: Route = level.plan
	var visited: Array[int] = []
	var market := level.get_node("Valley/highhaven/Outfitter")
	var kit = level.inventory.gear
	check(kit.drop("Hat", p.position, p.orbit.rotation.y), "Travel kit could not drop hat")
	var dropped: Vector3 = kit.ground.get("Hat", Vector3.INF)
	Input.action_press("move_forward")
	Input.action_press("sprint")
	for direction in [-1, 1]:
		for tick in 36000:
			var next := plan.route_point(p.position.z + direction * 1.05)
			p.orbit.rotation.y = atan2(p.position.x - next.x, p.position.z - next.z)
			await physics_frame
			if visited.is_empty() or visited.back() != level.current_zone:
				visited.append(level.current_zone)
				print("Reached ", level.current_zone, " at ", p.position)
			if not p.is_on_floor() or absf(p.position.y - plan.road_height(p.position.z)) > 0.15:
				check(false, "Gap at %s" % p.position)
				break
			if direction < 0 and p.position.z <= -Route.TOTAL + Route.START:
				break
			if direction > 0 and p.position.z >= -Route.START:
				break
		if direction < 0:
			check(p.position.z <= -Route.TOTAL + Route.START, "Blocked northbound at %s" % p.position)
		else:
			check(p.position.z >= -Route.START, "Blocked southbound at %s" % p.position)
		if failed:
			break
	Input.action_release("move_forward")
	Input.action_release("sprint")
	check(visited == [0, 1, 2, 3, 2, 1, 0], "Incorrect travel order")
	check(kit.ground.get("Hat") == dropped, "Lost dropped gear during travel")
	check(market == level.get_node("Valley/highhaven/Outfitter"), "Revisit replaced the market")
