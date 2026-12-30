extends RefCounted
## Compare saved definitions by UUID. Never publish from the live editor or preview.
const Book := preload("res://game_data/library.gd")
const Published := preload("res://game_data/published_library.gd")
const Reviews := preload("res://tools/game_lab/definition_reviews.gd")
const Links := preload("res://tools/game_lab/reference_change.gd")
var reviews := Reviews.new()
var release := Published.new()
var working := Book.new(false)
var drafts := {}
var live := {}
var error := ""
var issues := {}


func open(snapshot: String, validate_npcs := Callable()) -> void:
	reviews = Reviews.new()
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
	reviews.attach(store, drafts)


func entry(uuid: String) -> Dictionary:
	return drafts.get(uuid, live.get(uuid, {}))


func title(uuid: String) -> String:
	var row := entry(uuid)
	if row.is_empty(): return uuid
	return row.get("title", str(row.internal_name).capitalize())


func _content(record: Dictionary) -> Dictionary:
	var copy := record.duplicate()
	for field in ["work_flags", "created", "modified", "schema_version", "internal_name", "uuid"]: copy.erase(field)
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


func _bundle(records: Dictionary, publishing := false) -> Dictionary:
	var definitions := records.values().duplicate(true)
	definitions.sort_custom(func(a, b): return a.uuid < b.uuid)
	Book.Project.resolve_names(definitions)
	var bound := ""
	for row in definitions:
		if publishing: row.erase("work_flags")
		if row.get("game_axe", false): bound = row.uuid
		row.erase("game_axe")
	return {"version": Book.Ids.VERSION, "definitions": definitions, "bound": bound}


# Replace only the selected definition. Rebinding the game's one axe also
# clears the old marker without copying any edits to the other weapon.
func _replace(target: Dictionary, source: Dictionary, uuid: String, publishing := false) -> Dictionary:
	var records := target.duplicate()
	var entry: Dictionary = source[uuid]
	if entry.get("game_axe", false):
		for other in records:
			if other != uuid and records[other].get("game_axe", false):
				records[other] = records[other].duplicate()
				records[other].erase("game_axe")
	records[uuid] = entry
	return _bundle(records, publishing)


func review(uuid: String) -> Dictionary:
	var report := {"root": uuid, "problem": error, "missing": [], "kept": [], "bundle": {}}
	if error: return report
	issues.erase(uuid)
	if not drafts.has(uuid):
		report.problem = "The working file was removed. Restore the published version to edit it again." if live.has(uuid) else "Save this entry first."
		return report
	if drafts[uuid].kind != "NPC settings":
		var blockers := Book.Work.blockers(working, drafts[uuid].internal_name)
		report.problem = blockers[0] if blockers else Book.Entries.problem(working, drafts[uuid].internal_name)
		if report.problem:
			issues[uuid] = report.problem
			return report
	_dependencies(uuid, {}, report)
	if report.missing:
		report.problem = "Publish required definitions first."
	elif not report.problem:
		report.bundle = _replace(live, drafts, uuid, true)
		var check := Book.new(false)
		check.check_npcs = working.check_npcs
		if not check.restore_data(report.bundle, false): report.problem = check.error
	if report.problem and not report.missing: issues[uuid] = report.problem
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
	if report.problem:
		issues[uuid] = report.problem
		return report.problem
	return apply_plan(plan([uuid]))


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
	var restored_rows := _pack(working)
	candidate.restore_data(_replace(restored_rows, live, uuid), true, true)
	if not candidate.error and restored_rows.get(uuid, {}).has("work_flags"):
		candidate.rows[live[uuid].internal_name].work_flags = restored_rows[uuid].work_flags.duplicate(true)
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
	if value is String and value.length() > 37 and value[36] == "/" and Book.Ids.valid(value.left(36)):
		return title(value.left(36)) + " / " + value.substr(37)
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


func inspection(uuid: String) -> Dictionary:
	return reviews.inspect(working, drafts[uuid])


func approve(selection: Dictionary) -> String:
	var issue := _check_files()
	if issue: return issue
	if reviews.problem: return reviews.problem
	if not selection: return "Select values to confirm."
	var values := {}
	for uuid in selection:
		if not drafts.has(uuid): return "Reload the missing definition."
		var report := inspection(uuid)
		if report.missing: return title(uuid) + " / " + report.missing[0]
		for field in selection[uuid]:
			if field not in report.pending: return "Review changed values again."
			values.get_or_add(uuid, {})[field] = report.fields[field].value
	issue = Book.Project.write_group([reviews.request(values)])
	if not issue:
		reviews.cache.clear()
		reviews.initial = reviews.initial.filter(func(id): return drafts.has(id) and inspection(id).state != "Confirmed")
	return issue


