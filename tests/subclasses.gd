extends SceneTree
## Exercise the same level thresholds and per-slot files used by the game.

const Slots := preload("res://characters/slots.gd")
const Progression := preload("res://characters/progression.gd")
const Subclasses := preload("res://characters/subclasses.gd")
const SkillSlots := preload("res://characters/skill_slots.gd")
const CHOICES := {
	"Warrior": ["defender", "berserker", ""],
	"Mage": ["wizard", "sorcerer", "battle_mage"],
	"Rogue": ["assassin", "ranger", "trickster"],
}

var failed := false
var saves: DirAccess


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		saves = DirAccess.create_temp("subclasses")
		Slots.directory = saves.get_current_dir()
		check_catalog()
		check_progression()
		check_protection()
		await check_restart()
		check_competing_choices()
	else:
		Slots.directory = args[0]
		for index in 3:
			var progress := Progression.new(Slots.read(index))
			check(progress.subclass == ["berserker", "battle_mage", "trickster"][index]
					and not progress.can_choose_subclass(), "Existing choice for slot %d" % index)
		check(Slots.read(1).teleport_dodge, "The Mage kept the teleport perk")
		check(SkillSlots.new(Slots.read(1)).at(1) == SkillSlots.SWEEP, "The Mage kept custom keys")
	if not failed:
		print("PASS: ", "subclass records after restart" if args else "level gate, class choices, saves and recovery")
	quit(1 if failed else 0)


func check_catalog() -> void:
	check(Subclasses.OPTIONS == CHOICES, "Class order and reserved Warrior slot")
	check(Subclasses.title("battle_mage") == "Battle Mage", "Human-readable multiword title")
	for role: String in CHOICES:
		for id: String in CHOICES[role]:
			if id.is_empty():
				continue
			var progress := Progression.new({"base_class": role})
			check(progress.xp_until_subclass() == 2700, "Level 1 preview")
			progress.grant(2699)
			check(progress.level == 9 and progress.xp_until_subclass() == 1
					and not progress.choose_subclass(id), "No early " + id)
			progress.grant(1)
			check(progress.level == 10 and progress.xp_until_subclass() == 0
					and progress.can_choose_subclass(), "Eligible at level 10")
			for other: String in CHOICES:
				if role != other:
					for foreign: String in CHOICES[other]:
						check(not progress.choose_subclass(foreign), "Foreign " + foreign)
			for invalid in ["", "undecided", "locked", "Berserker", "unknown"]:
				check(not progress.choose_subclass(invalid), "Invalid ID " + invalid)
			var events: Array[String] = []
			progress.subclass_chosen.connect(func(value): events.append(value))
			check(progress.choose_subclass(id) and progress.subclass == id, "Select " + id)
			for alternative: String in CHOICES[role]:
				check(not progress.choose_subclass(alternative), "No second choice")
			check(events == [id], "Exactly one confirmation")


func check_progression() -> void:
	for index in 3:
		var role: String = CHOICES.keys()[index]
		check(Slots.create(index, "Hero%d" % index, role) == OK, "Create " + role)
		var folder := Slots.slot_path(index)
		var xp_file := folder.path_join("progression.json")
		var class_file := folder.path_join("subclass/choice.json")
		if role == "Mage":
			check(Slots.write_json(folder.path_join("perks.json"), {"unlocked": ["teleport_dodge"]}) == OK
					and SkillSlots.new(Slots.active).assign(1, SkillSlots.SWEEP), "Set up older Mage")
		check(Slots.write_json(xp_file, {"total_xp": 2700 + index * 700}) == OK, "Legacy level")
		var original := Slots.read(index)
		var progress := Progression.new(original)
		var stale := Progression.new(original)
		var xp_before := FileAccess.get_file_as_string(xp_file)
		check(progress.can_choose_subclass() and not FileAccess.file_exists(class_file),
				"Loading an eligible save must leave the choice open")
		var id: String = ["berserker", "battle_mage", "trickster"][index]
		check(progress.choose_subclass(id) and FileAccess.file_exists(class_file), "Save " + id)
		check(not stale.choose_subclass(CHOICES[role][0]) and stale.subclass == id,
				"An older instance must preserve the first choice")
		check(Slots.read(index) == original and FileAccess.get_file_as_string(xp_file) == xp_before,
				"Choosing must preserve the character and XP")
		progress.grant(2000)
		check(progress.subclass == id and progress.level > 10, "Keep subclass when leveling")


