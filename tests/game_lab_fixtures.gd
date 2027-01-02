extends RefCounted
## Non-axe examples belong only in the isolated editor and storage tests.
const Book := preload("res://game_data/library.gd")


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
