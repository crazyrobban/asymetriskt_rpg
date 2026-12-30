extends "res://tools/game_lab/property_editor.gd"
## Keep the piece form intact while creating a reusable definition.
const A := Book.S.Armour
const PICK := {"slot": "Equipment slot", "armour_type": "Armour type", "material": "Material"}
const TARGET := {"armour_type": "Armour types", "material": "Materials"}
var form := {}
var returning := ""
var overview: Panel
var creating := false
signal definition_saved


func start(source: Book, category: String, existing := "") -> void:
	live = source
	form = {"slot": "", "armour_type": "", "material": "", "title": ""}
	returning = ""
	show()
	if category == "Armour" and not existing: _form()
	else: _begin(category, existing)


func _copy(category: String) -> void:
	kind = category
	work = Book.new()
	work.install(live.snapshot())
	fields.clear()


func _form() -> void:
	_copy("Armour")
	id = ""
	_shell("NEW ARMOUR    /    Choose the equipment", "Open editor  ›", _open_piece)
	label(stage, Rect2(68, 87, 1070, 46), "Create an armour piece", 28)
	label(stage, Rect2(70, 145, 1140, 34), "Choose where it fits, how it is built and what it is made of. Give the piece its own name.", 16, DIM)
	var box := _card(stage, Rect2(68, 201, 565, 420))
	overview = _card(stage, Rect2(647, 201, 565, 420))
	var top := 17
	for key in PICK:
		label(box, Rect2(22, top, 511, 26), PICK[key], 14, MINT)
		var items: Array = A.SLOTS if key == "slot" else [""] + work.ids(TARGET[key])
		var names := ["Choose a slot…"] + items.slice(1) if key == "slot" else ["Choose a type…" if key == "armour_type" else "No material"] + items.slice(1).map(work.title)
		fields[key] = options(box, Rect2(22, top + 32, 520 if key == "slot" else 368, 40), names, items.find(form[key]), func(i):
			form[key] = items[i]
			_preview())
		if key != "slot":
			var add := button(box, Rect2(401, top + 32, 141, 40), "+  Create new", _create_link.bind(key))
			add.name = "Create_" + key
			add.tooltip_text = "Create a reusable " + PICK[key].to_lower() + " and return to this form."
		top += 95
	label(box, Rect2(22, top, 500, 26), "Armour name", 14, MINT)
	name_field = LineEdit.new()
	name_field.placeholder_text = "For example, Royal Mithril Breastplate"
	name_field.max_length = 55
	name_field.text = form.title
	name_field.text_changed.connect(func(value):
		form.title = value
		_check_form())
	put(box, name_field, Rect2(22, top + 32, 520, 40))
	_preview()


func _check_form() -> void:
	var issue := _name_error(form.title)
	if not form.armour_type: issue = "Choose or create an armour type."
	if not form.slot: issue = "Choose an equipment slot."
	next_button.disabled = not issue.is_empty()
	notice.text = issue if issue else "You can customise inherited settings in the editor."


func _preview() -> void:
	_check_form()
	_empty(overview)
	label(overview, Rect2(24, 16, 512, 29), "INHERITED SETTINGS", 13, GOLD)
	var top := 57
	for key in TARGET:
		var link: String = form[key]
		var desc := "Choose a construction such as Plate or Chainmail. It sets protection percentages, mobility restriction and noise." if key == "armour_type" else "A material can supply resistances, traits and effects. You can also leave it empty."
		if link:
			var data := work.values(link)
			var lines := []
			if key == "armour_type":
				lines.append("Slash %d%%     Pierce %d%%     Blunt %d%%" % [data.slash_factor, data.pierce_factor, data.blunt_factor])
				lines.append("Mobility restriction %d     Noise %d" % [data.restriction, data.noise])
			else:
				for stat in A.RESISTS:
					if data[stat]: lines.append("%s   %d%%" % [A.caption(stat), data[stat]])
			for field in A.LINKS.values():
				if data[field]: lines.append(field.capitalize() + "    ·    " + ", ".join(data[field].map(work.title)))
			desc = "\n".join(lines) if lines else "No extra properties yet."
		label(overview, Rect2(24, top, 516, 33), work.title(link) if link else PICK[key], 19, MINT)
		var details := _words(overview, Rect2(24, top + 40, 510, 93), desc, 14, INK)
		details.clip_text = true
		top += 144
	_words(overview, Rect2(24, 350, 510, 58), "Set the weight in kilograms on the piece. Neither the slot nor the material changes it.", 14, DIM)


func _create_link(key: String) -> void:
	returning = key
	_begin(TARGET[key], "")


func _open_piece() -> void:
	if not next_button.disabled: _begin("Armour", "")


func _begin(category: String, existing: String) -> void:
	_copy(category)
	creating = not existing
	id = existing
	if creating:
		id = work.create(kind, "New " + A.SINGULAR[kind])
		var row: Dictionary = work.rows[id]
		row.title = form.title.strip_edges() if kind == "Armour" else ""
		if kind == "Armour":
			for key in PICK:
				if form[key]: row.fields[key] = form[key]
	initial = work.rows[id].duplicate(true)
	_editor()


func _editor() -> void:
	pass


func cancel() -> void:
	if returning:
		returning = ""
		_form()
	else: _close()


func _issue() -> String:
	var row: Dictionary = work.rows[id]
	var issue := _name_error(row.title)
	if issue: return issue
	if row.note.length() > 240: return "Shorten the description in Identity to 240 characters or fewer."
	if kind == "Armour":
		var data := work.values(id)
		if not data.slot: return "Choose an equipment slot in Identity."
		if not data.armour_type: return "Choose an armour type in Identity."
	return ""


func _save() -> void:
	get_viewport().gui_release_focus()
	var row: Dictionary = work.rows[id]
	row.title = row.title.strip_edges()
	var issue := _issue()
	if not issue: issue = work.validate()
	if issue:
		_warn(issue)
		return
	if creating: id = live.create(kind, row.title, "", row.parent)
	elif row != live.rows[id]: live.checkpoint()
	live.rows[id] = row.duplicate(true)
	if returning:
		form[returning] = id
		returning = ""
		definition_saved.emit()
		_form()
	else:
		_close()
		applied.emit(id)