func check_protection() -> void:
	check(Slots.create(3, "Oak", "Warrior") == OK, "Fourth character")
	var folder := Slots.slot_path(3)
	var path := folder.path_join("subclass/choice.json")
	var progress := Progression.new(Slots.active)
	progress.grant(4200)
	check(progress.can_choose_subclass(), "Jump from level 1 past level 10")
	check(DirAccess.make_dir_absolute(path.get_base_dir()) == OK, "Prepare damaged saves")
	progress = Progression.new(Slots.active)
	check(progress.subclass_error == ERR_FILE_CORRUPT and not progress.choose_subclass("defender"),
			"An incomplete or unreadable record is protected")
	for data in [{}, {"subclass": "wizard"}, {"subclass": 34}, {"subclass": ""}, {"subclass": "future"}]:
		check(Slots.write_json(path, data) == OK, "Create incompatible record")
		progress = Progression.new(Slots.active)
		var original := FileAccess.get_file_as_string(path)
		progress.grant(1)
		check(progress.subclass_error == ERR_FILE_CORRUPT and progress.save_error == OK
				and progress.subclass.is_empty() and not progress.choose_subclass("defender")
				and FileAccess.get_file_as_string(path) == original, "Keep invalid data intact")
	check(DirAccess.remove_absolute(path) == OK, "Remove test data")
	check(DirAccess.remove_absolute(path.get_base_dir()) == OK, "Remove test folder")
	progress = Progression.new(Slots.active)
	var name_file := folder.path_join("character.json")
	var backup := name_file + ".bak"
	check(DirAccess.rename_absolute(name_file, backup) == OK, "Simulate unavailable save")
	check(not progress.choose_subclass("defender") and progress.subclass.is_empty()
			and progress.subclass_error != OK and not FileAccess.file_exists(path), "No phantom success")
	check(DirAccess.rename_absolute(backup, name_file) == OK, "Restore save")
	check(progress.choose_subclass("defender") and progress.subclass_error == OK, "Retry after recovery")
	check(Slots.write_json(folder.path_join("progression.json"), {"total_xp": -1}) == OK, "Bad XP")
	progress = Progression.new(Slots.active)
	progress.grant(2700)
	check(progress.save_error != OK and not progress.can_choose_subclass(), "Unsaved XP cannot unlock a choice")


func check_restart() -> void:
	var child := OS.create_process(OS.get_executable_path(), [
		"--headless", "--path", ProjectSettings.globalize_path("res://"),
		"--fixed-fps", "60", "--script", "tests/subclasses.gd", "--", Slots.directory])
	while child > 0 and OS.is_process_running(child):
		await process_frame
	check(child > 0 and OS.get_process_exit_code(child) == 0, "Restart check failed")


func check_competing_choices() -> void:
	# Both copies have already seen an eligible save before either confirms.
	for i in 12:
		Slots.directory = saves.get_current_dir().path_join("race_%d" % i)
		check(Slots.create(0, "Twin", "Warrior") == OK, "Competing saves")
		var first := Progression.new(Slots.active)
		first.grant(2700)
		var other := Progression.new(Slots.active)
		var ready := Semaphore.new()
		var start := Semaphore.new()
		var worker := Thread.new()
		var err := worker.start(func():
			ready.post()
			start.wait()
			return other.choose_subclass("defender"))
		if err != OK:
			check(false, "Start a second writer")
			return
		ready.wait()
		start.post()
		var berserker := first.choose_subclass("berserker")
		var defender: bool = worker.wait_to_finish()
		var saved := Progression.new(Slots.active)
		check(berserker != defender and saved.subclass == ("berserker" if berserker else "defender"),
				"Only the successful confirmation should own the choice")
