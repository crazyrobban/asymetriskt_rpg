extends RefCounted
## Only lifetime XP is stored. The thresholds determine the level and remainder.

const Slots := preload("res://characters/slots.gd")
const FIRST_GOAL := 100
const GOAL_STEP := 50
const MAX_TOTAL := 2147483647

var level := 1
var xp := 0
var xp_goal := FIRST_GOAL
var total_xp := 0
var save_error := OK
var _path := ""


func _init(character: Dictionary) -> void:
	# Running a level directly from the editor has no selected save.
	if not character.has("slot"):
		return
	_path = Slots.slot_path(character.slot).path_join("progression.json")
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
	total_xp += amount
	xp += amount
	while xp >= xp_goal:
		xp -= xp_goal
		level += 1
		xp_goal += GOAL_STEP
