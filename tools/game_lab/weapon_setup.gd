extends "res://tools/game_lab/property_editor.gd"
signal cancelled
var session_start := {}
var choices := {}
var title_text := ""
var description := ""
var parent_id := ""
var training := ""
var types := []
var checks := {}
var type_field: OptionButton
var picker: Control
var pending_weapon := false
var is_type: bool:
	get: return kind == "Weapon types"


func start(source: Book, category: String, existing := "", saved := {}) -> void:
	get_viewport().gui_release_focus()
	live = source
	work = Book.new()
	work.install(source.snapshot())
	for key in saved:
		if key!=existing and work.rows.has(key): work.rows[key] = saved[key].duplicate(true)
	session_start = work.rows.duplicate(true)
	kind = category
	id = existing
	choices = {}
	title_text = ""
	description = ""
	parent_id = ""
	training = ""
	show()
	if id:
		initial = work.rows[id].duplicate(true)
		_editor()
	elif is_type: _functionality()
	else: _pick_type()


func _pick_type() -> void:
	_empty(stage)
	picker = preload("res://tools/game_lab/weapon_picker.gd").new()
	put(stage, picker, Rect2(0, 0, 1280, 720))
	picker.chosen.connect(_new_weapon)
	picker.cancelled.connect(cancel)
	picker.create_type.connect(func():
		pending_weapon = true
		start(live, "Weapon types"))
	picker.start(work)


func _new_weapon(type_id: String) -> void:
	parent_id = type_id
	id = work.create("Weapons", "New weapon", "", type_id)
	work.rows[id].title = ""
	initial = work.rows[id].duplicate(true)
	_editor()


func _resume_weapon(saved_type := "") -> void:
	pending_weapon = false
	kind = "Weapons"
	id = ""
	work = Book.new()
	work.install(live.snapshot())
	if saved_type: _new_weapon(saved_type)
	else: _pick_type()


func cancel() -> void:
	if pending_weapon:
		_resume_weapon()
		return
	_close()
	cancelled.emit()


func _functionality() -> void:
	_shell("NEW WEAPON TYPE    /    1 of 3    Wielding and combat", "Next   ·   Name weapon type  ›", _identity)
	label(stage,Rect2(970,0,290,62),"CREATING   /   Shared weapon type",15,GOLD)
	label(stage, Rect2(90, 94, 1030, 46), "How can this weapon family be used?", 29)
	_words(stage, Rect2(92, 151, 1100, 44), "Choose what weapons of this type have in common. You can edit these shared settings later.", 16)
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
	_check_function()


func _show_choice(box: Panel, selected: bool) -> void:
	var paint := style(ACTIVE if selected else PANEL, 8, 0)
	paint.set_border_width_all(1)
	paint.border_color = MINT if selected else RAISED
	box.add_theme_stylebox_override("panel", paint)


func _check_function() -> void:
	next_button.disabled = not Gear.summary(choices, Gear.GRIPS) or not Gear.summary(choices, Gear.METHODS)
	notice.text = "Choose at least one grip and one combat method." if next_button.disabled else "Next, name your weapon type and choose a proficiency."


func _identity() -> void:
	_shell("NEW WEAPON TYPE    /    2 of 3    Name and proficiency", "Open type editor  ›", _configure)
	label(stage,Rect2(970,0,290,62),"CREATING   /   Shared weapon type",15,GOLD)
	button(stage, Rect2(27, 666, 119, 40), "‹  Back", _functionality)
	label(stage, Rect2(82, 91, 1120, 47), "Name your weapon type", 29)
	var intro := Gear.summary(choices, Gear.GRIPS) + "     /     " + Gear.summary(choices, Gear.METHODS)
	label(stage, Rect2(84, 146, 1112, 31), intro, 16, DIM)
	var form := _card(stage, Rect2(82, 205, 573, 401))
	label(form, Rect2(24, 16, 510, 28), "Which proficiency do these weapons train?", 14, MINT)
	types = [""] + work.ids("Weapon proficiencies")
	if types.size()==2: training = types[1]
	var names := ["Choose a proficiency…"] + types.slice(1).map(work.title)
	type_field = options(form, Rect2(22, 49, 528, 41), names, maxi(0, types.find(training)), func(i):
		training = types[i]
		_wizard_identity_info())
	type_field.set_item_disabled(0,true)
	label(form, Rect2(24, 105, 520, 27), "Type name", 14, MINT)
	name_field = LineEdit.new()
	name_field.max_length = 55
	name_field.placeholder_text = "For example, Scimitar"
	name_field.text = title_text
	name_field.text_changed.connect(func(value):
		title_text = value
		_wizard_identity_info())
	put(form, name_field, Rect2(22, 139, 528, 41))
	label(form, Rect2(24, 198, 480, 28), "Description   ·   Optional", 14, DIM)
	note_field = TextEdit.new()
	note_field.placeholder_text = "What do these weapons have in common?"
	note_field.text = description
	note_field.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	note_field.text_changed.connect(func():
		description = note_field.text
		_wizard_identity_info())
	put(form, note_field, Rect2(22, 232, 528, 141))
	var side := _card(stage, Rect2(671, 205, 527, 401))
	label(side, Rect2(24, 15, 479, 34), "When to create a type", 19, GOLD)
	var help := "A type supplies shared settings for individual weapons. For example, Frostbite uses Great Axe.\n\nGive Scimitar and Rapier separate types. Use tags or groups to find swords together.\n\nTypes can share a proficiency without sharing damage, skills or other settings. Create a proficiency in the Library first if you need a new one."
	_words(side, Rect2(24, 63, 472, 310), help, 15, INK)
	_wizard_identity_info()
	name_field.grab_focus()


func _wizard_identity_info() -> void:
	var issue := _name_error(title_text)
	if description.length() > 240: issue = "Shorten the description to 240 characters or fewer."
	if not training: issue = "Choose a proficiency. Add one under Weapon proficiencies if needed."
	next_button.disabled = not issue.is_empty()
	notice.text = issue
	if not issue: notice.text = "Every weapon of this type trains " + work.title(training) + "."


func _configure() -> void:
	if next_button.disabled: return
	id = work.create(kind, title_text)
	if not id: return
	var row: Dictionary = work.rows[id]
	row.note = description
	row.fields.training = training
	for keys in [Gear.GRIPS, Gear.METHODS]:
		for key in keys: row.fields[key] = choices.get(key, false)
	initial = row.duplicate(true)
	_editor()


func _editor() -> void:
	pass
