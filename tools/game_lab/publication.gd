extends RefCounted
## Compare saved definitions by UUID. Never publish from the live editor or preview.
const Book := preload("res://game_data/library.gd")
const Published := preload("res://game_data/published_library.gd")
var release := Published.new()
var working := Book.new(false)
var drafts := {}
var live := {}
var error := ""
var issues := {}


func open(snapshot: String, validate_npcs := Callable()) -> void:
	release = Published.new()
	working.check_npcs = validate_npcs
	release.open(snapshot, validate_npcs)
	error = release.error
	_refresh_live()


func _pack(source: Book) -> Dictionary:
	var codec := Book.Ids.new()
	var bundle := codec.encode(source.data())
	if codec.error: error = codec.error
	var result := {}
	for row in bundle.definitions:
		if row.uuid == bundle.bound: row.game_axe = true
		result[row.uuid] = row
	return result


func _refresh_live() -> void:
	issues.clear()
	live = _pack(release.library)


func saved(state: Dictionary, store: Book.Store) -> void:
	working.install(state)
	working.store = store
	drafts = _pack(working)
	issues.clear()
	# Resetting the last NPC override removes its draft file. An empty settings
	# record can still publish that deliberate return to the game's defaults.
	for uuid in live:
		if live[uuid].kind == "NPC settings" and not drafts.has(uuid):
			drafts[uuid] = live[uuid].duplicate(true)
			drafts[uuid].settings = {}


func entry(uuid: String) -> Dictionary:
	return drafts.get(uuid, live.get(uuid, {}))


func title(uuid: String) -> String:
	var row := entry(uuid)
	if row.is_empty(): return uuid
	return row.get("title", str(row.internal_name).capitalize())


func _content(record: Dictionary) -> Dictionary:
	var copy := record.duplicate()
	for field in ["created", "modified", "schema_version", "internal_name", "uuid"]: copy.erase(field)
	return copy


func status(uuid: String) -> String:
	if error or issues.has(uuid): return "Invalid"
	if not live.has(uuid): return "Draft"
	if not drafts.has(uuid): return "Published"
	if Book.Store._equivalent(_content(drafts[uuid]), _content(live[uuid])): return "Published"
	return "Modified"


func _dependencies(uuid: String, seen: Dictionary, report: Dictionary) -> void:
	if seen.has(uuid): return
	seen[uuid] = true
	# Follow the live branch past any dependency already published. A different
	# dependency in its draft must never become part of this publication.
	var source := working if uuid == report.root or not live.has(uuid) else release.library
	var record: Dictionary = drafts[uuid] if source == working else live[uuid]
	if record.kind == "NPC settings": return
	for link in source.links(record.internal_name, true):
		if not source.rows.has(link):
			report.problem = "Missing definition " + link
			continue
		var other: String = source.rows[link].uuid
		if other == report.root: continue
		if live.has(other):
			if status(other) != "Published" and other not in report.kept:
				report.kept.append(other)
			_dependencies(other, seen, report)
		elif not seen.has(other):
			_dependencies(other, seen, report)
			report.missing.append(other)


func _bundle(records: Dictionary) -> Dictionary:
	var definitions := records.values().duplicate(true)
	definitions.sort_custom(func(a, b): return a.uuid < b.uuid)
	Book.Project.resolve_names(definitions)
	var bound := ""
	for row in definitions:
		if row.get("game_axe", false): bound = row.uuid
		row.erase("game_axe")
	return {"version": Book.Ids.VERSION, "definitions": definitions, "bound": bound}


# Replace only the selected definition. Rebinding the game's one axe also
# clears the old marker without copying any edits to the other weapon.
func _replace(target: Dictionary, source: Dictionary, uuid: String) -> Dictionary:
	var records := target.duplicate()
	var entry: Dictionary = source[uuid]
	if entry.get("game_axe", false):
		for other in records:
			if other != uuid and records[other].get("game_axe", false):
				records[other] = records[other].duplicate()
				records[other].erase("game_axe")
	records[uuid] = entry
	return _bundle(records)


func review(uuid: String) -> Dictionary:
	var report := {"root": uuid, "problem": error, "missing": [], "kept": [], "bundle": {}}
	if error: return report
	issues.erase(uuid)
	if not drafts.has(uuid):
		report.problem = "The working file was removed. Restore the published version to edit it again." if live.has(uuid) else "Save this entry first."
		return report
	if drafts[uuid].kind != "NPC settings":
		report.problem = Book.Entries.problem(working, drafts[uuid].internal_name)
		if report.problem:
			issues[uuid] = report.problem
			return report
	_dependencies(uuid, {}, report)
	if report.missing:
		report.problem = "Publish required definitions first."
	elif not report.problem:
		report.bundle = _replace(live, drafts, uuid)
		var check := Book.new(false)
		check.check_npcs = working.check_npcs
		if not check.restore_data(report.bundle, false): report.problem = check.error
	if report.problem: issues[uuid] = report.problem
	return report


func _check_files() -> String:
	if error: return error
	if not working.store is Book.Project: return "Reload the working library before continuing."
	if not working.store.current(): return working.store.error
	if not release.current(): return release.error
	return ""


func publish(uuid: String) -> String:
	var problem := _check_files()
	if problem: return problem
	if release.legacy: return "Migrate the previous publication before publishing changes."
	var report := review(uuid)
	if report.problem: return report.problem
	if not release.commit(report.bundle): return release.error
	_refresh_live()
	return ""


func migrate() -> String:
	var problem := _check_files()
	if problem: return problem
	if not release.legacy: return "There is no snapshot to migrate."
	if not release.migrate(): return release.error
	_refresh_live()
	return ""


func restored(uuid: String) -> Book:
	var candidate := Book.new(false)
	candidate.error = _check_files()
	if candidate.error: return candidate
	if not live.has(uuid):
		candidate.error = "No published version to restore."
		return candidate
	candidate.check_npcs = working.check_npcs
	candidate.store = working.store
	# Exclude synthetic NPC resets when restoring a different working entry.
	candidate.restore_data(_replace(_pack(working), live, uuid))
	candidate.order_project_rows()
	return candidate


func comparison(uuid: String) -> Array:
	var result := []
	_compare("", _content(live.get(uuid, {})), _content(drafts.get(uuid, {})), result)
	return result


func _compare(path: String, before: Variant, after: Variant, result: Array) -> void:
	if Book.Store._equivalent(before, after): return
	if before is Dictionary or after is Dictionary:
		var old: Dictionary = before if before is Dictionary else {}
		var new: Dictionary = after if after is Dictionary else {}
		var keys := old.merged(new).keys()
		keys.sort()
		for key in keys:
			var field := str(key).capitalize()
			if live.has(key) or drafts.has(key): field = title(key)
			_compare(field if not path else path + " / " + field, old.get(key), new.get(key), result)
	else:
		result.append([path, _display(before), _display(after)])


func _display(value: Variant) -> String:
	if value == null: return "—"
	if value is String and (drafts.has(value) or live.has(value)): return title(value) + "  ·  " + value.left(8)
	if value is Dictionary:
		var parts := PackedStringArray()
		for key in value: parts.append(str(key).capitalize() + " = " + _display(value[key]))
		return ", ".join(parts) if parts else "Empty"
	if value is Array:
		var parts := PackedStringArray()
		for part in value: parts.append(_display(part))
		return ", ".join(parts) if parts else "Empty"
	return str(value)
