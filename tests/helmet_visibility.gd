extends "res://tests/tailoring.gd"
## Toggle the head-slot control itself, including with the travel and loan kits.


func run() -> void:
	Slots.directory = saves.get_current_dir()
	check(Slots.create(0, "Finch", "Rogue", {"gender": "Female", "hair": "Ponytail"}) == OK, "Slot")
	change_scene_to_file("res://levels/test_level.tscn")
	await scene_changed
	await physics_frame
	var panel: Node = current_scene.inventory
	viewport.size = Vector2i(1280, 720)
	viewport.process_mode = Node.PROCESS_MODE_ALWAYS
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	panel.reparent(viewport)
	viewport.notify_mouse_entered()
	panel.open()
	await process_frame
	var board: Control = panel.board
	var gear: Gear = panel.gear
	check(not board.helmet.visible, "Checkbox showing on empty slot")
	for item in Gear.SETS.Cutthroat + ["Cape"]:
		panel._toggle(item)
	await process_frame
	var path := Slots.slot_path(0).path_join("inventory.json")
	var before := FileAccess.get_file_as_bytes(path)
	var armor := gear.protection(gear.worn)
	var worn := gear.worn
	var rigs: Array = [panel.player.model.human, panel.preview.model.human]
	check(board.helmet.visible and not board.helmet.button_pressed, "Expected visible hood")
	for human in rigs:
		check(human.skeleton.get_node("CutthroatHood").visible and not human.skeleton.get_node("Ponytail").visible,
				"Hair showed under closed hood")
	await tap(board.helmet)
	check(gear.worn == worn and gear.hide_helmet and armor == gear.protection(worn), "Lost protection")
	check(before == FileAccess.get_file_as_bytes(path), "Visibility rewrote inventory")
	for human in rigs:
		check(human.equipment == worn and human.skeleton.get_node("Ponytail").visible
				and not human.skeleton.get_node("CutthroatHood").visible
				and human.outer_mesh("Hat").name == "Face", "Hiding hood did not restore hair and face")
	check(Gear.new(Slots.active).hide_helmet and Gear.new(Slots.active, true).hide_helmet,
			"Visibility lost on reload or journey")
	var folder := OS.get_environment("RPG_CAPTURES")
	if not folder.is_empty():
		await mouse(Vector2(15, 15))
		for frame in 6:
			await RenderingServer.frame_post_draw
		viewport.get_texture().get_image().save_png(folder.path_join("hidden-helmet.png"))
	panel._open_tailor("CutthroatHood")
	check(rigs[1].skeleton.get_node("CutthroatHood").visible and not rigs[0].skeleton.get_node("CutthroatHood").visible,
			"Tailor should reveal the preview only")
	await press(KEY_ESCAPE)
	panel._toggle("CutthroatHood")
	check(not board.helmet.visible and not gear.tailoring(gear.worn) & Cloth.HIDE_HELMET, "Empty slot")
	panel._toggle("Hat")
	check(board.helmet.button_pressed and not rigs[0].skeleton.get_node("Hat").visible,
			"New helmet ignored preference")
	panel._switch_kit()
	await tap(board.helmet)
	panel._switch_kit()
	check(gear.hide_helmet and board.helmet.button_pressed and Gear.new(Slots.active).hide_helmet,
			"Loan kit overwrote real choice")
	await tap(board.helmet)
	check(not Gear.new(Slots.active).hide_helmet and rigs[0].skeleton.get_node("Hat").visible,
			"Unchecking did not restore helmet")
	await tap(board.helmet)
	await panel.close()
	viewport.free()
	check(Slots.create(1, "Wren", "Mage") == OK and not Gear.new(Slots.active).hide_helmet, "Slot leakage")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	if not failed:
		print("PASS: helmet checkbox, armor, hair, tailor, loan, travel, reload and slot isolation")
	quit(1 if failed else 0)
