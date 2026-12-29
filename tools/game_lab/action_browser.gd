extends "res://tools/combat_lab_beta/chrome.gd"
## Slots, rather than animation IDs, identify editable actions in Game Lab.
const Book := preload("res://game_data/library.gd")
const GROUPS := Book.S.Motions.GROUPS

signal picked(target: String, slot: String)
signal motion_requested
signal change_target
signal back
var book: Book
var target := ""
var slot := ""
var selected_type := ""
var choosing := false
var filters: Panel
var sidebar: Panel
var type_field: OptionButton
var weapon_field: OptionButton
var types: Array
var weapons: Array
var scope: Label
var summary: Label
var open_weapon: Button
var open_type: Button
var search := LineEdit.new()
var scroll := ScrollContainer.new()
var rows := Control.new()
var collapsed := {}
var buttons := {}
var preview_list: Control
var motion_link: Button


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	filters = surface(Rect2(0, 54, 1280, 666), Color("09141f"))
	label(filters, Rect2(95, 55, 500, 24), "ACTIONS     /     EDITING SCOPE", 13, MINT)
	label(filters, Rect2(94, 88, 1040, 49), "Choose what to edit", 32)
	label(filters, Rect2(96, 142, 1060, 32), "Choose a weapon for local changes, or open a shared type to change its defaults.", 16, DIM)
	var form := _card(Rect2(95, 204, 504, 352))
	label(form, Rect2(25, 16, 445, 27), "Item category", 13, DIM)
	var category := options(form, Rect2(24, 45, 456, 40), ["Weapons"], 0, func(_i): pass)
	category.disabled = true
	category.tooltip_text = "Only weapons have editable action sets in this beta."
	label(form, Rect2(25, 99, 440, 26), "Weapon type", 13, DIM)
	type_field = options(form, Rect2(24, 128, 456, 40), [], -1, _type_changed)
	label(form, Rect2(25, 182, 440, 26), "Weapon", 13, DIM)
	weapon_field = options(form, Rect2(24, 211, 456, 40), [], -1, _weapon_changed)
	open_type = button(form, Rect2(24, 281, 212, 43), "Edit shared type", _open_type)
	open_weapon = button(form, Rect2(246, 281, 234, 43), "Edit weapon  ›", _open_weapon)
	tint(open_weapon, true)
	var card := _card(Rect2(620, 204, 565, 352))
	scope = label(card, Rect2(24, 14, 518, 34), "", 20)
	summary = label(card, Rect2(24, 53, 518, 65), "", 14, DIM)
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var view := ScrollContainer.new()
	view.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	put(card, view, Rect2(18, 126, 535, 211))
	preview_list = Control.new()
	view.add_child(preview_list)
	button(filters, Rect2(95, 578, 160, 37), "‹  Game Data", back.emit)
	sidebar = surface(Rect2(0, 56, 212, 430))
	motion_link = button(sidebar, Rect2(679, 10, 288, 33), "", motion_requested.emit)
	motion_link.clip_text = true
	motion_link.add_theme_font_size_override("font_size", 13)
	search.placeholder_text = "Find an action"
	search.clear_button_enabled = true
	search.add_theme_font_size_override("font_size", 13)
	put(sidebar, search, Rect2(9, 65, 194, 31))
	search.text_changed.connect(func(_text): _list())
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	put(sidebar, scroll, Rect2(3, 102, 207, 325))
	scroll.add_child(rows)
	hide()


func _card(rect: Rect2) -> Panel:
	var card := Panel.new()
	card.add_theme_stylebox_override("panel", style(PANEL, 10, 0))
	put(filters, card, rect)
	return card


func _clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()