func confirm_all(ids: Array) -> String:
	var selection := {}
	for uuid in ids:
		selection[uuid] = inspection(uuid).pending
	return approve(selection)


func _walk(uuid: String, path: Array, report: Dictionary, seen: Dictionary) -> void:
	if seen.has(uuid): return
	seen[uuid] = true
	var use_draft: bool = uuid in report.selected or not live.has(uuid)
	var source := working if use_draft else release.library
	var row: Dictionary = drafts.get(uuid, {}) if use_draft else live[uuid]
	if row.is_empty():
		report.problem = "Missing definition " + uuid
		return
	if row.kind == "NPC settings": return
	for link in source.links(row.internal_name, true):
		if not source.rows.has(link):
			report.problem = "Missing definition " + link
			continue
		var other: String = source.rows[link].uuid
		if other in seen: continue
		var chain := path + [other]
		if other not in report.selected:
			if not live.has(other):
				report.paths[other] = chain
			elif drafts.has(other) and status(other) != "Published":
				report.kept.append(other)
		_walk(other, chain, report, seen)


func _proposed(ids: Array) -> Dictionary:
	var records := live.duplicate()
	for uuid in ids:
		if drafts[uuid].get("game_axe", false):
			for other in records:
				if other != uuid and records[other].get("game_axe", false):
					records[other] = records[other].duplicate()
					records[other].erase("game_axe")
		records[uuid] = drafts[uuid]
	return records


func _validate(records: Dictionary, draft := false) -> Book:
	var candidate := Book.new(false)
	candidate.check_npcs = working.check_npcs
	candidate.restore_data(_bundle(records), draft, draft)
	return candidate


func _impact(candidate: Book, report: Dictionary) -> void:
	var after := _pack(candidate)
	for uuid in live:
		if not after.has(uuid) or uuid in report.selected: continue
		var row: Dictionary = after[uuid]
		if row.kind == "NPC settings": continue
		var before := Reviews.describe(release.library, live[uuid])
		var next := Reviews.describe(candidate, row)
		if next.missing and next.missing != before.missing:
			report.problem = title(uuid) + " / " + next.missing[0]
			return
		var changed := {}
		for key in before.fields.merged(next.fields):
			var old = before.fields.get(key, {}).get("value")
			var value = next.fields.get(key, {}).get("value")
			if not Book.Store._equivalent(old, value): changed[key] = [old, value]
		var was := Book.Targets.matches(release.library, live[uuid].internal_name)
		var now := Book.Targets.matches(candidate, row.internal_name)
		for key in was.merged(now):
			if was.get(key, []) != now.get(key, []):
				changed[key] = [was.get(key, []), now.get(key, [])]
		if changed:
			report.impact[uuid] = changed
		elif _uses_any(candidate, row.internal_name, report.selected, {}):
			report.unchanged.append(uuid)


func _uses_any(book: Book, id: String, selected: Array, seen: Dictionary) -> bool:
	if seen.has(id): return false
	seen[id] = true
	for link in book.links(id, true):
		if book.rows[link].uuid in selected or _uses_any(book, link, selected, seen): return true
	return false


func _report(ids: Array) -> Dictionary:
	return {"problem": error, "selected": ids.duplicate(), "paths": {}, "kept": [], "suggested": [],
		"impact": {}, "unchanged": [], "unconfirmed": [], "bundle": {}, "users": {}, "preserved": [], "differences": {}}


