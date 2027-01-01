extends "res://tools/game_lab/armour_setup.gd"
## Shares the weapon editor’s group menu, number fields, lists and guide.
var groups := {}
var links := {}
var totals: Label


func _editor() -> void:
	modifier_edit.clear()
	expanded.clear()
	list_filters.clear()
	var title: String = A.SINGULAR[kind]
	var caption := ("NEW " if creating else "EDIT ") + title.to_upper()
	if work.title(id): caption += "    /    " + work.title(id)
	_shell(caption, ("Create " if creating else "Save ") + title, _save)
	_layout()
	groups = A.groups(kind)
	links = A.LINKS.duplicate()
	if kind == "Armour":
		var data := work.values(id)
		for title_key in A.LEGACY:
			var key: String = A.LEGACY[title_key]
			if data.get(key, []) or work.rows[id].fields.has(key): links[title_key] = key
	_menu({"PROPERTIES": ["Identity"] + groups.keys(), "ADDITIONAL": links.keys()})
	open_group("Protection" if creating and kind == "Armour" else "Identity")
	if group == "Identity": name_field.grab_focus()


func _marks() -> void:
	var row: Dictionary = work.rows[id]
	var issue := _issue()
	next_button.disabled = not issue.is_empty()
	notice.text = issue
	if not issue:
		if returning: notice.text = "Save and return to the armour piece. This entry stays saved even if you cancel the piece."
		elif kind == "Armour": notice.text = "Save writes this piece to the project library. Variants follow inherited settings."
		else: notice.text = "Saving updates all pieces that inherit these settings. Their individual changes stay in place."
	for title in markers:
		var changed: bool = title=="Modifiers" and row.get("local_entries",{})!=initial.get("local_entries",{})
		var keys: Array = property_groups.get(title, [])
		if title == "Identity":
			changed = row.title != initial.title or row.note != initial.note or row.parent != initial.parent
		for key in keys:
			if row.fields.get(key) != initial.fields.get(key) or Book.Entries.rule(row, key) != Book.Entries.rule(initial, key): changed = true
		markers[title].text = "  " + title + ("    •" if changed else "")
		tint(markers[title], title == group)
	if group == "Protection" and is_instance_valid(totals):
		var data := work.values(id)
		var values := []
		for key in A.FACTORS: values.append(String.num(A.protection(data, key), 2))
		totals.text = "Slashing   %s       Piercing   %s       Blunt   %s" % values


func open_group(title: String) -> void:
	get_viewport().gui_release_focus()
	group = title
	heading.text = title
	totals = null
	_empty(body)
	fields.clear()
	scroll.scroll_vertical = 0
	y = 0
	if title == "Modifiers":
		_help("Modifiers","Choose a stat or numerical property. Edit local bonuses here and disable inherited bonuses individually.")
		preload("res://tools/game_lab/weapon_modifier_list.gd").owner_page(self,id)
	elif title == "Identity": _identity()
	elif title in groups:
		if title == "Protection":
			var intro := "Protection for a piece with 100 base points" if kind == "Armour types" else "Final protection   /   Base points × percentage"
			label(body, Rect2(10, 0, 585, 25), intro, 13, DIM)
			totals = label(body, Rect2(10, 22, 585, 33), "", 16, MINT)
			y = 56
		else: _intro("Change a value here or use Restore base to follow the shared setting again.")
		for key in property_groups[title]: _number(key, 4 if title == "Protection" else 10)
		_explain(property_groups[title].front())
	else: _resources(title)
	body.custom_minimum_size = Vector2(606, y + 5)
	_marks()


func _caption(key: String) -> String:
	return A.caption(key)


func _base(key: String):
	if kind == "Armour": return A.resolve(work, id, key).data[key]
	return super._base(key)


func _source(key: String) -> String:
	if kind == "Armour": return A.resolve(work, id, key).sources.get(key, "Default")
	return super._source(key)