func choose() -> void:
	choosing = true
	show()
	filters.show()
	sidebar.hide()
	types = [""]
	_add_types("", book.ids("Weapon types"))
	type_field.clear()
	type_field.add_item("Choose a weapon type…")
	for id in types.slice(1):
		var path := book.lineage(id)
		type_field.add_item("    ".repeat(path.size() - 1) + book.title(id))
		type_field.set_item_tooltip(type_field.item_count - 1, "  ›  ".join(path.map(book.title)))
	if book.ids("Weapons").any(func(w): return _family(w) == "@none"):
		types.append("@none")
		type_field.add_item("No weapon type")
	var current := target if target in types else _family(target)
	var index := maxi(0, types.find(current))
	type_field.select(index)
	_type_changed(index)
	if target in weapons:
		weapon_field.select(weapons.find(target))
		_weapon_changed(weapon_field.selected)


func _add_types(parent: String, candidates: Array) -> void:
	for id in candidates:
		if book.rows[id].parent != parent: continue
		types.append(id)
		_add_types(id, candidates)


func _family(id: String) -> String:
	if not book.rows.has(id) or book.rows[id].kind != "Weapons": return ""
	var path := book.lineage(id)
	path.reverse()
	for k in path:
		if book.rows[k].kind == "Weapon types": return k
	return "@none"


func _type_changed(index: int) -> void:
	selected_type = types[index]
	weapons = [""]
	weapon_field.clear()
	weapon_field.add_item("Choose a weapon…")
	for id in book.ids("Weapons"):
		if selected_type in book.lineage(id) or (_family(id) == "@none" and selected_type == "@none"):
			weapons.append(id)
			weapon_field.add_item(book.title(id))
	weapon_field.disabled = weapons.size() == 1
	weapon_field.select(0)
	open_type.tooltip_text = "Choose only a type to edit its shared actions."
	_weapon_changed(0)


func _weapon_changed(weapon_index: int) -> void:
	var item: String = weapons[weapon_index]
	var id := item if item else selected_type
	var moves := book.slots(id)
	open_weapon.disabled = not item or moves.is_empty()
	open_type.disabled = not book.rows.has(selected_type) or book.slots(selected_type).is_empty() or not item.is_empty()
	_clear(preview_list)
	preview_list.custom_minimum_size = Vector2(510, 0)
	scope.text = "Available actions"
	summary.tooltip_text = ""
	scope.tooltip_text = ""
	summary.text = "Pick a type to see its actions. Nothing can be edited until you open a weapon or type."
	if not book.rows.has(id):
		if selected_type: summary.text = "Choose a weapon without a parent type."
		return
	scope.text = book.title(id)
	scope.tooltip_text = scope.text
	var affected := book.affected_weapons(id)
	var names := ", ".join(affected.map(book.title))
	summary.text = "Changes stay on this weapon. Restore base to follow the shared value again."
	if not item or affected:
		summary.text = "Shared defaults for %d weapons. Existing local changes stay in place. %s" % [affected.size(), names]
	if not moves: summary.text = "No actions assigned. Add a skill in Game Data → Moveset first."
	summary.tooltip_text = summary.text
	var index := 0
	for key in moves:
		var rect := Rect2(5 + (index % 2) * 255, floori(index / 2.0) * 41, 249, 37)
		var b := button(preview_list, rect, "", picked.emit.bind(id, key))
		b.disabled = item.is_empty()
		var title := label(b, Rect2(10, 0, 149, 37), book.title(moves[key].skill), 13)
		title.mouse_filter = MOUSE_FILTER_IGNORE
		var state := label(b, Rect2(160, 0, 78, 37), _status(id, key), 12, MINT)
		state.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		state.mouse_filter = MOUSE_FILTER_IGNORE
		b.tooltip_text = "Edit " + title.text + " on " + book.title(id) if item else "Choose Edit shared type to change the defaults for " + book.title(id)
		index += 1
	preview_list.custom_minimum_size.y = ceili(index / 2.0) * 41
	preview_list.get_parent().scroll_vertical = 0


func _open_type() -> void:
	picked.emit(selected_type, slot)


func _open_weapon() -> void:
	picked.emit(weapons[weapon_field.selected], slot)


func _status(id: String, key: String) -> String:
	var data: Dictionary = book.rows[id].moves.get(key, {})
	if data.has("skill"): return "Local"
	return "Inherited" if data.is_empty() else "Changed"


