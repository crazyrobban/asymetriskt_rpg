extends "res://tests/party.gd"
## Real ENet peers, one map. Each client pays for the characters around its
## own camera, but can see a guest disturb a feeding bird from across the lane.

const Aftermath := preload("res://levels/world/north_road/havens/aftermath.gd")
const Road := preload("res://levels/world/north_road/north_road.gd")
const Quarter := preload("res://levels/world/north_road/havens/quarter.gd")
const Shift := preload("res://levels/world/north_road/havens/shift.gd")

var road: Road
var local_id: int
var index: int
var clock: StreetSample


class StreetSample extends Node:
	var arrived := false
	var lag := 0.0
	var error := 0.0
	var square: Quarter
	var worker: Shift
	var level: Road

	@rpc("authority", "call_remote", "reliable")
	func sample(seconds: float, point: Vector3) -> void:
		lag = absf(level.street_time - seconds)
		error = point.distance_to(worker.global_position)
		arrived = true


func start_destination() -> void:
	var visit: Button = lobby.get_node("%Tavern")
	var arrow := visit.get_node("Sanctuaries/Next") as Button
	for step in count - 1:
		arrow.pressed.emit()
	visit.pressed.emit()


func report_success() -> void:
	print("PASS: %d peers, matching streets, shared clock, independent crowds, remote crow retreat and return" % count)


func _place(point: Vector3) -> void:
	road.player.position = point + Vector3.UP*0.055
	road.player.velocity = Vector3.ZERO
	road.player.reset_physics_interpolation()
	await create_timer(0.54).timeout


func check_world() -> void:
	while not session._loading.is_empty():
		await process_frame
	road = lobby.level
	local_id = session.multiplayer.get_unique_id()
	index = session.players.keys().find(local_id)
	var expected: String = ["highhaven", "ashwick", "dunmourn"][count-2]
	var entry := road.plan.sanctuary_approach(expected, index) + Vector3.UP*0.12
	if session.sanctuary != expected or entry.distance_to(road.spawn.origin) > 0.002:
		fail("The host destination or the position of seat %d did not replicate" % index)
		return
	var paul: bool = session.players[local_id].name == "Paul"
	clock = StreetSample.new()
	clock.name = "StreetClock"
	clock.level = road
	lobby.add_child(clock)
	clock.square = road.get_node("Valley/ashwick/SmithyQuarter")
	clock.worker = clock.square.get_node("Water")
	var citadel: Quarter = road.get_node("Valley/dunmourn/CitadelQuarter")
	var market: Quarter = road.get_node("Valley/highhaven/MarketQuarter")
	var shape := [road.world_seed, market.side, clock.square.side, citadel.side, clock.worker.seed_value]
	if not await sync_pose("lots %s" % [shape]):
		return
	if paul:
		await _place(road.plan.sanctuary_approach("ashwick"))
	else:
		await _place(road.plan.sanctuary_approach("highhaven"))
	if not await sync_pose("different towns"):
		return
	if paul != (clock.worker.actor != null) or paul == (market.people[0].actor != null):
		fail("A remote player activated a distant crowd")
		return
	await _place(clock.square.to_global(Vector3(index*0.3, 0, 0)))
	# Leave room for an initial clock packet followed by a periodic one.
	while road.street_time < 7.1:
		await process_frame
	if not await sync_pose("at the forge"):
		return
	if session.hosting:
		clock.sample.rpc(road.street_time, clock.worker.global_position)
	else:
		while not clock.arrived:
			await process_frame
		print("Street sample ", local_id, ": ", clock.lag, " seconds, ", clock.error, " m")
		if clock.lag > 0.34 or clock.error > 0.56:
			fail("Guest could not follow the host's water carrier")
			return
	if not await sync_pose("carrier"):
		return

	var bird := (citadel.get_node("Aftermath") as Aftermath).birds[0]
	await _place(citadel.to_global(citadel.point(0.15, 3.8+index)))
	if not await sync_pose("churchyard"):
		return
	if bird._away or clock.worker.actor or road.current_zone != 9:
		fail("Incorrect welcome in Dunmourn")
		return
	if paul:
		await _place(citadel.to_global(citadel.point(-2.87, 3.8)))
	if not await sync_pose("Paul by cart"):
		return
	await create_timer(2.1).timeout
	if not bird._away or bird.is_flying() or bird.peck > 0.0:
		fail("Guest did not scare the crow on every machine")
		return
	if not await sync_pose("cart rail"):
		return
	await _place(citadel.to_global(citadel.point(0.18, 12.0+index*0.62)))
	await create_timer(6.7).timeout
	if bird._away or bird.is_flying() or bird._travel != 0.0:
		fail("Crow did not return after everyone left")
		return
	if not await sync_pose("return to feed"):
		return
