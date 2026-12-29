extends SceneTree
## Use real key and pointer events, including headless focus and an active journal.

const Slots := preload("res://characters/slots.gd")
const Progression := preload("res://characters/progression.gd")
const Nav := preload("res://interface/navigation.gd")
const Portraits := preload("res://interface/class_portraits.gd")
var saves := DirAccess.create_temp("subclass-menu")
var viewport := SubViewport.new()
var failed := false


func _initialize() -> void:
	run.call_deferred()
	create_timer(30.0).timeout.connect(func(): quit(1))


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func key(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		viewport.push_input(event, true)
		await process_frame
	await process_frame


func click(control: Control) -> void:
	var point := control.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	viewport.push_input(motion, true)
	await process_frame
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		event.position = point
		event.global_position = point
		event.pressed = down
		viewport.push_input(event, true)
		await process_frame


func run() -> void:
	Slots.directory = saves.get_current_dir()
	check(Slots.create(0, "Eirik", "Warrior") == OK, "Warrior slot")
	Progression.new(Slots.active).grant(2699)
	change_scene_to_file("res://levels/test_level.tscn")
	await scene_changed
	for i in 4:
		await physics_frame
	var panel = current_scene.inventory
	var player: CharacterBody3D = panel.player
	var sheet = panel.screen.sheet
	var gallery = panel.screen.subclasses
	var file := Slots.slot_path(0).path_join("subclass/choice.json")
	viewport.size = Vector2i(1280, 720)
	viewport.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child(viewport)
	panel.reparent(viewport)
	viewport.notify_mouse_entered()
	await key(KEY_P)
	check(paused and sheet.visible and not gallery.visible and not sheet.subclass_button.available,
			"Level 9 sheet with preview")
	await click(sheet.subclass_button)
	check(gallery.visible and not sheet.visible and not panel.preview.visible
			and not gallery.confirm.visible, "Preview hides the sheet, model and confirmation")
	var exit_tab = panel.screen.navigation.tabs.back()
	check(exit_tab.accessibility_name == "Back", "Esc names the current action")
	await click(gallery.cards[0])
	check(gallery.draft.is_empty() and not FileAccess.file_exists(file), "No selection before level 10")
	player.gain_xp(1)
	await process_frame
	await process_frame
	check(gallery.confirm.visible and gallery.confirm.disabled and not gallery.cards[0].disabled,
			"Live level-up unlocks without reopening")
	await click(gallery.cards[2])
	check(gallery.draft.is_empty() and gallery.cards[2].disabled and not gallery.cards[2].has_focus(),
			"Third Warrior card is never actionable")
	await click(gallery.cards[0])
	check(gallery.draft == "defender" and not gallery.confirm.disabled and not FileAccess.file_exists(file),
			"Review must require explicit confirmation")
	check(gallery.confirm.accessibility_description.contains("permanently for Eirik"),
			"Confirm describes the permanent effect and character")
	await key(KEY_ESCAPE)
	check(paused and sheet.visible and sheet.subclass_button.has_focus() and not gallery.visible
			and gallery.draft.is_empty() and not FileAccess.file_exists(file), "Escape returns to the sheet")
	await key(KEY_ENTER)
	await key(KEY_RIGHT)
	await key(KEY_ENTER)
	check(gallery.draft == "berserker" and not FileAccess.file_exists(file), "Keyboard review")
	await key(KEY_ENTER)
	check(gallery.cards[1].has_focus() and not FileAccess.file_exists(file), "Repeated accept is only a preview")
	await key(KEY_DOWN)
	check(gallery.confirm.has_focus(), "Down reaches explicit confirmation")
	await key(KEY_UP)
	check(gallery.cards[1].has_focus(), "Up returns to the selected card")
	await key(KEY_K)
	check(panel.screen.page == Nav.Page.SKILLS and not gallery.visible and gallery.draft.is_empty()
			and paused, "Switching tabs abandons a draft")
	await key(KEY_P)
	await key(KEY_DOWN)
	check(sheet.subclass_button.has_focus(), "Reach the subclass link from the current tab")
	await key(KEY_ENTER)
	await click(gallery.cards[1])
	await click(gallery.cancel)
	check(not gallery.visible and sheet.visible and not FileAccess.file_exists(file), "Choose later")
	await click(sheet.subclass_button)
	await click(gallery.cards[1])
	await key(KEY_P)
	check(sheet.visible and not gallery.visible and not FileAccess.file_exists(file), "P returns safely")
	check(exit_tab.accessibility_name == "Close", "Esc closes the journal again")
	await click(sheet.subclass_button)
	await click(gallery.cards[1])
	await click(exit_tab)
	check(sheet.visible and not gallery.visible and not FileAccess.file_exists(file), "Back abandons the draft")
	await key(KEY_P)
	for i in 5:
		await physics_frame
	check(not paused and player.hud._subclass_ready and player.hud._subclass_notice > 0.0
			and player._controls_enabled, "Unlock notice survives dismissal")
	await check_interruption(panel, file)
	await key(KEY_P)
	await click(sheet.subclass_button)
	await click(gallery.cards[0])
	await click(gallery.cards[1])
	await check_unavailable_save(gallery, file)
	await click(gallery.confirm)
	check(paused and sheet.visible and panel.preview.visible and sheet.subclass_button.title == "Berserker"
			and not gallery.visible and player.progression.subclass == "berserker",
			"Confirm the most recently reviewed card")
	check(Progression.new(Slots.active).subclass == "berserker"
			and not Slots.active.has("subclass") and player.model.base_class == "Warrior",
			"Do not alter the immutable slot or the model's base class")
	await click(sheet.subclass_button)
	check(gallery.cards[1].chosen and not gallery.confirm.visible and gallery.cards[0].disabled,
			"Read-only gallery shows the saved choice")
	await click(panel.screen.navigation.tabs[0])
	check(sheet.visible and not gallery.visible, "Return by clicking the Character tab")
	panel.close()
	panel.reparent(current_scene)
	viewport.queue_free()
	for i in 5:
		await physics_frame
	check(not paused and player.hud.subclass == "berserker" and not player.hud._subclass_ready
			and player._controls_enabled and player.attack.progress == 1.0, "Restore HUD and input")
	await check_picker()
	await check_direct_play()
	if not failed:
		print("PASS: live unlock, keyboard and mouse review, interruption, recovery, confirmation, HUD and picker")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit(1 if failed else 0)


func check_interruption(panel: CanvasLayer, file: String) -> void:
	panel.online = true
	await key(KEY_P)
	await click(panel.screen.sheet.subclass_button)
	var gallery = panel.screen.subclasses
	await click(gallery.cards[0])
	check(gallery.draft == "defender" and not paused, "Review during live play")
	# A final input can arrive on the same frame the character dies.
	panel.player.health = 0
	gallery.confirm.pressed.emit()
	for i in 5:
		await physics_frame
	check(not panel.screen.visible and gallery.draft.is_empty() and not FileAccess.file_exists(file),
			"Defeat closes the gallery and discards the pending choice")
	panel.player.health = panel.player.MAX_HEALTH
	panel.online = false


func check_unavailable_save(gallery: Control, file: String) -> void:
	var identity := Slots.slot_path(0).path_join("character.json")
	check(DirAccess.rename_absolute(identity, identity + ".bak") == OK, "Simulate lost save access")
	await click(gallery.confirm)
	check(gallery.visible and gallery.draft == "berserker" and not FileAccess.file_exists(file)
			and gallery.confirm.accessibility_description.contains("Could not save")
			and gallery.confirm.accessibility_description.contains("permanently for Eirik"),
			"Retry must show the error and keep the confirmation warning")
	check(DirAccess.rename_absolute(identity + ".bak", identity) == OK, "Restore save access")


func check_direct_play() -> void:
	# F6 has no selected character. Avoid writing into the last active slot.
	Slots.active = {}
	change_scene_to_file("res://levels/test_level.tscn")
	await scene_changed
	var panel = current_scene.inventory
	panel.player.gain_xp(2700)
	panel.open(Nav.Page.CHARACTER)
	panel.screen.sheet.subclass_button.pressed.emit()
	var gallery = panel.screen.subclasses
	gallery.cards[0].pressed.emit()
	check(gallery.confirm.accessibility_description.contains("session only"), "Temporary choice disclosure")
	gallery.confirm.pressed.emit()
	check(panel.player.progression.subclass == "defender" and Progression.new({}).subclass.is_empty()
			and Progression.new(Slots.read(0)).subclass == "berserker", "Editor choice is session-only")
	await panel.close()


func check_picker() -> void:
	var nickname := "W".repeat(Slots.MAX_NAME)
	check(Slots.create(1, nickname, "Mage") == OK, "Long name")
	var progress := Progression.new(Slots.active)
	progress.grant(2700)
	check(progress.choose_subclass("battle_mage"), "Choose a Mage subclass")
	check(Slots.update_appearance(1, {"hair": "Bald"}) == OK, "Customize after choosing")
	change_scene_to_file("res://menu/main_menu.tscn")
	await scene_changed
	var active: Label = current_scene.get_node("Active")
	check(active.text.contains("Mage · Battle Mage"), "Main menu displays both classes")
	current_scene.get_node("Actions/Characters").pressed.emit()
	await process_frame
	var cards := current_scene.get_node("Picker/Cards")
	var mage: Button = cards.get_child(1)
	check(mage.tooltip_text == nickname + " · Mage · Battle Mage", "Complete identity in the tooltip")
	var art: TextureRect = mage.get_child(0)
	check(art.texture.atlas == Portraits.GALLERY and art.texture.region == Portraits.option("Mage", 2).region,
			"Correct subclass portrait after customization")
	for label in mage.get_children():
		if label is Label:
			check(label.position.x >= 0 and label.get_rect().end.x <= mage.size.x, "Keep labels inside a card")
	cards.get_child(0).pressed.emit()
	check(active.text.contains("Warrior · Berserker") and not active.text.contains("Mage"),
			"Changing slots updates the displayed identity")
