extends "res://game_data/definition_ids.gd"
## Walk only typed links through the same codec used on disk. Free text,
## local identities and inactive grant filters can contain UUIDs as well.
var target := ""
var replacement := ""


func _one(value: Variant) -> String:
	return replacement if value == target else value


func _many(list: Variant) -> Array:
	var result := []
	for value in list:
		var mapped := _one(value)
		if mapped and mapped not in result: result.append(mapped)
	return result


func _condition(value: Variant) -> void:
	if value is Array:
		for v in value: _condition(v)
	elif value is Dictionary:
		for key in value:
			var v = value[key]
			if key in ["link","stat","value"] and ((v is String and v == target) or (v is Array and target in v)):
				if not replacement: error = "Replace this condition reference or edit the check first."
				else: value[key] = _many(v) if v is Array else replacement
			else: _condition(v)


# Selector IDs are UUIDs already. Never drop an exclusion when removing
# a published target. Require a replacement or an explicit edit to the rule.
func _value(spec: S.Property, value: Variant) -> Variant:
	if not spec or not spec.default_value is Dictionary or not value is Dictionary:
		return super._value(spec, value)
	var next: Dictionary = value.duplicate(true)
	if spec.expression:
		_condition(next)
		return next
	for key in ["include", "exclude", "sources"]:
		var lists = next.get(key, [])
		for entries in (lists.values() if lists is Dictionary else [lists]):
			for entry in entries:
				if entry.get("id") != target and target not in entry.get("tags", []): continue
				if not replacement:
					error = "Replace this modifier target or edit its selection before unpublishing."
				elif entry.has("id"): entry.id = replacement
				else: entry.tags = _many(entry.tags)
	return next


func replace_in(book, row: Dictionary) -> Dictionary:
	var next := row.duplicate(true)
	var specs: Dictionary = book.properties(row.kind)
	for key in specs:
		var prop = specs[key]
		if not prop.requires_link or next.fields.has(key) or next.parent: continue
		# A required link can be implicit in a schema default.
		if book.rows.get(prop.default_value, {}).get("uuid") == target:
			next.fields[key] = target
	for key in ["scores", "weights", "stat_entries"]:
		_check_key(next.get(key, {}))
	for edit in next.get("entries", {}).values():
		_check_key(edit.get("patches", {}))
	if not replacement:
		for slot in next.get("action_settings",{}).keys():
			if next.action_settings[slot].get("for_skill")==target: next.action_settings.erase(slot)
		if not next.get("action_settings",{}): next.erase("action_settings")
		for slot in next.moves.keys():
			var move: Dictionary = next.moves[slot]
			if move.get("skill") == target or move.get("for_skill") == target:
				next.moves.erase(slot)
				next.slot_order.erase(slot)
			elif move.get("motion") == target:
				move.erase("motion")
				move.erase("variations")
				move.erase("for_skill")
		if not next.moves: next.erase("slot_order")
	_convert(next)
	return next


func _check_key(fields: Dictionary) -> void:
	if not fields.has(target): return
	if not replacement: fields.erase(target)
	elif fields.has(replacement): error = "Replacement would overwrite an existing override."
