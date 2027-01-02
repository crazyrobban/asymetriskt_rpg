extends RefCounted
## Editors and game scripts use readable internal names. Only UUIDs cross
## definition boundaries on disk. A slot name (e.g. "heavy") is not a link.
const S := preload("res://game_data/schema.gd")
const VERSION := 7
const Migrations := preload("res://game_data/definition_migrations.gd")
const NAMESPACE := "2dea06511cc4466ba65ca117112a8060"

var error := ""
var _map := {}
var _schemas := {}


static func _format(bytes: PackedByteArray, version: int) -> String:
	bytes[6] = (bytes[6] & 15) | (version << 4)
	bytes[8] = (bytes[8] & 63) | 128
	var s := bytes.hex_encode()
	return "%s-%s-%s-%s-%s" % [s.left(8), s.substr(8, 4), s.substr(12, 4), s.substr(16, 4), s.substr(20, 12)]


static func fresh() -> String:
	return _format(Crypto.new().generate_random_bytes(16), 4)


# Stable UUIDv5 for the original built-ins and fixed game NPC identifiers.
static func original(key: String) -> String:
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA1)
	hash.update(NAMESPACE.hex_decode())
	hash.update(key.to_utf8_buffer())
	return _format(hash.finish(), 5)


static func valid(value: Variant) -> bool:
	if not value is String or value.length() != 36: return false
	for i in 36:
		if i in [8, 13, 18, 23]:
			if value[i] != "-": return false
		elif value[i] not in "0123456789abcdef": return false
	return value[14] in "45" and value[19] in "89ab"


static func stamp(row: Dictionary) -> void:
	row.uuid = fresh()
	row.created = Time.get_datetime_string_from_system(true) + "Z"
	row.erase("modified")


func _one(value: Variant) -> String:
	if value is String:
		if value == "": return ""
		if value.begins_with("@") and valid(value.substr(1)): return value
		if _map.has(value): return _map[value]
	error = "Unknown definition link: " + str(value).left(80)
	return ""


func _many(list: Variant) -> Array:
	var result := []
	if not list is Array:
		error = "Expected a list of definition links"
		return result
	for key in list: result.append(_one(key))
	return result


func _properties(kind: String) -> Dictionary:
	if not _schemas.has(kind): _schemas[kind] = S.properties(kind)
	return _schemas[kind]


func _value(spec: S.Property, value: Variant) -> Variant:
	if spec and spec.target_kind:
		return _many(value) if spec.multiple else _one(value)
	return value


func _convert(row: Dictionary) -> void:
	if not row.get("kind") is String or not row.get("fields") is Dictionary or not row.get("moves") is Dictionary:
		error = "Invalid definition structure"
		return
	row.parent = _one(row.get("parent"))
	if not row.get("local_entries", {}) is Dictionary:
		error = "Invalid embedded entries"
		return
	for entry in row.get("local_entries", {}).values():
		if not entry is Dictionary or not entry.get("kind") is String or not entry.get("fields") is Dictionary:
			error = "Invalid embedded entry"
			return
		entry.shared = _one(entry.get("shared"))
		var local_specs := _properties(entry.kind)
		for field in entry.fields:
			entry.fields[field] = _value(local_specs.get(field), entry.fields[field])
	var schema := _properties(row.kind)
	for key in row.fields:
		row.fields[key] = _value(schema.get(key), row.fields[key])
	if not row.get("entries", {}) is Dictionary:
		error = "Invalid entry edits"
		return
	for key in row.get("entries", {}):
		var edit = row.entries[key]
		if not edit is Dictionary or not edit.get("patches", {}) is Dictionary:
			error = "Invalid grant edits"
			return
		if edit.has("add"): edit.add = _many(edit.add)
		if edit.has("disabled_local"): edit.disabled_local = _many(edit.disabled_local)
		if edit.has("patches"):
			var patches := {}
			var spec = schema.get(key)
			if not spec or not spec.multiple:
				error = "Invalid entry patch target"
				return
			var target_specs := _properties(spec.target_kind)
			for target in edit.patches:
				var changes = edit.patches[target]
				if not changes is Dictionary:
					error = "Invalid entry overrides"
					return
				for fields in changes.values():
					if not fields is Dictionary:
						error = "Invalid entry fields"
						return
					for field in fields: fields[field] = _value(target_specs.get(field), fields[field])
				patches[_one(target)] = changes
			edit.patches = patches
	for field in ["scores", "weights", "stat_entries"]:
		if not row.has(field): continue
		if not row[field] is Dictionary:
			error = "Invalid " + field
			return
		var mapped := {}
		for key in row[field]: mapped[_one(key)] = row[field][key]
		row[field] = mapped
	if not row.get("levels", []) is Array:
		error = "Invalid proficiency levels"
		return
	for level in row.get("levels", []):
		if not level is Dictionary:
			error = "Invalid proficiency level"
			return
		for field in ["always", "pools"]: level[field] = _many(level.get(field))
	if not row.get("action_settings",{}) is Dictionary:
		error = "Invalid action settings"
		return
	for move in row.moves.values()+row.get("action_settings",{}).values():
		if not move is Dictionary or not move.get("patch", {}) is Dictionary:
			error = "Invalid move"
			return
		if move.has("variations"): move.variations = _many(move.variations)
		for field in ["skill", "motion", "for_skill"]:
			if move.has(field): move[field] = _one(move[field])
		for key in move.get("patch", {}):
			var pair = move.patch[key]
			if not pair is Array or pair.size() != 2:
				error = "Invalid move override"
				return
			pair[1] = _value(_properties("Skills").get(key), pair[1])


