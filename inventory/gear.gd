extends RefCounted
## Stable IDs identify the unique personal starter items in saves and on the wire.

const ITEMS := {
	"Hat": 1, "Cape": 2, "Shirt": 4, "Gloves": 8, "Pants": 16, "Shoes": 32,
	"Sword": 64, "Mace": 128, "Dagger": 256, "Axe": 512, "Greatsword": 1024,
	"Greataxe": 2048, "Staff": 4096, "Shield": 8192, "SecondDagger": 16384,
	"Robes": 32768, "IronChain": 65536, "IronScale": 131072, "Oriental": 262144,
	"IronPlate": 524288, "SteelPlate": 1048576,
}
const SHIELD_PARTNERS := ITEMS.Sword | ITEMS.Mace | ITEMS.Axe
const HEAVY := ITEMS.Greatsword | ITEMS.Greataxe
const PRIMARY := SHIELD_PARTNERS | HEAVY | ITEMS.Dagger | ITEMS.Staff
const SECONDARY := ITEMS.Shield | ITEMS.SecondDagger
const WEAPONS := PRIMARY | SECONDARY
# Keep the original shirt ID so equipped leather survives save upgrades.
const ARMOR := {
	"Robes": {"name": "Robes", "tier": "Light", "rating": 10},
	"Shirt": {"name": "Leather", "tier": "Light", "rating": 15},
	"IronChain": {"name": "Iron chain mail", "tier": "Medium", "rating": 20},
	"IronScale": {"name": "Iron scale mail", "tier": "Medium", "rating": 25},
	"Oriental": {"name": "Oriental (samurai)", "tier": "Heavy", "rating": 30},
	"IronPlate": {"name": "Iron plate", "tier": "Heavy", "rating": 35},
	"SteelPlate": {"name": "Steel plate", "tier": "Heavy", "rating": 40},
}
const CHEST := ITEMS.Shirt | ITEMS.Robes | ITEMS.IronChain | ITEMS.IronScale \
		| ITEMS.Oriental | ITEMS.IronPlate | ITEMS.SteelPlate
const CLOTHES := ITEMS.Hat | ITEMS.Cape | ITEMS.Shirt | ITEMS.Gloves | ITEMS.Pants | ITEMS.Shoes
const ALL := CLOTHES | WEAPONS | CHEST
const GRID := Vector2i(12, 12)
const SLOTS := {
	"Hat": "Head", "Shirt": "Chest", "Cape": "Back", "Gloves": "Gloves",
	"Pants": "Pants", "Shoes": "Shoes", "Sword": "Weapon", "Mace": "Weapon", "Dagger": "Weapon",
	"Axe": "Weapon", "Greataxe": "Two hands", "Greatsword": "Two hands", "Staff": "Weapon",
	"Shield": "Off hand", "SecondDagger": "Off hand",
	"Robes": "Chest + legs", "IronChain": "Chest", "IronScale": "Chest",
	"Oriental": "Chest", "IronPlate": "Chest", "SteelPlate": "Chest",
}
# Place tall items first to leave contiguous space for the smaller pieces.
const PACK_ORDER := ["Robes", "Shirt", "IronChain", "IronScale", "Oriental", "IronPlate", "SteelPlate",
	"Pants", "Cape", "Sword", "Mace", "Dagger", "Axe", "Greatsword",
	"Greataxe", "Staff", "Shield", "SecondDagger", "Hat", "Gloves", "Shoes"]
const COVERED := {"Shirt": "Body", "Pants": "Legs", "Shoes": "Feet", "Gloves": "Hands"}

const Slots := preload("res://characters/slots.gd")
const REACH := 2.0
const EDGE := 49.5

var place_drop: Callable
var worn := 0
var ground: Dictionary[String, Vector3] = {}
var cells: Dictionary[String, Vector2i] = {}
var _path := ""


