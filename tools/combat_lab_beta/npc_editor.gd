extends "res://tools/combat_lab_beta/chrome.gd"
## Filters are session state. Only field overrides belong to a saved preset.
const Data := preload("res://tools/combat_lab_beta/npc_catalog.gd")
const Chrome := preload("res://tools/combat_lab_beta/chrome.gd")
const FILTERS := ["All", "Combat", "Non-combat"]
const DESCRIPTIONS := {
	"title": ["Name", "The name shown in the lab library. Renaming a template keeps its original connection to the game scene."],
	"combat": ["Combat capable", "Check this to include the NPC in the Combat filter. Friendly characters can also fight. Unchecking it hides combat stats and keeps your edits."],
	"kind": ["Type", "Choose what the character is. The type filter works together with the combat flag and search."],
	"faction": ["Faction", "The group this character belongs to. Enter the same faction for characters you want to group together."],
	"attitude": ["Disposition", "How the character treats the player. A friendly character can fight alongside you. This choice is a lab classification."]
}
var host
var state: Dictionary
var edits: Dictionary
var filters: Array[Button] = []
var type_menu: OptionButton
var search := LineEdit.new()
var count: Label
var scroll := ScrollContainer.new()
var list := VBoxContainer.new()
var matches := []
var detail: Chrome
var controls := {}
var sections := []
var reset_fields := []
var heading: Label
var selected: String:
	get: return state.id


func build(config, session: Dictionary) -> void:
	host = config
	state = session
	edits = host.rig.npc_edits
	Data.catalog()
	label(self, Rect2(14, 11, 204, 24), "NPC LIBRARY", 13, DIM)
	var left := 10
	for i in FILTERS.size():
		var w: int = [38, 67, 94][i]
		var item := button(self, Rect2(left, 42, w, 33), FILTERS[i], _filter.bind(i))
		item.add_theme_font_size_override("font_size", 12)
		filters.append(item)
		left += w + 4
	type_menu = options(self, Rect2(10, 85, 207, 34), ["All types"], 0, _type)
	search.placeholder_text = "Search NPCs…"
	search.clear_button_enabled = true
	search.text = state.query
	search.add_theme_font_size_override("font_size", 14)
	search.add_theme_stylebox_override("normal", style(Color("081522")))
	put(self, search, Rect2(10, 128, 207, 34))
	search.text_changed.connect(_search)
	count = label(self, Rect2(14, 165, 202, 32), "", 12, DIM)
	put(self, scroll, Rect2(9, 198, 211, 344))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.add_child(list)
	_refresh(false)


func _filter(index: int) -> void:
	state.filter = index
	_refresh(true)


func _type(index: int) -> void:
	state.kind = "" if index == 0 else type_menu.get_item_text(index)
	_refresh(true)


func _search(text: String) -> void:
	state.query = text
	_refresh(true)


func _refresh(top: bool) -> void:
	if not is_visible_in_tree(): return
	for i in filters.size():
		tint(filters[i], state.filter == i)
	var available := []
	var types := []
	for id in Data.records:
		if state.filter != 0 and Data.value(edits, id, "combat") != (state.filter == 1):
			continue
		available.append(id)
		var kind: String = Data.value(edits, id, "kind")
		if not kind in types:
			types.append(kind)
	types.sort()
	if state.kind != "" and not state.kind in types:
		types.append(state.kind)
	type_menu.clear()
	type_menu.add_item("All types")
	for kind in types:
		type_menu.add_item(kind)
	type_menu.select(types.find(state.kind) + 1)
	for child in list.get_children():
		list.remove_child(child)
		child.queue_free()
	matches.clear()
	for id in available:
		if state.kind != "" and state.kind != Data.value(edits, id, "kind"):
			continue
		var title: String = Data.value(edits, id, "title")
		var words := "%s %s %s" % [title, Data.records[id].role, Data.value(edits, id, "faction")]
		if not state.query.strip_edges().is_empty() and words.findn(state.query.strip_edges()) < 0:
			continue
		matches.append(id)
		var item := button(list, Rect2(0, 0, 190, 35), "  " + title, _select.bind(id))
		item.custom_minimum_size = Vector2(0, 35)
		item.alignment = HORIZONTAL_ALIGNMENT_LEFT
		item.clip_text = true
		item.tooltip_text = title + "   ·   " + Data.records[id].role
	count.text = "%d of %d NPCs" % [matches.size(), Data.records.size()]
	if top:
		scroll.scroll_vertical = 0
	if not selected in matches:
		state.id = "" if matches.is_empty() else matches[0]
		state.section = 0
		scroll.scroll_vertical = 0
	_details()


func _select(id: String) -> void:
	state.id = id
	state.section = 0
	_details()


func _tab(index: int) -> void:
	state.section = index
	_details()


