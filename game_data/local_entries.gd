extends RefCounted
## Embedded entries live inside their owner. @UUID identifies the use, while
## shared points to an independent definition whose UUID survives renames.
const KINDS := ["Effects", "Modifiers", "Conditions", "Triggers", "Formulas", "Selections"]


static func lookup(book, token: String) -> Dictionary:
	for row in book.rows.values():
		var entries: Dictionary = row.get("local_entries", {})
		if entries.has(token): return entries[token]
	return {}


static func owner_of(book, token: String) -> String:
	for id in book.rows:
		if token in book.rows[id].get("local_entries", {}): return id
	return ""


static func values(book, token: String) -> Dictionary:
	var entry := lookup(book, token)
	if not entry: return {}
	var data := {}
	if entry.shared:
		data = book.values(entry.shared)
	else:
		var specs: Dictionary = book.properties(entry.kind)
		for key in specs: data[key] = specs[key].default_value
	return book.Targets.merge(data, entry.fields)


static func title(book, token: String) -> String:
	var entry := lookup(book, token)
	if not entry: return "Missing entry"
	if entry.title: return entry.title
	if entry.shared: return book.title(entry.shared)
	var data := values(book, token)
	match entry.kind:
		"Modifiers": return preload("res://game_data/modifier_rules.gd").suggest(book,data)
		"Triggers": return data.event
		"Effects":
			return "%s %s %s · %s%% %s" % [data.operation, data.amount, book.title(data.stat), data.chance, book.title(data.trigger)]
		"Conditions":
			if data.get("logic",{}): return book.Conditions.summary(book,data.logic)
			var prefix := "NOT " if data.negate else ""
			if data.mode != "Compare": return prefix + data.mode + " (" + str(data.children.size()) + ")"
			return prefix + "%s %s %s" % [book.title(data.stat), data.compare.to_lower(), data.threshold]
	return entry.kind


# Return direct references, including implicit defaults on a local definition.
static func field_links(book, kind: String, fields: Dictionary, defaults := false) -> Array:
	var result := []
	if kind == "Conditions": book.Conditions.references(book,fields.get("logic",{}),result)
	if kind == "Modifiers": result.append_array(book.Formulas.source_ids(book,fields))
	if kind == "Selections": result.append_array(book.Selections.stat_links(book, fields))
	if kind in ["Modifiers","Selections"] and fields.has("targeting") and book.Targets.valid(book, fields.targeting):
		result.append_array(book.Targets.references(book, fields.targeting))
	var specs: Dictionary = book.properties(kind)
	for key in specs:
		var spec = specs[key]
		if not spec.target_kind or (not defaults and not fields.has(key)): continue
		var value = fields.get(key, spec.default_value)
		if value is Array: result.append_array(value)
		elif value: result.append(value)
	return result


static func dependencies(book, links: Array) -> Array:
	var result := []
	var visited := {}
	var pending := links.duplicate()
	while pending:
		var id: String = pending.pop_front()
		if not id.begins_with("@"):
			result.append(id)
			continue
		if visited.has(id): continue
		visited[id] = true
		var entry := lookup(book, id)
		if not entry: continue
		if entry.shared: result.append(entry.shared)
		pending.append_array(field_links(book, entry.kind, entry.fields, not entry.shared))
	return result


static func _new(book, row: Dictionary, kind: String, fields: Dictionary, caption: String, shared: String) -> String:
	var uuid: String = book.Ids.fresh()
	var token := "@" + uuid
	row.get_or_add("local_entries", {})[token] = {"uuid": uuid, "kind": kind, "fields": fields.duplicate(true),
		"title": caption.strip_edges(), "shared": shared}
	return token


