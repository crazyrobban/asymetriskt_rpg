extends RefCounted
## A tab lasts for one visit to this world. No inventory slot or save migration
## is needed. The solo game and the co-op host use exactly the same rules.

const Keeper := preload("res://levels/world/tavern/keeper.gd")
const Pose := preload("res://levels/world/tavern/pose.gd")
const PRICE := 2
const PURSE := 24

enum Action { SIT, STAND, ONE, ROUND, TAKE, DRINK, DOOR }
enum Mug { NONE, ORDERED, SERVED, HELD, DRINKING }

var coins: Dictionary[int, int] = {}
var seats: Dictionary[int, int] = {}
var mugs: Dictionary[int, int] = {}
var coasters: Dictionary[int, int] = {}
var seat_towns: Dictionary[int, String] = {}
var mug_towns: Dictionary[int, String] = {}
var doors: Dictionary[String, int] = {}
var line: Array[int] = []
var _pour := 0.0
var _drinking: Dictionary[int, float] = {}


func _init(ids: Array) -> void:
	# Centre smaller groups and let Astrid work along the bar in order.
	var first := (4 - ids.size()) >> 1
	for id: int in ids:
		coasters[id] = first + coins.size()
		coins[id] = PURSE


func remove(id: int) -> void:
	if serving() == id:
		_pour = 0.0
	line.erase(id)
	coasters.erase(id)
	coins.erase(id)
	seats.erase(id)
	seat_towns.erase(id)
	mug_towns.erase(id)
	mugs.erase(id)
	_drinking.erase(id)


func serving() -> int:
	return line.front() if not line.is_empty() else 0


func mug(id: int) -> int:
	return mugs.get(id, Mug.NONE)


func price(everyone: bool) -> int:
	return PRICE * (coins.size() if everyone else 1)


func unavailable(id: int, everyone: bool) -> String:
	if everyone and coins.size() < 2:
		return "A round needs at least two people."
	if mugs.has(id):
		return "Finish your ale first."
	if everyone and not mugs.is_empty():
		return "Everyone must finish their ale first."
	if coins[id] < price(everyone):
		return "Not enough copper."
	return ""


func occupied(town: String, chair: int) -> bool:
	for id in seats:
		if seats[id] == chair and seat_towns[id] == town:
			return true
	return false


func request(inn: Node3D, id: int, action: int, target: int, point: Vector3) -> String:
	if not coins.has(id) or not point.is_finite():
		return "No tab."
	match action:
		Action.DOOR:
			if seats.has(id) or not inn.near_door(point):
				return "Move closer to the door."
			doors[inn.town] = 0 if doors.get(inn.town, 0) else (1 if point.z > inn.THRESHOLD.z else -1)
		Action.SIT:
			if seats.has(id) or not inn.can_sit(point, target):
				return "Move closer to a free chair."
			if occupied(inn.town, target):
				return "That chair is taken."
			seats[id] = target
			seat_towns[id] = inn.town
		Action.STAND:
			if not seats.erase(id):
				return "Already standing."
			seat_towns.erase(id)
		Action.ONE, Action.ROUND:
			if seats.has(id) or not inn.at_bar(point):
				return "Come up to the bar."
			var everyone := action == Action.ROUND
			var why := unavailable(id, everyone)
			if not why.is_empty():
				return why
			# One atomic purchase. Reserve one coaster per guest before
			# accepting the next request, even during the first pour.
			coins[id] -= price(everyone)
			for guest: int in coins:
				if everyone or guest == id:
					line.append(guest)
					mugs[guest] = Mug.ORDERED
					mug_towns[guest] = inn.town
		Action.TAKE:
			if mug(id) != Mug.SERVED or mug_towns[id] != inn.town or seats.has(id) or not inn.can_take(point, coasters[id]):
				return "Move closer to your tankard."
			mugs[id] = Mug.HELD
		Action.DRINK:
			if mug(id) != Mug.HELD:
				return "Collect your ale first."
			mugs[id] = Mug.DRINKING
			_drinking[id] = 0.0
		_:
			return "Unknown request."
	return ""


func advance(delta: float) -> bool:
	var changed := false
	if not line.is_empty():
		_pour += delta
		if _pour >= Keeper.SERVED:
			mugs[line.pop_front()] = Mug.SERVED
			_pour = 0.0
			changed = true
	for id: int in _drinking.keys():
		_drinking[id] += delta
		if _drinking[id] >= Pose.SIP_TIME:
			_drinking.erase(id)
			mugs.erase(id)
			mug_towns.erase(id)
			changed = true
	return changed


# Only the host advances timers. Include elapsed time so a replacement can
# finish an order or a drink without another purchase or an endless wait.
func snapshot() -> Dictionary:
	return {"coins": coins, "seats": seats, "mugs": mugs, "coasters": coasters,
			"seat_towns": seat_towns, "mug_towns": mug_towns, "doors": doors,
			"line": line, "pour": _pour, "drinking": _drinking}


func read(state: Dictionary) -> void:
	coins.assign(state.coins)
	seats.assign(state.seats)
	seat_towns.assign(state.get("seat_towns", {}))
	mug_towns.assign(state.get("mug_towns", {}))
	doors.assign(state.get("doors", {}))
	mugs.assign(state.mugs)
	for id in seats:
		seat_towns.get_or_add(id, "highhaven")
	for id in mugs:
		mug_towns.get_or_add(id, "highhaven")
	coasters.assign(state.coasters)
	line.assign(state.line)
	_pour = state.pour
	_drinking.assign(state.drinking)


func restore(state: Dictionary, ids: Dictionary) -> void:
	read(state)
	for id in coins.keys():
		if not ids.has(id):
			remove(id)
	for table: Dictionary in [coins, seats, mugs, coasters, _drinking, seat_towns, mug_towns]:
		var before := table.duplicate()
		table.clear()
		for id: int in before:
			table[ids[id]] = before[id]
	for i in line.size():
		line[i] = ids[line[i]]