func encode(state: Dictionary) -> Dictionary:
	_map.clear()
	error = ""
	var records := []
	for key in state.rows: _map[key] = state.rows[key].uuid
	for key in state.rows:
		var record: Dictionary = state.rows[key].duplicate(true)
		_convert(record)
		record.internal_name = key
		record.schema_version = Migrations.CURRENT
		# Godot sorts dictionary keys when writing text resources.
		if record.moves: record.slot_order = record.moves.keys()
		records.append(record)
	for key in state.npcs:
		records.append({"internal_name": str(key), "kind": "NPC settings", "schema_version": Migrations.CURRENT,
			"uuid": original("npc/" + str(key)), "settings": state.npcs[key].duplicate(true)})
	return {"version": VERSION, "definitions": records, "bound": _one(state.bound)}


func decode(bundle: Dictionary) -> Dictionary:
	error = ""
	_map.clear()
	if bundle.get("version") != VERSION or not bundle.get("definitions") is Array:
		error = "Unsupported resource version"
		return {}
	var rows := {}
	var npcs := {}
	var seen := {}
	for source in bundle.definitions:
		if not source is Dictionary or not valid(source.get("uuid")) or not source.get("internal_name") is String:
			error = "Invalid definition identity"
			return {}
		var record: Dictionary = source.duplicate(true)
		error = Migrations.upgrade(record)
		if error: return {}
		record.erase("schema_version")
		var key: String = record.internal_name
		if not key or seen.has(record.uuid):
			error = "Missing name or duplicate UUID for " + key
			return {}
		seen[record.uuid] = true
		if record.get("kind") == "NPC settings":
			if npcs.has(key) or not record.get("settings") is Dictionary or record.uuid != original("npc/" + key):
				error = "Invalid NPC settings for " + key
				return {}
			npcs[key] = record.settings.duplicate(true)
			continue
		if rows.has(key):
			error = "Duplicate internal name: " + key
			return {}
		_map[record.uuid] = key
		rows[key] = record
	for row in rows.values():
		row.erase("internal_name")
		_convert(row)
		if error: return {}
		if row.has("slot_order"):
			var ordered := {}
			if not row.slot_order is Array:
				error = "Invalid moveset order"
				return {}
			for slot in row.slot_order:
				if not row.moves.has(slot) or ordered.has(slot):
					error = "Invalid moveset slot"
					return {}
				ordered[slot] = row.moves[slot]
			if ordered.size() != row.moves.size():
				error = "Incomplete moveset order"
				return {}
			row.moves = ordered
			row.erase("slot_order")
	return {"version": VERSION, "rows": rows, "npcs": npcs, "bound": _one(bundle.get("bound"))}
