extends RefCounted
## Each slot is created once. Only a selection lives in memory between scenes.

const COUNT := 4
const CLASSES := ["Warrior", "Rogue", "Mage"]
const MAX_NAME := 16
const UNAVAILABLE := {"unavailable": true}

static var directory := "user://characters"
static var active: Dictionary = {}


static func _path(index: int) -> String:
	return directory.path_join("slot_%d" % (index + 1))


static func valid_name(value: String) -> bool:
	return not value.is_empty() and value.length() <= MAX_NAME \
			and value == value.strip_edges().strip_escapes()


static func read(index: int) -> Dictionary:
	if index < 0 or index >= COUNT:
		return UNAVAILABLE
	var folder := _path(index)
	if not DirAccess.dir_exists_absolute(folder):
		return {}
	var file := FileAccess.open(folder.path_join("character.json"), FileAccess.READ)
	if not file:
		return UNAVAILABLE
	var json := JSON.new()
	if json.parse(file.get_as_text()) != OK or not json.data is Dictionary:
		return UNAVAILABLE
	var record: Dictionary = json.data
	if not record.get("name") is String or not valid_name(record.name) \
			or record.get("base_class") not in CLASSES:
		return UNAVAILABLE
	var character := {"slot": index, "name": record.name, "base_class": record.base_class}
	character.make_read_only()
	return character


static func select(index: int) -> bool:
	var character := read(index)
	if not character.has("name"):
		return false
	active = character
	return true


static func create(index: int, nickname: String, base_class: String) -> Error:
	nickname = nickname.strip_edges()
	if index < 0 or index >= COUNT or not valid_name(nickname) or base_class not in CLASSES:
		return ERR_INVALID_PARAMETER
	var err := DirAccess.make_dir_recursive_absolute(directory)
	if err != OK:
		return err
	# Reserving the directory prevents two game instances from writing the same slot.
	var folder := _path(index)
	if DirAccess.dir_exists_absolute(folder):
		return ERR_ALREADY_EXISTS
	err = DirAccess.make_dir_absolute(folder)
	if err != OK:
		return err
	var path := folder.path_join("character.json")
	var file := FileAccess.open(path, FileAccess.WRITE)
	if not file:
		DirAccess.remove_absolute(folder)
		return ERR_FILE_CANT_WRITE
	var data := JSON.stringify({"name": nickname, "base_class": base_class})
	var wrote := file.store_string(data)
	file.close()
	if not wrote or not select(index):
		# Only clean up a failed write made by this call.
		DirAccess.remove_absolute(path)
		DirAccess.remove_absolute(folder)
		return ERR_FILE_CANT_WRITE
	return OK
