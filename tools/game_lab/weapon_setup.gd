extends "res://tools/combat_lab_beta/chrome.gd"
## Build a single record against a private copy. Cancel leaves the draft and
## its undo history intact. Save commits one change, even after many pages.
const Book := preload("res://game_data/library.gd")
const Gear := Book.S.Gear
const DARK := Color("09141f")
signal applied(id: String)
var live: Book
var work: Book
var kind := ""
var id := ""
var initial := {}
var choices := {}
var title_text := ""
var description := ""
var parent_id := ""
var types := []
var stage := Control.new()
var notice: Label
var next_button: Button
var checks := {}
var name_field: LineEdit
var note_field: TextEdit
var type_field: OptionButton
var type_info: Label
var pending_weapon := {}
var is_type: bool:
	get: return kind == "Weapon types"


func _ready() -> void:
	surface(Rect2(0, 0, 1280, 720), DARK)
	put(self, stage, Rect2(0, 0, 1280, 720))
	hide()


func start(source: Book, category: String, existing := "") -> void:
	get_viewport().gui_release_focus()
	live = source
	work = Book.new()
	work.install(source.snapshot())
	kind = category
	id = existing
	choices = {}
	title_text = ""
	description = ""
	parent_id = ""
	show()
	if id:
		initial = work.rows[id].duplicate(true)
		_editor()
	elif is_type: _functionality()
	else: _identity()


