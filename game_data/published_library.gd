extends "res://game_data/project_library.gd"
## Only the published directory and its previous, read-only snapshot are inputs.
## The directory may contain a single independent record, or none at all.
const Book := preload("res://game_data/library.gd")
var library := Book.new(false)
var legacy := false
var _snapshot := ""
# An explicit empty publication suppresses fallback to a migrated snapshot.
const EMPTY := "empty/00000000-0000-4000-8000-000000000000.tres"
var _snapshot_hash := ""


func _scan(root: String) -> Dictionary:
	if OS.has_feature("editor"):
		if not DirAccess.dir_exists_absolute(root): return {}
		return super._scan(root)
	# Exported resources can be remapped from .tres to binary files.
	if not DirAccess.dir_exists_absolute(root): return {}
	var files := {}
	for folder in ResourceLoader.list_directory(root):
		if not folder.ends_with("/"): continue
		for file in ResourceLoader.list_directory(root.path_join(folder)):
			if file.get_extension() == "tres": files[folder + file] = true
	return files


func open(snapshot: String, validate_npcs := Callable()) -> bool:
	if snapshot != Book.PROJECT and not snapshot.simplify_path().begins_with("res://.godot/"):
		error = "Expected the published game library."
		return false
	legacy = false
	_snapshot = snapshot
	_snapshot_hash = ""
	var bundle := read(snapshot.get_basename(), true)
	if error: return false
	bundle.definitions = bundle.definitions.filter(func(row): return row.kind != "Empty")
	if not _fingerprints and ResourceLoader.exists(snapshot):
		if OS.has_feature("editor"): _snapshot_hash = FileAccess.get_sha256(snapshot)
		var resource := ResourceLoader.load(snapshot, "", ResourceLoader.CACHE_MODE_IGNORE)
		if not resource:
			error = "Cannot read the previous publication."
			return false
		if resource.has_meta("library"):
			var data = resource.get_meta("library")
			if not data is Dictionary or not data.has("definitions"):
				error = "Invalid published snapshot."
				return false
			legacy = true
			bundle = data
	library.check_npcs = validate_npcs
	if not library.restore_data(bundle, false):
		error = library.error
		return false
	return true


func current() -> bool:
	if not super.current(): return false
	if _fingerprints.is_empty():
		var digest := FileAccess.get_sha256(_snapshot) if FileAccess.file_exists(_snapshot) else ""
		if digest != _snapshot_hash:
			error = "The published snapshot changed. Reload before publishing."
			return false
	return true


func commit(bundle: Dictionary, additional := []) -> bool:
	if not OS.has_feature("editor") or not _path:
		error = "Open published data in the development project first."
		return false
	var next := Book.new(false)
	next.check_npcs = library.check_npcs
	if not next.restore_data(bundle, false):
		error = next.error
		return false
	# write() stages and verifies every changed file and checks for stale edits.
	if bundle.definitions.is_empty():
		bundle = bundle.duplicate(true)
		bundle.definitions.append({"uuid": EMPTY.get_file().get_basename(), "kind": "Empty", "internal_name": "empty", "schema_version": Ids.Migrations.CURRENT})
	error = write_group(additional + [[self, _path, bundle]])
	if error: return false
	library = next
	legacy = false
	return true


func migrate() -> bool:
	if not legacy: return false
	var codec := Ids.new()
	var bundle := codec.encode(library.data())
	if codec.error:
		error = codec.error
		return false
	return commit(bundle)
