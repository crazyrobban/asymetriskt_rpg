extends RefCounted
## Changes belong to a definition, never to the shared links it references.
## Source and filter UUIDs are weak identities. They can outlive a removed
## grant. Additions and customised definitions are strong links in the codec.
const LOCAL := "local"


static func valid(book, row: Dictionary) -> bool:
	if not row.get("entries", {}) is Dictionary: return false
	var specs: Dictionary = book.properties(row.kind)
	for key in row.get("entries", {}):
		var edit = row.entries[key]
		if not specs.has(key) or not specs[key].multiple or not edit is Dictionary: return false
		for part in edit:
			if part not in ["selected", "add", "filters", "patches", "disabled_local"]: return false
		if not edit.get("selected", false) is bool or not edit.get("filters", {}) is Dictionary: return false
		if not book._valid_property(specs[key], edit.get("add", [])): return false
		if not book.Local.owned(row, edit.get("add", [])): return false
		var muted = edit.get("disabled_local", [])
		if not muted is Array: return false
		for target in muted:
			if target not in row.fields.get(key, edit.get("add", [])) or muted.count(target) != 1: return false
		if row.fields.has(key) and (edit.has("add") or edit.has("selected") or edit.has("filters")): return false
		for source in edit.get("filters", {}):
			var filter = edit.filters[source]
			if not book.Ids.valid(source) or not filter is Dictionary: return false
			if not filter.get("selected") is bool or not filter.get("ids") is Array: return false
			var seen := {}
			for uuid in filter.ids:
				if not book.Ids.valid(uuid) or seen.has(uuid): return false
				seen[uuid] = true
		if not edit.get("patches", {}) is Dictionary: return false
		for target in edit.get("patches", {}):
			var changes = edit.patches[target]
			if not book._valid_property(specs[key], [target]) or not changes is Dictionary: return false
			var fields: Dictionary = book.properties(book.record(target).kind)
			for source in changes:
				if source == LOCAL:
					if target not in row.fields.get(key, edit.get("add", [])): return false
				elif not book.Ids.valid(source): return false
				if not changes[source] is Dictionary: return false
				for field in changes[source]:
					if key == "traits" and str(field).begins_with("mod:"):
						var ids: PackedStringArray = field.split(":")
						if ids.size() not in [3,4] or not book.Ids.valid(ids[1]) or not book.Ids.valid(ids[2]): return false
						if ids.size()==4 and ids[3]!="name": return false
						var property := "weapon_label" if ids.size()==4 else "amount"
						if not book._valid_property(book.properties("Modifiers")[property],changes[source][field]): return false
						continue
					if key == "traits" and str(field).begins_with("fx:"):
						var parts: PackedStringArray = field.split(":")
						if parts.size() != 3 or not book.Ids.valid(parts[1]) or parts[2] not in ["chance","amount","duration"]: return false
						if not book._valid_property(book.properties("Effects")[parts[2]],changes[source][field]): return false
						continue
					if not fields.has(field) or not book._valid_property(fields[field], changes[source][field]): return false
					if not fields[field].numeric and specs[key].target_kind not in book.Local.KINDS: return false
				if not book.Local.owned(row, book.Local.field_links(book, specs[key].target_kind, changes[source])): return false
	return true


static func problem(book, id: String) -> String:
	for key in book.properties(book.rows[id].kind):
		if not book.properties(book.rows[id].kind)[key].multiple: continue
		var state := resolve(book, id, key)
		if state.missing:
			return "%s / %s: resolve the removed grant of %s" % [book.title(id), key, book.title(state.missing[0].id)]
		if state.conflicts:
			return "%s / %s: conflicting values for %s" % [book.title(id), key, book.title(state.conflicts[0].id)]
	return ""


static func rule(row: Dictionary, key: String) -> Dictionary:
	return row.get("entries", {}).get(key, {})


static func _store(row: Dictionary, key: String, edit: Dictionary) -> void:
	for part in edit.keys():
		if not edit[part]: edit.erase(part)
	if edit:
		row.get_or_add("entries", {})[key] = edit
	elif row.has("entries"):
		row.entries.erase(key)
		if not row.entries: row.erase("entries")


static func _enabled(edit: Dictionary, source: String, uuid: String) -> bool:
	var filter: Dictionary = edit.get("filters", {}).get(source, {})
	return (uuid in filter.get("ids", [])) == filter.get("selected", edit.get("selected", false))


static func _grant(owner: String, target: String) -> Dictionary:
	return {"source": owner, "id": target, "params": {}}