func _empty(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()


func _card(node: Control, rect: Rect2, color := PANEL) -> Panel:
	var card := Panel.new()
	card.add_theme_stylebox_override("panel", style(color, 8, 0))
	put(node, card, rect)
	return card


func _words(node: Control, rect: Rect2, words: String, px := 14, color := DIM) -> Label:
	var item := label(node, rect, words, px, color)
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	item.tooltip_text = words
	return item


func _shell(step: String, action: String, callback: Callable) -> void:
	get_viewport().gui_release_focus()
	_empty(stage)
	_card(stage, Rect2(0, 0, 1280, 62))
	label(stage, Rect2(28, 0, 120, 62), "GAME LAB", 19)
	label(stage, Rect2(162, 0, 710, 62), step, 15, MINT)
	_card(stage, Rect2(0, 652, 1280, 68))
	notice = label(stage, Rect2(170, 655, 702, 58), "", 14, DIM)
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button(stage, Rect2(889, 666, 125, 40), "Cancel", cancel)
	next_button = button(stage, Rect2(1025, 666, 226, 40), action, callback)
	tint(next_button, true)


func _warn(message: String) -> void:
	notice.text = message
	notice.add_theme_color_override("font_color", GOLD)


func _switch_creation() -> void:
	if not is_type:
		pending_weapon = {"title": title_text, "note": description, "parent": parent_id}
		start(live, "Weapon types")
	elif pending_weapon: _resume_weapon()
	else: start(live, "Weapons")


func _resume_weapon(saved_type := "") -> void:
	var pending := pending_weapon
	pending_weapon = {}
	kind = "Weapons"
	id = ""
	work = Book.new()
	work.install(live.snapshot())
	title_text = pending.title
	description = pending.note
	parent_id = saved_type if saved_type else pending.parent
	_identity()


func cancel() -> void:
	if pending_weapon:
		_resume_weapon()
		return
	_close()


func _close() -> void:
	get_viewport().gui_release_focus()
	hide()
	_empty(stage)
	work = null


func _functionality() -> void:
	_shell("NEW WEAPON TYPE    /    1   Functionality", "Next   ·   Name and type  ›", _identity)
	label(stage, Rect2(90, 94, 1030, 46), "How can this weapon family be used?", 29)
	_words(stage, Rect2(92, 151, 1100, 44), "A type is a reusable blueprint. Select all the options you want its weapons to share. You can change them later.", 16)
	label(stage, Rect2(92, 210, 900, 33), "Wielding", 19)
	label(stage, Rect2(92, 391, 900, 33), "Combat methods", 19)
	var hints := {
		"one_handed": "Use one hand and leave the other free for a shield or another item.",
		"two_handed": "Hold the weapon with both hands. Select both grips if either one works.",
		"melee": "Make contact up close with a swing, thrust or strike.",
		"ranged": "Launch a projectile or throw the weapon at a distance.",
		"spellcasting": "Cast spells through this weapon. An enchanted blade can still be melee only."
	}
	checks.clear()
	for keys in [Gear.GRIPS, Gear.METHODS]:
		var width := 545 if keys == Gear.GRIPS else 360
		for i in keys.size():
			var key: String = keys[i]
			var box := _card(stage, Rect2(92 + i * (width + 10), 253 if width == 545 else 435, width, 125))
			var check := CheckBox.new()
			check.text = Gear.caption(key)
			check.add_theme_font_size_override("font_size", 17)
			put(box, check, Rect2(14, 9, width - 28, 40))
			var hint := _words(box, Rect2(23, 55, width - 44, 66), hints[key])
			hint.mouse_filter = MOUSE_FILTER_IGNORE
			box.gui_input.connect(func(event):
				if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
					check.button_pressed = not check.button_pressed)
			checks[key] = check
			check.button_pressed = choices.get(key, false)
			check.toggled.connect(func(on):
				choices[key] = on
				_show_choice(box, on)
				_check_function())
			_show_choice(box, check.button_pressed)
	button(stage, Rect2(92, 584, 270, 37), "Return to weapon  ›" if pending_weapon else "Create a weapon instead  ›", _switch_creation)
	_check_function()


func _show_choice(box: Panel, selected: bool) -> void:
	var paint := style(ACTIVE if selected else PANEL, 8, 0)
	paint.set_border_width_all(1)
	paint.border_color = MINT if selected else RAISED
	box.add_theme_stylebox_override("panel", paint)


func _check_function() -> void:
	next_button.disabled = not Gear.summary(choices, Gear.GRIPS) or not Gear.summary(choices, Gear.METHODS)
	notice.text = "Choose at least one grip and one combat method." if next_button.disabled else "Your choices suggest which property groups to show."


func _identity() -> void:
	_shell("NEW WEAPON TYPE    /    2   Identity" if is_type else "NEW WEAPON    /    Choose a type", "Configure type  ›" if is_type else "Create and edit  ›", _configure)
	if is_type:
		button(stage, Rect2(27, 666, 119, 40), "‹  Back", _functionality)
	label(stage, Rect2(82, 91, 1120, 47), "Name your weapon type" if is_type else "Create an individual weapon", 29)
	var intro := Gear.summary(choices, Gear.GRIPS) + "     /     " + Gear.summary(choices, Gear.METHODS)
	label(stage, Rect2(84, 146, 1112, 31), intro if is_type else "Pick an existing type. You only need to edit what makes this item different.", 16, DIM)
	var form := _card(stage, Rect2(82, 205, 573, 401))
	label(form, Rect2(24, 16, 510, 28), "Inherit from an existing type   ·   Optional" if is_type else "Weapon type", 14, MINT)
	types = [""] + work.weapon_types()
	var names := ["None   ·   Start independently" if is_type else "Choose a weapon type…"]
	for key in types.slice(1): names.append(work.type_label(key))
	type_field = options(form, Rect2(22, 49, 528, 41), names, maxi(0, types.find(parent_id)), func(i):
		parent_id = types[i]
		_identity_info())
	for i in range(1, types.size()):
		type_field.set_item_tooltip(i, "  ›  ".join(work.lineage(types[i]).map(work.title)))
	type_field.disabled = types.size() == 1
	label(form, Rect2(24, 105, 520, 27), "Type name" if is_type else "Weapon name", 14, MINT)
	name_field = LineEdit.new()
	name_field.max_length = 55
	name_field.placeholder_text = "For example, Scimitar" if is_type else "For example, Iron Scimitar"
	name_field.text = title_text
	name_field.text_changed.connect(func(value):
		title_text = value
		_identity_info())
	put(form, name_field, Rect2(22, 139, 528, 41))
	label(form, Rect2(24, 198, 480, 28), "Description   ·   Optional", 14, DIM)
	note_field = TextEdit.new()
	note_field.placeholder_text = "What do these weapons have in common?" if is_type else "What makes this item special?"
	note_field.text = description
	note_field.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	note_field.text_changed.connect(func():
		description = note_field.text
		_identity_info())
	put(form, note_field, Rect2(22, 232, 528, 141))
	var side := _card(stage, Rect2(671, 205, 527, 401))
	label(side, Rect2(24, 15, 479, 34), "When to create a type" if is_type else "What this weapon inherits", 19, GOLD)
	var help := "A type is a blueprint for a family of weapons. Start with Sword if several blades share the same setup.\n\nPlanning several scimitars or rapiers? Create Scimitar or Rapier as a type too. Choose Sword above to reuse its settings, or start independently.\n\nFor a single Iron Scimitar, create a weapon instead."
	type_info = _words(side, Rect2(24, 63, 472, 262), help if is_type else "", 15, INK)
	var switch_label := "Create a weapon instead  ›" if is_type else "+  Create a weapon type"
	button(side, Rect2(24, 339, 303, 38), "Return to weapon  ›" if pending_weapon else switch_label, _switch_creation).name = "SwitchCreation"
	_identity_info()
	if is_type: name_field.grab_focus()


func _name_error(value: String) -> String:
	var name_text := value.strip_edges()
	if not name_text: return "Enter a name to continue."
	for key in work.ids(kind):
		if key != id and work.title(key).nocasecmp_to(name_text) == 0: return "This name is already in use. Choose a different name."
	return ""


func _identity_info() -> void:
	if not is_type:
		type_info.text = "Choose a type to see its settings, skills and animations."
		if types.size() == 1: type_info.text = "No weapon types yet. Create a type first, then use it for as many weapons as you like."
		if parent_id:
			var values := work.values(parent_id)
			var moves := work.slots(parent_id)
			type_info.text = "  ›  ".join(work.lineage(parent_id).map(work.title)) + "\n\n" + Gear.summary(values, Gear.GRIPS) + "   /   " + Gear.summary(values, Gear.METHODS)
			type_info.text += "\n\n%d skills with linked animations\nBase damage    %s\nWeight    %s kg\nReach    %s cm" % [moves.size(), values.base_damage, values.mass, values.reach]
			type_info.text += "\n\nThis item follows its type until you change a value here."
	var issue := _name_error(title_text)
	if description.length() > 240: issue = "Shorten the description to 240 characters or fewer."
	if not is_type and not parent_id: issue = "Select an existing weapon type."
	next_button.disabled = not issue.is_empty()
	notice.text = issue
	if not issue and is_type and parent_id: notice.text = "Inherit settings from " + work.title(parent_id) + ". The grips and methods you chose take priority."


func _configure() -> void:
	if next_button.disabled: return
	id = work.create(kind, title_text, "", parent_id)
	if not id: return
	var row: Dictionary = work.rows[id]
	row.note = description
	if is_type:
		for keys in [Gear.GRIPS, Gear.METHODS]:
			if not parent_id or Gear.summary(choices, keys) != Gear.summary(work.values(parent_id), keys):
				for key in keys: row.fields[key] = choices.get(key, false)
	initial = row.duplicate(true)
	_editor()


func _editor() -> void:
	pass
