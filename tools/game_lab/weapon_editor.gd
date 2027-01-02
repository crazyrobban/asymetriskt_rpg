extends "res://tools/game_lab/weapon_setup.gd"
## Property pages stay in the same editing session until Save or Cancel.
const LINKS := Gear.LINKS
const ModifierNames := preload("res://tools/game_lab/modifier_names.gd")
const Scope := preload("res://tools/game_lab/weapon_scope.gd")
var scope := Scope.new()
var nested_type := false


func _editor() -> void:
	var creating := not is_type and not live.rows.has(id)
	var prefix := "WEAPON TYPE" if is_type else "WEAPON"
	if is_type and not live.rows.has(id): prefix = "NEW WEAPON TYPE    /    3 of 3    Properties"
	if creating: _shell("NEW WEAPON    /    " + work.title(parent_id), "Create weapon", _save)
	else: _shell(prefix + "    /    " + work.title(id), "Save weapon type" if is_type else "Save weapon", _save)
	modifier_edit.clear()
	_layout()
	_begin_design()
	scope.setup(self)
	_nav()
	open_group("Identity" if creating else "Physical")
	notice.text = "Save writes this definition to the project library. Publish separately when you are ready."
	if nested_type:
		notice.text = "Apply returns to your draft. Save the original draft to keep these shared changes."
	if creating:
		notice.text = "Name your weapon. You can keep every setting from its type or customise any group."
		name_field.grab_focus()


func _number(key: String, gap := 10) -> void:
	super._number(key,gap)
	var box := fields[key].get_parent() as Control
	var help := button(box,Rect2(392,46,38,38),"?",scope.explain.bind("Override"))
	help.tooltip_text = Scope.HELP["Override"]
	help.accessibility_name = "About overriding a value"


func _save() -> void:
	if modifier_edit: return
	get_viewport().gui_release_focus()
	var row: Dictionary = work.rows[id]
	row.title = row.title.strip_edges()
	var issue := _name_error(row.title)
	if row.note.length() > 240: issue = "Shorten the description in Identity to 240 characters or fewer."
	if not is_type and not row.parent: issue = "Choose a weapon type in Identity."
	if not issue: issue = work.validate(true, true)
	if issue:
		_warn(issue)
		return
	var changes := _changed_profiles()
	for key in work.rows:
		if key != id and key not in changes and work.rows[key] != session_start.get(key): changes.append(key)
	if not _commit(changes): return
	if pending_weapon:
		applied.emit(id)
		_resume_weapon(id)
	else:
		_close()
		applied.emit(id)


func _nav() -> void:
	var groups := ["Identity","Physical","Damage","Impact","Defence","Requirements"]
	if Gear.active(work,id,"Ammunition"): groups.append("Ammunition")
	var sections := {"PROPERTIES": groups, "ABILITIES": ["Skills","Traits","Effects","Modifiers"],
		"ADDITIONAL": ["Stats","Proficiency","Tags","References","Animations","AI behaviour","Property groups"]}
	if is_type:
		for key in ["Ranged combat","Magic"]:
			if Gear.active(work,id,key): sections.ADDITIONAL.append(key)
	_menu(sections,not is_type)


func _changed_profiles() -> Array:
	return work.ids("Proficiency").filter(func(k): return work.rows[k] != session_start.get(k))


func _trait_changes(row: Dictionary, prefix: String) -> Dictionary:
	var result := {}
	var patches: Dictionary = Book.Entries.rule(row,"traits").get("patches",{})
	for target in patches:
		for source in patches[target]:
			for key in patches[target][source]:
				if key.begins_with(prefix): result[[target,source,key]] = patches[target][source][key]
	return result


