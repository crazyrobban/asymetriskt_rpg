extends ConfirmationDialog
## The same review window handles individual fields, a selected batch and
## replacements. Nothing is written while selecting or changing the preview.
const Layout := preload("res://tools/game_lab/editor_layout.gd")
const Publisher := preload("res://tools/game_lab/publication.gd")
signal finished(message: String, removed: bool)
const Chrome := preload("res://tools/combat_lab_beta/chrome.gd")
var service: Publisher
var entries := []
var removal := ""
var choices := {}
var preview := {}
var approving := false
var summary := Label.new()
var outline := Tree.new()
var detail := TextEdit.new()
var actions := HBoxContainer.new()
var update := false
var checks := []
var back_to_plan := false


func _ready() -> void:
	var frame := StyleBoxFlat.new()
	frame.bg_color = Chrome.PANEL
	frame.set_corner_radius_all(6)
	frame.set_content_margin_all(10)
	add_theme_stylebox_override("panel", frame)
	var inset := frame.duplicate() as StyleBoxFlat
	inset.bg_color = Color("0b1621")
	outline.add_theme_stylebox_override("panel", inset)
	outline.add_theme_font_size_override("font_size", 14)
	outline.add_theme_color_override("font_color", Chrome.INK)
	outline.add_theme_constant_override("v_separation", 6)
	detail.add_theme_stylebox_override("read_only", inset)
	detail.add_theme_font_size_override("font_size", 14)
	summary.add_theme_color_override("font_color", Chrome.INK)
	summary.add_theme_font_size_override("font_size", 15)
	_style_button(get_ok_button(), true)
	_style_button(get_cancel_button(), false)
	dialog_hide_on_ok = false
	confirmed.connect(_accept)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	add_child(box)
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary.custom_minimum_size = Vector2(820, 48)
	box.add_child(summary)
	box.add_child(actions)
	outline.columns = 3
	outline.hide_root = true
	outline.column_titles_visible = true
	outline.set_column_expand_ratio(0, 4)
	outline.set_column_expand_ratio(1, 3)
	outline.set_column_expand_ratio(2, 4)
	outline.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outline.item_edited.connect(_edited)
	outline.item_selected.connect(_details)
	box.add_child(outline)
	detail.editable = false
	detail.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	detail.custom_minimum_size.y = 95
	box.add_child(detail)


func _reset(caption: String, headers: Array) -> TreeItem:
	title = caption
	checks.clear()
	outline.clear()
	for child in actions.get_children():
		actions.remove_child(child)
		child.queue_free()
	for i in headers.size(): outline.set_column_title(i, headers[i])
	detail.text = "Select a row to see its complete values."
	get_ok_button().disabled = false
	return outline.create_item()


func _style_button(button: Button, primary: bool) -> void:
	var paint := StyleBoxFlat.new()
	paint.bg_color = Chrome.ACTIVE if primary else Chrome.RAISED
	paint.set_corner_radius_all(5)
	paint.set_content_margin_all(8)
	button.add_theme_stylebox_override("normal", paint)
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_color_override("font_color", Chrome.MINT if primary else Chrome.INK)


func _button(caption: String, task: Callable) -> void:
	var button := Button.new()
	button.text = caption
	_style_button(button, false)
	button.pressed.connect(task)
	actions.add_child(button)


func _details() -> void:
	var item := outline.get_selected()
	if item: detail.text = item.get_tooltip_text(0)


func _row(parent: TreeItem, key: String, before := "", after := "") -> TreeItem:
	var item := outline.create_item(parent)
	var full := key + "\n" + before + "\n" + after
	var cells := [key, before, after]
	for i in 3:
		item.set_text(i, str(cells[i]).replace("\n", " "))
		item.set_tooltip_text(i, full)
	return item


func _tick(item: TreeItem) -> void:
	if item.is_editable(0): return
	var caption := item.get_text(0)
	item.set_cell_mode(0, TreeItem.CELL_MODE_CHECK)
	item.set_text(0, caption)
	item.set_editable(0, true)


func _edited() -> void:
	if update: return
	var item := outline.get_edited()
	if not item: return
	if approving:
		update = true
		for leaf in checks:
			if item == leaf.get_parent() or item == leaf.get_parent().get_parent():
				leaf.set_checked(0, item.is_checked(0))
		update = false
		_count()
	elif removal:
		_choose_replacement(item)


