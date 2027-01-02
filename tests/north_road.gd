extends SceneTree
## Validate the actual generated surface, including collision on both sides of each pass.

const Visit := preload("res://tests/road_visit.gd")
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
	await process_frame
	check(not current_scene.has_node("Actions/Explore"), "Retired valley still in the menu")
	check(current_scene.get_node("Actions/Play").find_valid_focus_neighbor(SIDE_BOTTOM) ==
			current_scene.get_node("Actions/NorthRoad"), "North Road is unreachable by keyboard")
	for down in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		click.position = current_scene.get_node("Actions/NorthRoad").get_global_rect().get_center()
		click.global_position = click.position
		root.push_input(click, true)
	check(root.has_node("Departure"), "No loading card on departure")
	await scene_changed
	var level := current_scene
	while level.arriving:
		await process_frame
	var original: Route = level.plan
	check(level.get_node("HUD/Travel")._seed == level.world_seed, "Empty HUD on arrival")
	for tick in 22:
		await physics_frame
	check(not root.has_node("Departure"), "Loading card did not clear")
	check(not Route.is_safe(-2399) and Route.is_safe(-2400) and Route.is_safe(-3199)
			and not Route.is_safe(-3200), "Sanctuary boundary moved")
	for n in 64:
		var sample := Route.new(n + 1)
		check(sample.crossings.size() == 2, "Wrong number of crossings")
		var replay := Route.new(n + 1)
		var fresh := Route.new(n + 2)
		for index in range(4, 8):
			var first := index * Route.LENGTH / Route.INTERVAL
			var last := first + Route.LENGTH / Route.INTERVAL
			var sites := sample.sites.slice(first, last)
			check(sites == replay.sites.slice(first, last), "New zone did not replay")
			check(sites != fresh.sites.slice(first, last), "New zone did not vary")
		for crossing in sample.crossings:
			check(sample.road_x(crossing.y) == crossing.x, "Off-centre bridge")
			check(sample.height(crossing.x, crossing.y) < 2.26, "Dry river channel")
			var bed := Vector3(crossing.x, sample.height(crossing.x, crossing.y), crossing.y)
			check(sample.footstep_surface(bed, Vector3.UP) == &"water", "River missing splash surface")
			for side in [-1, 1]:
				check(is_equal_approx(sample.height(crossing.x, crossing.y + side * 7), 3),
						"Bridge does not meet the bank")
		for site in sample.sites:
			for field: Rect2 in site.fields:
				for x in [field.position.x, field.end.x]:
					for z in [field.position.y, field.end.y]:
						check(is_equal_approx(sample.height(x, z), 3.0), "Uneven field on seed %d" % (n + 1))
	check(original.sites == Route.new(original.seed_value).sites, "Session seed did not replay")
	for id in [681, 42, 91273]:
		await level.generate(id)
		for i in 12:
			await physics_frame
		var plan: Route = level.plan
		check(plan.sites == Route.new(id).sites and plan.sites != Route.new(id + 1).sites,
				"Layout must replay and change with the seed")
		var land := level.get_node("Valley")
		check(land.get_child_count() == 2, "Expected the trailhead and its neighbour")
		var mirror := level.get_node("RiverReflection") as SubViewport
		check(mirror.render_target_update_mode == SubViewport.UPDATE_DISABLED,
				"Reflection pass still enabled in Goldfields")
		var trees := land.get_node("goldfields/Oak") as MultiMeshInstance3D
		check(trees.multimesh.mesh == land.get_node("alder_downs/Oak").multimesh.mesh,
				"Rebuilt identical oak meshes in adjacent areas")
		var prefs := root.get_node("Preferences")
		prefs.values.grass = false
		prefs.applied.emit()
		check(not land.get_node("goldfields/Verge").visible, "Grass toggle ignored")
		prefs.values.grass = true
		prefs.applied.emit()
		check(land.get_node("goldfields/Verge").visible, "Grass did not return")
		if id == 681 and not failed:
			await traverse(level)
		check(land.has_node("alder_downs/Wagon"), "Missing wagon")
		var farm_trees := Visit.trunks(land.get_node("goldfields")).size()
		var previous_edge := PackedFloat32Array()
		for index in Route.ZONES.size():
			# Test each exact join with both owners present, as they are
			# when a character walks over a shared heightmap edge.
			if not level.stream.resident.has(index) or index == 3:
				await Visit.section(level, index)
			check(index == 0 or level.stream.resident.has(index - 1), "Missing south neighbour")
			var zone: Node3D = level.stream.resident[index]
			check_road(level, index)
			if index == 3:
				check_rendering(level, land)
				check_markers()
			if index == 4:
				check(zone.has_node("TrailShelter") and zone.has_node("Deck"), "Missing shelter or crossing")
				check(Visit.trunks(zone).size() > farm_trees * 2, "Sparse woodland")
			if index == 5:
				check(zone.has_node("SummitGate") and zone.has_node("Cairn"), "Missing summit landmarks")
				check(zone.get_node("SummitGate").position.y > 28, "Summit too low")
			check(zone.name == Route.ZONES[index].id, "Zone identity changed")
			check(zone.has_node("Terrain") and zone.has_node("Wheat") == (index < 4), "Wrong crops")
			# Rows are built from north to south. Check the full width of every join.
			var map: HeightMapShape3D = zone.get_node("Terrain").get_child(0).get_child(0).shape
			var heights := map.map_data
			if index > 0:
				check(previous_edge == heights.slice(heights.size() - map.map_width), "Mismatched terrain seam")
			previous_edge = heights.slice(0, map.map_width)
			for p in Visit.trunks(zone):
				check(not plan.is_clearing(p.x, p.z), "Tree inside the clearing")
				check(not plan.reserved(p.x, p.z, 2.0), "Tree inside a landmark at %s" % p)
				check(absf(p.x - plan.road_x(p.z)) > 5 and plan.bank_distance(p.x, p.z) >= 7,
						"Tree on road or river")
			check(zone.has_node("Cottage") == (index == 3), "Unexpected village placement")
			check(zone.has_node("River") == (index in [2, 4]), "Unexpected river placement")
			check(zone.has_node("Barn") == (index == 1), "Unexpected barn placement")
		print("Checked all eight sections for seed ", id)
		if failed:
			break
	if not failed:
		print("PASS: North Road identities, seed replay, landmarks, seams, both bridges and return journey")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit(1 if failed else 0)


