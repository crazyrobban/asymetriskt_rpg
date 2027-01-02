extends "res://tests/weather_party.gd"
## Each explorer can use the same starting chest without taking someone else's gear.


func start_destination() -> void:
	seed(329244)
	session.launch(true, Session.Biomes.TRAILHEAD)


func report_success() -> void:
	print("PASS: independent co-op chest transfers at the trailhead")


func check_world() -> void:
	while not session._loading.is_empty():
		await process_frame
	var road: Road = lobby.level
	var ui := road.inventory
	await Visit.at(road, ui.debug_chest.global_position + Vector3.BACK * 1.35)
	if not await sync_pose("at chest", 25):
		return
	press(KEY_F)
	await process_frame
	if not ui.stock.visible:
		fail("Could not open debug chest")
		return
	if session.hosting:
		ui._transfer("Cape")
	if not await sync_pose("host stored cape", 8):
		return
	if ui.gear.cells.has("Cape") == session.hosting:
		fail("Chest contents crossed between players")
		return
	press(KEY_ESCAPE)
	await sync_pose("closed chest", 8)