func display(id: String, key: String) -> void:
	choosing = false
	filters.hide()
	if id != target:
		search.clear()
		collapsed.clear()
		scroll.scroll_vertical = 0
	target = id
	slot = key
	if not book.rows.has(target): return
	var shared: bool = book.rows[target].kind != "Weapons"
	var title := sidebar.get_node_or_null("Scope") as Button
	if not title:
		title = button(sidebar, Rect2(9, 27, 194, 32), "", change_target.emit)
		title.name = "Scope"
		title.clip_text = true
		title.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var tag := label(sidebar, Rect2(11, 0, 132, 27), "", 11)
		tag.name = "Tag"
		var edit := button(sidebar, Rect2(140, 2, 63, 23), "Change", change_target.emit)
		_compact(edit)
	var tag := sidebar.get_node("Tag") as Label
	tag.text = "SHARED TYPE" if shared else "WEAPON"
	if slot == "@preview": tag.text = "SHARED MOTION"
	tag.add_theme_color_override("font_color", GOLD if shared else MINT)
	title.text = book.title(target)
	title.tooltip_text = "  ›  ".join(book.lineage(target).map(book.title)) + "\nChange editing target"
	var motion := id
	if slot != "@preview": motion = book.slots(id)[slot].fields.animation
	elif book.rows[id].kind == "Skills": motion = book.values(id).animation
	motion_link.text = "Animation    /    " + book.title(motion) + "   ›"
	motion_link.tooltip_text = "Open " + book.title(motion) + " in Game Data. Check its shared settings or choose a variation."
	_list()


func _compact(b: Button) -> void:
	b.add_theme_font_size_override("font_size", 12)
	b.add_theme_stylebox_override("normal", style(PANEL, 4, 2))
	b.add_theme_stylebox_override("hover", style(RAISED, 4, 2))
	b.add_theme_stylebox_override("pressed", style(ACTIVE, 4, 2))
	b.size.y = 23


func _fold(group: String) -> void:
	collapsed[group] = not collapsed.get(group, false)
	_list()


func _list() -> void:
	_clear(rows)
	buttons.clear()
	if not book.rows.has(target): return
	search.visible = slot != "@preview"
	if slot == "@preview":
		rows.custom_minimum_size = Vector2(188, 180)
		var note := label(rows, Rect2(11, 0, 174, 180), "Changes to this animation apply to every skill using it. Local settings still take priority.\n\nChoose Change to edit just one weapon.", 13, GOLD)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		return
	var query := search.text.strip_edges()
	var moves := book.slots(target)
	var y := 0
	for group in GROUPS:
		var matches := []
		for key in moves:
			var entry: Dictionary = moves[key]
			if entry.fields.clip not in GROUPS[group]: continue
			if query and not (group + " " + book.title(entry.skill) + " " + _status(target, key)).containsn(query): continue
			matches.append(key)
		if not matches: continue
		var closed: bool = collapsed.get(group, false) and query.is_empty()
		var fold := button(rows, Rect2(2, y, 186, 23), ("+  " if closed else "−  ") + group, _fold.bind(group))
		fold.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_compact(fold)
		fold.add_theme_color_override("font_color", GOLD)
		y += 25
		if closed: continue
		for k in matches:
			var caption := book.title(moves[k].skill)
			var b := button(rows, Rect2(2, y, 186, 26), "", picked.emit.bind(target, k))
			tint(b, slot == k)
			var state := _status(target, k)
			var ink := DIM if state == "Inherited" else MINT
			var title := label(b, Rect2(7, 0, 116, 27), caption, 13, MINT if slot == k else INK)
			var badge := label(b, Rect2(124, 0, 57, 27), state, 11, ink)
			badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			title.mouse_filter = MOUSE_FILTER_IGNORE
			badge.mouse_filter = MOUSE_FILTER_IGNORE
			b.tooltip_text = "%s  ·  %s\nSkill from %s" % [caption, state, book.title(moves[k].source)]
			buttons[k] = b
			y += 28
	if not y: label(rows, Rect2(12, 4, 176, 32), "No matching actions", 13, DIM)
	rows.custom_minimum_size = Vector2(188, y)