func check_markers() -> void:
	check(get_nodes_in_group("encounter_sites").size() == 2, "Wrong number of camps")
	for marker in get_nodes_in_group("encounter_sites"):
		check(Route.zone_at(marker.global_position.z) == 2, "Camp outside Reedford")
	check(get_nodes_in_group("vendor_sites").size() == 2, "Missing vendor sites")
	for marker in get_nodes_in_group("vendor_sites"):
		check(Route.is_safe(marker.global_position.z), "Vendor outside sanctuary")


func check_rendering(level: Node, land: Node) -> void:
	var batch: MultiMesh
	var strips := 0
	for zone in land.get_children():
		var trees := zone.get_node_or_null("Spruce") as MultiMeshInstance3D
		if trees:
			if batch:
				check(trees.multimesh != batch and trees.multimesh.mesh == batch.mesh,
						"Each strip needs separate tree positions and a shared silhouette")
			batch = trees.multimesh
			strips += 1
	check(strips > 1, "Missing spruce batches across the road")
	var camera := root.get_camera_3d()
	var before := camera.global_transform
	var mirror := level.get_node("RiverReflection")
	check(mirror.bounds.size() == level.plan.crossings.size(), "Missing reflection bounds")
	var expected := [false, false, true, true, false, true]
	for region: AABB in mirror.bounds:
		var center := region.get_center()
		var limit := region.size.z * 0.5
		var distances := [limit + 10, limit + 2, limit - 1, limit + 2, limit + 10, 0]
		for i in distances.size():
			camera.global_position = Vector3(center.x, 5, center.z + distances[i])
			mirror._process(0.0)
			var on: bool = mirror.render_target_update_mode != SubViewport.UPDATE_DISABLED
			check(on == expected[i], "Unexpected reflection state at distance %.2f" % distances[i])
	camera.global_transform = before
	mirror._process(0.0)


