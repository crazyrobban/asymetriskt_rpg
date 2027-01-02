extends SceneTree
## Exercise the same keys, scenes, focused controls and portraits used in play.

const Nav := preload("res://interface/navigation.gd")
const Preview := preload("res://interface/move_preview.gd")
const Slots := preload("res://characters/slots.gd")
const Gear := preload("res://inventory/gear.gd")
const Dodge := preload("res://player/dodge.gd")
var saves := DirAccess.create_temp("journal")
var failed := false


func _initialize() -> void:
	run.call_deferred()
	create_timer(35.0).timeout.connect(func(): quit(1))


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func frames(count: int) -> void:
	for i in count:
		await process_frame


func tap(key: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.keycode = key
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await process_frame
	await frames(2)


func pointer(mode: Input.MouseMode) -> void:
	if DisplayServer.get_name() != "headless":
		check(Input.mouse_mode == mode, "Wrong mouse capture state")


func check_page(index: int) -> void:
	pointer(Input.MOUSE_MODE_VISIBLE)
	var panel = current_scene.inventory
	var screen = panel.screen
	check(screen.visible and screen.page == index and screen.navigation.tabs[index].current,
			"Wrong tab for " + Nav.TITLES[index])
	for i in Nav.KEYS.size():
		var tab = [screen.sheet, panel.board, screen.skills, screen.spell_book][i]
		check(tab.is_visible_in_tree() == (i == index), "Overlapping " + Nav.TITLES[i])
	check(screen.portrait.visible == (index != Nav.Page.SPELL_BOOK), "Portrait visibility")
	check(paused and not panel.player.hud.visible and not panel.player._controls_enabled,
			"Solo did not stay paused while browsing")
	check(not panel.menu.visible and not panel.get_node("Prompt").visible, "Overlay conflict")


func run() -> void:
	Slots.directory = saves.get_current_dir()
	check(Slots.create(0, "Ingrid", "Rogue", {"gender": "Female", "hair": "LongBraid"}) == OK, "Rogue")
	change_scene_to_file("res://levels/test_level.tscn")
	await scene_changed
	await frames(4)
	var panel = current_scene.inventory
	var player: CharacterBody3D = panel.player
	var screen = panel.screen
	var portrait = panel.preview
	for side in ["Left", "Right"]:
		var turn: Button = portrait.get_node("Actions/" + side)
		check(turn.icon != null and turn.accessibility_name != "", "Missing rotation icon or accessible label")
	await tap(KEY_B)
	check_page(Nav.Page.SPELL_BOOK)
	check(not portrait.model, "Spell Book allocated a model")
	check(not screen.spell_book.get_node("Ready").visible, "Non-caster received a spell")
	await tap(KEY_1)
	check_page(Nav.Page.SPELL_BOOK)
	player.mana = 63
	await frames(2)
	check(screen.spell_book._mana == 63, "Mana not updated")
	await tap(KEY_P)
	check_page(Nav.Page.CHARACTER)
	check(screen.sheet._nickname == Slots.active.name and screen.sheet._role == Slots.active.base_class,
			"Sheet did not use active slot")
	var model = portrait.model
	check(model != player.model and model.appearance == player.model.appearance, "Incorrect model copy")
	player.gain_xp(165)
	player.take_damage(19)
	await frames(2)
	check(screen.sheet._values == Vector4i(81, 100, 63, 165), "Stale health, mana or XP")
	screen.sheet.get_node("Sword").pressed.emit()
	check_page(Nav.Page.INVENTORY)
	check(panel.board.get_node("Dagger").suggested and panel.board.get_node("Staff").suggested
			and not panel.board.get_node("SecondDagger").suggested and not player.gear.worn,
			"Empty main hand did not highlight only primary weapons")
	await tap(KEY_P)
	screen.sheet.get_node("Manage").pressed.emit()
	check(not panel.board.get_node("Dagger").suggested, "Highlights persisted after switching pages")
	check_page(Nav.Page.INVENTORY)
	check(panel.gear.transfer("SecondDagger"), "Could not take off-hand dagger")
	panel._toggle("Dagger")
	await tap(KEY_P)
	screen.sheet.get_node("Shield").pressed.emit()
	check(panel.board.get_node("SecondDagger").suggested
			and not panel.board.get_node("Shield").suggested and not panel.board.get_node("Staff").suggested,
			"Off-hand suggestions ignored the dagger")
	for item in ["SecondDagger", "Robes", "Cape", "IronHelm"]:
		panel._toggle(item)
	screen.navigation.tabs[0].pressed.emit()
	check_page(Nav.Page.CHARACTER)
	check(screen.sheet.get_node("Pants").title == "Covered by robes", "Robe leg coverage")
	check(screen.sheet.get_node("Shield").item == "SecondDagger", "Off-hand weapon")
	screen.sheet.get_node("Pants").pressed.emit()
	check(root.gui_get_focus_owner() == panel.board.get_node("Robes"),
			"Covered slot should lead to the robe that locks it")
	await tap(KEY_P)
	screen.sheet.get_node("Shield").pressed.emit()
	check_page(Nav.Page.INVENTORY)
	check(panel.board.details.visible and root.gui_get_focus_owner() == panel.board.get_node("SecondDagger"),
			"Jump from worn item to matching tile")
	await tap(KEY_K)
	check_page(Nav.Page.SKILLS)
	check(not panel.board.details.visible and screen.skills.get_node("Jump").visible, "Rogue page")
	var worn: int = player.gear.worn
	var location := player.position
	var stamina: float = player.stamina.current
	for action in Preview.Action.values():
		screen.skills.select(action)
		for i in 12:
			screen.skills.demo.advance(model, 0.05)
		check(model.global_transform.is_finite(), "Invalid preview for %d" % action)
	check(player.gear.worn == worn and player.model.human.equipment == worn, "Changed live gear")
	check(player.position == location and player.attack.progress == 1.0 and stamina == player.stamina.current,
			"Move preview triggered gameplay")
	screen.skills.get_node("Playback").pressed.emit()
	screen.skills.get_node("Speed").pressed.emit()
	check(not screen.skills.demo.playing and screen.skills.demo.slow, "Preview buttons")
	var scroll := InputEventMouseButton.new()
	scroll.button_index = MOUSE_BUTTON_WHEEL_UP
	scroll.pressed = true
	portrait.get_node("View").gui_input.emit(scroll)
	check(portrait._zoom == 1 and not screen.skills.demo.playing, "Zooming resumed a paused move")
	root.focus_exited.emit()
	root.focus_entered.emit()
	pointer(Input.MOUSE_MODE_VISIBLE)
	await tap(KEY_B)
	check_page(Nav.Page.SPELL_BOOK)
	await tap(KEY_ESCAPE)
	check(not paused and not screen.visible and not panel.menu.visible, "Esc also opened the game menu")
	check(player.hud.visible and player._controls_enabled, "Did not return controls")
	pointer(Input.MOUSE_MODE_CAPTURED)
	await tap(KEY_H)
	check(player.model.human.sheathed, "H did not sheathe the daggers")
	await tap(KEY_K)
	check(not model.human.sheathed and player.model.human.sheathed, "Preview drew actual weapons")
	await tap(KEY_P)
	check(portrait.model == model and model.human.sheathed and model.rig.visible, "Preview did not reset")
	check(1.0 == model.human.stow and not model.striking_left, "Old animation survived")
	var zoom := InputEventMouseButton.new()
	zoom.button_index = MOUSE_BUTTON_WHEEL_UP
	zoom.pressed = true
	portrait.get_node("View").gui_input.emit(zoom)
	check(portrait._zoom == 1, "Turntable zoom")
	await tap(KEY_P)
	check(not paused and player.hud.visible, "Same key did not close page")
	await tap(KEY_ESCAPE)
	await tap(KEY_B)
	check(panel.menu.visible and not screen.visible, "Opened book over game menu")
	await tap(KEY_ESCAPE)
	await frames(16)
	check(player.hud.visible, "Could not resume after switching pages")
	for key in Nav.KEYS:
		await tap(key)
		check_page(Nav.KEYS.find(key))
		screen.navigation.tabs.back().pressed.emit()
		await frames(4)
		check(player.hud.visible and not paused and player.attack.progress == 1.0, "Close clicked through")
	await check_mage()
	if not failed:
		print("PASS: P/I/K/B, Esc, mouse and focus, active slot, equipment links, live stats and move isolation")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit(1 if failed else 0)


func check_mage() -> void:
	check(Slots.create(1, "The Wayfarer", "Mage") == OK, "Mage")
	var path := Slots.slot_path(1).path_join("perks.json")
	check(Slots.write_json(path, {"unlocked": ["teleport_dodge"]}) == OK and Slots.select(1), "Mage perk")
	change_scene_to_file("res://levels/test_level.tscn")
	await scene_changed
	var panel = current_scene.inventory
	var page = panel.screen.skills
	await tap(KEY_K)
	check(page.demo.kind == Dodge.Kind.BLINK and not page.get_node("Jump").visible, "Mage skills")
	check(not page.get_node("Overhead").visible and page.get_node("Swing").title == "Punch",
			"Unarmed move list")
	page.select(Preview.Action.TRAUMA)
	check(panel.preview.model.human.drawn_id == Gear.ITEMS.Dagger and panel.gear.worn == 0,
			"Sample dagger leaked to gear")
	page.select(Preview.Action.DODGE)
	for i in 11:
		page.demo.advance(panel.preview.model, 0.05)
	await tap(KEY_P)
	check(panel.preview.model.rig.visible and panel.preview.model.human.equipment == 0, "Stuck blink")
	await tap(KEY_B)
	check_page(Nav.Page.SPELL_BOOK)
	var player: CharacterBody3D = panel.player
	var ready: Button = panel.screen.spell_book.get_node("Ready")
	check(ready.is_visible_in_tree() and not ready.disabled, "Mage could not ready Dimension Door")
	player.mana = 0
	await frames(2)
	await tap(KEY_1)
	check(ready.disabled and not player.spell_ready and paused, "Empty mana should keep the book open")
	player.mana = 80
	await frames(2)
	ready.pressed.emit()
	await frames(5)
	check(not paused and player.spell_ready and not player.focusing and player.mana == 80,
			"Ready should only preview a doorway")
	check(not player.hud.hotbar.visible and player.hud._spell_hint == "Aim the first door",
			"Stale skill slots during spell preview")
	await tap(KEY_B)
	check(not player.spell_ready and paused, "Opening a page did not cancel Dimension Door")
	await tap(KEY_1)
	check(not paused and player.spell_ready, "Spell Book shortcut did not return to casting")
	await tap(KEY_1)
	check(not player.spell_ready and player.hud.hotbar.visible, "Cancelling did not restore Q and E")
	await tap(KEY_B)
	ready.pressed.emit()
	root.focus_exited.emit()
	await frames(5)
	check(not player.spell_ready and not player.focusing, "Spell armed after losing focus")
	root.focus_entered.emit()
