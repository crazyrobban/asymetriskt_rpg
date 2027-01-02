extends "res://tests/tavern.gd"
## Play through both Alder Downs barns in a live world and revisit the emptied lots.

const Route := preload("res://levels/world/north_road/route.gd")
const Barn := preload("res://levels/world/north_road/barn.gd")
const Cache := preload("res://loot/farm_cache.gd")
const Visit := preload("res://tests/road_visit.gd")
const Road := preload("res://levels/world/north_road/north_road.tscn")
var road: Node3D
var capture := false


func _initialize() -> void:
	run.call_deferred()
	Visit.time_limit(self, 200, "Barns")


func shot(label: String) -> void:
	if capture:
		await RenderingServer.frame_post_draw
		var path := OS.get_environment("RPG_CAPTURES").path_join(label + ".png")
		check(root.get_texture().get_image().save_png(path) == OK, "Could not capture " + label)


func seeded() -> void:
	var locks := {}
	for seed_value in [681, 91273, 7, 999999, 13, 54, 29]:
		var plan := Route.new(seed_value)
		var replay := Route.new(seed_value)
		var sealed := 0
		for cache: Cache in plan.barns.values():
			var again: Cache = replay.barns[cache.id]
			check(again.items == cache.items and again.targets == cache.targets and again.locked == cache.locked,
					"Seed did not restore the door and supplies")
			check(cache.items.size() == 2 and cache.items[0] != cache.items[1], "Duplicate supply")
			if cache.locked:
				sealed += 1
			for item in cache.items:
				check(item in Gear.SETS.Shirt and Gear.ARMOR[item].tier == "Light", "Wrong reward type")
			check(not cache.request(10, Vector3.ZERO, Cache.Action.USE, 0).is_empty(), "Opened from afar")
			check(not cache.request(10, cache.origin, Cache.Action.TAKE, 0).is_empty(), "Took from closed chest")
		locks[plan.barns.values()[0].locked] = true
		check(plan.barns.size() == 2 and sealed == 1, "Missing a barn variant")
	check(locks.size() == 2, "All first lots were identical")


func building(cache: Cache) -> Barn:
	for house in road.get_node("Valley/alder_downs").get_children():
		if house is Barn and house.cache == cache:
			return house
	return null


func visit(cache: Cache) -> void:
	await Visit.at(road, cache.origin + Vector3.BACK * 8.19)
	player.orbit.rotation.y = 0.0
	player.model.rotation.y = 0.0
	player.shoulder.rotation.x = -0.14
	await frames(24)
	var house := building(cache)
	check(house != null and house.chest != null, "Missing building or chest")
	var service = road.barns
	var point := cache.origin + Vector3.UP
	var opening := PhysicsRayQueryParameters3D.create(point + Vector3.BACK * 7.6, point + Vector3.BACK * 5.5,
			1, [player.get_rid()])
	var space := road.get_world_3d().direct_space_state
	var loft := cache.origin + Vector3(1.26, 5.0, 0)
	for side: int in [-1, 1]:
		var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(
				loft + Vector3.BACK * (side * 7.6), loft + Vector3.BACK * (side * 5.9), 1))
		check(not wall.is_empty(), "Missing barn gable above the doors or back wall")
	var ceiling := space.intersect_ray(PhysicsRayQueryParameters3D.create(point, point + Vector3.UP * 8, 1))
	check(not ceiling.is_empty() and ceiling.position.y > cache.origin.y + 6.5,
			"Barn aisle is blocked or lacks a roof")
	if cache.locked:
		check(not space.intersect_ray(opening).is_empty(), "Closed door has no collision")
		await shot("barn-door")
		await key(KEY_F)
		check(service.active == cache and cache.pins == 0 and not player._controls_enabled, "Pick unavailable")
		await key(KEY_F)
		check(not service.active and player._controls_enabled and cache.locked, "Early miss did not reset the lock")
		await key(KEY_F)
		await frames(14)
		await shot("lock")
		for i in 3:
			for frame in 200:
				if absi(service.window.cursor - cache.targets[i]) <= 36:
					break
				await process_frame
			if i == 1:
				await click(service.window._pick)
			else:
				await key(KEY_F)
			if i < 2:
				check(cache.locked and cache.pins == i + 1, "Wrong number of pins")
		check(not cache.locked and not service.active and player._controls_enabled, "Did not unlock")
		await frames(76)
		check(house._slide == 1.0, "Door did not finish opening")
	check(space.intersect_ray(opening).is_empty(), "Barn door still blocks passage")
	await shot("open-barn")
	Input.action_press("move_forward")
	for tick in 240:
		await physics_frame
		if player.global_position.z < cache.origin.z - 1.31:
			break
	Input.action_release("move_forward")
	await frames(15)
	check(cache.in_reach(player.global_position), "Chest unreachable after walking through door")
	await shot("barn-loot")
	await key(KEY_F)
	await frames(42)
	check(service.active == cache and service.window.visible and house.chest.is_open, "Chest failed to open")
	await shot("farm-supplies")
	await key(KEY_1)
	var piece := cache.items[0]
	check(cache.taken[0] == 1 and player.gear.spares.get(piece, 0) > 0, "Supply was not received")
	await key(KEY_ESCAPE)
	await frames(46)
	check(not road.escape_menu.visible and not house.chest.is_open and not service.active, "Did not leave cleanly")
	await key(KEY_F)
	check(service.window._rows[0].disabled and not service.window._rows[1].disabled, "Partial chest refilled")
	await click(service.window._rows[1])
	check(house.chest != null and cache.taken[1] == 1 and not cache.gone(), "Chest vanished while open")
	await key(KEY_ESCAPE)
	await frames(10)
	check(cache.gone() and house.chest == null and house.has_node("ChestSmoke"), "No closing puff")
	await shot("chest-smoke")
	await frames(83)
	check(not house.has_node("ChestSmoke"), "Stale smoke")
	if not player.gear.wearing(piece):
		check(player.gear.toggle(piece), "Could not equip supply")
	player.refresh_gear()
	player.gear.durability[piece] = 1
	var before: int = player.gear.spares.get(piece, 0)
	player.gear.wear_from_hit("", true)
	check(player.gear.durability[piece] == 100 and player.gear.spares.get(piece, 0) == before - 1,
			"Spare failed to replace worn-out leather")


func run() -> void:
	seeded()
	Slots.directory = saves.get_current_dir()
	check(Slots.create(0, "Marten", "Warrior") == OK, "Test slot failed")
	road = Road.instantiate()
	capture = DisplayServer.get_name() != "headless" and OS.has_environment("RPG_CAPTURES")
	road.world_seed = 681
	root.add_child(road)
	current_scene = road
	while road.arriving:
		await process_frame
	player = road.player
	for seed_value in [681, 91273, 7]:
		if road.world_seed != seed_value:
			await road.generate(seed_value)
		for cache: Cache in road.plan.barns.values():
			await visit(cache)
			if failed:
				await preload("res://tests/audio_cleanup.gd").drain(self)
				quit(1)
				return
		capture = false
		await Visit.section(road, 5)
		check(not road.has_node("Valley/alder_downs"), "Did not unload the barns")
		await Visit.section(road, 1)
		for cache: Cache in road.plan.barns.values():
			var barn := building(cache)
			check(barn.chest == null and barn._slide == 1.0, "Reload restored the lock or chest")
	check(not FileAccess.file_exists(Slots.slot_path(0).path_join("inventory.json")), "Travel loot leaked into saves")
	if not failed:
		print("PASS: seven seeded barn pairs and six full lock, loot, wear and return journeys")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit(1 if failed else 0)
