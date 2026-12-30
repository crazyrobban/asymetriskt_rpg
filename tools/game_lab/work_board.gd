extends "res://tools/combat_lab_beta/chrome.gd"
## Shared notes belong to drafts. Creating a requested definition does not
## write any requesting owner until an explicit linking and save decision.
const Book := preload("res://game_data/library.gd")
const Work := Book.Work
const RED := Color("ffac8f")
const FILTERS := ["All", "Blocking", "Reminders", "Requests"]
const GROUPS := ["Definition", "Category", "Requested resource"]
var d
var body := Control.new()
var scroll := ScrollContainer.new()
var search := LineEdit.new()
var category: OptionButton
var grouping: OptionButton
var nav := Control.new()
var active_filter := 0
var collapsed := {}
var only := ""
var form := ConfirmationDialog.new()
var kind_choice := OptionButton.new()
var location_choice := OptionButton.new()
var title_field := LineEdit.new()
var note := TextEdit.new()
var blocking := CheckBox.new()
var help: Label
var editing := {}
var locations := []
var at := 0
var offer := ConfirmationDialog.new()
var destinations := VBoxContainer.new()
var target := ""
var pending := {}
var checkboxes := []
var queued := []
var result: Label


func _ready() -> void:
	hide()
	surface(Rect2(0, 0, 1280, 720), Color("09141e"))
	surface(Rect2(0, 0, 1280, 147))
	label(self, Rect2(25, 4, 380, 53), "Outstanding work", 23)
	button(self, Rect2(812, 14, 304, 36), "+ Flag selected definition", func(): edit(d.selected))
	button(self, Rect2(1127, 14, 127, 36), "Close", hide)
	put(self, nav, Rect2(25, 55, 1230, 40))
	search.placeholder_text = "Find a definition, note or request"
	search.clear_button_enabled = true
	put(self, search, Rect2(25, 100, 476, 35))
	search.text_changed.connect(func(_text): draw())
	category = options(self, Rect2(514, 100, 281, 35), ["All categories"] + Book.S.KINDS, 0, func(_i): draw())
	grouping = options(self, Rect2(811, 100, 442, 35), GROUPS.map(func(g): return "Group by " + g.to_lower()), 0, func(_i): draw())
	put(self, scroll, Rect2(20, 159, 1241, 494))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(body)
	result = label(self, Rect2(24, 658, 1200, 46), "", 14, DIM)
	_setup_form()
	_setup_offer()


func _setup_form() -> void:
	add_child(form)
	form.dialog_hide_on_ok = false
	form.get_ok_button().text = "Apply to draft"
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(554, 0)
	box.add_theme_constant_override("separation", 10)
	form.add_child(box)
	kind_choice.add_item("Reminder")
	kind_choice.add_item("Missing prerequisite")
	box.add_child(kind_choice)
	box.add_child(location_choice)
	box.add_child(title_field)
	title_field.max_length = 55
	title_field.placeholder_text = "Proposed resource name"
	note.placeholder_text = "Describe what is missing or what to revisit"
	note.custom_minimum_size.y = 90
	box.add_child(note)
	blocking.text = "Prevent publication until resolved"
	box.add_child(blocking)
	help = Label.new()
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.custom_minimum_size.y = 48
	box.add_child(help)
	kind_choice.item_selected.connect(func(i):
		blocking.button_pressed = i == 1
		_locations())
	location_choice.item_selected.connect(func(_i): _hint())
	title_field.text_changed.connect(func(_text): _hint())
	form.confirmed.connect(_save_flag)


func _setup_offer() -> void:
	add_child(offer)
	offer.title = "Link requesting drafts"
	offer.get_ok_button().text = "Link selected"
	offer.get_cancel_button().text = "Skip"
	var pane := ScrollContainer.new()
	pane.custom_minimum_size = Vector2(657, 235)
	offer.add_child(pane)
	pane.add_child(destinations)
	offer.visibility_changed.connect(func():
		if not offer.visible and queued: _next_offer.call_deferred())
	offer.confirmed.connect(func():
		var selection := []
		for pair in checkboxes:
			if pair[0].button_pressed: selection.append(pair[1])
		if not selection: return
		var issue := Work.link(d.book, selection, target)
		if issue: _message(issue)
		else: _message("Linked %d requests in drafts. Save all to keep the changes." % selection.size()))


func _message(words: String) -> void:
	d.redraw_all()
	d.refresh_status(words)
	if visible:
		draw()
		result.text = words


func open(desk, id := "") -> void:
	d = desk
	only = id
	active_filter = 0
	search.clear()
	category.select(0)
	grouping.select(0)
	collapsed.clear()
	move_to_front()
	show()
	draw()


