extends RefCounted
## Saves always use item names. The network carries one integer loadout.
## Keep the original clothes, weapons and early sets as single flags. Each
## later piece has two bits in its own slot. This fits 15 more styles per
## slot without overlapping weapons. Combining two different pieces in
## one slot always gives three or four bits, which valid_armor rejects.

const Tailoring := preload("res://inventory/tailoring.gd")

const HEAD := 30
const HANDS := 36
# Bits 42 and 43 remain the round shield and the torch.
const LEGS := 44
const FEET := 50
const CHEST := 56

const ITEMS := {
	"Hat": 1, "Cape": 2, "Shirt": 4, "Gloves": 8, "Pants": 16, "Shoes": 32,
	"Sword": 64, "Mace": 128, "Dagger": 256, "Axe": 512, "Greatsword": 1024,
	"Greataxe": 2048, "Staff": 4096, "Shield": 8192, "SecondDagger": 16384,
	"Robes": 32768, "IronChain": 65536, "IronScale": 131072, "Oriental": 262144,
	"IronPlate": 524288, "SteelPlate": 1048576,
	"LeatherHelm": 1 << 21,
	"ChainHelm": 1 << 22, "ChainGloves": 1 << 23, "ChainPants": 1 << 24, "ChainBoots": 1 << 25,
	"ScaleHelm": 1 << 26, "ScaleGloves": 1 << 27, "ScalePants": 1 << 28, "ScaleBoots": 1 << 29,
	"RoundShield": 1 << 42, "Torch": 1 << 43,
	"OrientalHelm": 3 << HEAD, "OrientalGloves": 3 << HANDS,
	"OrientalPants": 3 << LEGS, "OrientalBoots": 3 << FEET,
	"IronHelm": 5 << HEAD, "IronGloves": 5 << HANDS,
	"IronPants": 5 << LEGS, "IronBoots": 5 << FEET,
	"SteelHelm": 6 << HEAD, "SteelGloves": 6 << HANDS,
	"SteelPants": 6 << LEGS, "SteelBoots": 6 << FEET,
	"KettleHelm": 9 << HEAD, "Brigandine": 9 << CHEST, "HalfVambraces": 9 << HANDS,
	"BrigandinePants": 9 << LEGS, "BrigandineBoots": 9 << FEET,
	"CutthroatHood": 10 << HEAD, "Cutthroat": 10 << CHEST, "CutthroatGloves": 10 << HANDS,
	"CutthroatPants": 10 << LEGS, "CutthroatBoots": 10 << FEET,
	"NightjarHood": 12 << HEAD, "Nightjar": 12 << CHEST, "NightjarGloves": 12 << HANDS,
	"NightjarPants": 12 << LEGS, "NightjarBoots": 12 << FEET,
	"CelestialHelm": 17 << HEAD, "Celestial": 17 << CHEST, "CelestialGloves": 17 << HANDS,
	"CelestialPants": 17 << LEGS, "CelestialBoots": 17 << FEET,
	"InfernalHelm": 18 << HEAD, "Infernal": 18 << CHEST, "InfernalGloves": 18 << HANDS,
	"InfernalPants": 18 << LEGS, "InfernalBoots": 18 << FEET,
	"DeathHelm": 20 << HEAD, "Death": 20 << CHEST, "DeathGloves": 20 << HANDS,
	"DeathPants": 20 << LEGS, "DeathBoots": 20 << FEET,
	"FireboltStaff": 1 << 62,
}
const SHIELD_PARTNERS := ITEMS.Sword | ITEMS.Mace | ITEMS.Axe
const HEAVY := ITEMS.Greatsword | ITEMS.Greataxe
const STAVES := ITEMS.Staff | ITEMS.FireboltStaff
const PRIMARY := SHIELD_PARTNERS | HEAVY | ITEMS.Dagger | STAVES
const DAGGER_DAMAGE := {"piercing": 12, "slashing": 3, "blunt": 0}
const WEAPON_DAMAGE := {
	ITEMS.Sword: {"piercing": 4, "slashing": 6, "blunt": 0},
	ITEMS.Mace: {"piercing": 0, "slashing": 0, "blunt": 12},
	ITEMS.Dagger: DAGGER_DAMAGE,
	ITEMS.SecondDagger: DAGGER_DAMAGE,
	ITEMS.Axe: {"piercing": 0, "slashing": 8, "blunt": 2},
	ITEMS.Greatsword: {"piercing": 2, "slashing": 7, "blunt": 1},
	ITEMS.Greataxe: {"piercing": 0, "slashing": 7, "blunt": 3},
	ITEMS.Staff: {"piercing": 0, "slashing": 0, "blunt": 10},
	ITEMS.FireboltStaff: {"piercing": 0, "slashing": 0, "blunt": 10},
}
const MAX_DURABILITY := 100
const LEGACY_SHIELD_MAX := {"RoundShield": 60, "Shield": 120}
const SHIELDS := ITEMS.Shield | ITEMS.RoundShield
const SHIELD_STATS := {
	"RoundShield": {"name": "Wooden round shield", "rating": 90},
	"Shield": {"name": "Metal heater shield", "rating": 98},
}
const SECONDARY := SHIELDS | ITEMS.SecondDagger | ITEMS.Torch
const WEAPONS := PRIMARY | SECONDARY
# Keep the original piece IDs stable across saves and multiplayer loadouts.
const SETS := {
	"Shirt": ["LeatherHelm", "Shirt", "Gloves", "Pants", "Shoes"],
	"Cutthroat": ["CutthroatHood", "Cutthroat", "CutthroatGloves", "CutthroatPants", "CutthroatBoots"],
	"IronChain": ["ChainHelm", "IronChain", "ChainGloves", "ChainPants", "ChainBoots"],
	"IronScale": ["ScaleHelm", "IronScale", "ScaleGloves", "ScalePants", "ScaleBoots"],
	"Brigandine": ["KettleHelm", "Brigandine", "HalfVambraces", "BrigandinePants", "BrigandineBoots"],
	"Oriental": ["OrientalHelm", "Oriental", "OrientalGloves", "OrientalPants", "OrientalBoots"],
	"IronPlate": ["IronHelm", "IronPlate", "IronGloves", "IronPants", "IronBoots"],
	"SteelPlate": ["SteelHelm", "SteelPlate", "SteelGloves", "SteelPants", "SteelBoots"],
	"Nightjar": ["NightjarHood", "Nightjar", "NightjarGloves", "NightjarPants", "NightjarBoots"],
	"Celestial": ["CelestialHelm", "Celestial", "CelestialGloves", "CelestialPants", "CelestialBoots"],
	"Infernal": ["InfernalHelm", "Infernal", "InfernalGloves", "InfernalPants", "InfernalBoots"],
	"Death": ["DeathHelm", "Death", "DeathGloves", "DeathPants", "DeathBoots"],
}
const PIECES := ["Hat", "Shirt", "Gloves", "Pants", "Shoes"]
const PROFILES := {
	"Shirt": {"name": "Leather", "tier": "Light", "ratings": [2, 15, 2, 4, 2]},
	"Cutthroat": {"name": "Cutthroat", "tier": "Light", "ratings": [2, 11, 2, 3, 2],
		"pieces": ["Cutthroat hood", "Cutthroat jack", "Cutthroat wraps", "Cutthroat breeches", "Soft-soled boots"]},
	"IronChain": {"name": "Iron chain mail", "tier": "Medium", "ratings": [3, 20, 3, 6, 3]},
	"IronScale": {"name": "Iron scale mail", "tier": "Medium", "ratings": [4, 25, 4, 8, 4]},
	"Brigandine": {"name": "Brigandine", "tier": "Medium", "ratings": [4, 22, 4, 7, 3],
		"pieces": ["Kettle helm", "Brigandine", "Steel half-vambraces", "Brigandine tassets", "Half-greaves"]},
	"Oriental": {"name": "Oriental (samurai)", "tier": "Heavy", "ratings": [5, 30, 5, 10, 5]},
	"IronPlate": {"name": "Iron plate", "tier": "Heavy", "ratings": [6, 35, 6, 12, 6]},
	"SteelPlate": {"name": "Steel plate", "tier": "Heavy", "ratings": [7, 40, 7, 14, 7]},
	"Nightjar": {"name": "Nightjar", "tier": "Light", "ratings": [3, 12, 2, 4, 2],
		"pieces": ["Nightjar cowl", "Nightjar doublet", "Nightjar bracers", "Nightjar breeches", "Nightjar boots"]},
	"Celestial": {"name": "Celestial", "tier": "Heavy", "ratings": [8, 40, 7, 15, 8],
		"pieces": ["Celestial sallet", "Celestial cuirass", "Celestial gauntlets", "Celestial cuisses", "Celestial greaves"]},
	"Infernal": {"name": "Infernal", "tier": "Heavy", "ratings": [7, 42, 8, 14, 7],
		"pieces": ["Infernal helm", "Infernal harness", "Infernal fists", "Infernal tassets", "Infernal sabatons"]},
	"Death": {"name": "Death", "tier": "Heavy", "ratings": [8, 39, 8, 14, 9],
		"pieces": ["Death mask", "Death cuirass", "Death gauntlets", "Death cuisses", "Death greaves"]},
}
const RELICS := ["Celestial", "Infernal", "Death"]
const RELIC_ITEMS := SETS.Celestial + SETS.Infernal + SETS.Death
# One face on a 500-sided roll for each family, with no duplicate pieces.
const RELIC_ODDS := 500
const STARTER := ["Sword", "Dagger", "Staff", "FireboltStaff", "Shirt", "Pants", "Cape", "Hat", "Gloves", "Shoes", "Torch"]
static var STARTER_COUNT := STARTER.size()
const CLOTHES := ITEMS.Hat | ITEMS.Cape | ITEMS.Shirt | ITEMS.Gloves | ITEMS.Pants | ITEMS.Shoes
const GRID := Vector2i(9, 8)
const SLOTS := {
	"Hat": "Head", "Shirt": "Chest", "Cape": "Back", "Gloves": "Hands",
	"Pants": "Legs", "Shoes": "Feet", "Sword": "Weapon", "Mace": "Weapon", "Dagger": "Weapon",
	"Axe": "Weapon", "Greataxe": "Two hands", "Greatsword": "Two hands", "Staff": "Weapon", "FireboltStaff": "Two hands",
	"Shield": "Off hand", "RoundShield": "Off hand", "SecondDagger": "Off hand", "Torch": "Off hand",
}
static var BY_ID := _lookup()
static var ARMOR := _catalog()
static var SLOT_MASKS := _slot_masks()
static var ALL: int = WEAPONS | CLOTHES | SLOT_MASKS.Hat | SLOT_MASKS.Shirt | SLOT_MASKS.Gloves \
		| SLOT_MASKS.Pants | SLOT_MASKS.Shoes
