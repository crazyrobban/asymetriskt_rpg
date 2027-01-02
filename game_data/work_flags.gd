extends RefCounted
## Flags live on working definitions. A request is identified by its kind and
## proposed name, with one stable flag UUID per requesting location.

static func valid(book, row: Dictionary) -> bool:
	var entries = row.get("work_flags", {})
	if not entries is Dictionary: return false
	for uuid in entries:
		if not book.Ids.valid(uuid): return false
		var flag = entries[uuid]
		if not flag is Dictionary or not flag.get("blocking") is bool: return false
		for k in ["field", "note", "kind", "name", "token", "source"]:
			if not flag.get(k) is String: return false
		if flag.kind and (flag.kind not in book.S.KINDS or not flag.name.strip_edges()): return false
		if flag.token and (not book.Ids.valid(flag.token) or not book.Ids.valid(flag.source)): return false
		if flag.field and not flag.token and not book.properties(row.kind).has(flag.field): return false
	return true


static func request_key(flag: Dictionary) -> String:
	return flag.kind + "/" + flag.name.strip_edges().to_lower()


static func assign(book, id: String, field: String, note: String, blocking: bool, kind := "", title := "", use := {}, uuid := "") -> String:
	if not book.rows.has(id) or (not kind and not note.strip_edges()): return ""
	if kind and (not title.strip_edges() or title.length() > 55): return ""
	var flags: Dictionary = book.rows[id].get("work_flags", {})
	var key: String = uuid if uuid else book.Ids.fresh()
	var flag := {"field": field, "note": note.strip_edges(), "blocking": blocking, "kind": kind,
		"name": title.strip_edges() if kind else "", "token": "", "source": ""}
	if use:
		flag.token = book.record(use.id).uuid
		flag.source = book.rows[use.source].uuid
	if kind:
		var spec = book.properties("Modifiers" if use else book.rows[id].kind).get(field)
		if not spec or spec.target_kind != kind: return ""
	if uuid and not flags.has(uuid): return ""
	flags[key] = flag
	book.rows[id].work_flags = flags
	return key


static func resolve(book, id: String, uuid: String) -> void:
	var row: Dictionary = book.rows[id]
	if not row.has("work_flags"): return
	row.work_flags.erase(uuid)
	if not row.work_flags: row.erase("work_flags")


static func grant(book, id: String, flag: Dictionary) -> Dictionary:
	if flag.token:
		for use in book.Entries.resolve(book, id, "modifiers").active:
			if book.record(use.id).uuid == flag.token and book.rows[use.source].uuid == flag.source: return use
	return {}


static func location(book, id: String, flag: Dictionary) -> String:
	if not flag.field: return "Definition"
	if not flag.token: return flag.field.capitalize()
	var use := grant(book, id, flag)
	return (book.title(use.id) if use else "Missing modifier") + " / " + flag.field.capitalize()


static func list(book, only := "") -> Array:
	var entries := []
	for id in ([only] if only else book.rows.keys()):
		var flags: Dictionary = book.rows.get(id, {}).get("work_flags", {})
		for uuid in flags:
			entries.append({"id": id, "uuid": uuid, "flag": flags[uuid], "owner_id": book.rows[id].uuid})
	return entries


static func blockers(book, id: String) -> Array:
	var result := []
	for item in list(book, id):
		var flag: Dictionary = item.flag
		if flag.blocking:
			result.append("Outstanding work / " + location(book, id, flag) + " / " + (flag.name if flag.kind else flag.note))
	return result


static func current(book, id: String, flag: Dictionary) -> Variant:
	if flag.token:
		var use := grant(book, id, flag)
		if not use: return null
		return book.values(use.id).merged(use.params, true).get(flag.field)
	return book.values(id).get(flag.field)


# Resolve only a satisfied typed request. A similarly named unrelated record
# or a free-text reminder must never disappear when a field changes.
static func reconcile(book, id: String) -> void:
	for item in list(book, id):
		var flag: Dictionary = item.flag
		if not flag.kind: continue
		var value = current(book, id, flag)
		for key in (value if value is Array else [value]):
			if not key or not book.rows.has(key): continue
			if book.rows[key].kind == flag.kind and book.title(key).to_lower() == flag.name.to_lower():
				resolve(book, id, item.uuid)


static func compatible(book, item: Dictionary, target: String) -> bool:
	if not book.rows.has(target) or book.rows.get(item.id, {}).get("uuid") != item.owner_id: return false
	if book.rows[item.id].get("work_flags", {}).get(item.uuid) != item.flag: return false
	if book.rows[target].kind != item.flag.kind or item.id == target: return false
	return current(book, item.id, item.flag) != null


static func _link(book, item: Dictionary, target: String) -> bool:
	if not compatible(book, item, target): return false
	var flag: Dictionary = item.flag
	var value = current(book, item.id, flag)
	var next = target
	if value is Array:
		next = value.duplicate()
		if target not in next: next.append(target)
	if flag.token:
		var use := grant(book, item.id, flag)
		if use.source == item.id and use.id.begins_with("@"):
			if not book.Local.edit(book, use.id, flag.field, next): return false
		elif not book.Entries.override_value(book, item.id, "modifiers", use.source, use.id, flag.field, next): return false
	else:
		book._write_field(item.id, flag.field, next)
	resolve(book, item.id, item.uuid)
	return true


# Validate on a private copy. Stale or incompatible destinations leave every
# owner's open edits and the undo stack untouched.
static func link(book, requests: Array, target: String) -> String:
	if not requests: return "Choose at least one request."
	var candidate = book.get_script().new(false)
	candidate.install(book.snapshot())
	candidate.check_npcs = book.check_npcs
	for item in requests:
		if not _link(candidate, item, target): return "The selected location is missing or has changed. Reopen Outstanding work."
	var issue: String = candidate.validate(true, true)
	if issue: return issue
	book.checkpoint()
	book.install(candidate.snapshot())
	return ""
