extends RefCounted
## Category labels are for browsing. A tag's UUID alone determines membership.
const GROUPS := ["Materials", "Equipment", "Combat", "Elemental properties", "Creatures", "Factions", "Environment", "Crafting", "Lore", "Custom"]


static func categories(book) -> Array:
	var result := GROUPS.duplicate()
	for id in book.ids("Tags"):
		var label: String = book.values(id).category
		if label not in result: result.append(label)
	return result


static func permits(book, id: String, kind: String) -> bool:
	var kinds: String = book.values(id).get("applies_to", "")
	return not kinds or kind in kinds.split(",")


static func candidates(book, kind: String) -> Array:
	return book.ids("Tags").filter(func(id): return permits(book, id, kind))


static func duplicate_name(book, title: String, ignore := "") -> bool:
	for id in book.ids("Tags"):
		if id != ignore and book.title(id).strip_edges().nocasecmp_to(title.strip_edges()) == 0: return true
	return false


static func suggestions(book, title: String, ignore := "") -> Array:
	var results := []
	var name := title.to_lower()
	for id in book.rows:
		if id == ignore: continue
		var other: String = book.title(id).to_lower()
		if name == other or (book.rows[id].kind == "Tags" and (name.similarity(other) >= 0.6 or name in other or other in name)):
			results.append(book.title(id) + " (" + book.rows[id].kind + ")")
	for key in ["two_handed", "one_handed", "melee", "ranged", "weapon_type", "material", "damage_type"]:
		if key.capitalize().to_lower() == name.replace("-", " "): results.append(key.capitalize() + " (property)")
	return results


static func problems(book, id: String) -> Array:
	var kind: String = book.rows[id].kind
	if kind == "Tags":
		var data: Dictionary = book.values(id)
		if duplicate_name(book, book.title(id), id): return ["Duplicate tag name"]
		if not data.category.strip_edges(): return ["Choose a category"]
		for k in data.applies_to.split(",", false):
			if not book.properties(k).has("tags"): return ["Invalid tag restriction"]
	elif book.properties(kind).has("tags"):
		for tag in book.values(id).tags:
			if not permits(book, tag, kind): return [book.title(tag) + " cannot be assigned to " + kind]
	return []


static func _replace(list: Array, old: String, next: String) -> void:
	if old not in list: return
	if next in list: list.erase(old)
	else: list[list.find(old)] = next


# Only touch typed references. Titles, notes, flags and unrelated strings survive.
static func _rewrite(data: Variant, old: String, next: String, uuid: String, replacement: String) -> void:
	if data is Array:
		for v in data: _rewrite(v, old, next, uuid, replacement)
	elif data is Dictionary:
		for key in data:
			var v = data[key]
			if key == "scope" and v is String and v == old: data[key] = next
			elif key == "tags" and v is Array:
				_replace(v, old, next)
				_replace(v, uuid, replacement)
			elif key == "value" and v is String and v == uuid: data[key] = replacement
			elif key in ["value", "ids"] and v is Array: _replace(v, uuid, replacement)
			else: _rewrite(v, old, next, uuid, replacement)


static func preview(book, old: String, next: String) -> Dictionary:
	var error := {"error":"Choose two different tags"}
	if old == next or book.record(old).get("kind") != "Tags" or book.record(next).get("kind") != "Tags": return error
	var candidate = book.get_script().new(false)
	candidate.install(book.snapshot())
	var uuid: String = book.rows[old].uuid
	var replacement: String = book.rows[next].uuid
	candidate.rows.erase(old)
	var affected := []
	for id in candidate.rows:
		var row: Dictionary = candidate.rows[id]
		if row.parent == old: row.parent = next
		var edits: Dictionary = row.get("entries", {}).get("tags", {})
		_replace(edits.get("add", []), old, next)
		if old in edits.get("patches", {}): return {"error":"Resolve local tag patches on " + book.title(id)}
		for move in row.get("action_settings",{}).values():
			if move.get("patch", {}).has("tags"): _replace(move.patch.tags[1], old, next)
		_rewrite(row, old, next, uuid, replacement)
		if row != book.rows[id]: affected.append(id)
	var issue: String = candidate.validate(false, true)
	if not issue:
		for id in candidate.rows:
			var errors := problems(candidate, id)
			if errors:
				issue = candidate.title(id) + " / " + errors[0]
				break
	return {"error":issue, "state":candidate.data(), "affected":affected}