func _init(character: Dictionary, travel := false) -> void:
	var saved := {}
	if character.has("slot"):
		_path = Slots.slot_path(character.slot).path_join("inventory.json")
		var file := FileAccess.open(_path, FileAccess.READ)
		if file:
			var data = JSON.parse_string(file.get_as_text())
			if data is Dictionary:
				saved = data
	if travel:
		_path = ""
	# Legacy saves contain only worn flags and ground positions.
	var layout = saved.get("cells", {})
	for item in ITEMS:
		var value = saved.get(item)
		if value is String and value == "worn":
			if valid_loadout(worn | ITEMS[item]):
				worn |= ITEMS[item]
		elif not travel and value is Array and value.size() == 2 and _valid(value[0]) and _valid(value[1]):
			ground[item] = Vector3(value[0], 0, value[1])
		elif layout is Dictionary:
			var point = layout.get(item)
			if point is Array and point.size() == 2 and _valid(point[0]) and _valid(point[1]) \
					and point[0] == floor(point[0]) and point[1] == floor(point[1]):
				var cell := Vector2i(point[0], point[1])
				if fits(item, cell):
					cells[item] = cell
	_fill_bag()


static func armor_rating(mask: int) -> int:
	var chest := mask & CHEST
	return ARMOR[ITEMS.find_key(chest)].rating if chest else 0


static func item_name(item: String) -> String:
	if ARMOR.has(item):
		return ARMOR[item].name
	if ITEMS[item] & WEAPONS:
		return {"Sword": "Arming sword", "Mace": "Flanged mace", "Axe": "Bearded axe",
				"Shield": "Heater shield", "SecondDagger": "Off-hand dagger"}.get(item, item)
	return "Brown " + item.to_lower()


static func footprint(item: String) -> Vector2i:
	return Vector2i(2, 2) if item in ["Hat", "Gloves", "Shoes"] else Vector2i(2, 3)


func fits(item: String, cell: Vector2i, layout := cells) -> bool:
	if not ITEMS.has(item):
		return false
	var area := Rect2i(cell, footprint(item))
	if not Rect2i(Vector2i.ZERO, GRID).encloses(area):
		return false
	for other in layout:
		if other != item and area.intersects(Rect2i(layout[other], footprint(other))):
			return false
	return true


func _free_cell(item: String, layout := cells) -> Vector2i:
	for y in GRID.y:
		for x in GRID.x:
			if fits(item, Vector2i(x, y), layout):
				return Vector2i(x, y)
	return -Vector2i.ONE


func _fill_bag() -> void:
	for item in PACK_ORDER:
		if worn & ITEMS[item] or ground.has(item) or cells.has(item):
			continue
		var cell := _free_cell(item)
		if cell.x < 0:
			# Recover a corrupted or fragmented layout by packing the starter kit afresh.
			cells.clear()
			for piece in PACK_ORDER:
				if not (worn & ITEMS[piece]) and not ground.has(piece):
					cells[piece] = _free_cell(piece)
			return
		cells[item] = cell


func recover_drops() -> void:
	ground.clear()
	_fill_bag()


func move_to_bag(item: String, cell: Vector2i) -> bool:
	if ground.has(item) or not fits(item, cell):
		return false
	var next := cells.duplicate()
	next[item] = cell
	return _commit(worn & ~ITEMS[item], ground, next)