func _explain(key: String) -> void:
	var spec: Book.S.Property = work.properties(kind)[key]
	var help_text: String = A.HELP.get(key, "")
	var note := "Design setting. This saves the value for later balancing. It does not change movement, wear or equipment restrictions yet."
	if key in A.FACTORS:
		help_text = "100% keeps the base protection. Example with 80 base points at 120% gives 80 × 1.2 = 96 protection points."
		note = "These are protection points for comparing designs in Game Lab. They do not determine hit damage in the game yet."
	elif key in A.RESISTS:
		help_text = "This adds percentage points to the wearer’s resistance while equipped."
	if key in A.RESISTS or key in ["weight", "noise", "base_protection"]:
		note = "Equip the piece in Characters to include its values in the lab’s calculated stats. This does not change the live game."
	var context := "Default    " + _value(spec.default_value, spec.unit) + "\nBase    " + _value(_base(key), spec.unit) + "   ·   " + _source(key)
	if kind != "Armour": context += "\n\nPieces with a local change keep their own value."
	_help(_caption(key), help_text, context, note)


func _identity() -> void:
	var info: String = {
		"Armour": "Choose a slot, a construction and an optional material. Type and material changes update inherited values. Local changes stay with the piece.",
		"Armour types": "A type describes how armour is built. For example, chainmail can resist slashes well and offer less protection against blunt impacts.",
		"Materials": "Give a material shared properties. Mithril might resist magic and carry the Metal tag. Set the weight in kilograms on each finished piece."
	}[kind]
	_help(A.SINGULAR[kind].capitalize(), info, "Choose a parent to reuse another definition in this category. Leave it empty to start independently.", "Use the groups on the left. A dot marks a group you changed. Save applies all groups together.")
	var row: Dictionary = work.rows[id]
	label(body, Rect2(10, 0, 143, 38), "Name", 14)
	name_field = LineEdit.new()
	name_field.max_length = 55
	name_field.text = row.title
	name_field.placeholder_text = {"Armour types": "For example, Brigandine", "Materials": "For example, Silver", "Armour": "Name this piece"}[kind]
	name_field.text_changed.connect(func(value):
		row.title = value
		_marks())
	put(body, name_field, Rect2(165, 0, 431, 38))
	label(body, Rect2(10, 51, 152, 38), "Inherit from", 14)
	var parents := [""] + work.ids(kind).filter(func(k): return id not in work.lineage(k))
	fields.parent = options(body, Rect2(165, 51, 431, 38), parents.map(work.title), parents.find(row.parent), func(i):
		row.parent = parents[i]
		_refresh())
	y = 102
	if kind == "Armour":
		for key in PICK: _selector(key)
	label(body, Rect2(10, y, 150, 34), "Description", 14)
	note_field = TextEdit.new()
	note_field.placeholder_text = "Optional design notes"
	note_field.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	note_field.text = row.note
	note_field.text_changed.connect(func():
		row.note = note_field.text
		_marks())
	put(body, note_field, Rect2(165, y, 431, 105))
	y += 119
	_identity_info()


func _selector(key: String) -> void:
	var row: Dictionary = work.rows[id]
	var entries: Array = A.SLOTS if key == "slot" else [""] + work.ids(work.properties(kind)[key].target_kind)
	var captions := ["Choose a slot…"] + entries.slice(1) if key == "slot" else entries.map(work.title)
	var caption: String = PICK.get(key, key.capitalize())
	label(body, Rect2(10, y, 150, 38), caption, 14)
	fields[key] = options(body, Rect2(165, y, 276, 38), captions, entries.find(work.values(id)[key]), func(i):
		work.edit_field(id, key, entries[i])
		_refresh())
	var restore := button(body, Rect2(451, y, 145, 38), "Restore base", _restore.bind(key))
	restore.disabled = not row.fields.has(key) or (not row.parent and key in ["slot", "armour_type"])
	restore.tooltip_text = "Follow " + _source(key)
	y += 51


func _resources(title: String) -> void:
	var key: String = links[title]
	var help_text: String = {
		"Traits": "Attach traits that the wearer gains while equipped. A piece can receive traits from both its material and its construction.",
		"Tags": "Tags describe the equipment to other rules. For example, Iron can supply Metal and Ferrous to every piece made from it.",
		"Effects": "Link existing effects that can trigger while this piece is equipped. Repeated links to the same effect count once."
	}.get(title, "Link an existing definition. Use Restore base to follow the parent again.")
	_help(title, help_text, "Source    ·    " + _source(key), "Add definitions in Game Data. Removing a link here leaves its shared definition available elsewhere.")
	if work.properties(kind)[key].multiple: _links(key)
	else: _selector(key)