func edit(id: String, key := "", use := {}, existing := {}) -> void:
	if not d.book.rows.has(id): return
	editing = {"id": id, "field": key, "use": use, "uuid": existing.get("uuid", "")}
	var flag: Dictionary = existing.get("flag", {})
	form.title = ("Edit flag" if existing else "Add flag") + "   /   " + d.book.title(id)
	note.text = flag.get("note", "")
	kind_choice.select(1 if flag.get("kind", "") else 0)
	blocking.button_pressed = flag.get("blocking", false)
	title_field.text = flag.get("name", "")
	_locations()
	form.popup_centered()


func _locations() -> void:
	var book: Book = d.book
	var props := book.properties(book.rows[editing.id].kind)
	var request := kind_choice.selected == 1
	title_field.visible = request
	locations.clear()
	location_choice.clear()
	if not request: locations.append({"field": "", "use": {}, "kind": "", "label": "Whole definition"})
	for key in props:
		if key == "targeting": continue
		var kind: String = props[key].target_kind
		if request and not kind: continue
		locations.append({"field": key, "use": {}, "kind": kind, "label": key.capitalize() + ("   →   " + kind if request else "")})
	if props.has("modifiers"):
		for use in Book.Entries.resolve(book, editing.id, "modifiers").active:
			locations.append({"field": "condition", "use": use, "kind": "Conditions",
				"label": book.title(use.id) + "   /   Condition"})
	for i in locations.size():
		var loc: Dictionary = locations[i]
		location_choice.add_item(loc.label)
		if loc.field == editing.field and loc.use.get("id") == editing.use.get("id"): location_choice.select(i)
	_hint()


func _hint() -> void:
	form.get_ok_button().disabled = locations.is_empty()
	if not locations:
		help.text = "No link fields available here. Add a reminder instead."
		return
	if kind_choice.selected == 0:
		help.text = "This reminder is visible to everyone after the draft is saved and shared."
		return
	var kind: String = locations[location_choice.selected].kind
	var query := title_field.text.strip_edges()
	var matches: Array = d.book.ids(kind).filter(func(id): return query and d.book.title(id).containsn(query))
	help.text = "Request in " + kind + ". Matching requests appear together in Outstanding work."
	if matches: help.text = "Possible match   ·   " + d.book.title(matches[0]) + ". Choose Link existing in Outstanding work."


func _save_flag() -> void:
	if not locations: return
	var loc: Dictionary = locations[location_choice.selected]
	var kind: String = loc.kind if kind_choice.selected == 1 else ""
	var state: Dictionary = d.book.snapshot()
	var uuid := Work.assign(d.book, editing.id, loc.field, note.text, blocking.button_pressed, kind, title_field.text, loc.use, editing.uuid)
	if not uuid:
		help.text = "Enter a reminder or a proposed resource name."
		return
	d.book.past.append(state)
	if d.book.past.size() > 40: d.book.past.pop_front()
	d.book.future.clear()
	form.hide()
	_message("Shared flag added to draft. Save the definition to keep it.")


func _resolve(item: Dictionary) -> void:
	d.ask("Resolve flag?", Work.location(d.book, item.id, item.flag) + "   ·   " + _caption(item.flag), func():
		d.book.checkpoint()
		Work.resolve(d.book, item.id, item.uuid)
		_message("Resolved in draft. Undo restores the flag."))


func _caption(flag: Dictionary) -> String:
	return flag.name if flag.kind else flag.note


func _go(item: Dictionary) -> void:
	hide()
	var page := "Modifiers" if item.flag.token or item.flag.field == "modifiers" else "Properties"
	d.jump(item.id, page)
	for child in d.body.get_children():
		if child.get_meta("field", "") == item.flag.field:
			d.scroll.set_deferred("scroll_vertical", int(child.position.y))
			break
	d.refresh_status(Work.location(d.book, item.id, item.flag) + "   ·   " + _caption(item.flag))


func _create(item: Dictionary) -> void:
	var flag: Dictionary = item.flag
	var matches: Array = d.book.ids(flag.kind).filter(func(k): return d.book.title(k).to_lower() == flag.name.to_lower())
	if matches:
		suggest(matches[0], Work.request_key(flag))
		return
	var id: String = d.book.create(flag.kind, flag.name)
	if not id:
		result.text = "Unable to create the requested definition."
		return
	d.book.rows[id].note = flag.note
	pending[d.book.rows[id].uuid] = Work.request_key(flag)
	hide()
	d.jump(id)
	d.refresh_status("Complete this draft. Saving offers to link requesting definitions.")


func _link_existing(item: Dictionary) -> void:
	var kind: String = item.flag.kind
	var items: Array = d.book.ids(kind).filter(func(k): return k != item.id)
	items.sort_custom(func(a, b): return int(d.book.title(a).containsn(item.flag.name)) > int(d.book.title(b).containsn(item.flag.name)))
	if not items:
		result.text = "No existing " + kind + ". Choose Create."
		return
	d.pick("Link existing " + kind, items, func(k): suggest(k, Work.request_key(item.flag)))