const EXTRAS := ["Hat", "Cape", "Sword", "Mace", "Axe", "Dagger", "SecondDagger",
	"Greatsword", "Greataxe", "Staff", "Torch", "Shield", "RoundShield", "FireboltStaff"]
static var PACK_ORDER := ARMOR.keys() + EXTRAS
const COVERED := {"Shirt": "Body", "Pants": "Legs", "Shoes": "Feet", "Gloves": "Hands"}

const Slots := preload("res://characters/slots.gd")
const REACH := 2.0
const BUNDLE_GAP := .24
# Allow 125 mm for a 120 mm pouch on the practice floor. The eighth
# metre is also exact in Vector3 and JSON, including right at the edge.
const EDGE := 50.0 - .125

var place_drop: Callable
var relics: Array[String] = []
# Rare pieces from the debug chest are loans. They never unlock the
# permanent collection or interfere with a genuine random drop.
var loans: Array[String] = []
# North Road uses a temporary copy of the kit. Each spare is another
# unworn piece in its matching stack, never a change to the character save.
var spares: Dictionary[String, int] = {}
var worn := 0
var cape_length := Tailoring.MEDIUM
var hide_helmet := false
var _display_path := ""
var dyes: Dictionary[String, int] = {}
var durability: Dictionary[String, int] = {}
var ground: Dictionary[String, Vector3] = {}
var cells: Dictionary[String, Vector2i] = {}
var _path := ""


