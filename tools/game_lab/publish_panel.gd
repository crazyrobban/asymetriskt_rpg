extends "res://tools/combat_lab_beta/chrome.gd"
## Review one saved UUID at a time, including NPC overrides outside the item list.
const Publication := preload("res://tools/game_lab/publication.gd")
const FILTERS := ["All entries", "Draft", "Published", "Modified", "Invalid", "NPC settings"]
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
		label(self, Rect2(416 + i * 258, 207, 250, 28), ["CHANGED PROPERTY", "PUBLISHED", "SAVED WORKING COPY"][i], 12, GOLD)
	changes.max_columns = 3
	changes.fixed_column_width = 248
	changes.add_theme_constant_override("h_separation", 10)
	changes.select_mode = ItemList.SELECT_SINGLE
	put(self, changes, Rect2(405, 239, 806, 279))
	notice = label(self, Rect2(406, 524, 805, 67), "", 14, MINT)
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label(self, Rect2(70, 604, 470, 53), "Publishing updates local game files for the next launch.\nCommit the published files in Git to share them.", 14, DIM)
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
		if filter.selected > 0 and filter.text != state and not (filter.text == "NPC settings" and row.kind == filter.text): continue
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
	items.set_item_text(i, state + "    " + title)
	items.set_item_custom_fg_color(i, _color(state))
	items.set_item_tooltip(i, title + "   /   " + service.entry(uuid).kind + "\n" + uuid)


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
	if not uuid: return
	var report := service.review(uuid)
	var state := service.status(uuid)
	var entry: Dictionary = service.entry(uuid)
	heading.text = service.title(uuid) + "   /   " + entry.kind
	heading.tooltip_text = heading.text + "\n" + uuid
	badge.text = state
	badge.add_theme_color_override("font_color", _color(state))
	for i in items.get_selected_items(): _mark(i, uuid)
	var diff := service.comparison(uuid)
	if not diff: changes.add_item("No saved changes")
	for change in diff:
		for i in 3:
			var cell := changes.add_item(change[i])
			changes.set_item_tooltip(cell, change[0] + "\nPublished  ·  " + change[1] + "\nSaved  ·  " + change[2])
			changes.set_item_custom_fg_color(cell, [INK, DIM, MINT][i])
	advice.text = "Only this saved entry will be published. Shared definitions can affect every item that inherits them."
	if report.kept:
		advice.text = "These dependencies have working changes. The game will keep their published versions.\n" + _names(report.kept)
	if entry.get("game_axe", false) and not service.live.get(uuid, {}).get("game_axe", false):
		advice.text += "\nThis weapon will replace the previous game axe binding."
	advice.tooltip_text = advice.text
	action.text = "Publish changes" if service.live.has(uuid) else "Publish"
	action.disabled = state in ["Published", "Invalid"] or not service.drafts.has(uuid)
	restore.disabled = not service.live.has(uuid) or not diff or service.error != ""
	if report.problem:
		_message(report.problem, true)
		if service.live.has(uuid): advice.text = "The current published version stays in the game."
		if report.missing:
			_message("Publish these first, one at a time.\n" + _names(report.missing), true)
			required = report.missing.front()
			follow.text = "Review next required"
			follow.tooltip_text = service.title(required)
			follow.show()
	elif state == "Published":
		_message("The game already has this saved version.")
	else:
		_message("Ready to publish this entry. Hover over a value to see the full change.")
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


func _publish() -> void:
	if action.disabled or not selected: return
	var migrating := service.release.legacy
	var name := service.title(selected)
	var issue := service.migrate() if migrating else service.publish(selected)
	if issue:
		_message(issue, true)
		return
	changed.emit()
	if return_to:
		selected = return_to
		return_to = ""
	_filter()
	if migrating: _message("Migrated the previous snapshot. Review your selection before publishing.")
	elif not required: _message("Published " + name + ". Restart the game to use the new version.")


func _restore() -> void:
	confirm.title = "Restore published version?"
	confirm.ok_button_text = "Restore published"
	confirm.dialog_text = "Replace the saved working copy of " + service.title(selected) + " with the published version?\nThis discards its working changes. The published files stay unchanged."
	if service.live[selected].get("game_axe", false): confirm.dialog_text += "\nThis also restores its game axe binding."
	confirm.popup_centered(Vector2i(610, 190))
