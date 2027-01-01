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
}
const SHIELD_PARTNERS := ITEMS.Sword | ITEMS.Mace | ITEMS.Axe
const HEAVY := ITEMS.Greatsword | ITEMS.Greataxe
const PRIMARY := SHIELD_PARTNERS | HEAVY | ITEMS.Dagger | ITEMS.Staff
const DAGGER_DAMAGE := {"piercing": 12, "slashing": 3, "blunt": 0}
const WEAPON_NAMES := {
	"Sword": "Arming sword", "Mace": "Flanged mace", "Axe": "Bearded axe", "SecondDagger": "Off-hand dagger",
}
const WEAPON_DAMAGE := {
	ITEMS.Sword: {"piercing": 4, "slashing": 6, "blunt": 0},
	ITEMS.Mace: {"piercing": 0, "slashing": 0, "blunt": 12},
	ITEMS.Dagger: DAGGER_DAMAGE,
	ITEMS.SecondDagger: DAGGER_DAMAGE,
	ITEMS.Axe: {"piercing": 0, "slashing": 8, "blunt": 2},
	ITEMS.Greatsword: {"piercing": 2, "slashing": 7, "blunt": 1},
	ITEMS.Greataxe: {"piercing": 0, "slashing": 7, "blunt": 3},
	ITEMS.Staff: {"piercing": 0, "slashing": 0, "blunt": 10},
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
# Every set occupies one column in a new backpack. Keep the four existing
# leather IDs for old saves and keep the cosmetic hood under its original Hat ID.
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
static var STARTER_COUNT := ITEMS.size() - RELIC_ITEMS.size()
const CLOTHES := ITEMS.Hat | ITEMS.Cape | ITEMS.Shirt | ITEMS.Gloves | ITEMS.Pants | ITEMS.Shoes
# Preserve existing coordinates when upgrading an older pack.
const GRID := Vector2i(24, 21)
const EXTRA_COLUMNS := {"Brigandine": 16, "Cutthroat": 18, "Nightjar": 20}
const SLOTS := {
	"Hat": "Head", "Shirt": "Chest", "Cape": "Back", "Gloves": "Hands",
	"Pants": "Legs", "Shoes": "Feet", "Sword": "Weapon", "Mace": "Weapon", "Dagger": "Weapon",
	"Axe": "Weapon", "Greataxe": "Two hands", "Greatsword": "Two hands", "Staff": "Weapon",
	"Shield": "Off hand", "RoundShield": "Off hand", "SecondDagger": "Off hand", "Torch": "Off hand",
}
static var BY_ID := _lookup()
static var ARMOR := _catalog()
static var SLOT_MASKS := _slot_masks()
static var ALL: int = WEAPONS | CLOTHES | SLOT_MASKS.Hat | SLOT_MASKS.Shirt | SLOT_MASKS.Gloves \
		| SLOT_MASKS.Pants | SLOT_MASKS.Shoes
const EXTRAS := ["Hat", "Cape", "Sword", "Mace", "Axe", "Dagger", "SecondDagger",
	"Greatsword", "Greataxe", "Staff", "Torch", "Shield", "RoundShield"]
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
var worn := 0
var cape_length := Tailoring.MEDIUM
var dyes: Dictionary[String, int] = {}
var durability: Dictionary[String, int] = {}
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
	var saved_points = saved.get("durability", {})
	var layout = saved.get("cells", {})
	for item in ITEMS:
		durability[item] = MAX_DURABILITY
		if not owns(item):
			continue
		var remaining = saved_points.get(item) if saved_points is Dictionary else null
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


static func _index(value: Variant, count: int) -> int:
	if (value is float or value is int) and value >= 0 and value < count and value == floor(value):
		return int(value)
	return 0


func owns(item: String) -> bool:
	return ITEMS.has(item) and (item not in RELIC_ITEMS or item in relics)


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
	if item not in RELIC_ITEMS or owns(item) or not origin.is_finite():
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


static func is_weapon(item: String) -> bool:
	return WEAPON_DAMAGE.has(ITEMS.get(item, 0))


# Shields show the same three finishes, but only wear on a block.
static func has_weapon_finish(item: String) -> bool:
	return is_weapon(item) or SHIELD_STATS.has(item)


# The combat animation and hitbox use the same dagger ID in both hands.
# Inventory keeps the two blades separate, even when only one needs repair.
static func striking_item(weapon: int, left: bool) -> String:
	return "SecondDagger" if left and weapon == ITEMS.Dagger else BY_ID.get(weapon, "")


func condition(item: String) -> int:
	return Tailoring.condition(durability[item])


func display_name(item: String) -> String:
	return item_name(item, condition(item)) if has_weapon_finish(item) else item_name(item)


static func garment(mask: int, place: String) -> String:
	var id := mask & (ITEMS.Cape if place == "Cape" else int(SLOT_MASKS[place]))
	return BY_ID.get(id, "")


# A preview can change any number of dyes without touching the actual outfit.
func tailoring(mask: int, changes := {}, length := -1, mend := false) -> int:
	var packet := 0
	for place: String in Tailoring.SHIFTS:
		var item := garment(mask, place)
		if item.is_empty():
			continue
		var dye: int = changes.get(item, dyes.get(item, 0))
		var points := MAX_DURABILITY if mend else durability[item]
		packet |= Tailoring.finish(dye, points) << Tailoring.SHIFTS[place]
	if mask & ITEMS.Cape:
		packet |= (cape_length if length < 0 else length) << Tailoring.LENGTH_SHIFT
	var primary := main_hand(mask)
	var secondary := off_hand(mask)
	if WEAPON_DAMAGE.has(primary):
		packet |= (Tailoring.PRISTINE if mend else condition(BY_ID[primary])) << Tailoring.MAIN_SHIFT
	if secondary & SHIELDS:
		packet |= condition(BY_ID[secondary]) << Tailoring.OFF_SHIFT
	elif WEAPON_DAMAGE.has(secondary):
		packet |= (Tailoring.PRISTINE if mend else condition(BY_ID[secondary])) << Tailoring.OFF_SHIFT
	return packet


func needs_mending() -> bool:
	for item in durability:
		if durability[item] < MAX_DURABILITY and _can_mend(item):
			return true
	return false


func _can_mend(item: String) -> bool:
	return (can_dye(item) or is_weapon(item)) and owns(item) and not ground.has(item)


func tailor(changes: Dictionary, length: int, mend := false) -> bool:
	if length < 0 or length >= Tailoring.LENGTHS.size():
		return false
	var next := dyes.duplicate()
	for item in changes:
		var color = changes[item]
		if not item is String or not can_dye(item) or not _can_mend(item) or not color is int \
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


# Only confirmed, damaging contacts spend durability. The item can have
# moved to the bag by the time the host confirms a co-op hit.
func wear_weapon(item: String) -> bool:
	if not is_weapon(item) or durability[item] <= 0:
		return false
	durability[item] -= 1
	if not _commit(worn, ground, cells):
		push_warning("Could not save weapon wear.")
	return true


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
	var x := 0
	for style in SETS:
		var profile: Dictionary = PROFILES[style]
		var handwear := "gloves" if style == "Shirt" else "gauntlets"
		var names := ["helmet", "", handwear, "pants", "boots"]
		var y := 0
		for i in PIECES.size():
			var piece: String = PIECES[i]
			var title: String = profile.name if names[i].is_empty() else profile.name + " " + names[i]
			if profile.has("pieces"):
				title = profile.pieces[i]
			entries[SETS[style][i]] = {"name": title, "tier": profile.tier, "rating": profile.ratings[i],
					"style": style, "slot": piece, "cell": Vector2i(x, y)}
			y += 3 if piece in ["Shirt", "Pants"] else 2
		x += 2
	entries.Robes = {"name": "Robes", "tier": "Light", "rating": 10, "style": "Robes",
			"slot": "Shirt", "cell": Vector2i(0, 12)}
	return entries


static func _slot_masks() -> Dictionary:
	var masks := {"Hat": ITEMS.Hat, "Shirt": 0, "Gloves": 0, "Pants": 0, "Shoes": 0}
	for item in ARMOR:
		masks[ARMOR[item].slot] |= ITEMS[item]
	return masks


static func slot(item: String) -> String:
	return ARMOR[item].slot if ARMOR.has(item) else item


static func piece_rating(item: String, grade: int) -> int:
	return Tailoring.adjusted_rating(ARMOR[item].rating, grade)


static func armor_rating(mask: int, cloth := 0) -> int:
	var total := 0
	for place: String in SLOT_MASKS:
		var item := garment(mask, place)
		if ARMOR.has(item):
			total += piece_rating(item, Tailoring.grade(cloth, place))
	return total


func protection(mask: int) -> int:
	return armor_rating(mask, tailoring(mask))


static func item_name(item: String, grade := -1) -> String:
	if ARMOR.has(item):
		return ARMOR[item].name
	if ITEMS[item] & WEAPONS:
		var title: String = SHIELD_STATS[item].name if SHIELD_STATS.has(item) else WEAPON_NAMES.get(item, item)
		if grade >= 0 and has_weapon_finish(item):
			return Tailoring.CONDITIONS[grade] + " " + title.to_lower()
		return title
	return "Ranger hood" if item == "Hat" else "Brown " + item.to_lower()


static func footprint(item: String) -> Vector2i:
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
	if ARMOR.has(item):
		var cell: Vector2i = ARMOR[item].cell
		if fits(item, cell, layout):
			return cell
		# New sets can share their preferred column with a previous save.
		# Use their reserve space before taking arbitrary free cells.
		if EXTRA_COLUMNS.has(ARMOR[item].style):
			cell.x = EXTRA_COLUMNS[ARMOR[item].style]
			if fits(item, cell, layout):
				return cell
	else:
		# Keep the armor columns clear. The robes start the first utility row.
		var index := EXTRAS.find(item) + 1
		var cell := Vector2i((index * 2) % GRID.x, 12 + 3 * ((index * 2) / GRID.x))
		if fits(item, cell, layout):
			return cell
	for y in GRID.y:
		for x in GRID.x:
			if fits(item, Vector2i(x, y), layout):
				return Vector2i(x, y)
	return -Vector2i.ONE


func _fill_bag() -> void:
	for item in PACK_ORDER:
		if not owns(item) or wearing(item) or ground.has(item) or cells.has(item):
			continue
		var cell := _free_cell(item)
		if cell.x < 0:
			# Recover a corrupted or fragmented layout by packing the starter kit afresh.
			cells.clear()
			for piece in PACK_ORDER:
				if owns(piece) and not wearing(piece) and not ground.has(piece):
					cells[piece] = _free_cell(piece)
			return
		cells[item] = cell


func recover_drops() -> void:
	ground.clear()
	_fill_bag()


func move_to_bag(item: String, cell: Vector2i) -> bool:
	if not owns(item) or ground.has(item) or not fits(item, cell):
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
			# Prefer the old set's column, then the matching space just vacated.
			next[old] = ARMOR[old].cell if ARMOR.has(old) and fits(old, ARMOR[old].cell, next) else cells[item]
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
		if bit == ITEMS.Torch and main & (HEAVY | ITEMS.Staff):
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
			if old and not old & equipped:
				next[ITEMS.find_key(old)] = cells[item]
				break
	return _commit(equipped, ground, next)


func drop(item: String, origin: Vector3, heading: float) -> bool:
	if not owns(item) or ground.has(item) or not origin.is_finite() or not is_finite(heading):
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
		# leaves room for all 74 pouches without enlarging pickup range.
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
		var data := {"cells": {}, "durability": durability, "durability_max": MAX_DURABILITY,
				"dyes": dyes, "cape_length": cape_length, "relics": relics}
		for item in ITEMS:
			if drops.has(item):
				data[item] = [drops[item].x, drops[item].z]
			elif equipped(mask, ITEMS[item]):
				data[item] = "worn"
		for item in layout:
			data.cells[item] = [layout[item].x, layout[item].y]
		if Slots.write_json(_path, data) != OK:
			return false
	worn = mask
	ground = drops
	cells = layout
	return true