func _valid(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(value) and absf(value) <= EDGE


static func valid_weapon(bit: int) -> bool:
	return bit == 0 or (bit & PRIMARY and ITEMS.values().has(bit))


static func main_hand(mask: int) -> int:
	# A staff is a primary weapon on its own and moves left beside a sword.
	return ITEMS.Sword if mask & ITEMS.Sword else mask & PRIMARY


static func off_hand(mask: int) -> int:
	return mask & WEAPONS & ~main_hand(mask)


static func valid_armor(mask: int) -> bool:
	var chest := mask & CHEST
	if chest & (chest - 1):  # More than one chest item.
		return false
	return not (mask & ITEMS.Robes and mask & ITEMS.Pants)


static func valid_loadout(mask: int) -> bool:
	if not valid_armor(mask):
		return false
	var main := main_hand(mask)
	if not valid_weapon(main):
		return false
	match off_hand(mask):
		0: return true
		ITEMS.Shield: return bool(main & SHIELD_PARTNERS)
		ITEMS.SecondDagger: return main == ITEMS.Dagger
		ITEMS.Staff: return main == ITEMS.Sword
	return false


func toggle(item: String) -> bool:
	if not ITEMS.has(item) or ground.has(item):
		return false
	var bit: int = ITEMS[item]
	if worn & bit:
		return move_to_bag(item, _free_cell(item))
	var next := cells.duplicate()
	next.erase(item)
	var equipped := worn | bit
	if bit == ITEMS.Pants and worn & ITEMS.Robes:
		return false
	if bit & CHEST:
		equipped = (worn & ~CHEST) | bit
		if worn & CHEST:
			next[ITEMS.find_key(worn & CHEST)] = cells[item]
		if bit == ITEMS.Robes and worn & ITEMS.Pants:
			var free := _free_cell("Pants", next)
			if free.x < 0:
				return false
			next.Pants = free
			equipped &= ~ITEMS.Pants
	elif not valid_loadout(equipped):
		var main := main_hand(worn)
		var off := off_hand(worn)
		if bit & SECONDARY or (bit == ITEMS.Staff and main == ITEMS.Sword):
			equipped = (worn & ~WEAPONS) | main | bit
			if not valid_loadout(equipped):
				return false
		else:
			equipped = (worn & ~WEAPONS) | bit
			if valid_loadout(bit | off):
				equipped |= off
		# Exchange in place even in a fragmented bag. A displaced off-hand
		# item also needs a free rectangle before the transaction can succeed.
		for old in [main, off]:
			if old and not old & equipped:
				next[ITEMS.find_key(old)] = cells[item]
				break
	return _commit(equipped, ground, next)


func drop(item: String, origin: Vector3, heading: float) -> bool:
	if not ITEMS.has(item) or ground.has(item) or not origin.is_finite() or not is_finite(heading):
		return false
	var next := ground.duplicate()
	# Fan bundles out around the player and keep every drop on the test plane.
	for radius in [1.27, 0.91, 1.63, 1.99, 0.55]:
		for step in range(-12, 60):
			var point: Vector3 = origin + Vector3.FORWARD.rotated(Vector3.UP, heading + step * PI / 36) * radius
			if place_drop.is_valid():
				point = place_drop.call(point)
				if not point.is_finite():
					continue
			else:
				point = point.clamp(Vector3(-EDGE, 0, -EDGE), Vector3(EDGE, 0, EDGE))
			if ground.values().any(func(other): return point.distance_to(other) < 0.34):
				continue
			next[item] = point
			var layout := cells.duplicate()
			layout.erase(item)
			return _commit(worn & ~ITEMS[item], next, layout)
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
	var cell := _free_cell(item)
	if cell.x < 0:
		return false
	var layout := cells.duplicate()
	layout[item] = cell
	return _commit(worn, next, layout)


func _commit(mask: int, drops: Dictionary[String, Vector3],
		layout: Dictionary[String, Vector2i]) -> bool:
	# Removing a partner can leave an orphaned shield or second dagger.
	if not valid_loadout(mask):
		mask &= ~SECONDARY
	for old in [main_hand(worn), off_hand(worn)]:
		if old == 0 or old & mask:
			continue
		var item: String = ITEMS.find_key(old)
		if layout.has(item) or drops.has(item):
			continue
		var free := _free_cell(item, layout)
		if free.x < 0:
			return false
		layout[item] = free
	if not _path.is_empty():
		var data := {"cells": {}}
		for item in ITEMS:
			if drops.has(item):
				data[item] = [drops[item].x, drops[item].z]
			elif mask & ITEMS[item]:
				data[item] = "worn"
		for item in layout:
			data.cells[item] = [layout[item].x, layout[item].y]
		if Slots.write_json(_path, data) != OK:
			return false
	worn = mask
	ground = drops
	cells = layout
	return true
