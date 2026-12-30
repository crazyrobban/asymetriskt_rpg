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
		for slot in next.moves.keys():
			var move: Dictionary = next.moves[slot]
			if move.get("skill") == target or move.get("for_skill") == target:
				next.moves.erase(slot)
				next.slot_order.erase(slot)
			elif move.get("motion") == target:
				move.erase("motion")
				move.erase("for_skill")
		if not next.moves: next.erase("slot_order")
	_convert(next)
	return next


func _check_key(fields: Dictionary) -> void:
	if not fields.has(target): return
	if not replacement: fields.erase(target)
	elif fields.has(replacement): error = "Replacement would overwrite an existing override."