func check_road(level: Node, index: int) -> void:
	var plan: Route = level.plan
	var space: PhysicsDirectSpaceState3D = level.player.get_world_3d().direct_space_state
	var first := maxi(Route.START, index * Route.LENGTH)
	var end := mini(Route.TOTAL - Route.START, (index + 1) * Route.LENGTH)
	for d in range(first, end):
		var p := plan.route_point(-d)
		var ray := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 4, p + Vector3.DOWN * 2,
				1, [level.player.get_rid()])
		var hit := space.intersect_ray(ray)
		if hit.is_empty() or absf(hit.position.y - p.y) > 0.1:
			check(false, "Road gap or obstacle at %s on seed %s, hit %s" % [p, plan.seed_value, hit])
			return
		for crossing in plan.crossings:
			if absf(p.z - crossing.y) < 6:
				check(hit.collider.name == "Deck", "Missing bridge deck")


func traverse(level: Node) -> void:
	var p: CharacterBody3D = level.player
	var plan: Route = level.plan
	var reflection := level.get_node("RiverReflection") as SubViewport
	var visited: Array[int] = []
	var market: WeakRef
	var stall := Transform3D.IDENTITY
	var kit = level.inventory.gear
	check(kit.drop("Hat", p.position, p.orbit.rotation.y), "Travel kit could not drop hat")
	var dropped: Vector3 = kit.ground.get("Hat", Vector3.INF)
	Input.action_press("move_forward")
	Input.action_press("sprint")
	for direction in [-1, 1]:
		# Allow the character to recover between sprints on the long slopes.
		for tick in Route.TOTAL * 16:
			var next := plan.route_point(p.position.z + direction * 1.05)
			p.orbit.rotation.y = atan2(p.position.x - next.x, p.position.z - next.z)
			await physics_frame
			if tick % 60 == 0:
				var active := reflection.render_target_update_mode == SubViewport.UPDATE_WHEN_VISIBLE
				var distance := minf(absf(p.position.z - plan.crossings[0].y), absf(p.position.z - plan.crossings[1].y))
				if distance < 45:
					check(active, "Mirror asleep during river approach")
				elif distance > 170:
					check(not active, "Unnecessary mirror camera on dry land")
			if visited.is_empty() or visited.back() != level.current_zone:
				visited.append(level.current_zone)
				if level.current_zone == 3:
					var shop: Node3D = level.get_node("Valley/highhaven/Outfitter")
					if market:
						check(not market.get_ref(), "Distant market was retained")
						check(shop.transform == stall, "Market moved on the return trip")
					else:
						market = weakref(shop)
						stall = shop.transform
				if level.current_zone == 5:
					check(not level.has_node("Drops/Hat"), "Travel kit retained a distant bundle")
				print("Reached ", level.current_zone, " at ", p.position)
			if not Visit.uninterrupted(level):
				check(false, "Interrupted main road at %s" % p.position)
				break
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
	check(visited == [0, 1, 2, 3, 4, 5, 8, 9, 8, 5, 4, 3, 2, 1, 0], "Incorrect travel order")
	check(kit.ground.get("Hat") == dropped, "Lost dropped gear during travel")
	check(level.get_node("Drops/Hat").position == dropped, "Lost bundle during unload")
	check(level.get_node("Drops").get_child_count() == 1, "Duplicate bundle on return")