func _guide(title: String, description: String, effect: String) -> void:
	host._explain(title, description, effect, "Local")
	host.badge.add_theme_color_override("font_color", MINT)
	host.note.text = "Save changes keeps these edits in the beta preset. The game and its scenes stay unchanged."


func _details() -> void:
	if detail:
		detail.hide()
		detail.queue_free()
	detail = Chrome.new()
	put(self, detail, Rect2(230, 0, 700, 551))
	controls.clear()
	sections.clear()
	reset_fields = []
	host.reset.disabled = true
	if selected == "":
		label(detail, Rect2(22, 126, 615, 45), "No matching NPCs", 22)
		button(detail, Rect2(22, 190, 163, 36), "Clear filters", _clear)
		_guide("No matches", "Try a different type or a shorter name.", "Clear filters shows the full library again.")
		return
	for i in matches.size():
		tint(list.get_child(i), matches[i] == selected)
	var record: Dictionary = Data.records[selected]
	heading = label(detail, Rect2(22, 10, 455, 44), _get_value("title"), 23)
	label(detail, Rect2(502, 14, 184, 36), "UNIQUE CHARACTER" if record.unique else "NPC TEMPLATE", 13, MINT)
	label(detail, Rect2(23, 58, 655, 26), record.role + "    /    " + record.source, 14, DIM)
	var tabs := ["General"]
	if _get_value("combat"):
		tabs.append_array(["Combat", "Movement & sight"])
	tabs.append("Role & behaviour")
	if state.section >= tabs.size():
		state.section = 0
	for i in tabs.size():
		var entry := button(detail, Rect2(21 + i * 165, 101, 160, 35), tabs[i], _tab.bind(i))
		entry.add_theme_font_size_override("font_size", 13)
		tint(entry, state.section == i)
		sections.append(entry)
	var tab: String = tabs[state.section]
	if tab == "General":
		reset_fields = Data.GENERAL
		_general()
	elif tab == "Role & behaviour":
		_role(record)
	elif not selected in Data.ENEMIES:
		_message("This character has no combat AI.", "The combat flag adds it to the Combat list. Attacks, movement and detection need a combat scene before you can tune them.")
	else:
		reset_fields = Data.STATS if tab == "Combat" else Data.SENSES
		for i in reset_fields.size():
			_number(reset_fields[i], 154 + i * 51)
		_help(reset_fields[0])
		if tab == "Movement & sight":
			_copy(330, "Detection uses distance. The sneak factor reduces this range when a player sneaks. A factor of 1 keeps the full range.")
	host.reset.disabled = reset_fields.is_empty()
	host.reset.tooltip_text = "Restore just this section for the selected NPC." if not host.reset.disabled else "Information only"


func _copy(y: int, text: String) -> void:
	var item := label(detail, Rect2(23, y, 646, 85), text, 14, DIM)
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item.vertical_alignment = VERTICAL_ALIGNMENT_TOP


func _message(title: String, explanation: String) -> void:
	label(detail, Rect2(23, 165, 650, 37), title, 18)
	_copy(215, explanation)
	_guide(title, explanation, "Classification is stored locally. Combat AI needs to be authored in the game.")


func _role(record: Dictionary) -> void:
	var info: String
	match selected:
		"imp": info = "Demon Imp chases and strikes. Its own AI handles guarding and stepping back."
		"raider": info = "Raider fights with a mace, helmet and cuirass. Its scene supplies the starting combat values."
		"astrid": info = "Astrid serves guests at the Amber Hart counter."
		"mourner": info = "Maren follows a mourning routine in the churchyard."
		"crow": info = "Crows perch, feed and fly around North Road settlements."
		_:
			info = "A regular at the Amber Hart with a seat, a mug and a conversation routine." if record.unique else "This is a resident job shared by the settlement schedules. Its route and equipment depend on its placement."
	label(detail, Rect2(23, 164, 650, 38), "In the game", 18, MINT)
	_copy(214, info)
	label(detail, Rect2(23, 323, 650, 38), "Future settings   ·   Example", 16, GOLD)
	_copy(372, "Equipment, interaction, patrol routes and daily routines could be edited here when the game exposes them.")
	_guide("Role & behaviour", info, "The original scene controls this behaviour. This page is for reference.")


func _clear() -> void:
	state.filter = 0
	state.kind = ""
	state.query = ""
	search.text = ""
	_refresh(true)


func _get_value(field: String):
	return Data.value(edits, selected, field)