func _init(character: Dictionary, travel := false) -> void:
	var saved := {}
	if character.has("slot"):
		# A North Road travel kit is temporary. Keep the display preference
		# with the character without writing the kit back to inventory.json.
		var folder := Slots.slot_path(character.slot)
		_display_path = folder.path_join("wardrobe.json")
		var display := FileAccess.open(_display_path, FileAccess.READ)
		if display:
			var json := JSON.new()
			if json.parse(display.get_as_text()) == OK and json.data is Dictionary:
				hide_helmet = json.data.get("hide_helmet") is bool and json.data.hide_helmet
		_path = folder.path_join("inventory.json")
		var file := FileAccess.open(_path, FileAccess.READ)
		if file:
			var data = JSON.parse_string(file.get_as_text())
			if data is Dictionary:
				saved = data
	if travel:
		_path = ""
	var finds = saved.get("relics", [])
	if finds is Array:
		for piece in finds:
			if piece is String and piece in RELIC_ITEMS and piece not in relics:
				relics.append(piece)
	cape_length = _index(saved.get("cape_length"), Tailoring.LENGTHS.size())
	var colors = saved.get("dyes")
	if colors is Dictionary:
		for item in colors:
			if owns(item) and can_dye(item):
				var color := _index(colors[item], Tailoring.DYES.size())
				if color:
					dyes[item] = color
	var condition = saved.get("durability", {})
	var layout = saved.get("cells", {})
	var compact: bool = saved.get("compact_pack", false) == true
	var restore: Array[String] = []
	for item in ITEMS:
		durability[item] = MAX_DURABILITY
		if not owns(item):
			continue
		var remaining = condition.get(item) if condition is Dictionary else null
		if (remaining is int or remaining is float) and is_finite(remaining):
			# RPG-102 saved shield points without recording the old maximum.
			var maximum: int = MAX_DURABILITY
			if not saved.has("durability_max"):
				maximum = LEGACY_SHIELD_MAX.get(item, MAX_DURABILITY)
			durability[item] = roundi(clampf(remaining, 0, maximum) * MAX_DURABILITY / maximum)
		var value = saved.get(item)
		if value is String and value == "worn":
			if valid_loadout(worn | ITEMS[item]):
				worn |= ITEMS[item]
			else:
				restore.append(item)
		elif value is Array and value.size() == 2 and _valid(value[0]) and _valid(value[1]):
			if travel:
				restore.append(item)
			else:
				ground[item] = Vector3(value[0], 0, value[1])
		elif layout is Dictionary:
			var point = layout.get(item)
			if point is Array and point.size() == 2 and _valid(point[0]) and _valid(point[1]) \
					and point[0] == floor(point[0]) and point[1] == floor(point[1]):
				var cell := Vector2i(point[0], point[1])
				if fits(item, cell):
					cells[item] = cell
				else:
					restore.append(item)
	# Keep legal coordinates from legacy saves. Overflow remains accessible
	# in the personal chest with its original dye, condition and unlocks.
	if not compact:
		_pack(STARTER)
		_pack(relics)
	_pack(restore)


