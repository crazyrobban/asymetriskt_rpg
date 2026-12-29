extends RefCounted
## Lifetime XP determines the level and remainder. The subclass lives separately
## so a failed choice cannot replace XP or invalidate an older character.

signal subclass_chosen(id: String)

const Slots := preload("res://characters/slots.gd")
const Subclasses := preload("res://characters/subclasses.gd")
const FIRST_GOAL := 100
const GOAL_STEP := 50
const MAX_TOTAL := 2147483647
const CHOICE_FILE := "choice.json"

var level := 1
var xp := 0
var xp_goal := FIRST_GOAL
var total_xp := 0
var save_error := OK
var subclass := ""
var subclass_error := OK
var _role: String
var _slot := -1
var _nickname := ""
var _subclass_dir := ""
var _path := ""


func _init(character: Dictionary) -> void:
	# Running a level directly from the editor has no selected save.
	_role = character.get("base_class", "Warrior")
	if not character.has("slot"):
		return
	_slot = character.slot
	_nickname = character.get("name", "")
	_path = Slots.slot_path(_slot).path_join("progression.json")
	_subclass_dir = Slots.slot_path(_slot).path_join("subclass")
	if not FileAccess.file_exists(_path):
		return
	var file := FileAccess.open(_path, FileAccess.READ)
	var json := JSON.new()
	if file and json.parse(file.get_as_text()) == OK and json.data is Dictionary:
		var total = json.data.get("total_xp")
		if (total is int or total is float) and total >= 0 and total <= MAX_TOTAL and total == floor(total):
			_add(int(total))
			return
	# Never replace a damaged or unreadable save with a new level-one record.
	save_error = ERR_FILE_CORRUPT
	_path = ""


func grant(amount: int) -> void:
	if amount <= 0 or amount > MAX_TOTAL - total_xp:
		return
	_add(amount)
	if not _path.is_empty():
		save_error = Slots.write_json(_path, {"total_xp": total_xp})


func _add(amount: int) -> void:
	var previous := level
	total_xp += amount
	xp += amount
	while xp >= xp_goal:
		xp -= xp_goal
		level += 1
		xp_goal += GOAL_STEP
	if previous < Subclasses.UNLOCK_LEVEL and level >= Subclasses.UNLOCK_LEVEL:
		_read_subclass()


func _read_subclass() -> void:
	if _subclass_dir.is_empty() or not DirAccess.dir_exists_absolute(_subclass_dir):
		return
	var file := FileAccess.open(_subclass_dir.path_join(CHOICE_FILE), FileAccess.READ)
	var json := JSON.new()
	if file and json.parse(file.get_as_text()) == OK and json.data is Dictionary:
		var id = json.data.get("subclass")
		if Subclasses.valid(_role, id):
			subclass = id
			subclass_error = OK
			return
	# Preserve damaged files and choices from a newer version of the game.
	subclass_error = ERR_FILE_CORRUPT


func can_choose_subclass() -> bool:
	return level >= Subclasses.UNLOCK_LEVEL and _role in Subclasses.OPTIONS \
			and subclass.is_empty() and save_error == OK and subclass_error != ERR_FILE_CORRUPT


func xp_until_subclass() -> int:
	var remaining := -xp
	for step in range(Subclasses.UNLOCK_LEVEL - level):
		remaining += xp_goal + step * GOAL_STEP
	return maxi(remaining, 0)


func choose_subclass(id: String) -> bool:
	if not can_choose_subclass() or not Subclasses.valid(_role, id):
		return false
	if not _subclass_dir.is_empty():
		var saved := Slots.read(_slot)
		if saved.get("base_class") != _role or saved.get("name") != _nickname:
			subclass_error = ERR_FILE_CANT_WRITE
			return false
		subclass_error = _save_choice(id)
		if subclass_error != OK:
			# Another open copy of this character may already have confirmed.
			_read_subclass()
			if subclass:
				subclass_chosen.emit(subclass)
			return false
	subclass = id
	subclass_chosen.emit(id)
	return true


func _save_choice(id: String) -> Error:
	if DirAccess.dir_exists_absolute(_subclass_dir):
		return ERR_ALREADY_EXISTS
	# A regular file rename can replace a competing save. Publish a populated
	# directory instead. Only the first rename can claim it, and an interrupted
	# write leaves no lock or partial choice at the permanent path.
	var stage := "%s.%d_%d.tmp" % [_subclass_dir, OS.get_process_id(), Time.get_ticks_usec()]
	var err := DirAccess.make_dir_absolute(stage)
	if err != OK:
		return err
	var path := stage.path_join(CHOICE_FILE)
	err = Slots.write_json(path, {"subclass": id})
	if err == OK:
		err = DirAccess.rename_absolute(stage, _subclass_dir)
	if err != OK:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
		DirAccess.remove_absolute(stage)
	return err
