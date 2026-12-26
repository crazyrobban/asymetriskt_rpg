extends SceneTree
## Exercise creation through the UI, then open the saves in a fresh Godot process.

const Slots := preload("res://characters/slots.gd")
const NAMES := ["Sigrid", "Åke", "Elin", "Ragnar"]
const CLASSES := ["Warrior", "Rogue", "Mage", "Warrior"]

var saves: DirAccess
var failed := false


func _initialize() -> void:
	run.call_deferred()
	create_timer(15.0).timeout.connect(func(): quit(1))


func check(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		failed = true


func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		saves = DirAccess.create_temp("characters")
		Slots.directory = saves.get_current_dir()
	else:
		Slots.directory = args[0]
	change_scene_to_file("res://menu/main_menu.tscn")
	await scene_changed
	var picker := current_scene.get_node("Picker")
	if saves:
		test_creation(picker)
		var child := OS.create_process(OS.get_executable_path(), [
			"--headless", "--path", ProjectSettings.globalize_path("res://"),
			"--script", "tests/characters.gd", "--", Slots.directory])
		while child > 0 and OS.is_process_running(child):
			await process_frame
		check(child > 0 and OS.get_process_exit_code(child) == 0, "Restart check failed")
		test_damaged_save()
	else:
		test_restart(picker)
	if not failed:
		print("PASS: character creation, validation and save protection" if saves else
			"PASS: four permanent slots loaded and selected after restart")
	quit(1 if failed else 0)


func test_creation(picker: Node) -> void:
	check(Slots.create(0, "  ", "Warrior") != OK, "Empty name accepted")
	check(Slots.create(0, "Anna", "Unknown") != OK, "Unknown class accepted")
	check(Slots.create(4, "Anna", "Rogue") != OK, "Fifth slot accepted")
	check(Slots.create(-1, "Anna", "Rogue") != OK, "Negative slot accepted")
	check(Slots.create(0, "12345678901234567", "Mage") != OK, "Long name accepted")
	for i in Slots.COUNT:
		current_scene.get_node("Actions/Characters").pressed.emit()
		var cards := picker.get_node("Cards")
		check(cards.get_child_count() == 4, "Expected exactly four slots")
		cards.get_child(i).pressed.emit()
		check(picker.get_node("Continue").disabled, "Empty form can be submitted")
		var field := picker.get_node("Name")
		field.text = NAMES[i]
		field.text_changed.emit(field.text)
		check(picker.get_node("Continue").disabled, "Missing class accepted")
		var choice := cards.get_child(Slots.CLASSES.find(CLASSES[i]))
		choice.button_pressed = true
		choice.pressed.emit()
		picker.get_node("Continue").pressed.emit()
		picker.get_node("Preview/Fields/height/Slider").value = 165 + i
		check(Slots.read(i).is_empty(), "Review saved the slot too early")
		picker.get_node("Back").pressed.emit()
		check(field.text == NAMES[i] and Slots.read(i).is_empty(), "Edit lost the draft")
		picker.get_node("Continue").pressed.emit()
		picker.get_node("Continue").pressed.emit()
		check(not picker.visible and Slots.active.get("slot") == i, "Creation did not select slot")
		check(Slots.create(i, "Overwrite", "Mage") == ERR_ALREADY_EXISTS, "Slot was overwritten")


func test_restart(picker: Node) -> void:
	check(Slots.active.is_empty(), "A fresh process should prompt for selection")
	for i in Slots.COUNT:
		current_scene.get_node("Actions/Characters").pressed.emit()
		picker.get_node("Cards").get_child(i).pressed.emit()
		check(not picker.visible, "Occupied slot opened for editing")
		check(Slots.active.is_read_only() and Slots.active.get("name") == NAMES[i] \
				and Slots.active.get("base_class") == CLASSES[i], "Character data did not persist")
		check(Slots.active.appearance.height == 165 + i, "Appearance did not persist across restart")
		check(Slots.create(i, "Overwrite", "Mage") != OK, "Restart allowed overwrite")


func test_damaged_save() -> void:
	var path := Slots.directory.path_join("slot_1/character.json")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("{")
	file.close()
	check(Slots.read(0).has("unavailable"), "Damaged slot not detected")
	check(Slots.create(0, "Overwrite", "Mage") != OK, "Damaged slot overwritten")
	check(Slots.read(1).get("name") == NAMES[1], "Damage affected another slot")
