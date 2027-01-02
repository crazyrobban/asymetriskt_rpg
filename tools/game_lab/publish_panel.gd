extends "res://tools/combat_lab_beta/chrome.gd"
## Keep review and publication status independent, including saved NPC overrides.
const Publication := preload("res://tools/game_lab/publication.gd")
const FILTERS := ["All entries", "Draft", "Published", "Modified", "Invalid", "NPC settings", "Awaiting confirmation", "Confirmed", "Needs review", "Defaults remaining", "Incomplete"]
const DARK := Color("0b1621")
const ALERT := Color("ffac8f")
var service := Publication.new()
var selected := ""
var return_to := ""
var required := ""
var filter: OptionButton
var search := LineEdit.new()
var items := ItemList.new()
var heading: Label
var badge: Label
var advice: Label
var changes := ItemList.new()
var notice: Label
var action: Button
var restore: Button
var follow: Button
var confirm := ConfirmationDialog.new()
var dialog := preload("res://tools/game_lab/review_dialog.gd").new()
var queue := []
var pick: Button
var bulk: Button
var remove: Button
var values: Button
signal working_changed
signal changed
signal restore_requested(uuid: String)


func _ready() -> void:
	hide()
	surface(Rect2(0, 0, 1280, 720), Color(0.01, 0.04, 0.08, 0.88))
	surface(Rect2(42, 34, 1196, 652))
	label(self, Rect2(70, 53, 400, 26), "GAME DATA    /    PUBLISH TO GAME", 13, GOLD)
	button(self, Rect2(1102, 52, 109, 34), "Close", hide)
	label(self, Rect2(70, 86, 309, 38), "Saved entries", 23)
	filter = options(self, Rect2(70, 139, 308, 34), FILTERS, 0, func(_i): _filter())
	search.placeholder_text = "Search name or category"
	search.clear_button_enabled = true
	search.text_changed.connect(func(_q): _filter())
	put(self, search, Rect2(70, 181, 308, 35))
	for view in [items, changes]:
		view.add_theme_stylebox_override("panel", style(DARK, 5, 10))
		view.add_theme_constant_override("v_separation", 13)
		view.add_theme_font_size_override("font_size", 14)
	items.item_selected.connect(func(i):
		return_to = ""
		_select(items.get_item_metadata(i)))
	put(self, items, Rect2(70, 227, 308, 363))
	heading = label(self, Rect2(405, 86, 615, 38), "", 23)
	heading.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	badge = label(self, Rect2(1022, 90, 187, 30), "", 16)
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	advice = label(self, Rect2(405, 131, 798, 63), "", 14, DIM)
	advice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for i in 3:
		label(self, Rect2(416 + i * 258, 207, 250, 28), ["CHANGED PROPERTY", "PUBLISHED", "SAVED DRAFT"][i], 12, GOLD)
	changes.max_columns = 3
	changes.fixed_column_width = 248
	changes.add_theme_constant_override("h_separation", 10)
	changes.select_mode = ItemList.SELECT_SINGLE
	put(self, changes, Rect2(405, 239, 806, 279))
	notice = label(self, Rect2(406, 524, 805, 67), "", 14, MINT)
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pick = button(self, Rect2(70, 608, 146, 40), "Add to batch", _toggle)
	bulk = button(self, Rect2(225, 608, 153, 40), "Review library", _bulk)
	values = button(self, Rect2(405, 609, 163, 43), "Review values", _values)
	remove = button(self, Rect2(945, 52, 148, 34), "Unpublish…", _unpublish)
	dialog.service = service
	add_child(dialog)
	dialog.finished.connect(_finished)
	restore = button(self, Rect2(580, 609, 196, 43), "Restore published…", _restore)
	follow = button(self, Rect2(788, 609, 201, 43), "Review required", _follow)
	action = button(self, Rect2(1001, 609, 210, 43), "Publish", _publish)
	add_child(confirm)
	confirm.confirmed.connect(func(): restore_requested.emit(selected))


func show_entry(uuid: String) -> void:
	move_to_front()
	show()
	search.clear()
	filter.select(0)
	queue.clear()
	return_to = ""
	selected = uuid
	_filter()


func _color(state: String) -> Color:
	return {"Published": MINT, "Modified": GOLD, "Invalid": ALERT}.get(state, DIM)


func _filter() -> void:
	items.clear()
	var index := -1
	var matches := []
	for uuid in service.drafts.merged(service.live):
		var row: Dictionary = service.entry(uuid)
		var state := service.status(uuid)
		if filter.selected > 0 and filter.text != state and row.kind != filter.text:
			if not service.drafts.has(uuid): continue
			var report := service.inspection(uuid)
			if not (filter.text == report.state and filter.text != "Draft" or filter.text == "Defaults remaining" and report.defaults or filter.text == "Awaiting confirmation" and report.pending): continue
		var text: String = service.title(uuid) + "   ·   " + row.kind
		if not search.text or text.containsn(search.text): matches.append(uuid)
	matches.sort_custom(func(a, b): return service.title(a).naturalnocasecmp_to(service.title(b)) < 0)
	for uuid in matches:
		var i := items.add_item("")
		items.set_item_metadata(i, uuid)
		_mark(i, uuid)
		if selected == uuid: index = i
	if matches:
		index = maxi(index, 0)
		items.select(index)
		items.ensure_current_is_visible()
	_select(matches[index] if matches else "")


