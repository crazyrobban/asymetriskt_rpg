extends SceneTree
## Click rendered positions in the menu and game, without touching user data.

const Slots := preload("res://characters/slots.gd")
var saves := DirAccess.create_temp("ui_scale")
var prefs: Node
var failed := false


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)


func click(button: Control) -> void:
	var rect := button.get_global_rect()
	check(button.is_visible_in_tree() and root.get_visible_rect().encloses(rect),
			"%s off screen at %d%%" % [button.name, prefs.values.ui_scale])
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = rect.get_center()
		event.global_position = event.position
		root.push_input(event, true)
		await process_frame


func capture(prefix: String) -> void:
	if DisplayServer.get_name() != "headless" and OS.has_environment("RPG_CAPTURES"):
		await RenderingServer.frame_post_draw
		var path := OS.get_environment("RPG_CAPTURES").path_join("%s-%d.png" % [prefix, prefs.values.ui_scale])
		check(root.get_texture().get_image().save_png(path) == OK, "Could not capture screen")


func run() -> void:
	prefs = root.get_node("Preferences")
	Slots.directory = saves.get_current_dir()
	prefs.path = Slots.directory.path_join("ui.cfg")
	prefs.load_settings()
	check(Slots.create(0, "Rook", "Warrior") == OK, "Cannot create local slot")
	change_scene_to_file("res://menu/main_menu.tscn")
	await scene_changed
	await process_frame
	check(not current_scene.has_node("Actions/Explore"), "Explore Valley still in menu")
	for value in [125, 50, 75, 100]:
		var road := current_scene.get_node("Actions/NorthRoad") as Button
		check(road.get_global_rect().size.x > 0 and road.is_visible_in_tree(), "Missing North Road")
		current_scene.get_node("Actions/Play").grab_focus()
		for down in [true, false]:
			var key := InputEventKey.new()
			key.keycode = KEY_DOWN
			key.pressed = down
			root.push_input(key)
			await process_frame
		check(road.has_focus(), "Could not move focus from Play to North Road")
		check(current_scene.get_node("Actions/Play").find_valid_focus_neighbor(SIDE_BOTTOM) == road,
				"Keyboard navigation skipped the North Road button")
		await click(current_scene.get_node("Actions/Settings"))
		var ui: Control = current_scene.get_node("Settings")
		check(ui.form.scale == Vector2.ONE, "Wrong form size")
		await capture("settings")
		await click(ui.tabs[1])
		check(ui.compare.is_visible_in_tree() and root.get_visible_rect().encloses(ui.compare.get_global_rect()),
				"Preview clipped")
		await click(ui.tabs[0])
		await click(ui.form.get_node("ui_scale"))
		await click(ui.form.get_node("Apply"))
		prefs.load_settings()
		check(prefs.values.ui_scale == (50 if value == 125 else value + 25), "Scale did not apply")
		check(road.get_global_transform().get_scale() == Vector2.ONE,
				"In-game scaling shrank the main menu")
	change_scene_to_file("res://levels/test_level.tscn")
	await scene_changed
	await physics_frame
	var panel: Node = current_scene.inventory
	for value: int in prefs.UI_SCALES:
		var draft: Dictionary = prefs.values.duplicate()
		draft.ui_scale = value
		check(prefs.save_settings(draft) == OK, "Could not apply window size")
		var hud: Control = current_scene.player.hud
		check(hud.scale.is_equal_approx(Vector2.ONE * value / 125.0)
				and hud.get_global_rect().is_equal_approx(root.get_visible_rect()), "HUD lost its edge anchors")
		check(is_equal_approx(hud.hotbar.get_global_rect().get_center().x, 640.0), "Hotbar shifted sideways")
		check(current_scene.player.target_lock.scale == hud.scale and current_scene.player.shield.scale == hud.scale,
				"Combat markers stayed at the wrong size")
		check(hud.is_visible_in_tree(), "HUD did not return after closing inventory")
		await capture("hud")
		panel.open()
		await process_frame
		check(panel.screen.get_global_rect().get_center().distance_to(Vector2(640, 360)) < 0.1,
				"Page shifted off centre")
		await capture("inventory")
		var hat: Control = panel.board.get_node("Hat")
		var before: int = panel.gear.worn
		await click(hat)
		check(panel.gear.worn != before, "Hat missed the pointer at %d%%" % value)
		await click(panel.screen.navigation.tabs[2])
		check(panel.screen.skills.visible, "Skills tab not clickable")
		await click(panel.screen.navigation.tabs.back())
		check(not panel.screen.visible and not panel.get_node("Shade").visible, "Could not dismiss page")
		# The inventory consumes the closing click before restoring controls.
		await physics_frame
		await physics_frame
		await process_frame
	if not failed:
		print("PASS: four window sizes, restart, menu focus, inventory, tabs and pointer alignment")
	quit(1 if failed else 0)
