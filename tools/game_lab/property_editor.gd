extends "res://tools/combat_lab_beta/chrome.gd"
## Build a single record against a private copy. Cancel leaves the draft and
## its undo history intact. Save commits one change, even after many pages.
const Book := preload("res://game_data/library.gd")
const Layout := preload("res://tools/game_lab/editor_layout.gd")
const Gear := Layout.Weapon
const DARK := Color("09141f")
signal applied(id: String)
var persist: Callable
var live: Book
var work: Book
var kind := ""
var id := ""
var initial := {}
var stage := Control.new()
var background: Panel
var top_bar: Panel
var bottom_bar: Panel
var brand: Label
var menu_panel: Panel
var body_panel: Panel
var step_label: Label
var notice: Label
var next_button: Button
var name_field: LineEdit
var note_field: TextEdit
var group := ""
var property_groups := {}
var body: Control
var scroll: ScrollContainer
var menu: ScrollContainer
var guide: Panel
var heading: Label
var markers := {}
var menu_sections := {}
var section_headers := {}
var folded_sections := {}
var fields := {}
var expanded := {}
var list_filters := {}
var modifier_edit := {}
var modifier_grouping := "Source"
var removed_modifiers := {}
var y := 0


func _ready() -> void:
	background = surface(Rect2(0, 0, 1280, 720), DARK)
	put(self, stage, Rect2(0, 0, 1280, 720))
	hide()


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
	top_bar = _card(stage, Rect2(0, 0, 1280, 62))
	brand = label(stage, Rect2(28, 0, 120, 62), "GAME LAB", 19)
	step_label = label(stage, Rect2(162, 0, 710, 62), step, 15, MINT)
	bottom_bar = _card(stage, Rect2(0, 652, 1280, 68))
	notice = label(stage, Rect2(170, 655, 702, 58), "", 14, DIM)
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button(stage, Rect2(889, 666, 125, 40), "Cancel", cancel)
	next_button = button(stage, Rect2(1025, 666, 226, 40), action, callback)
	tint(next_button, true)


func _warn(message: String) -> void:
	notice.text = message
	notice.add_theme_color_override("font_color", GOLD)


func _commit(profiles: Array = []) -> bool:
	var row: Dictionary = work.rows[id]
	var key := id if live.rows.has(id) else live.unique_key(row.title)
	if key in profiles: key = work.unique_key(row.title)
	var changes := {key: row}
	for profile in profiles: changes[profile] = work.rows[profile]
	if persist.is_valid() and not persist.call(changes):
		_warn(live.error)
		return false
	if profiles or live.rows.get(key) != changes[key]:
		live.checkpoint()
		for name_key in changes: live.rows[name_key] = changes[name_key].duplicate(true)
	id = key
	return true


func _identity_info() -> void:
	var uuid: String = work.rows[id].uuid
	var toggle := button(body, Rect2(10, y, 586, 34), "Technical information   ›", func(): pass)
	var top := y + 40
	var panel := _card(body, Rect2(10, top, 586, 110))
	var key := id if live.rows.has(id) else "Assigned when you save"
	label(panel, Rect2(12, 5, 550, 28), "Internal name    " + key, 14, DIM)
	label(panel, Rect2(12, 37, 425, 30), uuid, 15, MINT)
	button(panel, Rect2(451, 36, 119, 32), "Copy ID", DisplayServer.clipboard_set.bind(uuid))
	label(panel, Rect2(12, 72, 562, 30), "See References in Game Data for dates and linked definitions.", 13, DIM)
	panel.hide()
	toggle.pressed.connect(func():
		panel.visible = not panel.visible
		toggle.text = "Technical information   " + ("⌄" if panel.visible else "›")
		body.custom_minimum_size.y = top + (116 if panel.visible else 0)
		if panel.visible: scroll.set_deferred("scroll_vertical", top))
	y = top


func _close() -> void:
	get_viewport().gui_release_focus()
	hide()
	_empty(stage)
	work = null