# The containing node can itself be inline (a condition in a local effect).
static func add(book, owner: String, key: String, fields: Dictionary, caption := "", shared := "", container := "") -> String:
	var row: Dictionary = book.rows[owner]
	var parent: Dictionary = row if not container else row.get("local_entries", {}).get(container, {})
	if not parent or caption.strip_edges().length() > 55: return ""
	var spec = book.properties(parent.kind).get(key)
	if not spec or spec.target_kind not in KINDS: return ""
	if shared and (not book.rows.has(shared) or book.rows[shared].kind != spec.target_kind): return ""
	var token := _new(book, row, spec.target_kind, fields, caption, shared)
	if spec.multiple:
		if container:
			var current: Array = values(book, container)[key]
			parent.fields[key] = current + [token]
		else:
			book.edit_field(owner, key, book.values(owner)[key] + [token])
	else:
		parent.fields[key] = token
	prune(book, row)
	return token


static func edit(book, token: String, key: String, value: Variant) -> bool:
	var entry := lookup(book, token)
	if not entry: return false
	var spec = book.properties(entry.kind).get(key)
	if not spec or not book._valid_property(spec, value): return false
	if entry.shared and book.Store._equivalent(value, book.values(entry.shared)[key]):
		entry.fields.erase(key)
	else:
		entry.fields[key] = value.duplicate() if value is Array else value
	prune(book, book.rows[owner_of(book, token)])
	return true


static func duplicate_entry(book, owner: String, key: String, token: String) -> String:
	var row: Dictionary = book.rows[owner]
	var spec = book.properties(row.kind).get(key)
	if not spec or not spec.multiple or token not in row.get("local_entries", {}): return ""
	var items: Array = book.values(owner)[key]
	if token not in items: return ""
	var copy := _copy_link(book, row, token, {})
	var position := items.find(token) + 1
	var ordered := items.duplicate()
	ordered.insert(position, copy)
	book.edit_field(owner, key, ordered)
	var edit: Dictionary = book.Entries.rule(row, key)
	if token in edit.get("patches", {}):
		edit.patches[copy] = edit.patches[token].duplicate(true)
	return copy


# Copy only the reachable subtree. Remap references, never titles or other text.
static func _copy_fields(book, row: Dictionary, kind: String, fields: Dictionary, mapping: Dictionary) -> Dictionary:
	var result := fields.duplicate(true)
	var specs: Dictionary = book.properties(kind)
	for key in result.keys():
		if not specs.has(key):
			result.erase(key)
			continue
		if not specs[key].target_kind: continue
		if result[key] is Array:
			for i in result[key].size():
				result[key][i] = _copy_link(book, row, result[key][i], mapping)
		else: result[key] = _copy_link(book, row, result[key], mapping)
	return result


static func _copy_link(book, row: Dictionary, target: String, mapping: Dictionary) -> String:
	if not target.begins_with("@"): return target
	if mapping.has(target): return mapping[target]
	var old := lookup(book, target)
	var token := _new(book, row, old.kind, {}, old.title, old.shared)
	mapping[target] = token
	row.local_entries[token].fields = _copy_fields(book, row, old.kind, old.fields, mapping)
	return token


static func rekey_copy(book, row: Dictionary) -> void:
	if not row.has("local_entries"): return
	row.erase("local_entries")
	var mapping := {}
	row.fields = _copy_fields(book, row, row.kind, row.fields, mapping)
	for key in row.get("entries", {}):
		var edit: Dictionary = row.entries[key]
		if edit.has("add"):
			for i in edit.add.size(): edit.add[i] = _copy_link(book, row, edit.add[i], mapping)
		if edit.has("disabled_local"):
			for i in edit.disabled_local.size():
				var old_id: String = edit.disabled_local[i]
				edit.disabled_local[i] = mapping.get(old_id, old_id)
		for target in edit.get("patches", {}).keys():
			var kind: String = book.properties(row.kind)[key].target_kind
			var patches: Dictionary = edit.patches[target]
			for source in patches: patches[source] = _copy_fields(book, row, kind, patches[source], mapping)
			if mapping.has(target):
				edit.patches[mapping[target]] = patches
				edit.patches.erase(target)