func _marks() -> void:
	scope.pending(self)
	var row: Dictionary = work.rows[id]
	if not is_type and not live.rows.has(id):
		var problem := _name_error(row.title)
		next_button.disabled = not problem.is_empty()
		next_button.tooltip_text = problem
		if problem: notice.text = problem + " Open Identity to edit the weapon name."
		elif not _changed_profiles(): notice.text = "Create weapon saves this item to the project library."
	for title in markers:
		var b: Button = markers[title]
		var dirty := false
		var keys: Array = property_groups.get(title, []).duplicate()
		keys.append_array(_extra_keys(title))
		if title in ["Modifiers","Effects"]:
			var prefix := "mod:" if title=="Modifiers" else "fx:"
			dirty = _trait_changes(row,prefix)!=_trait_changes(initial,prefix)
		elif title == "Damage":
			keys.append_array(["traits","modifiers","material"])
		elif title == "Stats":
			dirty = row.get("stat_entries",{}) != initial.get("stat_entries",{})
			keys.append_array(["traits","modifiers","material"])
			for field in work.properties(kind):
				if work.properties(kind)[field].numeric: keys.append(field)
		elif title == "Proficiency":
			dirty = row.get("levels") != initial.get("levels") or not _changed_profiles().is_empty()
		elif title == "Identity":
			dirty = row.title != initial.title or row.note != initial.note or row.parent != initial.parent
		elif title in ["Skills", "Animations"]:
			dirty = row.moves != initial.moves
			keys.append("moveset")
		if title in ["Modifiers","Stats","Damage"] and row.get("local_entries",{})!=initial.get("local_entries",{}): dirty = true
		for key in keys:
			if row.fields.get(key) != initial.fields.get(key) or Book.Entries.rule(row, key) != Book.Entries.rule(initial, key): dirty = true
		b.text = "  " + _page_label(title) + ("    •" if dirty else "")
		tint(b, group == title)
		if group != title: b.add_theme_stylebox_override("normal", style(PANEL, 4, 3))
	_refresh_headers()


func _begin_design() -> void:
	pass


func _extra_keys(_title: String) -> Array:
	return []


func _page_label(title: String) -> String:
	return title


func _design_page(_title: String) -> bool:
	return false


func open_group(title: String) -> void:
	if modifier_edit: return
	get_viewport().gui_release_focus()
	group = title
	heading.text = title
	_empty(body)
	fields.clear()
	scroll.scroll_vertical = 0
	y = 0
	_marks()
	if _design_page(title): pass
	elif title == "Identity": _identity_page()
	elif title == "Property groups": _group_page()
	elif Gear.GROUPS.has(title):
		_intro("Enter a different value to change it here. Restore base follows the original setting again.")
		for key in property_groups[title]: _number(key)
		_explain(property_groups[title].front())
	else: _resources(title)
	body.custom_minimum_size = Vector2(606, y + 5)
	scope.refresh(self)


func _resources(_title: String) -> void:
	pass


func _explain(key: String) -> void:
	var spec: Book.S.Property = work.properties(kind)[key]
	var shared := work.affected_weapons(id, "", key)
	var note := "Saved for balancing. This setting has no gameplay effect yet."
	if Book.S.WEAPON.has(key):
		note = "This setting affects axe combat in Playtest."
		if key in ["reach", "mass", "push", "stagger"]: note += " Test its effect against the training dummy."
	var context := "Default    " + _value(spec.default_value, spec.unit) + "\nBase    " + _value(_base(key), spec.unit) + "   ·   " + _source(key)
	if shared: context += "\n\nAlso used by " + ", ".join(shared.map(work.title))
	else: context += "\n\nNo other weapons currently follow this value."
	_help(Gear.caption(key), Gear.HELP.get(key, Layout.HINTS.get(key, "")), context, note)


