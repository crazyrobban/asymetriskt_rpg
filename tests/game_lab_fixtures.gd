extends RefCounted
## Extra weapons and inherited examples live only in isolated test libraries.
const Book := preload("res://game_data/library.gd")


static func library() -> Book:
	var book := Book.new()
	add_examples(book)
	return book


static func add_examples(book: Book) -> void:
	var rows := book.rows
	rows.great_axe.fields.erase("base_damage")
	rows.great_axe.title = "Great axes"
	_add(rows,"heavy_profile","Proficiency","Heavy weapons",{"pool":"mastery"})
	rows.heavy_profile.levels = Book.Rewards.START.duplicate(true)
	for i in [3,4]: rows.heavy_profile.levels[i].always = ["crushing_strike"]
	_add(rows,"heavy_training","Weapon proficiencies","Heavy axes",{})
	var examples := Book.Defaults.new()
	examples.add("heavy_axe", "Weapon types", "Heavy great axes", {"mass": 9, "profile": "heavy_profile", "training":"heavy_training", "moveset":"axe_set", "pool":"mastery","behaviour":"axe_ai"})
	examples.add("iron_axe", "Weapons", "Iron great axe", {"base_damage": 80, "mass": 8}, "great_axe")
	examples.add("steel_axe", "Weapons", "Steel great axe", {}, "great_axe")
	examples.add("executioner", "Weapons", "Executioner’s great axe", {"base_damage": 120, "mass": 10, "reach": 125, "effects": ["kill_energy"]}, "heavy_axe",
		{"heavy": {"patch": {"damage_scale": ["Override", 180], "cost": ["Override", 30], "effects": ["Add", ["dot_bleed"]]}}, "thrust": {"removed": true}, "execution": {"skill": "execution"}},
		"A hooked blade that trades the shaft bash for Execution. Its heavy attack can cause bleeding.")
	for id in examples.rows:
		rows[id] = examples.rows[id]
		rows[id].uuid = Book.Ids.original(id)
	rows.hero.fields.weapon = "executioner"
	rows.erik.fields.weapon = "steel_axe"
	rows.gruk.fields.weapon = "iron_axe"
	rows.frost.moves["parry"] = {"patch":{"effects":["Add",["fx_freeze"]]}}
	Book.Assignments.upgrade(rows)
	book.order_project_rows()


static func add_armour(book: Book) -> void:
	var rows := book.rows
	_add(rows, "boost_armour", "Modifiers", "Armour +5", {"stat": "armour"})
	_add(rows, "mail", "Armour", "Iron mail", {"modifiers": ["boost_armour"], "armour_type": "construction_chainmail",
		"slot": "Chest", "material": "material_iron", "weight": 12, "base_protection": 100})
	for key in ["armoured", "metal", "ferrous", "magical"]:
		_add(rows, "tag_" + key, "Tags", key.capitalize(), {})
	for item in [["Padded", 80, 70, 120, 5, 5], ["Chainmail", 120, 80, 60, 15, 30], ["Plate", 150, 130, 90, 30, 40]]:
		_add(rows, "construction_" + item[0].to_lower(), "Armour types", item[0], {
			"slash_factor": item[1], "pierce_factor": item[2], "blunt_factor": item[3], "restriction": item[4], "noise": item[5]})
	_add(rows, "material_iron", "Materials", "Iron", {"tags": ["tag_metal", "tag_ferrous"]})
	_add(rows, "material_mithril", "Materials", "Mithril", {"tags": ["tag_metal", "tag_magical"], "magic_resist": 15})
	_add(rows, "material_cloth", "Materials", "Cloth", {})


static func _add(rows: Dictionary, id: String, kind: String, caption_text: String, data: Dictionary) -> void:
	assert(not rows.has(id))
	rows[id] = {"title": caption_text, "kind": kind, "parent": "", "note": "", "fields": data, "moves": {}}
	rows[id].uuid = Book.Ids.original(id)
