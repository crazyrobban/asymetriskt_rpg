extends RefCounted
## Only the local player owns these bindings. Co-op sends the resulting move.

const Slots := preload("res://characters/slots.gd")
const KEYS := [KEY_Q, KEY_E]
const ACTIONS := [&"skill_q", &"skill_e"]
const SWEEP := "sweep"
const TRAUMA := "trauma_attack"
const NAMES := {SWEEP: "Sweep", TRAUMA: "Trauma Attack"}

var _skills: Array[String] = [SWEEP, TRAUMA]
var _path := ""
var save_error := OK


func _init(character: Dictionary) -> void:
	if not character.has("slot"):
		return
	_path = Slots.slot_path(character.slot).path_join("skill_slots.json")
	if not FileAccess.file_exists(_path):
		return
	var file := FileAccess.open(_path, FileAccess.READ)
	var json := JSON.new()
	if file and json.parse(file.get_as_text()) == OK and json.data is Dictionary \
			and json.data.size() == KEYS.size():
		var q = json.data.get("Q")
		var e = json.data.get("E")
		if q is String and e is String and _valid(q) and _valid(e) and (q.is_empty() or q != e):
			_skills = [q, e]
			return
	# Don't silently overwrite a damaged file or a newer game's skills.
	save_error = ERR_FILE_CORRUPT


func _valid(skill: String) -> bool:
	return skill.is_empty() or NAMES.has(skill)


func at(index: int) -> String:
	return _skills[index]


func key_for(skill: String) -> String:
	var index := _skills.find(skill)
	return OS.get_keycode_string(KEYS[index]) if index >= 0 else ""


func pressed() -> String:
	for i in ACTIONS.size():
		if not _skills[i].is_empty() and Input.is_action_just_pressed(ACTIONS[i]):
			return _skills[i]
	return ""


func assign(index: int, skill: String) -> bool:
	if index < 0 or index >= KEYS.size() or not _valid(skill) or save_error == ERR_FILE_CORRUPT:
		return false
	var next := _skills.duplicate()
	# Moving an already slotted skill swaps the two, including empty slots.
	var previous := _skills.find(skill)
	if not skill.is_empty() and previous >= 0:
		next[previous] = _skills[index]
	next[index] = skill
	if not _path.is_empty():
		save_error = Slots.write_json(_path, {"Q": next[0], "E": next[1]})
		if save_error != OK:
			return false
	_skills = next
	return true
