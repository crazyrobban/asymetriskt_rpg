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


# Resolve the parent-piece chain first. A local list replaces the combined
# inherited list, just like weapon links. Restoring it reconnects both sources.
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
	var lists := {}
	for key in COMBINED_LINKS: lists[key] = []
	for link in ["armour_type", "material"]:
		var target = direct.get(link, "")
		if not target or not book.rows.has(target): continue
		var expected := "Materials" if link == "material" else "Armour types"
		if book.rows[target].kind != expected: continue
		var shared: Dictionary = book.values(target)
		for key in shared:
			if key in direct: continue
			if key in lists:
				for entry in shared[key]:
					if entry not in lists[key]: lists[key].append(entry)
				if shared[key]:
					sources[key] = (sources[key] + " + " if sources.has(key) else "") + book.title(target)
			else:
				result[key] = shared[key]
				var source: String = book.origin(target, key)
				sources[key] = book.title(source if source else target)
	result.merge(lists, true)
	result.merge(direct, true)
	return {"data": result, "sources": sources}


static func seed(rows: Dictionary) -> void:
	for key in ["metal", "ferrous", "magical"]:
		_add(rows, "tag_" + key, "Tags", key.capitalize(), {})
	for item in [["Padded", 80, 70, 120, 5, 5], ["Chainmail", 120, 80, 60, 15, 30], ["Plate", 150, 130, 90, 30, 40]]:
		_add(rows, "construction_" + item[0].to_lower(), "Armour types", item[0], {
			"slash_factor": item[1], "pierce_factor": item[2], "blunt_factor": item[3], "restriction": item[4], "noise": item[5]})
	_add(rows, "material_iron", "Materials", "Iron", {"tags": ["tag_metal", "tag_ferrous"]})
	_add(rows, "material_mithril", "Materials", "Mithril", {"tags": ["tag_metal", "tag_magical"], "magic_resist": 15})
	_add(rows, "material_cloth", "Materials", "Cloth", {})


static func _add(rows: Dictionary, id: String, kind: String, caption_text: String, data: Dictionary) -> void:
	if rows.has(id): return
	if data.has("tags"):
		data.tags = data.tags.filter(func(k): return rows.get(k) is Dictionary and rows[k].get("kind") == "Tags")
	rows[id] = {"title": caption_text, "kind": kind, "parent": "", "note": "", "fields": data, "moves": {}}