func after_save(ids: Array) -> void:
	queued = ids.duplicate()
	_next_offer()


func _next_offer() -> void:
	var requested := {}
	for item in Work.list(d.book):
		if item.flag.kind: requested[Work.request_key(item.flag)] = true
	while queued:
		var id: String = queued.pop_front()
		if not d.book.rows.has(id): continue
		var row: Dictionary = d.book.rows[id]
		var key: String = pending.get(row.uuid, row.kind + "/" + row.title.strip_edges().to_lower())
		pending.erase(row.uuid)
		if requested.has(key) and suggest(id, key): break


func suggest(id: String, key: String) -> bool:
	var requests := Work.list(d.book).filter(func(item): return item.flag.kind and Work.request_key(item.flag) == key and Work.compatible(d.book, item, id))
	if not requests: return false
	target = id
	d.empty(destinations)
	checkboxes.clear()
	offer.title = "Link " + d.book.title(id) + " to requesting drafts?"
	for item in requests:
		var b := CheckBox.new()
		var value = Work.current(d.book, item.id, item.flag)
		var replacing: bool = value is String and value != "" and value != id
		b.text = d.book.title(item.id) + "   /   " + Work.location(d.book, item.id, item.flag)
		if replacing: b.text += "   ·   replaces " + d.book.title(value)
		b.button_pressed = not replacing
		destinations.add_child(b)
		checkboxes.append([b, item])
	offer.popup_centered()
	return true


func _button(x: int, w: int, caption: String, task: Callable) -> Button:
	var b := button(body, Rect2(x, at, w, 33), caption, task)
	b.clip_text = true
	b.tooltip_text = caption
	return b


func _line(item: Dictionary) -> void:
	var flag: Dictionary = item.flag
	var location: String = d.book.title(item.id) + "   /   " + Work.location(d.book, item.id, flag)
	var state := "Blocking" if flag.blocking else ("Request" if flag.kind else "Reminder")
	label(body, Rect2(19, at, 99, 34), state, 14, RED if flag.blocking else GOLD)
	var text := label(body, Rect2(121, at - 5, 556, 25), location, 14)
	text.tooltip_text = location
	var note_text: String = _caption(flag) + ("   ·   " + flag.note if flag.kind and flag.note else "")
	label(body, Rect2(121, at + 18, 556, 21), note_text, 13, DIM).tooltip_text = note_text
	if flag.kind:
		_button(692, 102, "Create", _create.bind(item))
		_button(802, 123, "Link existing", _link_existing.bind(item))
	_button(934, 73, "Open", _go.bind(item))
	_button(1015, 75, "Edit", func(): edit(item.id, flag.field, Work.grant(d.book, item.id, flag), item))
	_button(1098, 102, "Resolve", _resolve.bind(item))
	at += 54


func draw() -> void:
	d.empty(nav)
	d.empty(body)
	at = 2
	var items := Work.list(d.book, only)
	var sets := [items, items.filter(func(i): return i.flag.blocking), items.filter(func(i): return not i.flag.kind), items.filter(func(i): return i.flag.kind)]
	for index in FILTERS.size():
		var tab := button(nav, Rect2(index * 177, 0, 170, 35), "%s    %d" % [FILTERS[index], sets[index].size()], func():
			active_filter = index
			if index == 3: grouping.select(2)
			draw())
		tint(tab, index == active_filter)
	if only:
		button(nav, Rect2(725, 0, 465, 35), d.book.title(only) + "   /   Show entire project", func():
			only = ""
			draw())
	var groups := {}
	for item in sets[active_filter]:
		var row: Dictionary = d.book.rows[item.id]
		var flag: Dictionary = item.flag
		if category.selected > 0 and category.text != row.kind and category.text != flag.kind: continue
		var words: String = row.title + " " + row.kind + " " + flag.name + " " + flag.kind + " " + flag.note + " " + flag.field
		if search.text and not words.containsn(search.text): continue
		var group: String = row.title
		if grouping.selected == 1: group = row.kind
		if grouping.selected == 2: group = Work.request_key(flag) if flag.kind else "Reminders"
		groups.get_or_add(group, []).append(item)
	for group in groups:
		var list: Array = groups[group]
		var title: String = group
		if grouping.selected == 2 and list[0].flag.kind: title = list[0].flag.kind + "   /   " + list[0].flag.name
		var b := _button(5, 1196, ("+    " if collapsed.get(group, false) else "−    ") + title + "    ·    " + str(list.size()), func():
			collapsed[group] = not collapsed.get(group, false)
			draw())
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		at += 48
		if not collapsed.get(group, false):
			for item in list: _line(item)
	if not groups:
		label(body, Rect2(20, at, 980, 60), "No outstanding work in this view.", 17, MINT)
		at += 70
	body.custom_minimum_size = Vector2(1210, at + 10)
	result.text = "Shared across the team   ·   Save drafts to keep changes. Linking never publishes a definition."
