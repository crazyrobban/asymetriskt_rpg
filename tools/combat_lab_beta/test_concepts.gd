extends "res://tools/combat_lab_beta/chrome.gd"
## Interaction preview only. No NPCs are instantiated or simulated here.
const Data := preload("res://tools/combat_lab_beta/npc_catalog.gd")
const Chrome := preload("res://tools/combat_lab_beta/chrome.gd")
var body: Chrome
var edits: Dictionary
var selection := "imp"
var mode := 1
var kind := "All types"
var query := ""
var list: ItemList
var ids := []
var detail: Chrome


func build(page: int, draft: Dictionary) -> void:
	edits = draft
	if body:
		body.hide()
		body.queue_free()
	body = Chrome.new()
	put(self, body, Rect2(0, 0, 1280, 614))
	body.surface(Rect2(0, 0, 280, 614))
	body.surface(Rect2(282, 0, 678, 614), Color("0d1823"))
	body.surface(Rect2(962, 0, 318, 614))
	Data.catalog()
	if page == 1: _library()
	else: _encounter()


func _text(parent: Control, rect: Rect2, words: String, color := DIM, px := 14) -> void:
	var item := label(parent, rect, words, px, color)
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item.vertical_alignment = VERTICAL_ALIGNMENT_TOP


func _library() -> void:
	label(body, Rect2(16, 10, 250, 36), "NPC LIBRARY", 13, DIM)
	options(body, Rect2(14, 54, 250, 37), ["All", "Combat", "Non-combat"], mode, func(i):
		mode = i
		_filter())
	var types := ["All types"] + Data.TYPES
	options(body, Rect2(14, 101, 250, 37), types, types.find(kind), func(i):
		kind = types[i]
		_filter())
	var search := LineEdit.new()
	search.placeholder_text = "Search NPCs…"
	search.clear_button_enabled = true
	search.text = query
	put(body, search, Rect2(14, 148, 250, 37))
	search.text_changed.connect(func(q):
		query = q
		_filter())
	list = ItemList.new()
	list.add_theme_stylebox_override("panel", style(Color("0a1620")))
	list.add_theme_stylebox_override("selected", style(ACTIVE))
	list.add_theme_stylebox_override("selected_focus", style(ACTIVE))
	list.add_theme_constant_override("v_separation", 13)
	list.add_theme_font_size_override("font_size", 15)
	put(body, list, Rect2(14, 198, 250, 392))
	list.item_selected.connect(func(i):
		selection = ids[i]
		_card())
	_filter()
	_guide("NPC testing", "Choose a character from your Config draft. This preview shows how a test could be set up.", [
		"Stationary or active behaviour", "Default weapon and class", "Attack and detection ranges", "Reactions to nearby threats"])


func _filter() -> void:
	ids.clear()
	list.clear()
	for id in Data.records:
		if mode and Data.value(edits, id, "combat") != (mode == 1): continue
		if kind != "All types" and Data.value(edits, id, "kind") != kind: continue
		var title: String = Data.value(edits, id, "title")
		if not query.is_empty() and not title.containsn(query): continue
		ids.append(id)
		list.add_item(title)
	if not selection in ids: selection = "" if ids.is_empty() else ids[0]
	if not ids.is_empty(): list.select(ids.find(selection))
	_card()


func _card() -> void:
	if detail:
		detail.hide()
		detail.queue_free()
	detail = Chrome.new()
	put(body, detail, Rect2(282, 0, 678, 614))
	if selection == "":
		label(detail, Rect2(25, 40, 590, 45), "No matching NPCs", 22)
		return
	var npc: Dictionary = Data.records[selection].stock.duplicate()
	npc.merge(edits.get(selection, {}), true)
	label(detail, Rect2(24, 20, 625, 42), npc.title, 24)
	label(detail, Rect2(24, 62, 625, 34), npc.kind + "    /    " + Data.records[selection].role, 14, MINT)
	var rows := [["Disposition", npc.attitude], ["Faction", npc.faction], ["Behaviour", "Normal AI" if npc.combat else "Daily routine"]]
	if npc.combat and selection in Data.ENEMIES:
		rows.append_array([["Health", npc.max_health], ["Damage", npc.damage], ["Detection range", "%s m" % npc.sight_range], ["Chase speed", "%s m/s" % npc.chase_speed]])
	else:
		rows.append_array([["Test situation", "Player approaches"], ["Observe", "Response to danger"]])
	for i in rows.size():
		var y := 120 + 53 * i
		detail.surface(Rect2(24, y, 630, 48), RAISED)
		label(detail, Rect2(39, y, 210, 48), rows[i][0], 14, DIM)
		label(detail, Rect2(253, y, 385, 48), str(rows[i][1]), 15)
	_text(detail, Rect2(25, 522, 609, 76), "Preview only. You can browse the library and inspect local values. Spawning and AI testing will come later.", GOLD)


func _guide(title: String, description: String, items: Array) -> void:
	label(body, Rect2(982, 21, 262, 35), "PLANNED TOOLS", 13, DIM)
	label(body, Rect2(982, 76, 268, 44), title, 22)
	_text(body, Rect2(982, 139, 266, 136), description, INK, 15)
	for i in items.size():
		_text(body, Rect2(982, 293 + 57 * i, 271, 57), "•   " + items[i])
	label(body, Rect2(982, 542, 279, 40), "PROTOTYPE    /    No simulation", 13, GOLD)


func _encounter() -> void:
	label(body, Rect2(16, 17, 253, 36), "EXAMPLE ENCOUNTER", 13, DIM)
	label(body, Rect2(16, 72, 254, 44), "Road ambush", 23)
	for i in 3:
		var y := 143 + 62 * i
		body.surface(Rect2(14, y, 251, 53), RAISED)
		label(body, Rect2(28, y, 217, 53), ["Player       × 1", "Raider       × 2", "Demon Imp       × 1"][i], 15, MINT if i == 0 else GOLD)
	_text(body, Rect2(16, 370, 238, 140), "The encounter editor will let you place several characters and replay the same opening positions.")
	label(body, Rect2(306, 12, 585, 42), "Starting positions    /    Top view", 18)
	var map := Control.new()
	put(body, map, Rect2(296, 67, 649, 475))
	map.draw.connect(func():
		for i in 9:
			map.draw_circle(Vector2(324, 235), i * 28, Color("324856"), false, 1, true)
		var points := [Vector2(324, 357), Vector2(188, 184), Vector2(461, 184), Vector2(324, 72)]
		for i in points.size():
			var color := MINT if i == 0 else GOLD
			map.draw_circle(points[i], 11, color, true, -1, true)
			map.draw_string(get_theme_default_font(), points[i] + Vector2(-60, 34), ["Player", "Raider", "Raider", "Demon Imp"][i], HORIZONTAL_ALIGNMENT_CENTER, 120, 14, color))
	label(body, Rect2(306, 549, 618, 40), "Example layout    ·    Position editing is unavailable in this prototype.", 14, DIM)
	_guide("Encounter", "Set up several opponents, compare groups and test how allies and civilians react to a fight.", [
		"NPCs, teams and quantities", "Spawn points and facing", "Starting distances", "Save and replay scenarios"])