func _name_error(value: String) -> String:
	var name_text := value.strip_edges()
	if not name_text: return "Enter a name to continue."
	# Older drafts can contain repeated display names. Keep them editable.
	if live.rows.has(id) and live.title(id) == name_text: return ""
	for key in work.ids(kind):
		if key != id and work.title(key).nocasecmp_to(name_text) == 0: return "This name is already in use. Choose a different name."
	return ""


func cancel() -> void:
	_close()


func _layout() -> void:
	property_groups = Layout.groups(kind, work.properties(kind))
	if kind not in ["Weapons", "Weapon types"]:
		label(stage, Rect2(895, 0, 350, 62), "Editing project content", 14, DIM).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	menu_panel = _card(stage, Rect2(13, 75, 243, 564))
	menu = ScrollContainer.new()
	menu.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	put(stage, menu, Rect2(18, 83, 234, 548))
	body_panel = _card(stage, Rect2(267, 75, 650, 564))
	heading = label(stage, Rect2(290, 89, 588, 42), "", 23)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	put(stage, scroll, Rect2(280, 141, 628, 483))
	body = Control.new()
	scroll.add_child(body)
	guide = _card(stage, Rect2(928, 75, 338, 564))
	notice.position.x = 28
	notice.size.x = 844


func _menu(sections: Dictionary, foldable := false) -> void:
	var offset := menu.scroll_vertical
	_empty(menu)
	markers.clear()
	section_headers.clear()
	menu_sections = sections
	var list := Control.new()
	menu.add_child(list)
	for section in sections:
		if foldable:
			var header := button(list,Rect2(4,0,207,30),"",_toggle_section.bind(section))
			header.alignment = HORIZONTAL_ALIGNMENT_LEFT
			header.focus_mode = Control.FOCUS_ALL
			header.add_theme_font_size_override("font_size",11)
			header.add_theme_color_override("font_color",GOLD)
			header.add_theme_stylebox_override("normal",style(PANEL,4,3))
			section_headers[section] = header
		else:
			section_headers[section] = label(list, Rect2(12,0,200,25), section, 11, GOLD)
		for title in sections[section]:
			var b := button(list, Rect2(4,0,207,32), "", open_group.bind(title))
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.add_theme_font_size_override("font_size", 13)
			markers[title] = b
	fit_menu()
	menu.set_deferred("scroll_vertical", offset)
	_marks()


func _toggle_section(section: String) -> void:
	folded_sections[section] = not folded_sections.get(section,false)
	fit_menu()
	_refresh_headers()


func _refresh_headers() -> void:
	for section in menu_sections:
		var header: Control = section_headers[section]
		if not header is Button: continue
		var folded: bool = folded_sections.get(section,false)
		var entries: Array = menu_sections[section]
		var changed := entries.any(func(key): return markers[key].text.ends_with("•"))
		header.text = ("+  " if folded else "−  ")+section+("  •" if folded and changed else "")
		header.tooltip_text = ("Expand " if folded else "Collapse ")+section.capitalize()
		if folded and group in entries: header.tooltip_text += "   ·   Viewing "+heading.text
		if folded and changed: header.tooltip_text += "   ·   Unsaved changes"
		header.accessibility_name = header.tooltip_text
		header.add_theme_stylebox_override("normal",style(ACTIVE if folded and group in entries else PANEL,4,3))


func fit_menu() -> void:
	var list: Control = menu.get_child(0)
	var width := int(menu.size.x)-27
	var top := 0
	for section in menu_sections:
		var header: Control = section_headers[section]
		var collapsible := header is Button
		header.position.y = top
		header.size.x = width
		top += 32 if collapsible else 27
		var hidden: bool = collapsible and folded_sections.get(section,false)
		for title in menu_sections[section]:
			var item: Button = markers[title]
			item.visible = not hidden
			item.size.x = width
			item.clip_text = true
			item.add_theme_font_size_override("font_size",12 if width<180 else 13)
			if not hidden:
				item.position.y = top
				top += 34
		top += 5
	list.custom_minimum_size = Vector2(width+7,top)


func _marks() -> void:
	pass