static func _index(value: Variant, count: int) -> int:
	if (value is float or value is int) and value >= 0 and value < count and value == floor(value):
		return int(value)
	return 0


func owns(item: String) -> bool:
	return ITEMS.has(item) and (item not in RELIC_ITEMS or item in relics or item in loans)


# Only choose unclaimed armor from the family we rolled. A completed
# family never increases the odds of finding a different one.
func roll_relic(rng: RandomNumberGenerator) -> String:
	var face := rng.randi_range(0, RELIC_ODDS - 1)
	if face >= RELICS.size():
		return ""
	var choices: Array = SETS[RELICS[face]].duplicate()
	for item in relics:
		choices.erase(item)
	return choices[rng.randi_range(0, choices.size() - 1)] if not choices.is_empty() else ""


# Use the same clear, reachable floor positions as normal drops. Record
# the find and its condition in the same transaction as the pouch.
func discover(item: String, origin: Vector3, condition: int) -> bool:
	if item not in RELIC_ITEMS or item in relics or not origin.is_finite():
		return false
	# An actual drop replaces its temporary counterpart in place.
	if item in loans:
		var old := durability[item]
		relics.append(item)
		durability[item] = clampi(condition, 0, MAX_DURABILITY)
		if _commit(worn, ground, cells):
			loans.erase(item)
			return true
		durability[item] = old
		relics.erase(item)
		return false
	var point := _drop_point(origin, 0)
	if not point.is_finite():
		return false
	var drops := ground.duplicate()
	drops[item] = point
	relics.append(item)
	durability[item] = clampi(condition, 0, MAX_DURABILITY)
	if _commit(worn, drops, cells):
		return true
	relics.erase(item)
	durability[item] = MAX_DURABILITY
	return false