static func prune(book, row: Dictionary) -> void:
	if not row.has("local_entries"): return
	var pending := field_links(book, row.kind, row.fields)
	for key in row.get("entries", {}):
		var rule: Dictionary = row.entries[key]
		pending.append_array(rule.get("add", []))
		for changes in rule.get("patches", {}).values():
			for patch in changes.values():
				pending.append_array(field_links(book, book.properties(row.kind)[key].target_kind, patch))
	# Keep the original payload inactive while a descendant decides whether
	# to retain its customised grant. No other definition is edited on save.
	for other in book.rows.values():
		for rule in other.get("entries", {}).values():
			for target in rule.get("patches", {}):
				if target in row.local_entries and row.uuid in rule.patches[target]: pending.append(target)
	var seen := {}
	while pending:
		var token: String = pending.pop_back()
		if not row.local_entries.has(token) or seen.has(token): continue
		seen[token] = true
		var entry: Dictionary = row.local_entries[token]
		pending.append_array(field_links(book, entry.kind, entry.fields))
	for token in row.local_entries.keys():
		if not seen.has(token): row.local_entries.erase(token)
	if not row.local_entries: row.erase("local_entries")


# The editor owns the draft. Only the new definition is committed independently
# through the same persistence boundary used by inline material creation.
static func promote(work, live, owner: String, token: String, caption: String, persist: Callable) -> String:
	var row: Dictionary = work.rows[owner]
	var entry: Dictionary = row.get("local_entries", {}).get(token, {})
	var name_text := caption.strip_edges()
	if entry.get("kind")=="Modifiers" and values(work,token).get("numeric_only",false): return ""
	if not entry or entry.shared or not name_text or name_text.length() > 55 or not persist.is_valid(): return ""
	var key: String = work.unique_key(name_text)
	if live.rows.has(key): return ""
	var created := {"title": name_text, "kind": entry.kind, "fields": {}, "moves": {}, "note": "", "parent": ""}
	work.Ids.stamp(created)
	created.fields = _copy_fields(work, created, entry.kind, entry.fields, {})
	var changes := {key: created}
	if not persist.call(changes): return ""
	live.checkpoint()
	live.rows[key] = changes[key].duplicate(true)
	work.rows[key] = changes[key].duplicate(true)
	entry.shared = key
	entry.title = ""
	entry.fields = {}
	prune(work, row)
	return key


# Older lists store direct shared IDs. Give a detached use its own slot,
# applying the existing per-source overrides before disconnecting the link.
static func detach_link(book, owner: String, key: String, target: String) -> String:
	var row: Dictionary = book.rows[owner]
	var edit: Dictionary = book.Entries.rule(row, key)
	var spec = book.properties(row.kind).get(key)
	if not spec or spec.target_kind not in KINDS or not book.rows.has(target): return ""
	if spec.target_kind != book.rows[target].kind: return ""
	var items: Array = row.fields.get(key, edit.get("add", [])) if spec.multiple else []
	if spec.multiple and target not in items: return ""
	if not spec.multiple and row.fields.get(key) != target: return ""
	var fields: Dictionary = book.values(target)
	fields = book.Targets.merge(fields, edit.get("patches", {}).get(target, {}).get("local", {}))
	var token := _new(book, row, spec.target_kind, _copy_fields(book, row, spec.target_kind, fields, {}), book.title(target), "")
	if spec.multiple:
		items[items.find(target)] = token
		if target in edit.get("disabled_local",[]):
			edit.disabled_local[edit.disabled_local.find(target)] = token
		book.Entries._clear_patch(edit, target, "local")
		book.Entries._store(row, key, edit)
	else:
		row.fields[key] = token
	return token


