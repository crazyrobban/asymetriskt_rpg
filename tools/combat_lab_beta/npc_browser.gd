extends "res://tools/combat_lab_beta/chrome.gd"
## NPC browser and temporary overrides. Capabilities come from the game scene,
## even if the designer changes its category in Config.
signal detection_changed
signal chosen
signal inspect_config(id: String)
signal reset_subject
const Data := preload("res://tools/combat_lab_beta/npc_catalog.gd")
const Study := preload("res://tools/combat_lab_beta/npc_study.gd")
const Chrome := preload("res://tools/combat_lab_beta/chrome.gd")
var edits := {}
var setup := Study.DEFAULTS.duplicate()
var mode := 1
var kind := "All types"
var query := ""
var ids := []
var list := ItemList.new()
var search := LineEdit.new()
var count: Label
var controls: Chrome
var controls_by_key := {}
var filter: OptionButton
var types: OptionButton


func _ready() -> void:
	surface(Rect2(0, 0, 256, 548))
	label(self, Rect2(14, 4, 140, 32), "NPC LIBRARY", 13, DIM)
	count = label(self, Rect2(145, 4, 96, 32), "", 13, MINT)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	filter = options(self, Rect2(12, 38, 113, 32), ["All", "Combat", "Non-combat"], mode, func(i):
		mode = i
		refresh())
	var kinds := ["All types"] + Data.TYPES
	types = options(self, Rect2(130, 38, 114, 32), kinds, 0, func(i):
		kind = kinds[i]
		refresh())
	for menu in [filter, types]:
		menu.add_theme_font_size_override("font_size", 13)
	search.placeholder_text = "Search NPCs…"
	search.clear_button_enabled = true
	search.add_theme_font_size_override("font_size", 14)
	search.add_theme_stylebox_override("normal", style(Color("091520")))
	put(self, search, Rect2(12, 77, 232, 32))
	search.text_changed.connect(func(q):
		query = q.strip_edges()
		refresh())
	search.text_submitted.connect(func(_q): search.release_focus())
	list.add_theme_stylebox_override("panel", style(Color("091520")))
	list.add_theme_stylebox_override("selected", style(ACTIVE))
	list.add_theme_stylebox_override("selected_focus", style(ACTIVE))
	list.add_theme_constant_override("v_separation", 9)
	list.add_theme_font_size_override("font_size", 14)
	list.add_theme_color_override("font_color", INK)
	put(self, list, Rect2(12, 116, 232, 116))
	list.item_selected.connect(func(i):
		list.release_focus()
		choose(ids[i]))


func refresh(force := false) -> void:
	ids.clear()
	list.clear()
	for id in Data.catalog():
		if mode and Data.value(edits, id, "combat") != (mode == 1): continue
		if kind != "All types" and Data.value(edits, id, "kind") != kind: continue
		var title: String = Data.value(edits, id, "title")
		if not query.is_empty() and not title.containsn(query): continue
		ids.append(id)
		list.add_item(title)
	count.text = "%d found" % ids.size()
	if ids.is_empty():
		list.add_item("No matching NPCs")
		list.set_item_disabled(0, true)
	if not ids.is_empty() and setup.id not in ids:
		choose(ids[0])
	elif force:
		choose(setup.id)
	elif setup.id in ids:
		list.select(ids.find(setup.id))
		list.ensure_current_is_visible()


func choose(id: String) -> void:
	setup.id = id
	if id in ids:
		list.select(ids.find(id))
		list.ensure_current_is_visible()
	_build()
	chosen.emit()


func _build() -> void:
	if controls:
		controls.hide()
		controls.queue_free()
	controls_by_key.clear()
	controls = Chrome.new()
	put(self, controls, Rect2(0, 237, 256, 311))
	var id: String = setup.id
	var title: String = Data.value(edits, id, "title")
	label(controls, Rect2(14, 0, 229, 30), title, 16, INK).tooltip_text = title
	var enemy := id in Data.ENEMIES
	_menu("fixed", "Mode", 34, ["Active", "Stationary"], int(setup.fixed))
	label(controls, Rect2(14, 73, 110, 31), "Starting gap", 14)
	var gap := SpinBox.new()
	gap.min_value = 0.9
	gap.max_value = 13.5
	gap.step = 0.05
	gap.value = setup.gap
	gap.suffix = "m"
	gap.get_line_edit().select_all_on_focus = true
	gap.get_line_edit().add_theme_font_size_override("font_size", 14)
	gap.get_line_edit().add_theme_color_override("font_color", MINT)
	gap.get_line_edit().add_theme_stylebox_override("normal", style(Color("091520")))
	put(controls, gap, Rect2(125, 73, 119, 31))
	gap.value_changed.connect(func(n):
		setup.gap = n
		chosen.emit())
	controls_by_key.gap = gap
	if enemy:
		if setup.fixed:
			_menu("attack", "Attack", 111, ["In range", "On command", "Disabled"], setup.attack)
		else:
			_menu("alert", "Awareness", 111, ["Unaware", "Alerted"], int(setup.alert))
		_toggle("sneak", "Sneaking for detection", 147)
		_toggle("endless", "Unlimited NPC health", 178)
		_toggle("ranges", "Show range rings", 209)
	else:
		var words := "Daily routine   ·   No combat AI\nWalk up to test reactions. Swing to check whether the NPC responds to contact."
		if id == "crow": words = "Wildlife   ·   Approach the crow, then back away. The game controls its flight and return."
		if id in Study.Civilian.WALKERS: words = "Active follows a short route. Stationary keeps the NPC at the starting point. Try approaching from the front."
		var blurb := label(controls, Rect2(14, 107, 227, 125), words, 14, DIM)
		blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if id not in Study.Civilian.WALKERS:
			controls_by_key.fixed.set_item_text(int(setup.fixed), "Routine")
			controls_by_key.fixed.disabled = true
	button(controls, Rect2(12, 251, 103, 37), "Reset NPC", reset_subject.emit)
	button(controls, Rect2(121, 251, 123, 37), "Edit in Config", inspect_config.emit.bind(id))


func _menu(key: String, caption: String, y: int, choices: Array, selected: int) -> void:
	label(controls, Rect2(14, y, 92, 31), caption, 14)
	var field := options(controls, Rect2(106, y, 138, 31), choices, selected, func(i):
		setup[key] = i if key == "attack" else bool(i)
		_build()
		chosen.emit())
	controls_by_key[key] = field


func _toggle(key: String, caption: String, y: int) -> void:
	var box := CheckBox.new()
	box.text = caption
	box.button_pressed = setup[key]
	box.add_theme_font_size_override("font_size", 14)
	put(controls, box, Rect2(10, y, 237, 30))
	box.toggled.connect(func(on):
		box.release_focus()
		setup[key] = on
		if key == "sneak": detection_changed.emit())
	controls_by_key[key] = box