# Build the two armour branches independently, then apply piece edits from
# oldest to newest. A legacy fields array always starts a replacement list.
static func resolve(book, id: String, key: String, skip_local := false) -> Dictionary:
	var chain: Array = book.lineage(id)
	var active := []
	var disabled := []
	var missing := []
	var material_owner := ""
	if key in ["tags","traits"] and book.rows[id].kind in ["Weapons","Weapon types"]:
		material_owner = book.origin(id,"material")
	if book.rows[id].kind == "Armour" and key in book.S.Armour.COMBINED_LINKS:
		var links := {}
		for owner in chain:
			links.merge(book.rows[owner].fields, true)
		for link in ["armour_type", "material"]:
			var branch = links.get(link, "")
			if not book.rows.has(branch): continue
			if book.rows[branch].kind != ("Materials" if link == "material" else "Armour types"): continue
			var shared := resolve(book, branch, key)
			active.append_array(shared.active)
			missing.append_array(shared.missing)
	for owner in chain:
		var row: Dictionary = book.rows[owner]
		if skip_local and owner == id:
			# A locally selected material still supplies inherited trait values.
			if owner == material_owner and book.rows.get(row.fields.material,{}).get("kind")=="Materials":
				active.append_array(resolve(book,row.fields.material,key).active)
			break
		var edit := rule(row, key)
		if row.fields.has(key):
			active = []
			for target in row.fields[key]: active.append(_grant(owner, target))
		# A weapon's explicit material is a new grant even when its type
		# uses a legacy replacement list for its own tags.
		if owner == material_owner and book.rows.get(row.fields.material, {}).get("kind") == "Materials":
			active.append_array(resolve(book, row.fields.material, key).active)
		if not edit: continue
		var incoming := active
		active = []
		for target in edit.get("add", []): incoming.append(_grant(owner, target))
		var unmatched: Dictionary = edit.get("patches", {}).duplicate(true)
		for grant in incoming:
			var source: String = LOCAL if grant.source == owner else book.rows[grant.source].uuid
			var patches: Dictionary = unmatched.get(grant.id, {})
			if patches.has(source):
				var patch: Dictionary = patches[source]
				if patch.has("targeting"):
					var prior: Dictionary = grant.params.get("targeting", book.values(grant.id).targeting)
					grant.params.targeting = book.Targets.combine(prior, patch.targeting)
				for k in patch:
					if k != "targeting": grant.params[k] = patch[k]
				patches.erase(source)
			var enabled: bool = grant.id not in edit.get("disabled_local", []) if source == LOCAL else _enabled(edit, source, book.record(grant.id).uuid)
			if enabled:
				active.append(grant)
			elif owner == id:
				disabled.append(grant)
		for target in unmatched:
			for source in unmatched[target]:
				missing.append({"owner": owner, "id": target, "source": source, "params": unmatched[target][source]})
	var ids := []
	var settings := {}
	var conflicts := []
	var ambiguous := {}
	for grant in active:
		if grant.id not in ids: ids.append(grant.id)
		# Independent modifiers stack. For unique entries, ambiguous values
		# fall back to the shared definition while the draft is unresolved.
		if key == "modifiers": continue
		combine(settings, ambiguous, grant.id, grant.params)
	for target in ambiguous:
		for field in ambiguous[target]: conflicts.append({"id": target, "field": field})
	return {"ids": ids, "active": active, "disabled": disabled, "missing": missing,
		"conflicts": conflicts, "settings": settings}


static func combine(settings: Dictionary, ambiguous: Dictionary, target: String, params: Dictionary) -> void:
	var combined: Dictionary = settings.get_or_add(target, {})
	for field in params:
		if field in ambiguous.get(target, []): continue
		if combined.has(field) and combined[field] != params[field]:
			ambiguous.get_or_add(target, []).append(field)
			combined.erase(field)
		else:
			combined[field] = params[field]


static func _filter(edit: Dictionary, source: String, selected: bool, ids: Array) -> void:
	if not ids and selected == edit.get("selected", false):
		edit.get("filters", {}).erase(source)
	else:
		edit.get_or_add("filters", {})[source] = {"selected": selected, "ids": ids}