static func can_dye(item: String) -> bool:
	return ARMOR.has(item) or item in ["Hat", "Cape"]


static func garment(mask: int, place: String) -> String:
	var id := mask & (ITEMS.Cape if place == "Cape" else int(SLOT_MASKS[place]))
	return BY_ID.get(id, "")


func set_helmet_hidden(hidden: bool) -> bool:
	if not _display_path.is_empty() and Slots.write_json(_display_path, {"hide_helmet": hidden}) != OK:
		return false
	hide_helmet = hidden
	return true


# A preview can change any number of dyes without touching the actual outfit.
func tailoring(mask: int, changes := {}, length := -1, mend := false) -> int:
	var packet := Tailoring.HIDE_HELMET if hide_helmet and mask & SLOT_MASKS.Hat else 0
	for place: String in Tailoring.SHIFTS:
		var item := garment(mask, place)
		if item.is_empty():
			continue
		var dye: int = changes.get(item, dyes.get(item, 0))
		var points := MAX_DURABILITY if mend else durability[item]
		packet |= Tailoring.finish(dye, points) << Tailoring.SHIFTS[place]
	if mask & ITEMS.Cape:
		packet |= (cape_length if length < 0 else length) << Tailoring.LENGTH_SHIFT
	return packet


func needs_mending() -> bool:
	for item in durability:
		if durability[item] < MAX_DURABILITY and _can_mend(item):
			return true
	return false


func _can_mend(item: String) -> bool:
	return can_dye(item) and owns(item) and not ground.has(item)


func tailor(changes: Dictionary, length: int, mend := false) -> bool:
	if length < 0 or length >= Tailoring.LENGTHS.size():
		return false
	var next := dyes.duplicate()
	for item in changes:
		var color = changes[item]
		if not item is String or not _can_mend(item) or not color is int \
				or color < 0 or color >= Tailoring.DYES.size():
			return false
		if color:
			next[item] = color
		else:
			next.erase(item)
	var old := dyes
	var previous := cape_length
	var old_wear := durability
	if mend:
		durability = durability.duplicate()
		for item in durability:
			if _can_mend(item):
				durability[item] = MAX_DURABILITY
	dyes = next
	cape_length = length
	if _commit(worn, ground, cells):
		return true
	dyes = old
	cape_length = previous
	durability = old_wear
	return false


