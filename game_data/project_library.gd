extends "res://game_data/definition_store.gd"
## UUID file store. The directory is the catalogue. A normal edit touches just
## the named resources, with no central list, revision or publication change.
const ROOT := "res://game_data/definitions"
var _fingerprints := {}


func _scan(root: String) -> Dictionary:
	var result := {}
	var directory := DirAccess.open(root)
	if not directory:
		error = "Cannot open the project library at " + root
		return {}
	for folder in directory.get_directories():
		var group := DirAccess.open(root.path_join(folder))
		if not group or directory.is_link(folder):
			error = "Cannot read definition folder " + folder
			return {}
		for file in group.get_files():
			if file.get_extension() != "tres": continue
			var relative := folder.path_join(file)
			if not Ids.valid(file.get_basename()) or group.is_link(file):
				error = "Expected a UUID filename in " + relative
				return {}
			var digest := FileAccess.get_sha256(root.path_join(relative))
			if not digest:
				error = "Cannot read " + relative
				return {}
			result[relative] = digest
	return result


func current() -> bool:
	error = ""
	if not _path or _scan(_path) != _fingerprints or error:
		if not error: error = "Project files changed. Reload before saving or publishing."
		return false
	return true


static func _relative_name(record: Dictionary) -> String:
	return record.kind.to_snake_case() + "/" + record.uuid + ".tres"


# Git can combine two independently created definitions with the same slug.
# Reserve original keys used by scripts, then assign deterministic aliases.
# UUID references are resolved only after aliases have been assigned.
static func resolve_names(records: Array) -> void:
	var owners := {}
	var taken := {}
	for record in records:
		if record.kind == "NPC settings": continue
		var key: String = record.internal_name
		if not taken.has(key) or record.uuid == Ids.original(key):
			owners[key] = record.uuid
		taken[key] = true
	for record in records:
		if record.kind == "NPC settings": continue
		var key: String = record.internal_name
		if owners[key] == record.uuid: continue
		var alias := key + "_" + str(record.uuid).left(8)
		while taken.has(alias): alias += "_2"
		taken[alias] = true
		record.internal_name = alias


func read(root: String, allow_empty := false) -> Dictionary:
	error = ""
	var files := _scan(root)
	if error: return {}
	if files.is_empty() and not allow_empty:
		error = "No project definitions found in " + root
		return {}
	var bound := ""
	var records := {}
	var paths := files.keys()
	paths.sort()
	for path in paths:
		var record := _load(root.path_join(path), "definition")
		if not record.get("kind") is String or not record.get("internal_name") is String or not Ids.valid(record.get("uuid")):
			error = "Invalid definition in " + path
			return {}
		if records.has(record.uuid) or path != _relative_name(record):
			error = "Duplicate or mismatched definition in " + path
			return {}
		error = Ids.Migrations.upgrade(record)
		if error: return {}
		if record.get("game_axe", false):
			if bound or record.kind != "Weapons":
				error = "Only one weapon can be bound to the game axe. Check " + path
				return {}
			bound = record.uuid
		records[record.uuid] = record
	var ordered := records.values()
	ordered.sort_custom(func(a, b): return a.uuid < b.uuid)
	resolve_names(ordered)
	_path = root
	_fingerprints = files
	_records = records
	var definitions := ordered.duplicate(true)
	for record in definitions: record.erase("game_axe")
	return {"version": Ids.VERSION, "definitions": definitions, "bound": bound}


func write(root: String, bundle: Dictionary) -> bool:
	error = ""
	if _path:
		if _path != root:
			error = "Reload the selected project library before saving."
			return false
		if not current(): return false
	elif DirAccess.dir_exists_absolute(root):
		error = "Open the project library before saving."
		return false
	var next := {}
	var edits := {}
	for record in bundle.definitions:
		var uuid: String = record.uuid
		if uuid == bundle.bound: record.game_axe = true
		if next.has(uuid) or (_records.has(uuid) and _records[uuid].kind != record.kind):
			error = "Duplicate or reclassified definition " + uuid
			return false
		next[uuid] = record
		if _records.get(uuid) != record:
			edits[_relative_name(record)] = record
	for uuid in _records:
		if not next.has(uuid): edits[_relative_name(_records[uuid])] = null
	if edits.is_empty(): return true
	if not _apply(root, edits): return false
	_path = root
	_records = next
	for path in edits:
		if edits[path]: _fingerprints[path] = FileAccess.get_sha256(root.path_join(path))
		else: _fingerprints.erase(path)
	return true


# Stage and verify the whole batch before replacing any existing file.
# Keep the old files until every rename succeeds, including multi-record edits.
func _apply(root: String, edits: Dictionary) -> bool:
	var staging := "res://.godot/game-lab-" + Ids.fresh()
	if DirAccess.make_dir_recursive_absolute(staging) != OK:
		error = "Cannot create a temporary folder for this save."
		return false
	var staged := {}
	for path in edits:
		var target := root.path_join(path)
		if not _relative(path) or DirAccess.make_dir_recursive_absolute(target.get_base_dir()) != OK:
			error = "Cannot open folder for " + path
			return false
		if edits[path]:
			var temp := staging.path_join(path.get_file())
			if not _save(temp, "definition", edits[path]):
				error = "Cannot verify saved definition " + path
				return false
			staged[path] = temp
	if _path and not current(): return false
	var backups := {}
	var installed := []
	for path in edits:
		var target := root.path_join(path)
		if _fingerprints.has(path):
			var backup := staging.path_join(path.get_file() + ".old")
			if DirAccess.rename_absolute(target, backup) != OK:
				error = "Cannot replace " + path
				break
			backups[target] = backup
		if staged.has(path):
			if FileAccess.file_exists(target) or DirAccess.rename_absolute(staged[path], target) != OK:
				error = "Cannot write " + path
				break
			installed.append(target)
	if error:
		for target in installed: DirAccess.remove_absolute(target)
		for target in backups:
			if DirAccess.rename_absolute(backups[target], target) != OK:
				error += " Restore backup from " + backups[target]
		return false
	for backup in backups.values(): DirAccess.remove_absolute(backup)
	DirAccess.remove_absolute(staging)
	return true