func _identity_page() -> void:
	var row: Dictionary = work.rows[id]
	if is_type:
		_help("Identity", "Use an existing type when weapons share their rules. Create a new type when several weapons need their own shared defaults.", "Changing the parent updates inherited values. Local edits stay in place.", "Wielding and combat methods describe the equipment. They do not create new grips, attacks or spell mechanics.")
	else:
		_help("Individual weapon", "Give this weapon a unique name. It already has the type’s stats, skills, animations and proficiency rules. Change only what makes it different.", "Restore base removes one local change. Inherited settings continue to follow the selected type.", "Wielding and combat methods come from the weapon type. Edit the type to change them for the whole family.")
	label(body, Rect2(10, y, 154, 38), "Name", 14)
	var edit := LineEdit.new()
	name_field = edit
	edit.placeholder_text = "Type name" if is_type else "Weapon name, for example Frostbite"
	edit.text = row.title
	edit.max_length = 55
	edit.text_changed.connect(func(v):
		row.title = v
		_marks())
	put(body, edit, Rect2(165, y, 431, 37))
	y += 47
	label(body, Rect2(10, y, 154, 38), "Inherit from" if is_type else "Weapon type", 14)
	var parents := [""] + work.weapon_types(id)
	if row.parent and not row.parent in parents: parents.append(row.parent)
	var names := ["None" if is_type else "Choose a weapon type…"]
	for key in parents.slice(1): names.append(work.type_label(key))
	type_field = options(body, Rect2(165, y, 431, 37), names, parents.find(row.parent), func(i):
		row.parent = parents[i]
		if not is_type and not live.rows.has(id):
			parent_id = row.parent
			step_label.text = "NEW WEAPON    /    " + work.title(parent_id)
		_nav()
		open_group(group))
	if not is_type: type_field.set_item_disabled(0, true)
	y += 47
	label(body, Rect2(10, y, 154, 38), "Description", 14)
	var notes := TextEdit.new()
	note_field = notes
	notes.placeholder_text = "Optional description"
	notes.text = row.note
	notes.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	notes.text_changed.connect(func():
		row.note = notes.text
		_marks())
	put(body, notes, Rect2(165, y, 431, 71))
	y += 88
	for keys in [Gear.GRIPS, Gear.METHODS]:
		label(body, Rect2(10, y, 310, 33), "Wielding" if keys == Gear.GRIPS else "Combat methods", 15, GOLD)
		if not is_type and not keys.any(func(key): return row.fields.has(key)):
			label(body, Rect2(10, y + 34, 585, 38), Gear.summary(work.values(id), keys), 15, MINT)
			y += 83
			continue
		var restore := button(body, Rect2(454, y, 142, 32), "Restore base", func():
			for key in keys: row.fields.erase(key)
			_nav()
			open_group(group))
		restore.disabled = not keys.any(func(key): return row.fields.has(key))
		y += 42
		for i in keys.size():
			var key: String = keys[i]
			var check := CheckBox.new()
			check.disabled = not is_type
			check.text = Gear.caption(key)
			check.button_pressed = work.values(id)[key]
			check.toggled.connect(func(on):
				work.edit_field(id, key, on)
				restore.disabled = not keys.any(func(k): return row.fields.has(k))
				_nav())
			put(body, check, Rect2(8 + i * 182, y, 181, 37))
			fields[key] = check
		y += 56


func _group_page() -> void:
	_intro("Add or hide optional property groups here. Stored values are kept when a group is hidden.")
	_help("Property groups", "A group keeps related settings together. Ranged weapons start with range and ammunition settings, for example.", "Restore lets the parent type or the selected combat methods decide which groups appear.", "Core weapon properties stay available for every weapon. These switches only change which optional settings are shown.")
	for title in Gear.OPTIONAL:
		var key := Gear.flag(title)
		var box := _card(body, Rect2(5, y, 597, 86), RAISED)
		var check := CheckBox.new()
		check.text = title
		check.button_pressed = Gear.active(work, id, title)
		put(box, check, Rect2(10, 4, 278, 39))
		var captions: Array = property_groups[title].map(Gear.caption)
		label(box, Rect2(20, 43, 480, 30), ", ".join(captions), 13, DIM)
		var reset := button(box, Rect2(440, 23, 140, 37), "Restore", func():
			work.rows[id].fields.erase(key)
			_nav()
			open_group(group))
		reset.disabled = not work.rows[id].fields.has(key)
		check.toggled.connect(func(on):
			work.rows[id].fields[key] = on
			reset.disabled = false
			_nav())
		fields[key] = check
		y += 96