static func enable(book, id: String, key: String, source: String, target: String, on: bool) -> void:
	var row: Dictionary = book.rows[id]
	var edit := rule(row, key)
	# Keep the original local link, position and payload while it is disabled.
	# Selecting inherited sources must never erase a local switch.
	if id == source:
		if target not in row.fields.get(key, edit.get("add", [])): return
		var muted: Array = edit.get_or_add("disabled_local", [])
		if on: muted.erase(target)
		elif target not in muted: muted.append(target)
		_store(row, key, edit)
		return
	if row.fields.has(key): return
	var origin: String = book.rows[source].uuid
	var uuid: String = book.record(target).uuid
	var filter: Dictionary = edit.get("filters", {}).get(origin, {})
	var selected: bool = filter.get("selected", edit.get("selected", false))
	var ids: Array = filter.get("ids", [])
	ids.erase(uuid)
	if selected == on: ids.append(uuid)
	_filter(edit, origin, selected, ids)
	_store(row, key, edit)


# An empty source changes the whole list, including future sources.
static func set_selected(book, id: String, key: String, selected: bool, source := "") -> void:
	var row: Dictionary = book.rows[id]
	if row.fields.has(key): return # Explicitly restore a legacy replacement first.
	var before := resolve(book, id, key)
	var edit := rule(row, key)
	if not source:
		edit.erase("filters")
		edit.selected = selected
	else:
		_filter(edit, book.rows[source].uuid, selected, [])
	_store(row, key, edit)
	if selected:
		for grant in before.active:
			if grant.source != id and (not source or grant.source == source):
				enable(book, id, key, grant.source, grant.id, true)


static func preview_mode(book, id: String, key: String, selected: bool, source := "") -> Dictionary:
	var preview = book.get_script().new(false)
	preview.rows = book.rows.duplicate()
	preview.rows[id] = book.rows[id].duplicate(true)
	set_selected(preview, id, key, selected, source)
	return resolve(preview, id, key)


# Existing pickers edit visible membership. Removing a duplicate local grant
# first reveals the surviving source. Re-adding a disabled link restores it.
static func edit_list(book, id: String, key: String, next: Array) -> void:
	var row: Dictionary = book.rows[id]
	var before := resolve(book, id, key)
	var edit := rule(row, key)
	var additions: Array = row.fields.get(key, edit.get("add", []))
	for target in before.ids:
		if target in next: continue
		if target in additions and target not in edit.get("disabled_local",[]):
			additions.erase(target)
			_clear_patch(edit, target, LOCAL)
		else:
			for grant in before.active:
				if grant.id == target: enable(book, id, key, grant.source, target, false)
	for target in next:
		if target in before.ids: continue
		var restored := false
		for grant in before.disabled:
			if grant.id == target:
				enable(book, id, key, grant.source, target, true)
				restored = true
		if not restored: additions.append(target)
	# Inherited entries retain source order. The editor can reorder local
	# uses without regenerating the identities that descendants override.
	var ordered := next.filter(func(item): return item in additions)
	for i in additions.size():
		if additions[i] in next: additions[i] = ordered.pop_front()
	if not row.fields.has(key):
		edit = rule(row, key)
		edit.add = additions
	_store(row, key, edit)


## Return only what this removal detached. Undo can then coexist with edits
## to other rows and never restores an old snapshot over the current draft.
static func remove_local(book, owner: String, key: String, target: String) -> Dictionary:
	var row: Dictionary = book.rows[owner]
	var edit := rule(row,key)
	var additions: Array = row.fields.get(key,edit.get("add",[]))
	if target not in additions: return {}
	var payload: Dictionary = row.get("local_entries",{}).duplicate()
	var ticket := {"id":target, "position":additions.find(target), "key":key, "owner":owner,
		"patch":edit.get("patches",{}).get(target,{}).get(LOCAL,{}).duplicate(true),
		"disabled":target in edit.get("disabled_local",[]), "entries":payload}
	additions.erase(target)
	edit.get("disabled_local",[]).erase(target)
	_clear_patch(edit,target,LOCAL)
	_store(row,key,edit)
	book.Local.prune(book,row)
	for token in row.get("local_entries",{}): payload.erase(token)
	if row.has("work_flags"): book.Work.reconcile(book,owner)
	return ticket


static func undo_remove(book, ticket: Dictionary) -> bool:
	if not ticket or not book.rows.has(ticket.owner): return false
	var row: Dictionary = book.rows[ticket.owner]
	var edit := rule(row,ticket.key)
	var additions: Array = row.fields.get(ticket.key,edit.get("add",[]))
	if ticket.id in additions: return false
	for token in ticket.entries:
		if book.record(token): return false
	if not ticket.entries.has(ticket.id) and not book.record(ticket.id): return false
	if ticket.entries: row.get_or_add("local_entries",{}).merge(ticket.entries)
	additions.insert(mini(ticket.position,additions.size()),ticket.id)
	if not row.fields.has(ticket.key): edit.add = additions
	if ticket.patch: edit.get_or_add("patches",{}).get_or_add(ticket.id,{})[LOCAL] = ticket.patch
	if ticket.disabled: edit.get_or_add("disabled_local",[]).append(ticket.id)
	_store(row,ticket.key,edit)
	if row.has("work_flags"): book.Work.reconcile(book,ticket.owner)
	return true


