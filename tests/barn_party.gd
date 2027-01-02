extends "res://tests/party.gd"
## A distant guest loots one piece, a nearby host tries to interrupt, then takes the other.

const Cache := preload("res://loot/farm_cache.gd")
const Visit := preload("res://tests/road_visit.gd")


func start_destination() -> void:
	session.launch(true, "highhaven")


func report_success() -> void:
	print("PASS: shared barn, distant host, exclusive loot, separate travel kits, partial and final closure")


func wait_for(predicate: Callable, message: String) -> bool:
	var timer := create_timer(6.0)
	while not predicate.call():
		if timer.time_left <= 0.0:
			fail(message)
			return false
		await process_frame
	return true


func check_world() -> void:
	while not session._loading.is_empty():
		await process_frame
	var road = lobby.level
	var service = road.barns
	var player: CharacterBody3D = road.player
	var guest: int = session.players.find_key(session.players.values().filter(func(profile): return profile.name == "Paul")[0])
	var local: bool = guest == service.local_id
	var cache: Cache
	for stock: Cache in road.plan.barns.values():
		if not stock.locked:
			cache = stock
	var at := cache.origin + Cache.CHEST + Vector3.BACK
	if local:
		await Visit.at(road, at)
	else:
		if road.has_node("Valley/alder_downs"):
			fail("Expected host to be far from the barn")
			return
	await create_timer(0.45).timeout
	if not await sync_pose("at barn", 24.0):
		return
	if local:
		press(KEY_F)
	if not await wait_for(func(): return cache.user == guest, "Host failed to recognize distant guest"):
		return
	if not local:
		await Visit.at(road, at + Vector3.RIGHT)
		await create_timer(0.37).timeout
		press(KEY_F)
		if service.active or cache.user != guest or not player._controls_enabled:
			fail("Second player opened an occupied chest")
			return
		service._decide(1, cache.id, Cache.Action.TAKE, 0)
		if cache.taken[0]:
			fail("Non-owner took loot")
			return
	if not await sync_pose("occupied", 24.0):
		return
	if local:
		press(KEY_1)
	if not await wait_for(func(): return cache.taken[0] == guest, "No confirmed item"):
		return
	if local:
		press(KEY_ESCAPE)
	if not await wait_for(func(): return not cache.user, "Partial chest stayed occupied"):
		return
	if player.gear.spares.has(cache.items[0]) != local or cache.gone():
		fail("Wrong reward recipient or missing partial chest")
		return
	if not await sync_pose("released"):
		return
	if not local:
		press(KEY_F)
		press(KEY_2)
		if not service.active or cache.gone() or not service.window._rows[0].disabled:
			fail("Chest disappeared mid-loot or contents reset")
			return
	if not await wait_for(func(): return cache.taken[1] == 1, "Host did not take remaining item"):
		return
	if not await sync_pose("emptied"):
		return
	if not local:
		press(KEY_ESCAPE)
	if not await wait_for(func(): return cache.gone(), "Empty chest stayed visible"):
		return
	if player.gear.spares.has(cache.items[1]) == local or not player._controls_enabled:
		fail("Missed private reward or movement control")
		return
	var before: Dictionary = lobby._checkpoint()
	var table: Dictionary = before.barns.stocks[cache.id]
	if table.taken != cache.taken or table.user or before.revision < service.revision:
		fail("Host migration lost the barn")
		return
	await sync_pose("closed")