func _general() -> void:
	for i in Data.GENERAL.size():
		var field: String = Data.GENERAL[i]
		var y := 158 + 54 * i
		label(detail, Rect2(25, y, 158, 36), DESCRIPTIONS[field][0], 14)
		var rect := Rect2(197, y, 324, 36)
		var control: Control
		if field == "combat":
			var flag := CheckBox.new()
			flag.add_theme_font_size_override("font_size", 14)
			flag.button_pressed = _get_value(field)
			flag.text = "Can fight"
			put(detail, flag, rect)
			flag.toggled.connect(_write.bind(field))
			control = flag
		elif field in ["title", "faction"]:
			var edit := LineEdit.new()
			edit.add_theme_stylebox_override("normal", style(Color("091520")))
			edit.text = _get_value(field)
			edit.max_length = 36
			edit.select_all_on_focus = true
			edit.add_theme_font_size_override("font_size", 14)
			put(detail, edit, rect)
			edit.text_changed.connect(_text_edit.bind(field))
			edit.focus_exited.connect(_finish_text.bind(edit, field, selected))
			edit.text_submitted.connect(func(_value): edit.release_focus())
			control = edit
		else:
			var choices := Data.TYPES if field == "kind" else Data.DISPOSITIONS
			control = options(detail, rect, choices, choices.find(_get_value(field)), _choose.bind(field, choices))
		_bind_control(field, control, y)
	var words := "This character has no combat AI. Checking Combat capable allows classification only."
	if selected in Data.ENEMIES:
		words = "Combat settings start with the actual game scene. Turning off combat hides those settings and keeps your edits."
	_copy(444, words)
	_help("combat")


func _number(field: String, y: int) -> void:
	var spec: Array = Data.FIELDS[field]
	label(detail, Rect2(25, y, 155, 36), spec[0], 14)
	var bar := HSlider.new()
	bar.add_theme_stylebox_override("slider", style(Color("304356"), 3, 3))
	bar.add_theme_stylebox_override("grabber_area", style(MINT.darkened(0.15), 3, 3))
	bar.add_theme_stylebox_override("grabber_area_highlight", style(MINT, 3, 3))
	bar.min_value = spec[1]
	bar.max_value = spec[2]
	bar.step = spec[3]
	bar.value = _get_value(field)
	put(detail, bar, Rect2(180, y + 3, 217, 30))
	var box := SpinBox.new()
	box.get_line_edit().add_theme_stylebox_override("normal", style(Color("091520"), 4, 4))
	box.get_line_edit().add_theme_color_override("font_color", MINT)
	box.get_line_edit().select_all_on_focus = true
	box.suffix = spec[4]
	box.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	box.get_line_edit().add_theme_font_size_override("font_size", 13)
	put(detail, box, Rect2(406, y, 118, 36))
	bar.share(box)
	bar.value_changed.connect(_write.bind(field))
	_bind_control(field, box, y)
	bar.mouse_entered.connect(_help.bind(field))
	box.get_line_edit().focus_entered.connect(_help.bind(field))


func _bind_control(field: String, control: Control, y: int) -> void:
	controls[field] = control
	var stock = Data.records[selected].stock[field]
	var caption: String = "Reset" if field in Data.GENERAL else "Reset " + String.num(stock, 3) + " " + Data.FIELDS[field][4]
	var reset := button(detail, Rect2(538, y, 139, 36), caption, _reset_one.bind(field))
	reset.tooltip_text = "Restore " + str(stock)
	for item in [control, reset]:
		item.mouse_entered.connect(_help.bind(field))
		item.focus_entered.connect(_help.bind(field))


func _help(field: String) -> void:
	var info: Array = DESCRIPTIONS[field] if field in DESCRIPTIONS else Data.FIELDS[field]
	var stock = Data.records[selected].stock[field]
	var text := str(stock)
	if field == "combat":
		text = "Combat" if stock else "Non-combat"
	_guide(info[0], info[-1], "Default   " + text + (" " + str(info[4]) if field in Data.FIELDS else ""))
	if field in ["faction", "attitude"]:
		host.note.text = "This label belongs to the lab. Changing it does not change the character’s AI."


func _text_edit(text: String, field: String) -> void:
	if text.strip_edges().is_empty():
		return
	Data.set_field(edits, selected, field, text.strip_edges())
	if field == "title":
		heading.text = text
		list.get_child(matches.find(selected)).text = "  " + text
	host.changed.emit()


func _finish_text(edit: LineEdit, field: String, id: String) -> void:
	if id == selected and controls.get(field) == edit:
		edit.text = _get_value(field)
		if state.query != "":
			_refresh.call_deferred(false)


func _choose(index: int, field: String, choices: Array) -> void:
	_write(choices[index], field)


func _write(v: Variant, field: String) -> void:
	if field in Data.FIELDS:
		v = roundi(v) if Data.FIELDS[field][3] == 1 else v
	Data.set_field(edits, selected, field, v)
	host.changed.emit()
	if field in Data.GENERAL:
		_refresh(false)
	else:
		_help(field)


func _reset_one(field: String) -> void:
	get_viewport().gui_release_focus()
	Data.set_field(edits, selected, field, Data.records[selected].stock[field])
	_refresh(false)
	host.changed.emit()


func reset_section() -> void:
	for field in reset_fields:
		Data.set_field(edits, selected, field, Data.records[selected].stock[field])
	_refresh(false)
	host.changed.emit()
