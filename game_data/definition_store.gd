extends RefCounted
## Optional private backup slots. Project edits use project_library.gd.
## Readers never see a partially written set. Legacy profiles are read-only.
const Ids := preload("res://game_data/definition_ids.gd")
var error := ""
var _path := ""
var _index := {}
var _records := {}


static func index_path(profile: String) -> String:
	return profile.get_basename().path_join("index.tres") if profile.ends_with(".json") else profile


static func exists(profile: String) -> bool:
	return FileAccess.file_exists(index_path(profile)) or FileAccess.file_exists(profile)


static func _load(path: String, key: String) -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	var file := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
	if file and file.has_meta(key) and file.get_meta(key) is Dictionary: return file.get_meta(key)
	return {}


static func _save(path: String, key: String, data: Dictionary) -> bool:
	var file := Resource.new()
	file.set_meta(key, data)
	if ResourceSaver.save(file, path) != OK: return false
	return _equivalent(data, _load(path, key))


# Text resources round floats such as the ends of Vector2 timing windows.
static func _equivalent(a: Variant, b: Variant) -> bool:
	if a == b: return true
	if a is float and b is float: return is_equal_approx(a, b)
	if a is Dictionary and b is Dictionary and a.size() == b.size():
		for key in a:
			if not b.has(key) or not _equivalent(a[key], b[key]): return false
		return true
	if a is Array and b is Array and a.size() == b.size():
		for i in a.size():
			if not _equivalent(a[i], b[i]): return false
		return true
	return false


static func replace(path: String, key: String, data: Dictionary) -> bool:
	var temp := path.get_basename() + "." + Ids.fresh() + ".tmp.tres"
	if not _save(temp, key, data): return false
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(temp), ProjectSettings.globalize_path(path)) == OK


func opened(profile: String) -> bool:
	return _path == index_path(profile)


func read(path: String) -> Dictionary:
	error = ""
	var index := _load(path, "catalogue")
	if index.get("version") != Ids.VERSION or not index.get("files") is Dictionary or not index.get("order") is Array or not Ids.valid(index.get("revision")):
		error = "Cannot read the definition index at " + path
		return {}
	var records := {}
	var root := path.get_base_dir()
	for uuid in index.order:
		var file = index.files.get(uuid)
		if not Ids.valid(uuid) or records.has(uuid) or not file is String or not _relative(file):
			error = "Invalid definition entry in " + path
			return {}
		var record := _load(root.path_join(file), "definition")
		if record.get("uuid") != uuid:
			error = "Missing or mismatched definition: " + file
			return {}
		error = Ids.Migrations.upgrade(record)
		if error: return {}
		records[uuid] = record
	if records.size() != index.files.size():
		error = "Incomplete definition index"
		return {}
	_path = path
	_index = index
	_records = records
	return {"version": index.version, "definitions": records.values(), "bound": index.get("bound")}


static func _relative(file: String) -> bool:
	return file.is_relative_path() and not file.contains(":") and not file.contains("..") and not file.contains("\\") and file.count("/") == 1 and file.ends_with(".tres")


func write(path: String, bundle: Dictionary) -> bool:
	error = ""
	var root := path.get_base_dir()
	var revision := Ids.fresh()
	var files := {}
	var records := {}
	var same := _path == path
	if same and _load(path, "catalogue") != _index:
		error = "This draft changed on disk. Reload it or save to another slot."
		return false
	for record in bundle.definitions:
		var uuid: String = record.uuid
		if files.has(uuid):
			error = "Duplicate definition ID"
			return false
		records[uuid] = record
		if same and _records.get(uuid) == record:
			var existing: String = _index.files[uuid]
			if not FileAccess.file_exists(root.path_join(existing)):
				error = "Missing definition: " + existing
				return false
			files[uuid] = existing
			continue
		var folder: String = record.kind.to_snake_case()
		var stem: String = uuid + "_" + revision
		var file := folder + "/" + stem + ".tres"
		if not _relative(file) or DirAccess.make_dir_recursive_absolute(root.path_join(folder)) != OK:
			error = "Cannot create " + folder + " in " + root
			return false
		if not _save(root.path_join(file), "definition", record):
			error = "Cannot verify saved definition: " + record.internal_name
			return false
		files[uuid] = file
	var index := {"version": Ids.VERSION, "bound": bundle.bound, "files": files, "order": files.keys(), "revision": revision}
	if not replace(path, "catalogue", index):
		error = "Cannot replace the definition index at " + path
		return false
	# Delete only superseded revisions written by this store, never legacy files.
	if same:
		for uuid in _index.files:
			var old: String = _index.files[uuid]
			if files.get(uuid) != old and old.get_file().begins_with(uuid + "_") and Ids.valid(old.get_file().get_basename().substr(37)):
				DirAccess.remove_absolute(root.path_join(old))
	_path = path
	_index = index
	_records = records
	return true
