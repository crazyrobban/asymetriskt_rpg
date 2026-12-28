extends SceneTree
## Send pointer input through a real viewport so drag and drop works headlessly.

const Slots := preload("res://characters/slots.gd")
const Skills := preload("res://characters/skill_slots.gd")
const Blade := preload("res://player/one_handed_blade.gd")
const Nav := preload("res://interface/navigation.gd")
var saves := DirAccess.create_temp("skills")
var viewport := SubViewport.new()
var last := Vector2.ZERO
var failed := false


func _initialize() -> void:
	run.call_deferred()
	create_timer(15.0).timeout.connect(func(): quit(1))


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func mouse(point: Vector2, button := 0, down := false) -> void:
	var event: InputEventMouse
	if button:
		event = InputEventMouseButton.new()
		event.button_index = button
		event.pressed = down
	else:
		event = InputEventMouseMotion.new()
		event.relative = point - last
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	event.position = point
	event.global_position = point
	last = point
	viewport.push_input(event, true)
	await process_frame


func click(node: Control, button := MOUSE_BUTTON_LEFT) -> void:
	await mouse(node.get_global_rect().get_center())
	await mouse(last, button, true)
	await mouse(last, button)


func drag(source: Control, target: Control) -> void:
	await mouse(source.get_global_rect().get_center())
	await mouse(last, MOUSE_BUTTON_LEFT, true)
	await mouse(last + Vector2(17, 15), 0, true)
	await mouse(target.get_global_rect().get_center(), 0, true)
	check(viewport.gui_is_dragging(), "No drag started for " + source.name)
	await mouse(last, MOUSE_BUTTON_LEFT)


func key(code: Key, in_page := true) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		if in_page:
			viewport.push_input(event, true)
		else:
			Input.parse_input_event(event)
			Input.flush_buffered_events()
		await process_frame
	await process_frame