func _mark(i: int, uuid: String) -> void:
	var state := service.status(uuid)
	var title := service.title(uuid)
	var review: String = service.inspection(uuid).state if service.drafts.has(uuid) else "No draft"
	items.set_item_text(i, ("✓ " if uuid in queue else "") + title + "   ·   " + state + " / " + review)
	items.set_item_custom_fg_color(i, _color(state))
	items.set_item_tooltip(i, title + "   /   " + service.entry(uuid).kind + "\n" + state + " / " + review + "\n" + uuid)


func _select(uuid: String) -> void:
	selected = uuid
	changes.clear()
	required = ""
	follow.hide()
	restore.disabled = true
	action.disabled = true
	notice.text = ""
	badge.text = ""
	advice.text = ""
	heading.text = "No matching entries"
	pick.disabled = not service.drafts.has(uuid)
	values.disabled = pick.disabled
	remove.disabled = not service.live.has(uuid) or pick.disabled or service.release.legacy
	bulk.text = "Review batch" if queue else ("Initial review" if service.reviews.initial else "Review library")
	pick.text = "Remove (%d)" % queue.size() if uuid in queue else "Add to batch"
	if not uuid: return
	var report := service.review(uuid)
	var state := service.status(uuid)
	var entry: Dictionary = service.entry(uuid)
	heading.text = service.title(uuid) + "   /   " + entry.kind
	heading.tooltip_text = heading.text + "\n" + uuid
	badge.text = state if not report.missing else "Missing links"
	badge.add_theme_color_override("font_color", _color(state))
	for i in items.get_selected_items(): _mark(i, uuid)
	var diff := service.comparison(uuid)
	if not diff: changes.add_item("No saved changes")
	for change in diff:
		for i in 3:
			var cell := changes.add_item(change[i])
			changes.set_item_tooltip(cell, change[0] + "\nPublished  ·  " + change[1] + "\nSaved  ·  " + change[2])
			changes.set_item_custom_fg_color(cell, [INK, DIM, MINT][i])
	advice.text = "Restore this definition before editing or unpublishing it."
	if service.drafts.has(uuid):
		var review := service.inspection(uuid)
		advice.text = "%s   ·   %d pending   ·   %d suggested defaults   ·   %d missing" % [review.state, review.pending.size(), review.defaults.size(), review.missing.size()]
		if review.missing: advice.text += "\n" + review.missing[0]
		elif report.kept: advice.text += "\nKeeping published versions of " + _names(report.kept)
		if entry.get("game_axe", false) and not service.live.get(uuid, {}).get("game_axe", false):
			advice.text += "\nThis changes which weapon supplies the playable axe settings."
	advice.tooltip_text = advice.text
	action.text = "Publish batch (%d)…" % queue.size() if queue else "Review publication…"
	action.disabled = service.error != "" or (not queue and (state == "Published" or not service.drafts.has(uuid)))
	restore.disabled = not service.live.has(uuid) or not diff or service.error != ""
	if report.missing:
		_message("Some linked entries are missing. Include them in the preview or review the next one.\n" + _names(report.missing), true)
		required = report.missing.front()
		follow.text = "Review next required"
		follow.tooltip_text = service.title(required)
		follow.show()
	elif report.problem: _message(report.problem, true)
	else: _message("Review values to confirm the draft. Publish to use those changes the next time the game starts.")
	if service.release.legacy and not service.error:
		action.text = "Migrate snapshot"
		action.disabled = false
		follow.hide()
		_message("First split the previous published snapshot into individual files. This keeps the original snapshot and excludes all working edits.", true)
	tint(action, not action.disabled)


func _names(ids: Array) -> String:
	var names := PackedStringArray()
	for uuid in ids: names.append(service.title(uuid))
	return ", ".join(names)


func _message(text: String, problem := false) -> void:
	notice.text = text
	notice.tooltip_text = text
	notice.add_theme_color_override("font_color", ALERT if problem else MINT)


func _follow() -> void:
	if not required: return
	if not return_to: return_to = selected
	search.clear()
	filter.select(0)
	selected = required
	_filter()


func _toggle() -> void:
	if selected in queue: queue.erase(selected)
	else: queue.append(selected)
	_filter()


func _values() -> void:
	dialog.review_values([selected])


func _bulk() -> void:
	var ids: Array = queue if queue else service.reviews.initial
	dialog.review_values(ids if ids else service.drafts.keys())


func _unpublish() -> void:
	dialog.show_plan([selected], selected)


func _publish() -> void:
	if action.disabled or not selected: return
	if not service.release.legacy:
		dialog.show_plan(queue if queue else [selected])
		return
	var issue := service.migrate()
	if issue: _message(issue, true)
	else: _finished("Migrated the previous snapshot. Review your selection before publishing.", false)


func _finished(message: String, removed: bool) -> void:
	if removed: working_changed.emit()
	changed.emit()
	if not dialog.approving:
		queue.clear()
		if return_to:
			selected = return_to
			return_to = ""
	_filter()
	_message(message)


func _restore() -> void:
	confirm.title = "Restore published version?"
	confirm.ok_button_text = "Restore published"
	confirm.dialog_text = "Replace the saved draft of " + service.title(selected) + " with the published version?\nThis removes unpublished changes to this entry. Published files stay unchanged."
	if service.live[selected].get("game_axe", false): confirm.dialog_text += "\nThis also restores the link to the playable axe."
	confirm.popup_centered(Vector2i(610, 190))