# A shield can absorb a blow without the wearer's clothes taking damage.
# Save both costs together. Keep the wear in memory if a write fails.
func wear_from_hit(shield: String, hurt: bool) -> bool:
	var changed := false
	if SHIELD_STATS.has(shield) and durability[shield] > 0:
		durability[shield] -= 1
		changed = true
	if hurt:
		for place: String in Tailoring.SHIFTS:
			var item := garment(worn, place)
			if item and durability[item] > 0:
				durability[item] -= 1
				if durability[item] == 0 and spares.get(item, 0) > 0:
					spares[item] -= 1
					durability[item] = MAX_DURABILITY
				changed = true
	if changed and not _commit(worn, ground, cells):
		push_warning("Could not save equipment wear.")
	return changed


static func _lookup() -> Dictionary[int, String]:
	var names: Dictionary[int, String] = {}
	for item in ITEMS:
		names[ITEMS[item]] = item
	return names


static func equipped(mask: int, piece: int) -> bool:
	return piece != 0 and (mask & piece) == piece


func wearing(item: String) -> bool:
	return equipped(worn, ITEMS[item])


func _without(item: String) -> int:
	# A bagged pair of boots may share one bit with the pair in use.
	return worn & ~ITEMS[item] if wearing(item) else worn


static func _catalog() -> Dictionary:
	var entries := {}
	for style in SETS:
		var profile: Dictionary = PROFILES[style]
		var handwear := "gloves" if style == "Shirt" else "gauntlets"
		var names := ["helmet", "", handwear, "pants", "boots"]
		for i in PIECES.size():
			var piece: String = PIECES[i]
			var title: String = profile.name if names[i].is_empty() else profile.name + " " + names[i]
			if profile.has("pieces"):
				title = profile.pieces[i]
			entries[SETS[style][i]] = {"name": title, "tier": profile.tier, "rating": profile.ratings[i],
					"style": style, "slot": piece}
	entries.Robes = {"name": "Robes", "tier": "Light", "rating": 10, "style": "Robes",
			"slot": "Shirt"}
	return entries


static func _slot_masks() -> Dictionary:
	var masks := {"Hat": ITEMS.Hat, "Shirt": 0, "Gloves": 0, "Pants": 0, "Shoes": 0}
	for item in ARMOR:
		masks[ARMOR[item].slot] |= ITEMS[item]
	return masks


static func slot(item: String) -> String:
	return ARMOR[item].slot if ARMOR.has(item) else item


static func piece_rating(item: String, grade: int) -> int:
	var full: int = ARMOR[item].rating
	if grade != Tailoring.DAMAGED:
		return full
	return maxi(0, full - maxi(1, roundi(full * 0.25)))


static func armor_rating(mask: int, cloth := 0) -> int:
	var total := 0
	for place: String in SLOT_MASKS:
		var item := garment(mask, place)
		if ARMOR.has(item):
			total += piece_rating(item, Tailoring.grade(cloth, place))
	return total


func protection(mask: int) -> int:
	return armor_rating(mask, tailoring(mask))


static func item_name(item: String) -> String:
	if ARMOR.has(item):
		return ARMOR[item].name
	if SHIELD_STATS.has(item):
		return SHIELD_STATS[item].name
	if ITEMS[item] & WEAPONS:
		return {"Sword": "Arming sword", "Mace": "Flanged mace", "Axe": "Bearded axe",
				"FireboltStaff": "Firebolt Staff", "SecondDagger": "Off-hand dagger"}.get(item, item)
	return "Ranger hood" if item == "Hat" else "Brown " + item.to_lower()


static func footprint(item: String) -> Vector2i:
	if item == "Torch":
		return Vector2i(1, 3)
	return Vector2i(2, 2) if slot(item) in ["Hat", "Gloves", "Shoes"] else Vector2i(2, 3)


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
	# Fill from opposite edges to avoid splitting a three-row opening
	# with a small item. Dragging still allows every legal coordinate.
	var small := footprint(item).y == 2
	# A slim utility item fits beside four columns of two-cell weapons.
	if item == "Torch":
		for row in GRID.y:
			var edge := Vector2i(GRID.x - 1, row)
			if fits(item, edge, layout):
				return edge
	for row in GRID.y:
		var y := GRID.y - 2 - row if small else row
		for x in GRID.x:
			if fits(item, Vector2i(x, y), layout):
				return Vector2i(x, y)
	return -Vector2i.ONE


