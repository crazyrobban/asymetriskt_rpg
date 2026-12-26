extends RefCounted
## Stable IDs identify the unique personal starter items in saves and on the wire.

const ITEMS := {"Hat": 1, "Cape": 2, "Shirt": 4, "Gloves": 8, "Pants": 16, "Shoes": 32, "Sword": 64, "Mace": 128, "Dagger": 256}
const WEAPONS := ITEMS.Sword | ITEMS.Mace | ITEMS.Dagger
const ALL := 63 | WEAPONS
const COVERED := {"Shirt": "Body", "Pants": "Legs", "Shoes": "Feet", "Gloves": "Hands"}

const Slots := preload("res://characters/slots.gd")
const REACH := 2.0
const EDGE := 49.5

var place_drop: Callable
var worn := 0
var ground: Dictionary[String, Vector3] = {}
var _path := ""


func _init(character: Dictionary) -> void:
	# F6 runs without a character slot. Its kit lasts for the level.
	if not character.has("slot"):
		return
	_path = Slots.slot_path(character.slot).path_join("inventory.json")
	var file := FileAccess.open(_path, FileAccess.READ)
	if not file:
		return
	var json := JSON.new()
	if json.parse(file.get_as_text()) != OK or not json.data is Dictionary:
		return
	# A single entry per ID means gear is either worn, on the ground, or in the bag.
	for item in ITEMS:
		var value: Variant = json.data.get(item)
		if value is String and value == "worn":
			if not (ITEMS[item] & WEAPONS and worn & WEAPONS):
				worn |= ITEMS[item]
		elif value is Array and value.size() == 2 and _valid(value[0]) and _valid(value[1]):
			ground[item] = Vector3(value[0], 0, value[1])


func _valid(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(value) and absf(value) <= EDGE


static func valid_weapon(bit: int) -> bool:
	return bit in [0, ITEMS.Sword, ITEMS.Mace, ITEMS.Dagger]


func toggle(item: String) -> bool:
	if not ITEMS.has(item) or ground.has(item):
		return false
	var bit: int = ITEMS[item]
	var next := worn ^ bit
	if bit & WEAPONS and next & bit:
		next = (worn & ~WEAPONS) | bit
	return _commit(next, ground)


func drop(item: String, origin: Vector3, heading: float) -> bool:
	if not ITEMS.has(item) or ground.has(item) or not origin.is_finite() or not is_finite(heading):
		return false
	var next := ground.duplicate()
	# Fan bundles out around the player and keep every drop on the test plane.
	for radius in [1.25, 0.62, 1.8, 1.98, 0.93]:
		for step in range(-4, 20):
			var point: Vector3 = origin + Vector3.FORWARD.rotated(Vector3.UP, heading + step * PI / 12) * radius
			if place_drop.is_valid():
				point = place_drop.call(point)
				if not point.is_finite():
					continue
			else:
				point = point.clamp(Vector3(-EDGE, 0, -EDGE), Vector3(EDGE, 0, EDGE))
			if ground.values().any(func(other): return point.distance_to(other) < 0.48):
				continue
			next[item] = point
			return _commit(worn & ~ITEMS[item], next)
	return false


func nearest(origin: Vector3) -> String:
	var distance := REACH
	var result := ""
	for item in ground:
		var separation := origin.distance_to(ground[item])
		if separation <= distance:
			distance = separation
			result = item
	return result


func pickup(item: String, origin: Vector3) -> bool:
	if not ground.has(item) or origin.distance_to(ground[item]) > REACH:
		return false
	var next := ground.duplicate()
	next.erase(item)
	return _commit(worn, next)


func _commit(mask: int, drops: Dictionary[String, Vector3]) -> bool:
	if not _path.is_empty():
		var data := {}
		for item in ITEMS:
			if drops.has(item):
				data[item] = [drops[item].x, drops[item].z]
			elif mask & ITEMS[item]:
				data[item] = "worn"
		if Slots.write_json(_path, data) != OK:
			return false
	worn = mask
	ground = drops
	return true