static func _clear_patch(edit: Dictionary, target: String, source: String) -> void:
	var patches: Dictionary = edit.get("patches", {})
	var sources: Dictionary = patches.get(target, {})
	sources.erase(source)
	if not sources: patches.erase(target)


# Reusable entries accept any schema-valid field. Other resource kinds
# retain the original numeric parameter rules.
static func override_value(book, id: String, key: String, source: String, target: String, field: String, value: Variant, effect := "") -> bool:
	if key=="modifiers" and book.values(target).get("numeric_only",false): return false
	var spec = book.properties(book.record(target).kind).get(field)
	var base_value = book.values(target).get(field)
	if effect:
		if key != "traits" or effect not in book.values(target).effects: return false
		var fx: Dictionary = book.values(effect).merged(resolve(book,target,"effects").settings.get(effect,{}),true)
		if not fx.get("expose_" + field,false): return false
		spec = book.properties("Effects")[field]
		base_value = fx[field]
		field = book.Weapons.param(book,effect,field)
	if not spec or not book._valid_property(spec, value): return false
	if not spec.numeric and book.record(target).kind not in book.Local.KINDS: return false
	return _override(book,id,key,source,target,field,value,base_value)


static func name_modifier(book, id: String, grant: Dictionary, assignment: Dictionary, caption: String) -> bool:
	if caption.length()>55 or book.values(grant.id).get("numeric_only",false): return false
	if not assignment:
		return override_value(book,id,"modifiers",grant.source,grant.id,"weapon_label",caption)
	var field: String = book.Weapons.modifier_key(book,grant)+":name"
	var base: String = book.Weapons.modifier_data(book,grant).weapon_label
	return _override(book,id,"traits",assignment.source,assignment.id,field,caption,base)


static func override_modifier(book, id: String, grant: Dictionary, assignment: Dictionary, amount: float) -> bool:
	if book.values(grant.id).get("numeric_only",false): return false
	var owner: String = id if not assignment else assignment.id
	if not book._valid_property(book.properties("Modifiers").amount,amount): return false
	for current in resolve(book,owner,"modifiers").active:
		if current.id != grant.id or current.source != grant.source: continue
		var mod: Dictionary = book.Weapons.modifier_data(book,current)
		if mod.formula and mod.scale_stat: return false
		var target: Dictionary = assignment if assignment else current
		var field: String = book.Weapons.modifier_key(book,current) if assignment else "amount"
		var base: float = mod.amount if assignment else book.values(grant.id).amount
		return _override(book,id,"traits" if assignment else "modifiers",target.source,target.id,field,amount,base,not mod.expose_amount)
	return false


static func _override(book, id: String, key: String, source: String, target: String, field: String, value: Variant, base_value: Variant, restore_only := false) -> bool:
	var row: Dictionary = book.rows[id]
	var edit := rule(row, key)
	var origin: String = LOCAL if source == id else book.rows[source].uuid
	for grant in resolve(book, id, key, source != id).active:
		if grant.source != source or grant.id != target: continue
		var base = base_value
		if source != id: base = grant.params.get(field, base)
		var restoring: bool = book.Store._equivalent(value,base)
		if restore_only and not restoring: return false
		var patch: Dictionary = edit.get_or_add("patches", {}).get_or_add(target, {}).get_or_add(origin, {})
		if restoring:
			patch.erase(field)
			if not patch: _clear_patch(edit, target, origin)
		else:
			patch[field] = value
		_store(row, key, edit)
		return true
	return false


static func resolve_missing(book, id: String, key: String, target: String, source: String, keep: bool) -> bool:
	var row: Dictionary = book.rows[id]
	var edit := rule(row, key)
	for issue in resolve(book, id, key).missing:
		if issue.owner != id or issue.id != target or issue.source != source: continue
		if keep:
			var added: Array = row.fields[key] if row.fields.has(key) else edit.get_or_add("add", [])
			if target in added: return false
			var retained: String = book.Local._copy_link(book, row, target, {})
			added.append(retained)
			edit.patches.get_or_add(retained, {})[LOCAL] = issue.params
		_clear_patch(edit, target, source)
		_store(row, key, edit)
		return true
	return false