func _pack(items: Array) -> void:
	for item: String in items:
		if not owns(item) or wearing(item) or ground.has(item) or cells.has(item):
			continue
		var cell := _free_cell(item)
		if cell.x >= 0:
			cells[item] = cell


func stored(item: String) -> bool:
	return ITEMS.has(item) and not wearing(item) and not ground.has(item) and not cells.has(item)


func transfer(item: String) -> bool:
	# The rack and bag share one item identity. Never move a dropped
	# bundle across the world, or overwrite a full pack to make room.
	if not ITEMS.has(item) or ground.has(item) or wearing(item):
		return false
	var layout := cells.duplicate()
	if cells.has(item):
		layout.erase(item)
		if not _commit(worn, ground, layout):
			return false
		loans.erase(item)
		return true
	var cell := _free_cell(item)
	if cell.x < 0:
		return false
	layout[item] = cell
	if not _commit(worn, ground, layout):
		return false
	if not owns(item):
		loans.append(item)
	return true


func collect_leather(item: String) -> void:
	assert(item in SETS.Shirt and _path.is_empty())
	if durability[item] <= 0:
		durability[item] = MAX_DURABILITY
	else:
		spares[item] = spares.get(item, 0) + 1


func recover_drops() -> void:
	spares.clear()
	var dropped := ground.keys()
	ground.clear()
	_pack(dropped)


func move_to_bag(item: String, cell: Vector2i) -> bool:
	if not owns(item) or stored(item) or ground.has(item) or not fits(item, cell):
		return false
	var next := cells.duplicate()
	next[item] = cell
	return _commit(_without(item), ground, next)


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
	for bits: int in SLOT_MASKS.values():
		var equipped := mask & bits
		if equipped and not BY_ID.has(equipped):
			return false
	return not (mask & ITEMS.Robes and mask & SLOT_MASKS.Pants)


static func locked(item: String, mask: int) -> bool:
	return slot(item) == "Pants" and mask & ITEMS.Robes


static func valid_loadout(mask: int) -> bool:
	if mask & ~ALL or not valid_armor(mask):
		return false
	var main := main_hand(mask)
	if not valid_weapon(main):
		return false
	match off_hand(mask):
		0: return true
		ITEMS.Shield, ITEMS.RoundShield: return bool(main & SHIELD_PARTNERS)
		ITEMS.SecondDagger: return main == ITEMS.Dagger
		ITEMS.Staff: return main == ITEMS.Sword
		ITEMS.Torch: return main == 0 or bool(main & (SHIELD_PARTNERS | ITEMS.Dagger))
	return false


func toggle(item: String) -> bool:
	if not owns(item) or ground.has(item):
		return false
	var bit: int = ITEMS[item]
	if equipped(worn, bit):
		return move_to_bag(item, _free_cell(item))
	var next := cells.duplicate()
	next.erase(item)
	var equipped := worn | bit
	if locked(item, worn):
		return false
	var slot_bits: int = SLOT_MASKS.get(slot(item), 0)
	if slot_bits:
		equipped = (worn & ~slot_bits) | bit
		if worn & slot_bits:
			var old: String = ITEMS.find_key(worn & slot_bits)
			# The two garments occupy the same body slot and footprint.
			# Practice scenes can also supply a loadout directly from storage.
			var vacated: Vector2i = cells[item] if cells.has(item) else _free_cell(old, next)
			if vacated.x < 0:
				return false
			next[old] = vacated
		if bit == ITEMS.Robes and worn & SLOT_MASKS.Pants:
			var pants: String = ITEMS.find_key(worn & SLOT_MASKS.Pants)
			var free := _free_cell(pants, next)
			if free.x < 0:
				return false
			next[pants] = free
			equipped &= ~SLOT_MASKS.Pants
	elif not valid_loadout(equipped):
		var main := main_hand(worn)
		var off := off_hand(worn)
		if bit == ITEMS.Torch and main & (HEAVY | STAVES):
			equipped = (worn & ~WEAPONS) | bit
		elif bit & SECONDARY or (bit == ITEMS.Staff and main == ITEMS.Sword):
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
			if old and not old & equipped and cells.has(item):
				var outgoing: String = ITEMS.find_key(old)
				if fits(outgoing, cells[item], next):
					next[outgoing] = cells[item]
				break
	return _commit(equipped, ground, next)


