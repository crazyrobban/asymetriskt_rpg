extends "res://tools/combat_lab_beta/chrome.gd"
## Import only on explicit request. A private snapshot cannot replace the
## project at startup or silently delete definitions added by a teammate.
const Book := preload("res://game_data/library.gd")
signal reviewed(candidate: Resource)
var current := {}
var incoming := {}
var added := []
var changed := []
var include_changes := CheckBox.new()
var summary: Label
var heading: Label
var apply_button: Button
var records := ItemList.new()


func _ready() -> void:
	hide()
	surface(Rect2(0, 0, 1280, 720), Color(0.01, 0.04, 0.08, 0.82))
	surface(Rect2(206, 67, 868, 586))
	label(self, Rect2(237, 86, 785, 25), "GAME DATA    /    BACKUPS", 13, GOLD)
	heading = label(self, Rect2(237, 115, 785, 40), "", 24)
	summary = label(self, Rect2(237, 158, 800, 32), "", 15, DIM)
	for i in 3:
		label(self, Rect2(248 + i * 257, 204, 247, 26), ["ACTION", "CATEGORY", "DEFINITION"][i], 12, GOLD)
	records.max_columns = 3
	records.fixed_column_width = 250
	records.add_theme_stylebox_override("panel", style(Color("0b1621"), 5, 11))
	records.add_theme_constant_override("v_separation", 8)
	records.add_theme_constant_override("h_separation", 7)
	records.add_theme_font_size_override("font_size", 14)
	put(self, records, Rect2(237, 237, 805, 256))
	include_changes.text = "Also replace differing definitions and the game axe binding"
	include_changes.add_theme_font_size_override("font_size", 15)
	put(self, include_changes, Rect2(237, 503, 800, 36))
	include_changes.toggled.connect(func(_value): _update())
	label(self, Rect2(240, 545, 800, 28), "Import writes project files. Your backup and the published game stay unchanged.", 14, DIM)
	button(self, Rect2(676, 592, 136, 40), "Cancel", hide)
	apply_button = button(self, Rect2(825, 592, 218, 40), "Import to project", _apply)


func _line(action: String, kind: String, caption: String, uuid: String) -> void:
	var index := records.add_item(action)
	records.set_item_custom_fg_color(index, {"Add": MINT, "Replace": GOLD}.get(action, DIM))
	records.set_item_custom_fg_color(records.add_item(kind), DIM)
	var last := records.add_item(caption)
	records.set_item_tooltip(last, caption + "\n" + uuid)


func _pack(book: Book) -> Dictionary:
	var codec := Book.Ids.new()
	var bundle := codec.encode(book.data())
	var entries := {}
	for record in bundle.definitions: entries[record.uuid] = record
	return {"entries": entries, "bound": bundle.bound}


func preview(book: Book, backup: Book, source: String) -> void:
	current = _pack(book)
	incoming = _pack(backup)
	heading.text = "Import from " + source
	added.clear()
	changed.clear()
	for uuid in incoming.entries:
		if not current.entries.has(uuid):
			added.append(uuid)
			continue
		var existing: Dictionary = current.entries[uuid].duplicate()
		var saved: Dictionary = incoming.entries[uuid].duplicate()
		for key in ["created", "modified"]:
			existing.erase(key)
			saved.erase(key)
		if not Book.Store._equivalent(existing, saved): changed.append(uuid)
	include_changes.set_pressed_no_signal(false)
	include_changes.disabled = changed.is_empty() and incoming.bound == current.bound
	_update()
	move_to_front()
	show()


func _update() -> void:
	var replace := include_changes.button_pressed
	summary.text = "%d new   ·   %d different      Entries found only in the project will be kept." % [added.size(), changed.size()]
	records.clear()
	for uuid in added + changed:
		var record: Dictionary = incoming.entries[uuid]
		var action := "Add" if uuid in added else ("Replace" if replace else "Keep project")
		_line(action, record.kind, record.get("title", record.internal_name), uuid)
	if incoming.bound != current.bound:
		var target := "Unbound"
		if incoming.bound: target = incoming.entries[incoming.bound].title
		_line("Replace" if replace else "Keep project", "Game axe binding", target, incoming.bound)
	if not records.item_count: records.add_item("All definitions already match.")
	apply_button.disabled = not added and not replace
	tint(apply_button, not apply_button.disabled)


func _apply() -> void:
	hide()
	var candidate := Book.new(false)
	var merged: Dictionary = current.entries.duplicate(true)
	var replace := include_changes.button_pressed
	for uuid in added + (changed if replace else []): merged[uuid] = incoming.entries[uuid].duplicate(true)
	var definitions := merged.values()
	definitions.sort_custom(func(a, b): return a.uuid < b.uuid)
	Book.Project.resolve_names(definitions)
	candidate.restore_data({"version": Book.Ids.VERSION, "definitions": definitions,
		"bound": incoming.bound if replace else current.bound})
	if not candidate.error: candidate.order_project_rows()
	reviewed.emit(candidate)