func _choose_replacement(item: TreeItem) -> void:
	var options: Array = item.get_metadata(2)
	var user: String = item.get_metadata(0)
	var index := int(item.get_range(2))
	if index == 0: choices.erase(user)
	else: choices[user] = options[index]
	_refresh.call_deferred()


func _all(checked: bool, defaults_only := false) -> void:
	update = true
	for item in checks:
		if defaults_only and not item.get_metadata(2): continue
		item.set_checked(0, checked)
	update = false
	_count()


func _count() -> void:
	var count := 0
	var defaults := 0
	var totals := {}
	for item in checks:
		for parent in [item.get_parent(), item.get_parent().get_parent()]:
			var counts: Array = totals.get_or_add(parent, [0, 0])
			counts[0] += 1
			if item.is_checked(0): counts[1] += 1
		if item.is_checked(0):
			count += 1
			if item.get_metadata(2): defaults += 1
	# Count selectable values only. Optional and already confirmed rows
	# should never make a fully selected group look partially checked.
	for parent in totals:
		var counts: Array = totals[parent]
		parent.set_checked(0, counts[1] == counts[0])
		parent.set_indeterminate(0, counts[1] > 0 and counts[1] < counts[0])
	summary.text = "%s  ·  %d of %d pending values selected  ·  Suggested defaults included  %d\nConfirm checks the selected values without publishing. Fix missing requirements in the draft." % [service.title(entries[0]) if entries.size() == 1 else "%d entries" % entries.size(), count, checks.size(), defaults]
	get_ok_button().disabled = count == 0


func review_values(ids: Array, resume := false, save_mode := false) -> void:
	entries = ids.duplicate()
	approving = true
	back_to_plan = resume
	var root := _reset("Review saved values", ["Definition and property", "Source", "Value to approve"])
	ok_button_text = "Confirm selected"
	_button("Select all", _all.bind(true))
	_button("Select defaults", _all.bind(true, true))
	_button("Clear", _all.bind(false))
	var ordered := entries.duplicate()
	ordered.sort_custom(func(a, b): return not service.inspection(a).missing.is_empty() and service.inspection(b).missing.is_empty())
	for uuid in ordered:
		var report := service.inspection(uuid)
		var parent := _row(root, service.title(uuid), report.state, "%d pending  ·  %d defaults" % [report.pending.size(), report.defaults.size()])
		parent.set_custom_color(0, Chrome.MINT)
		if not report.missing and report.pending: _tick(parent)
		for issue in report.missing:
			_row(parent, "Missing requirement", "", issue).set_custom_color(0, Color("ffac8f"))
		var groups := {}
		for key in report.fields:
			var field: Dictionary = report.fields[key]
			if not groups.has(field.group):
				var group := _row(parent, field.group)
				group.set_custom_color(0, Chrome.GOLD)
				groups[field.group] = group
				group.collapsed = entries.size() > 1
			var pending: bool = key in report.pending
			if pending:
				var count: int = groups[field.group].get_text(1).to_int() + 1
				groups[field.group].set_text(1, "%d pending" % count)
			var unit: String = field.get("unit", "")
			var value := service._display(field.value) + unit
			if pending and field.before != null: value = service._display(field.before) + unit + " → " + value
			var item := _row(groups[field.group], field.get("caption", Layout.field_name(str(key), service.entry(uuid).kind)), field.source, value)
			if pending and not report.missing:
				_tick(groups[field.group])
				_tick(item)
				item.set_metadata(0, uuid)
				item.set_metadata(1, key)
				item.set_metadata(2, field.suggested)
				checks.append(item)
			elif not pending: item.set_custom_color(0, Color("8edbc7"))
		parent.collapsed = entries.size() > 1 and not report.missing
	_count()
	if save_mode:
		_all(true)
		detail.text = "Your draft is saved. Cancel closes this review without confirming values."
	if not visible: popup_centered(Vector2i(1050, 620))


func show_plan(ids: Array, unpublish := "") -> void:
	entries = ids.duplicate()
	removal = unpublish
	choices = {}
	_refresh()
	if not visible: popup_centered(Vector2i(1050, 620))


func _include() -> void:
	entries.append_array(preview.suggested)
	_refresh()