static func make_local(book, owner: String, token: String) -> bool:
	var row: Dictionary = book.rows[owner]
	var entry: Dictionary = row.get("local_entries", {}).get(token, {})
	if not entry or not entry.shared: return false
	entry.title = book.title(entry.shared)
	var resolved := values(book, token)
	for key in row.get("entries", {}).keys():
		var edit: Dictionary = row.entries[key]
		var patch: Dictionary = edit.get("patches", {}).get(token, {}).get("local", {})
		if not patch: continue
		resolved = book.Targets.merge(resolved, patch)
		book.Entries._clear_patch(edit, token, "local")
		book.Entries._store(row, key, edit)
	entry.fields = _copy_fields(book, row, entry.kind, resolved, {})
	entry.shared = ""
	prune(book, row)
	return true


# Check storage before resolving any references. Only links to shared resources
# may cross owners. Inherited edits target slots by source and stable token.
static func validate(book, identities: Dictionary) -> String:
	for id in book.rows:
		var row: Dictionary = book.rows[id]
		if id.begins_with("@") or not row.get("local_entries", {}) is Dictionary: return "Invalid entry owner " + id
		for token in row.get("local_entries", {}):
			var entry = row.local_entries[token]
			if not entry is Dictionary or not book.Ids.valid(entry.get("uuid")) or token != "@" + entry.uuid:
				return "Invalid local identity on " + id
			if identities.has(entry.uuid): return "Duplicate local identity on " + id
			identities[entry.uuid] = true
			if entry.get("kind") not in KINDS or not entry.get("fields") is Dictionary or not entry.get("shared") is String:
				return "Invalid local entry on " + id
			if not entry.get("title") is String or entry.title.length() > 55: return "Invalid local name on " + id
			if entry.shared and (not book.rows.has(entry.shared) or book.rows[entry.shared].kind != entry.kind):
				return "Invalid shared reference on " + id
	for id in book.rows:
		var row: Dictionary = book.rows[id]
		for entry in row.get("local_entries", {}).values():
			var specs: Dictionary = book.properties(entry.kind)
			for key in entry.fields:
				if not specs.has(key) or not book._valid_property(specs[key], entry.fields[key]): return "Invalid local field on " + id
			if not entry.shared:
				for key in specs:
					if not entry.fields.has(key) and not book._valid_property(specs[key], specs[key].default_value):
						return "Missing local default on " + id
			if not owned(row, field_links(book, entry.kind, entry.fields)): return "Foreign local link on " + id
	return ""


static func owned(row: Dictionary, links: Array) -> bool:
	for link in links:
		if link.begins_with("@") and not row.get("local_entries", {}).has(link): return false
	return true


static func validate_conditions(book, draft := false) -> String:
	var done := {}
	for id in book.rows:
		var row: Dictionary = book.rows[id]
		if row.kind == "Conditions" and not _acyclic(book, id, {}, done): return "Invalid condition group on " + id
		for token in row.get("local_entries", {}):
			if row.local_entries[token].kind == "Conditions" and not _acyclic(book, token, {}, done):
				return "Invalid local condition group on " + id
	for id in done:
		var data: Dictionary = book.values(id)
		if data.logic:
			var issue: String = book.Conditions.problem(book,data.logic,"",[book.record(id).uuid])
			if issue: return book.title(id) + " / " + issue
			if not draft:
				var conflicts: Array = book.Conditions.blockers(book,data.logic)
				if conflicts: return book.title(id)+" / "+conflicts[0]
	return ""


static func _acyclic(book, id: String, visiting: Dictionary, done: Dictionary) -> bool:
	if visiting.has(id): return false
	if done.has(id): return true
	visiting[id] = true
	var data: Dictionary = book.values(id)
	if not data.logic and data.mode != "Compare" and data.children.is_empty(): return false
	for child in data.children:
		if not _acyclic(book, child, visiting, done): return false
	visiting.erase(id)
	done[id] = true
	return true


static func allowed(book, id: String, context: Dictionary) -> bool:
	return book.Conditions.check_id(book,id,{"inputs":context}).state == 1