func open_group(_title: String) -> void:
	pass


func _explain(_key: String) -> void:
	pass


func _caption(key: String) -> String:
	return Gear.caption(key)


func _intro(text: String) -> void:
	_words(body, Rect2(10, y, 590, 52), text, 14)
	y += 57


func _help(title: String, text: String, context := "", note := "") -> void:
	_empty(guide)
	label(guide, Rect2(21, 17, 290, 25), "FIELD GUIDE", 12, GOLD)
	label(guide, Rect2(21, 53, 294, 37), title, 19, MINT)
	_words(guide, Rect2(21, 105, 292, 153), text, 15, INK)
	_words(guide, Rect2(21, 273, 292, 123), context, 14, DIM)
	var box := _card(guide, Rect2(16, 402, 306, 144), DARK)
	_words(box, Rect2(14, 14, 277, 120), note, 14, GOLD)


func _base(key: String):
	return work.inherited(id, key)


func _source(key: String) -> String:
	var owner := work.origin(work.rows[id].parent, key)
	return work.title(owner) if owner else "Default"


func _value(n: float, unit: String) -> String:
	return String.num(n, 2).trim_suffix(".0") + (" " + unit if unit else "")


func _restore(key: String) -> void:
	work.reset_field(id, key)
	open_group(group)


func _number(key: String, gap := 10) -> void:
	var spec: Book.S.Property = work.properties(kind)[key]
	var local: bool = work.customised(id, key)
	var box := _card(body, Rect2(5, y, 597, 101), Color("182838"))
	label(box, Rect2(15, 8, 320, 31), _caption(key), 16)
	var source := _source(key)
	var inherited := "Inherited from " + source if source != "Default" else source
	var status := label(box, Rect2(289, 8, 290, 31), "Local" if local else inherited, 13, MINT if local else DIM)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var spin := SpinBox.new()
	spin.min_value = spec.minimum
	spin.max_value = spec.maximum
	spin.step = spec.step
	spin.suffix = spec.unit
	spin.value = work.values(id)[key]
	spin.get_line_edit().select_all_on_focus = true
	spin.get_line_edit().add_theme_color_override("font_color", MINT)
	put(box, spin, Rect2(15, 46, 174, 38))
	fields[key] = spin
	label(box, Rect2(207, 46, 224, 38), "Base   " + _value(_base(key), spec.unit), 14, DIM)
	var reset := button(box, Rect2(440, 46, 140, 38), "Restore base", _restore.bind(key))
	reset.name = "Restore_" + key
	reset.tooltip_text = "Follow %s again. This resets only %s." % [source, _caption(key)]
	status.tooltip_text = "Base value from " + source
	reset.disabled = not local
	spin.value_changed.connect(func(n):
		work.edit_field(id, key, n)
		var changed := work.customised(id, key)
		status.text = "Local" if changed else inherited
		status.add_theme_color_override("font_color", MINT if changed else DIM)
		reset.disabled = not changed
		_explain(key)
		_marks())
	for control in [box, spin, spin.get_line_edit()]:
		control.mouse_entered.connect(_explain.bind(key))
	spin.get_line_edit().focus_entered.connect(_explain.bind(key))
	y += 101 + gap


func _refresh() -> void:
	var offset := scroll.scroll_vertical
	open_group(group)
	scroll.set_deferred("scroll_vertical", offset)


func _pick_one(ids: Array, caption: String, add: Callable) -> OptionButton:
	var choices := [caption] + ids.map(work.title)
	var field := options(body, Rect2(7, y, 592, 38), choices, 0, func(i):
		if i > 0: add.call(ids[i - 1]))
	field.disabled = not ids
	y += 54
	return field


