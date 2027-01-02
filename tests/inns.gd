extends "res://tests/tavern.gd"
## Walk from the road to every bar, including mirrored plots and a return visit.

const Visit := preload("res://tests/road_visit.gd")
const Road := preload("res://levels/world/north_road/north_road.tscn")
var road: Node3D
var capture := false


func _initialize() -> void:
	run.call_deferred()
	Visit.time_limit(self, 240, "Sanctuary inns")


func passage() -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(inn.to_global(Vector3(0.27, 1, 6.5)),
			inn.to_global(Vector3(0.27, 1, 2.85)), 1, [player.get_rid()])
	return road.get_world_3d().direct_space_state.intersect_ray(query)


func check_roof() -> void:
	# Work in inn space. The building is mirrored across the street between seeds.
	var space := road.get_world_3d().direct_space_state
	for side: int in [-1, 1]:
		var wall := PhysicsRayQueryParameters3D.create(inn.to_global(Vector3(side * 9, 5.2, 1.36)),
				inn.to_global(Vector3(side * 6.7, 5.2, 1.36)), 1)
		var end := space.intersect_ray(wall)
		check(not end.is_empty() and absf(inn.to_local(end.position).x) > 7.6, "Open gable at " + inn.title)
		for z in [0.44, 2.4, 5.1]:
			var high := inn.to_global(Vector3(1.0, 9.0, side * z))
			var panel := space.intersect_ray(PhysicsRayQueryParameters3D.create(high, high + Vector3.DOWN * 5, 1))
			check(not panel.is_empty() and absf(inn.to_local(panel.position).y - (7.82 - 0.70 * z)) < 0.13
					and panel.normal.y > 0.8, "Missing pitched roof at " + inn.title)


func shot(label: String) -> void:
	if capture:
		await RenderingServer.frame_post_draw
		var path := OS.get_environment("RPG_CAPTURES").path_join(label + ".png")
		check(root.get_texture().get_image().save_png(path) == OK, "Could not write " + path)


func visit() -> void:
	var service := inn.service
	await Visit.at(road, inn.arrival(-1))
	player.orbit.rotation.y = inn.rotation.y
	player.model.rotation.y = inn.rotation.y
	player.shoulder.rotation.x = -0.07
	await frames(24)
	check(inn.keeper and inn.keeper.name == inn.innkeeper, "Missing " + inn.innkeeper)
	check(road.inn_at(player.position) == inn, "Wrong nearest town")
	check_roof()
	check(not passage().is_empty() and passage().collider.name == &"DoorCollision", "Missing door in " + inn.town)
	await shot("street-" + inn.town)
	Input.action_press("move_forward")
	for tick in 230:
		await physics_frame
		if inn.to_local(player.position).z < 5.34:
			break
	Input.action_release("move_forward")
	await frames(13)
	var where := inn.to_local(player.position)
	check(inn.near_door(where) and where.z > 5.04 and not inn.door_target,
			"Cannot approach closed door at %s in %d, local %s" % [inn.town, road.world_seed, where])
	await key(KEY_F)
	await frames(70)
	check(passage().is_empty() and inn._opening == 1.0, "Door still blocks " + inn.title)
	Input.action_press("move_forward")
	for tick in 160:
		await physics_frame
		if inn.to_local(player.position).z < -0.61:
			break
	Input.action_release("move_forward")
	await frames(15)
	check(inn.at_bar(inn.to_local(player.position)), "Blocked route to " + inn.title)
	await key(KEY_F)
	check(service.ordering and service.counter.venue == inn.title, "Wrong bar at " + inn.town)
	await key(KEY_1)
	await frames(103)
	check(service.tab.mug(1) == Mug.SERVED, "No drink at " + inn.title)
	if not service.glasses.has(1):
		return
	check(service.glasses[1].global_position.distance_to(inn.to_global(inn.serving_place(1))) < 0.003,
			"Drink served in a different town")
	await shot("bar-" + inn.town)
	await key(KEY_F)
	await key(KEY_G)
	await frames(51)
	var gulp := service.glasses[1].get_node_or_null("Gulp") as AudioStreamPlayer3D
	check(gulp and gulp.bus == &"SFX" and not gulp.stream.loop, "Missing single gulp at " + inn.town)
	await frames(160)
	check(service.glasses.is_empty() and not player.hands_busy, "Hands stuck at " + inn.town)
	var glasses := get_nodes_in_group("empty_tankards")
	check(not glasses.is_empty() and absf(inn.to_local(glasses.back().global_position).y - 0.1) < 0.09,
			"Did not throw the empty mug onto the floor in " + inn.town)
	await Visit.at(road, inn.to_global(Vector3(0, 0, 3.28)))
	await frames(16)
	await key(KEY_F)
	await frames(72)
	check(not passage().is_empty() and inn._opening == 0.0, "Could not close door from inside")
	await key(KEY_F)
	await frames(72)
	check(passage().is_empty() and inn.door_target == -1, "Could not open door from inside")


func run() -> void:
	Slots.directory = saves.get_current_dir()
	check(Slots.create(0, "Marten", "Warrior") == OK, "Test slot failed")
	road = Road.instantiate()
	capture = DisplayServer.get_name() != "headless" and OS.has_environment("RPG_CAPTURES")
	road.world_seed = 681
	road.visit_tavern = true
	root.add_child(road)
	current_scene = road
	while road.arriving:
		await process_frame
	player = road.player
	for seed_value in [681, 91273, 42]:
		if seed_value != road.world_seed:
			await road.generate(seed_value)
		var tab := Tab.new([1, 52])
		for town in ["highhaven", "ashwick", "dunmourn"]:
			inn = road.inns[town]
			await visit()
			if failed:
				break
		if failed:
			break
		check(tab.request(road.inns.ashwick, 1, Action.SIT, 1, inn.chairs[1].origin).is_empty()
				and tab.request(inn, 52, Action.SIT, 1, inn.chairs[1].origin).is_empty(),
				"Seats in different towns should be independent")
		tab.restore(tab.snapshot().duplicate(true), {1: 30, 52: 1})
		check(tab.seat_towns[1] == "dunmourn" and tab.seat_towns[30] == "ashwick", "Migration mixed up venues")
		inn = road.tavern
		await Visit.at(road, inn.arrival(-1))
		check(passage().is_empty() and inn._opening == 1.0, "Reloading the street closed the doors")
		if capture:
			break
	if not failed:
		print("PASS: doors, taprooms, drinks, scattered mugs, independent seats and re-entry across the road")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit(1 if failed else 0)