func run() -> void:
	Slots.directory = saves.get_current_dir()
	check(Slots.create(0, "Ingrid", "Rogue") == OK, "Rogue slot")
	change_scene_to_file("res://levels/test_level.tscn")
	await scene_changed
	await physics_frame
	var panel = current_scene.inventory
	var player: CharacterBody3D = panel.player
	var bindings: Skills = player.skill_slots
	check(bindings.at(0) == Skills.SWEEP and bindings.at(1) == Skills.TRAUMA, "Default skills")
	viewport.size = Vector2i(1280, 720)
	viewport.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child(viewport)
	panel.reparent(viewport)
	viewport.notify_mouse_entered()
	panel.open(Nav.Page.SKILLS)
	await process_frame
	var screen = panel.screen
	var page: Control = screen.skills
	var q: Control = page.get_node("Q")
	var e: Control = page.get_node("E")
	var sweep: Control = page.get_node("Sweep")
	var trauma: Control = page.get_node("Trauma")
	check(sweep.visible and trauma.visible and page.demo.sample, "Both placeholders with empty hands")
	await mouse(trauma.get_global_rect().get_center())
	await mouse(last, MOUSE_BUTTON_LEFT, true)
	await mouse(q.get_global_rect().get_center(), 0, true)
	check(viewport.gui_is_dragging(), "Dragging before changing pages")
	await key(KEY_B)
	check(not viewport.gui_is_dragging() and screen.page == Nav.Page.SPELL_BOOK, "Page left drag active")
	await mouse(last, MOUSE_BUTTON_LEFT)
	await key(KEY_K)
	check(bindings.at(0) == Skills.SWEEP, "Cancelled drag changed a slot")
	await drag(trauma, q)
	check(bindings.at(0) == Skills.TRAUMA and bindings.at(1) == Skills.SWEEP, "Dragging skill should swap")
	check(q.skill == Skills.TRAUMA and e.skill == Skills.SWEEP, "Assignment failed to update keycaps")
	await drag(q, e)
	check(bindings.at(1) == Skills.TRAUMA, "Dragging between slots should swap")
	await click(q, MOUSE_BUTTON_RIGHT)
	check(bindings.at(0).is_empty() and not sweep.binding, "Right-click clear")
	e.grab_focus()
	await key(KEY_DELETE)
	check(bindings.at(1).is_empty() and not trauma.binding, "Delete clear")
	check(Skills.new(Slots.active).at(0).is_empty(), "Cleared slot was restored on reload")
	await click(sweep)
	await click(e)
	check(bindings.at(1) == Skills.SWEEP, "Click assignment")
	await click(trauma)
	await key(KEY_Q)
	check(bindings.key_for(Skills.TRAUMA) == "Q", "Keyboard assignment")
	await click(page.get_node("Dodge"))
	await key(KEY_Q)
	check(bindings.at(0) == Skills.TRAUMA, "Basic move replaced a skill")
	check(player.model.human.equipment == 0 and not player.dodge.active, "Preview modified the player")
	await key(KEY_I)
	check(screen.page == Nav.Page.INVENTORY and paused, "Keyboard switch to the inventory")
	panel.board._inspect("Dagger")
	check(panel.board._description.get_children().any(
			func(line): return line is Label and line.text.begins_with("Q for Trauma Attack")),
			"Dagger tooltip still advertises the old key")
	panel._toggle("Sword")
	panel.board.get_node("Hat").drop_requested.emit()
	panel.close()
	panel.reparent(current_scene)
	viewport.queue_free()
	for i in 5:
		await physics_frame
	var hotbar: Control = player.hud.hotbar
	check(hotbar.ids == PackedStringArray([Skills.TRAUMA, Skills.SWEEP])
			and hotbar.available == [false, true], "HUD did not follow reassigned slots")
	await key(KEY_Q, false)
	check(player.attack.progress == 1.0, "Trauma without dagger still fired the old sweep")
	await key(KEY_E, false)
	check(player.attack.move == Blade.Move.SWEEP and player.attack.progress < 1.0, "Rebound E sweep failed")
	check(not hotbar.available[1] and hotbar.hints[1].ends_with(" s"), "Live Sweep recovery time")
	check(panel.gear.ground.has("Hat"), "E still interacted with the ground")
	var prompt: Control = panel.get_node("Prompt")
	check(prompt.visible and prompt.text.contains("[F]   Pick up"), "Missing F interaction")
	check(prompt.get_rect().end.y < player.hud.size.y - 20 - player.hud.loadout_height,
			"Interaction obscures weapon controls")
	for i in 70:
		await physics_frame
	await key(KEY_F, false)
	check(not panel.gear.ground.has("Hat") and not player.model.human.sheathed, "F should only interact")
	check(prompt.text.begins_with("Picked up"), "Pickup confirmation missing")
	await key(KEY_H, false)
	check(player.model.human.sheathed, "H did not sheathe the weapon")
	await key(KEY_H, false)
	check(not player.model.human.sheathed, "H did not draw the weapon")
	check(bindings.assign(1, ""), "Clear active skill")
	await key(KEY_E, false)
	check(player.attack.progress == 1.0, "Empty E should do nothing")
	check(hotbar.ids[1].is_empty() and hotbar.hints[1] == "K to assign", "HUD did not reflect cleared E")
	check(Skills.new(Slots.active).at(0) == Skills.TRAUMA, "Wrong binding after reload")
	check(Slots.create(1, "Eirik", "Warrior") == OK, "Warrior slot")
	check(Skills.new(Slots.active).at(0) == Skills.SWEEP, "Bindings leaked between characters")
	var path := Slots.slot_path(1).path_join("skill_slots.json")
	var damaged := {"Q": "unknown", "E": "unknown"}
	check(Slots.write_json(path, damaged) == OK, "Write damaged file")
	var invalid := Skills.new(Slots.active)
	check(invalid.save_error == ERR_FILE_CORRUPT and not invalid.assign(0, ""), "Damaged file replaced")
	check(JSON.parse_string(FileAccess.get_file_as_string(path)) == damaged, "Unknown data lost")
	for data in [{"Q": Skills.SWEEP, "E": Skills.SWEEP}, {"Q": Skills.TRAUMA},
			{"Q": Skills.SWEEP, "E": "", "R": "new_skill"}]:
		check(Slots.write_json(path, data) == OK, "Could not write an incompatible save")
		invalid = Skills.new(Slots.active)
		check(invalid.save_error == ERR_FILE_CORRUPT and not invalid.assign(0, ""), "Incompatible data accepted")
		check(JSON.parse_string(FileAccess.get_file_as_string(path)) == data, "Unexpected data loss")
	var unwritable := Skills.new({"slot": 3}) # No directory for the fourth character.
	check(not unwritable.assign(1, Skills.SWEEP) and unwritable.save_error != OK,
			"Assignment without a writable save should report its error")
	check(unwritable.at(0) == Skills.SWEEP and unwritable.at(1) == Skills.TRAUMA,
			"Failed save changed the live controls")
	check(not bindings.assign(-1, "") and not bindings.assign(2, "") and not bindings.assign(1, "bad"),
			"Invalid assignment accepted")
	if not failed:
		print("PASS: Q/E drag, swap, click, keyboard, clear, combat, F pickup, H draw and per-slot saves")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit(1 if failed else 0)