func _links(key: String) -> void:
	var current: Array = work.values(id)[key]
	var local: bool = work.customised(id, key)
	var source := "Customised" if local else "From " + _source(key)
	label(body, Rect2(9, y, 410, 35), source + "    ·    " + str(current.size()) + " linked", 14, MINT)
	button(body, Rect2(456, y, 143, 35), "Restore base", _restore.bind(key)).disabled = not local
	y += 50
	var ids := work.ids(work.properties(kind)[key].target_kind).filter(func(k): return not current.has(k))
	fields[key] = _pick_one(ids, "+  Link from " + _caption(key), func(k):
		work.edit_field(id, key, current + [k])
		_refresh())
	for link in current:
		var box := _card(body, Rect2(6, y, 595, 53), Color("182838"))
		label(box, Rect2(15, 4, 420, 44), work.title(link), 14)
		button(box, Rect2(463, 9, 118, 35), "Remove", func():
			var next := current.duplicate()
			next.erase(link)
			work.edit_field(id, key, next)
			_refresh())
		y += 60
	if work.rows[id].fields.has(key):
		_intro("This list replaces all inherited links. Restore base to follow the parent again.")
	else:
		_intro("Change one link at a time. Restore base resets the entire list, including disabled links.")


func _search_list(key: String, records: Array, placeholder: String) -> Array:
	var filter = list_filters.get_or_add(key,preload("res://tools/game_lab/catalog_filter.gd").new())
	filter.index(records)
	var box := _text_input("search_"+key,placeholder,filter.query,func(text):
		filter.query = text
		var pos: int = fields["search_"+key].caret_column
		_refresh()
		fields["search_"+key].grab_focus()
		fields["search_"+key].caret_column = pos,409)
	box.clear_button_enabled = true
	y -= 43
	_action("Filters",430,165,func():
		expanded[key+"_filters"] = not expanded.get(key+"_filters",false)
		_refresh())
	y += 45
	if expanded.get(key+"_filters",false):
		for k in filter.choices:
			var values: Array = [""] + filter.choices[k]
			_choice(key+k,k,values,["All"]+values.slice(1),filter.filters.get(k,""),func(v):
				if v: filter.filters[k]=v
				else: filter.filters.erase(k)
				_refresh())
	if filter.active():
		_action("Clear all",10,116,func():
			filter.clear()
			_refresh())
		y += 40
		for k in filter.filters:
			_action(k+"   ·   "+filter.filters[k]+"    ×",10,554,func():
				filter.filters.erase(k)
				_refresh())
			y += 40
	return records.filter(filter.matches).map(func(entry): return entry.key)


func _action(text: String, x: int, width: int, callback: Callable, key := "") -> Button:
	var b := button(body,Rect2(x,y,width,34),text,callback)
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.size = Vector2(width,34)
	b.tooltip_text = text
	b.add_theme_font_size_override("font_size",13)
	if key: fields[key] = b
	return b


func _line(text: String, tone := DIM) -> Label:
	var l := _words(body,Rect2(11,y+4,580,60),text,14,tone)
	var font := l.get_theme_font("font")
	var height := font.get_multiline_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,575,14).y
	l.size.y = maxf(height+6,25)
	y += ceili(l.size.y)+6
	return l


func _bar(text: String) -> void:
	label(body,Rect2(10,y,584,34),text,14,GOLD)
	y += 37


func _fold(key: String, text: String, opened := false) -> bool:
	var on: bool = expanded.get(key,opened)
	var b := _action(("−   " if on else "+   ")+text,7,590,func():
		expanded[key] = not on
		_refresh(),key)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	y += 40
	return on


func _choice(key: String, caption: String, values: Array, names: Array, value: Variant, action: Callable) -> OptionButton:
	label(body,Rect2(10,y,206,35),caption,14)
	var pick := options(body,Rect2(224,y,370,34),names,values.find(value),func(i): action.call(values[i]))
	fields[key] = pick
	y += 42
	return pick


func _text_input(key: String, placeholder: String, text: String, update: Callable, width := 579) -> LineEdit:
	var box := LineEdit.new()
	box.text = text
	box.placeholder_text = placeholder
	box.max_length = 55
	box.text_changed.connect(update)
	box.text_submitted.connect(func(_s): box.release_focus())
	put(body,box,Rect2(10,y,width,35))
	fields[key] = box
	y += 43
	return box