func drop(item: String, origin: Vector3, heading: float) -> bool:
	if not owns(item) or stored(item) or ground.has(item) or not origin.is_finite() or not is_finite(heading):
		return false
	var point := _drop_point(origin, heading)
	if not point.is_finite():
		return false
	var next := ground.duplicate()
	next[item] = point
	var layout := cells.duplicate()
	layout.erase(item)
	return _commit(_without(item), next, layout)


func _drop_point(origin: Vector3, heading: float) -> Vector3:
	var occupied := ground.values()
	# At a corner, clamping most of a ring to two edges leaves too few
	# positions for a full pack. Stagger short rows towards the interior.
	if not place_drop.is_valid() and minf(absf(origin.x), absf(origin.z)) > EDGE - REACH:
		# Use the narrow strip between the player and the edge, too. This
		# leaves room for the whole pack without enlarging pickup range.
		var outward := Vector3(signf(origin.x), 0, signf(origin.z))
		var anchor := (origin + outward * BUNDLE_GAP).clamp(Vector3(-EDGE, 0, -EDGE), Vector3(EDGE, 0, EDGE))
		var pitch := BUNDLE_GAP + .001
		var rise := pitch * sin(PI / 3)
		var rows := ceili((REACH + BUNDLE_GAP) / rise)
		for index in rows:
			var row := (index + rows / 2) % rows
			for col in ceili((REACH + BUNDLE_GAP) / pitch):
				var x := pitch * (col + .5 * (row % 2))
				var z := row * rise
				var point := anchor - outward * Vector3(x, 0, z)
				if point.distance_to(origin) <= REACH and _clear(point, occupied):
					return point
	# Fan bundles around the player in open space. Respect the world's
	# floor and obstacle checks when it provides a placement callback.
	for radius in [1.25, 1.0, 1.5, 1.75, 1.99, 0.75, 0.5, 0.25]:
		for step in range(-12, 60):
			var point: Vector3 = origin + Vector3.FORWARD.rotated(Vector3.UP, heading + step * PI / 36) * radius
			if place_drop.is_valid():
				point = place_drop.call(point)
				if not point.is_finite():
					continue
			else:
				point = point.clamp(Vector3(-EDGE, 0, -EDGE), Vector3(EDGE, 0, EDGE))
			if _clear(point, occupied):
				return point
	return Vector3.INF


static func _clear(point: Vector3, occupied: Array) -> bool:
	for other: Vector3 in occupied:
		if point.distance_squared_to(other) < BUNDLE_GAP * BUNDLE_GAP:
			return false
	return true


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
		var data := {"compact_pack": true, "cells": {}, "durability": durability, "durability_max": MAX_DURABILITY,
				"dyes": dyes, "cape_length": cape_length, "relics": relics}
		for item in ITEMS:
			if item in RELIC_ITEMS and item not in relics:
				continue
			if drops.has(item):
				data[item] = [drops[item].x, drops[item].z]
			elif equipped(mask, ITEMS[item]):
				data[item] = "worn"
		for item in layout:
			if item not in RELIC_ITEMS or item in relics:
				data.cells[item] = [layout[item].x, layout[item].y]
		if Slots.write_json(_path, data) != OK:
			return false
	worn = mask
	ground = drops
	cells = layout
	return true