func plan(ids: Array) -> Dictionary:
	var report := _report(ids)
	if error: return report
	if not ids:
		report.problem = "Select saved entries."
		return report
	var seen := {}
	for uuid in ids: _walk(uuid, [uuid], report, seen)
	if report.problem: return report
	if report.paths:
		report.suggested = report.paths.keys()
		report.problem = "Review and include the required definitions."
		return report
	for uuid in ids:
		var check := inspection(uuid)
		if check.missing:
			report.problem = title(uuid) + " / " + check.missing[0]
			return report
		if check.pending: report.unconfirmed.append(uuid)
	var proposed := _proposed(ids)
	var candidate := _validate(proposed)
	if candidate.error:
		report.problem = candidate.error
		# A tighter range can require corrected owners downstream of the stat.
		var repairs := []
		for uuid in ids:
			if drafts[uuid].kind != "Stats": continue
			var stat: String = drafts[uuid].internal_name
			var trial := Book.new(false)
			trial.install(release.library.snapshot())
			trial.rows[stat] = working.rows[stat]
			for user in Book.Owners.impact(trial, stat):
				if not user.item.error: continue
				var owner: String = trial.rows[user.id].uuid
				if owner in ids or owner in repairs or not drafts.has(owner): continue
				if status(owner) != "Published": repairs.append(owner)
		if repairs and not _validate(_proposed(ids + repairs)).error:
			report.suggested = repairs
			return report
		# Only propose changed dependencies if the revised selection validates.
		for other in report.kept:
			var trial := _validate(_proposed(ids + [other]))
			if not trial.error:
				report.suggested = [other]
				break
		if not report.suggested and report.kept and not _validate(_proposed(ids + report.kept)).error:
			report.suggested = report.kept.duplicate()
		return report
	var resolved := _pack(candidate)
	for uuid in ids:
		var published := Reviews.describe(candidate, resolved[uuid])
		if published.missing:
			report.problem = title(uuid) + " / " + published.missing[0]
			return report
		var draft: Dictionary = inspection(uuid).fields
		for field in published.fields:
			var actual = published.fields[field].value
			var test = draft.get(field, {}).get("value")
			if not Book.Store._equivalent(test, actual):
				report.differences.get_or_add(uuid, {})[field] = [test, actual]
	report.bundle = _bundle(proposed, true)
	_impact(candidate, report)
	if not report.problem and report.unconfirmed: report.problem = "Confirm the selected entries before publishing."
	return report


func plan_removal(uuid: String, choices: Dictionary) -> Dictionary:
	var report := _report([uuid])
	report.removing = uuid
	report.choices = choices.duplicate()
	if error: return report
	if not live.has(uuid) or not drafts.has(uuid):
		report.problem = "Restore the working copy before unpublishing."
		return report
	var proposed := live.duplicate()
	proposed.erase(uuid)
	var work := _pack(working)
	var name: String = live[uuid].internal_name
	for user in proposed:
		var row: Dictionary = proposed[user]
		if row.kind == "NPC settings" or live[uuid].kind == "NPC settings": continue
		if name not in release.library.links(row.internal_name, true): continue
		report.users[user] = ""
		if not choices.has(user):
			report.problem = "Resolve every published reference."
			continue
		var replacement: String = choices[user]
		if replacement and (not proposed.has(replacement) or proposed[replacement].kind != live[uuid].kind):
			report.problem = "Choose a compatible published replacement."
			continue
		var codec := Links.new()
		codec.target = uuid
		codec.replacement = replacement
		proposed[user] = codec.replace_in(release.library, row)
		if work.has(user):
			var changed := codec.replace_in(working, work[user])
			if changed != work[user]:
				work[user] = changed
			elif user not in report.preserved: report.preserved.append(user)
		if codec.error: report.problem = codec.error
	if report.problem: return report
	var candidate := _validate(proposed)
	var draft := _validate(work, true)
	if candidate.error or draft.error:
		report.problem = candidate.error if candidate.error else draft.error
		return report
	report.bundle = _bundle(proposed, true)
	report.working = _bundle(work)
	_impact(candidate, report)
	return report


# Rebuild from saved copies after the designer accepts the exact preview.
func apply_plan(preview: Dictionary) -> String:
	var issue := _check_files()
	if issue: return issue
	if release.legacy: return "Migrate the previous publication first."
	if reviews.problem: return reviews.problem
	if not reviews.current(): return reviews.error
	var removing := preview.has("removing")
	var report := plan_removal(preview.removing, preview.choices) if removing else plan(preview.selected)
	if report.problem: return report.problem
	if report != preview: return "The preview changed. Review it again."
	var extra := []
	var accepted := {}
	var candidate := Book.new(false)
	if removing:
		candidate.check_npcs = working.check_npcs
		if not candidate.restore_data(report.working, true, true): return candidate.error
		extra.append([working.store, working.store._path, report.working])
	else:
		candidate = working
	# Confirm only matching effective changes. A different draft value is private.
	var records := _pack(candidate)
	for uuid in report.impact:
		if not records.has(uuid) or not reviews._records.has(uuid): continue
		var fields: Dictionary = Reviews.describe(candidate, records[uuid]).fields
		for field in report.impact[uuid]:
			var pair: Array = report.impact[uuid][field]
			if not Book.Store._equivalent(fields.get(field, {}).get("value"), pair[1]): continue
			var previous: Dictionary = reviews._records[uuid].approved
			if previous.has(field) and Book.Store._equivalent(previous[field], pair[0]):
				accepted.get_or_add(uuid, {})[field] = pair[1]
	if accepted: extra.append(reviews.request(accepted))
	if not release.commit(report.bundle, extra): return release.error
	_refresh_live()
	reviews.cache.clear()
	if removing: saved(candidate.snapshot(), working.store)
	return ""
