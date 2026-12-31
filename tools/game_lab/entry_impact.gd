extends RefCounted
## Report changed behaviour, ignoring names, notes, timestamps and masked fields.
const Book := preload("res://game_data/library.gd")


static func _effective(book: Book, id: String, patch: Dictionary = {}) -> Dictionary:
	var fields := book.values(id)
	fields = book.Targets.merge(fields, patch)
	var kind: String = book.record(id).kind
	if kind == "Formulas": return Book.Formulas.signature(book, fields)
	if kind == "Conditions" and fields.get("logic",{}): return {"logic":Book.Conditions.expanded(book,fields.logic)}
	if kind == "Conditions":
		if fields.mode == "Compare": fields.erase("children")
		else:
			for field in ["stat", "compare", "threshold"]: fields.erase(field)
	for key in book.properties(kind):
		var spec = book.properties(kind)[key]
		if spec.target_kind not in Book.Local.KINDS or not fields.get(key): continue
		if not spec.multiple:
			fields[key] = _effective(book, fields[key])
		elif key == "children":
			fields[key] = fields[key].map(func(child): return _effective(book, child))
		else:
			var state := Book.Entries.resolve(book, id, key)
			var entries := []
			for grant in state.active:
				entries.append(_effective(book, grant.id, grant.params))
			fields[key] = entries
	return fields


static func affected(before: Book, after: Book, keys: Array) -> Dictionary:
	var changed := []
	for id in keys:
		if not before.rows.has(id) or not after.rows.has(id): continue
		if after.rows[id].kind not in Book.Local.KINDS or before.rows[id] == after.rows[id]: continue
		changed.append(id)
	if not changed or after.validate(): return {}
	# Hold unrelated edits constant, including unsaved edits during Save all.
	var old := Book.new(false)
	old.rows = after.rows.duplicate()
	for key in changed: old.rows[key] = before.rows[key]
	if old.validate(): old = before
	var report := {}
	for id in after.rows:
		if not before.rows.has(id) or id in changed: continue
		var previous := _effective(old, id)
		var current := _effective(after, id)
		for field in current.merged(previous):
			if not Book.Store._equivalent(previous.get(field), current.get(field)):
				report.get_or_add(id, []).append(field)
	return report


static func summary(book: Book, report: Dictionary) -> String:
	var names := []
	for id in report:
		if names.size() == 5: break
		names.append(book.title(id) + " (" + ", ".join(report[id]) + ")")
	if report.size() > names.size(): names.append("and %d more" % (report.size() - names.size()))
	return "These working definitions will change: %s. Published content stays unchanged." % ", ".join(names)
