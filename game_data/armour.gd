extends RefCounted
## A piece links two independent definitions. Only the piece owns weight.
const KINDS := ["Armour", "Armour types", "Materials"]
const SLOTS := ["", "Head", "Chest", "Hands", "Legs", "Feet", "Shoulders", "Arms", "Waist", "Back"]
const FACTORS := ["slash_factor", "pierce_factor", "blunt_factor"]
const RESISTS := ["magic_resist", "fire_resist", "frost_resist", "lightning_resist", "poison_resist", "bleed_resist"]
const COMBINED_LINKS := ["traits", "effects", "modifiers", "tags"]


static func fields(kind: String) -> Dictionary:
	var specs := {"traits": [[], "@Traits"]}
	if kind == "Armour":
		specs.merge({"slot": ["", SLOTS], "armour_type": ["", "@Armour types"], "material": ["", "@Materials"],
			"weight": [0, 0, 500, 0.1, "kg"], "base_protection": [0, 0, 10000, 1, "pts"],
			"durability": [100, 1, 10000, 1, "pts"], "min_level": [1, 1, 999, 1, ""], "min_strength": [0, 0, 999, 1, ""]})
	if kind != "Materials":
		for key in FACTORS: specs[key] = [100, 0, 500, 1, "%"]
		specs.restriction = [0, 0, 100, 1, "pts"]
		specs.noise = [0, 0, 100, 1, "pts"]
	if kind != "Armour types":
		for key in RESISTS: specs[key] = [0, 0, 100, 1, "%"]
	return specs


static func protection(data: Dictionary, key: String) -> float:
	return float(data.get("base_protection", 100)) * data[key] / 100.0


# Scalars follow the piece chain before the type or material. Lists retain
# both granting branches so disabling a single grant leaves the other live.
static func resolve(book, id: String, skip := "") -> Dictionary:
	var specs: Dictionary = book.properties("Armour")
	var result := {}
	for key in specs: result[key] = specs[key].default_value
	var direct := {}
	var sources := {}
	for item in book.lineage(id):
		for key in book.rows[item].fields:
			if item == id and key == skip: continue
			direct[key] = book.rows[item].fields[key]
			sources[key] = book.title(item)

	for link in ["armour_type", "material"]:
		var target = direct.get(link, "")
		if not target or not book.rows.has(target): continue
		var expected := "Materials" if link == "material" else "Armour types"
		if book.rows[target].kind != expected: continue
		var shared: Dictionary = book.values(target)
		for key in shared:
			if key in direct: continue
			if key in COMBINED_LINKS: continue
			result[key] = shared[key]
			var source: String = book.origin(target, key)
			sources[key] = book.title(source if source else target)
	result.merge(direct, true)
	for key in COMBINED_LINKS:
		var state: Dictionary = book.Entries.resolve(book, id, key, key == skip)
		result[key] = state.ids
		var names := []
		for grant in state.active:
			var name_text: String = book.title(grant.source)
			if name_text not in names: names.append(name_text)
		if names: sources[key] = " + ".join(names)
	return {"data": result, "sources": sources}
