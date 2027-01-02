extends RefCounted
## Owned by the route, so unloading the field never resets a lock or refills a chest.
## The host validates interactions even while its own camera is in another area.

signal changed

const Gear := preload("res://inventory/gear.gd")
const DOOR := Vector3(0, 0, 6.84)
const CHEST := Vector3(0, 0, -2.95)
const TOLERANCE := 115
enum Action { USE, PIN, TAKE, CLOSE }

var id: int
var origin: Vector3
var locked: bool
var targets: Array[int] = []
var items: Array[String] = []
var user := 0
var pins := 0
var taken: Array[int] = [0, 0]


func _init(key: int, center: Vector3, sealed: bool, rng: RandomNumberGenerator) -> void:
	id = key
	origin = center
	locked = sealed
	for i in 3:
		# Alternate ends of the bar so holding one key cannot clear the lock.
		targets.append(rng.randi_range(165, 370) + (465 if i % 2 else 0))
	var pool := Gear.SETS.Shirt.duplicate()
	for i in taken.size():
		items.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))


func gone() -> bool:
	return user == 0 and not taken.has(0)


func in_reach(point: Vector3) -> bool:
	var local := point - origin
	if not local.is_finite() or absf(local.y) > 0.62:
		return false
	if locked:
		return local.z >= DOOR.z and local.distance_to(DOOR) <= 2.45
	return local.distance_to(CHEST) <= 2.14


func release() -> void:
	user = 0
	pins = 0


func request(actor: int, point: Vector3, action: int, value: int) -> String:
	if actor <= 0 or (action != Action.USE and actor != user):
		return "You are not using this chest."
	if action == Action.CLOSE:
		release()
		return ""
	if gone() or not in_reach(point):
		return "Move closer."
	match action:
		Action.USE:
			if user:
				return "Already in use."
			user = actor
		Action.PIN:
			if not locked:
				return "Already unlocked."
			if value < 0 or value > 1000 or absi(value - targets[pins]) > TOLERANCE:
				release()
				return "The pick slipped. Try again."
			pins += 1
			if pins == targets.size():
				locked = false
				release()
		Action.TAKE:
			if locked or value < 0 or value >= taken.size() or taken[value]:
				return "That item is unavailable."
			taken[value] = actor
		_:
			return "Unknown action."
	return ""


func snapshot() -> Dictionary:
	return {"locked": locked, "user": user, "pins": pins, "taken": taken.duplicate()}


func read(state: Dictionary) -> void:
	locked = state.locked
	user = state.user
	pins = state.pins
	taken.assign(state.taken)


func remap(ids: Dictionary) -> void:
	# Leave the chest available after migration. Keep all earlier withdrawals,
	# including those of a player who left before a replacement host took over.
	release()
	for i in taken.size():
		if taken[i]:
			taken[i] = ids.get(taken[i], -1)