func _replacement(root: TreeItem, uuid: String) -> void:
	var options := ["", ""]
	var names := ["Choose replacement…", "Remove reference"]
	for id in service.live:
		if id == removal or service.live[id].kind != service.live[removal].kind: continue
		options.append(id)
		names.append(service.title(id).replace(",", " ") + " · " + id.left(6))
	var note := "Keep draft edits" if uuid in preview.preserved else "Published reference"
	var item := _row(root, service.title(uuid), note)
	item.set_metadata(0, uuid)
	item.set_metadata(2, options)
	item.set_cell_mode(2, TreeItem.CELL_MODE_RANGE)
	item.set_text(2, ",".join(names))
	item.set_editable(2, true)
	if choices.has(uuid): item.set_range(2, options.find(choices[uuid], 1))


func _refresh() -> void:
	approving = false
	preview = service.plan_removal(removal, choices) if removal else service.plan(entries)
	var root := _reset("Unpublish " + service.title(removal) if removal else "Review publication", ["Definition and property", "Published", "Proposed game"])
	ok_button_text = "Confirm unpublish" if removal else "Publish selected"
	for uuid in preview.users: _replacement(root, uuid)
	for uuid in entries:
		if removal:
			_row(root, service.title(uuid), "Published", "Keep draft only")
			continue
		var group := _row(root, service.title(uuid), service.status(uuid), service.inspection(uuid).state)
		for change in service.comparison(uuid): _row(group, change[0], change[1], change[2])
		group.collapsed = entries.size() > 1
	for uuid in preview.differences:
		var group := _row(root, service.title(uuid), "Playtest value", "Using published versions")
		for key in preview.differences[uuid]:
			var pair: Array = preview.differences[uuid][key]
			_row(group, str(key).capitalize(), service._display(pair[0]), service._display(pair[1]))
	for uuid in preview.paths:
		var path: Array = preview.paths[uuid].map(func(k): return service.title(k))
		_row(root, service.title(uuid), "Required", " → ".join(path))
	for uuid in preview.kept:
		var group := _row(root, service.title(uuid), "Keep published", "Draft excluded")
		for change in service.comparison(uuid): _row(group, change[0], change[1], "Playtest · " + change[2])
		group.collapsed = true
	if preview.suggested:
		_button("Include required changes (%d)…" % preview.suggested.size(), _include)
		for uuid in preview.suggested:
			if not preview.paths.has(uuid): _row(root, service.title(uuid), "Required entry", "Include saved draft")
	if preview.unconfirmed:
		_button("Review values…", review_values.bind(entries.duplicate(), true))
	for uuid in preview.impact:
		var group := _row(root, service.title(uuid), "Affected", "1 change" if preview.impact[uuid].size() == 1 else "%d changes" % preview.impact[uuid].size())
		for key in preview.impact[uuid]:
			var pair: Array = preview.impact[uuid][key]
			_row(group, str(key).capitalize(), service._display(pair[0]), service._display(pair[1]))
	if preview.unchanged:
		var group := _row(root, "Unchanged references", str(preview.unchanged.size()), "Keep current values")
		for uuid in preview.unchanged: _row(group, service.title(uuid))
		group.collapsed = true
	var info := "Check inherited and calculated changes. Other draft edits stay unpublished."
	if removal: info = "The draft stays saved. Only matching draft links will change. Other draft edits stay intact."
	summary.text = "%d selected  ·  %d affected  ·  %d unchanged\n" % [entries.size(), preview.impact.size(), preview.unchanged.size()] + info
	get_ok_button().disabled = not preview.problem.is_empty()
	if preview.problem: detail.text = preview.problem


func _accept() -> void:
	if get_ok_button().disabled: return
	var issue := ""
	if approving:
		var selection := {}
		for item in checks:
			if item.is_checked(0): selection.get_or_add(item.get_metadata(0), []).append(item.get_metadata(1))
		issue = service.approve(selection)
	else:
		issue = service.apply_plan(preview)
	if issue:
		detail.text = issue
		return
	if approving and back_to_plan:
		_refresh()
		return
	hide()
	var message := "Confirmed the selected values." if approving else "Published the selection. Restart the game to use it."
	if not approving and removal: message = "Unpublished " + service.title(removal) + ". Its draft is still available."
	finished.emit(message, not approving and not removal.is_empty())
