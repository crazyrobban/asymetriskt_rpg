extends "res://tests/inventory_grid.gd"
## Use the real tiles, keyboard shortcut and modal with separate live and
## portrait rigs. The parent test provides a mouse-aware headless viewport.

const Cloth := Gear.Tailoring
const Tailor := preload("res://inventory/tailor.gd")


func tap(button: Button) -> void:
	var point := button.get_global_rect().get_center()
	await mouse(point)
	await mouse(point, MOUSE_BUTTON_LEFT, true)
	await mouse(point, MOUSE_BUTTON_LEFT, false)


func press(key: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.pressed = down
		viewport.push_input(event)
		await process_frame


func run() -> void:
	Slots.directory = saves.get_current_dir()
	check(Slots.create(0, "Sable", "Rogue") == OK, "Could not create test slot")
	change_scene_to_file("res://levels/test_level.tscn")
	await scene_changed
	await physics_frame
	var panel: Node = current_scene.inventory
	viewport.size = Vector2i(1280, 720)
	viewport.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child(viewport)
	panel.reparent(viewport)
	viewport.notify_mouse_entered()
	for item in Gear.SETS.Cutthroat + ["Cape"]:
		panel._toggle(item)
	panel.open()
	await process_frame
	var page: Tailor = panel.tailor
	var gear: Gear = panel.gear
	var board: Control = panel.board
	var live = panel.player.model.human
	var trial = panel.preview.model.human
	var original: int = live.tailoring
	var worn := gear.worn
	var path := Slots.slot_path(0).path_join("inventory.json")
	var before := FileAccess.get_file_as_bytes(path)
	await mouse(board.get_node("Hat").get_global_rect().get_center())
	await press(KEY_T)
	check(page.visible and page.item == "Hat" and not board.is_visible_in_tree(), "Hover shortcut ignored")
	await tap(page.get_node("Plum"))
	check(trial.equipment & Gear.ITEMS.Hat and live.equipment == worn and original == live.tailoring,
			"Bag preview changed live gear")
	await press(KEY_ESCAPE)
	check(not page.visible and panel.screen.visible and trial.equipment == worn and trial.tailoring == original,
			"Escape failed to restore the wearer")
	check(before == FileAccess.get_file_as_bytes(path) and gear.dyes.is_empty(), "Cancel changed save")
	await tap(panel.get_node("Screen/Kit/Tailor"))
	check(page.visible and page.item == "Cape", "Button did not open on cape")
	for cut in 3:
		await tap(page.get_node(Cloth.LENGTHS[cut]))
		for color in range(1, Cloth.DYES.size()):
			await tap(page.get_node(Cloth.DYES[color]))
			check(trial.cloak.length == cut and trial.cloak.material_override.get_shader_parameter("wool")
					== Cloth.COLORS[color], "Wrong cape cut or dye")
			check(page._icon is AtlasTexture and page._icon.atlas != null, "Missing cape rendering")
			check(live.tailoring == original and gear.dyes.is_empty(), "Preview leaked to live player")
	await tap(page.get_node("Indigo"))
	await tap(page.get_node("MatchOutfit"))
	await tap(page.get_node("Head"))
	await tap(page.get_node("Moss"))
	await tap(page.get_node("Damaged"))
	check(trial.skeleton.get_node("CutthroatHood").get_active_material(0).get_shader_parameter("wear_grade")
			== Cloth.DAMAGED, "Condition sample not shown")
	await tap(page.get_node("Apply"))
	check(not page.visible and gear.worn == worn and gear.dyes.size() == 6 and live.cloak.length == Cloth.LONG,
			"Apply did not keep six pieces")
	check(gear.dyes.Cape == 5 and gear.dyes.CutthroatHood == 3 and gear.durability.CutthroatHood == 100,
			"Preview condition saved or wrong dye")
	check(live.tailoring == gear.tailoring(worn) and live.tailoring == trial.tailoring, "Portrait diverged")
	var restored := Gear.new(Slots.active)
	check(restored.dyes == gear.dyes and restored.tailoring(worn) == live.tailoring and restored.worn == worn,
			"Outfit did not survive reload")
	for piece in Gear.SETS.Cutthroat + ["Cape"]:
		check(board.get_node(piece).icon is AtlasTexture, "Undyed inventory tile for " + piece)
	check(Gear.new(Slots.active, true).tailor({"Cape": 1}, 0) and Gear.new(Slots.active).dyes.Cape == 5,
			"Travel dye leaked into saved outfit")
	check(gear.drop("Cape", Vector3.ZERO, 0) and not gear.tailor({"Cape": 2}, 0)
			and gear.pickup("Cape", Vector3.ZERO) and gear.toggle("Cape")
			and gear.tailoring(worn) == live.tailoring, "Dropped cape lost tailoring")
	check(gear.tailor({"Cape": 0}, 0) and not gear.dyes.has("Cape"), "Original color did not reset")
	check_data(path)
	await panel.close()
	viewport.free()
	await preload("res://tests/audio_cleanup.gd").drain(self)
	if not failed:
		print("PASS: tailoring UI, three cuts, eight dyes, cancel, condition previews, slots, travel and recovery")
	quit(1 if failed else 0)


func check_data(path: String) -> void:
	check(Slots.write_json(path, {"dyes": {"Cape": -1, "Hat": 9, "Shirt": 3.2, "Gloves": [], "Mace": 4,
			"missing": 3}, "cape_length": 66}) == OK, "Bad fixture")
	var gear := Gear.new(Slots.active)
	check(gear.dyes.is_empty() and gear.cape_length == Cloth.MEDIUM, "Malformed save leaked into clothing")
	check(not gear.tailor({"Cape": 7, "Dagger": 1}, 1) and not gear.tailor({"Hat": 9}, 0)
			and not gear.tailor({"Shirt": 1}, -1) and gear.dyes.is_empty(), "Non-atomic changes")
	for packet in [-1, 1 << 33, 3 << 30, 31 << 20, 27]:
		check(not Cloth.valid(packet), "Invalid packet accepted")
	for slot in Cloth.SHIFTS:
		for i in 27:
			var bits: int = (i << Cloth.SHIFTS[slot]) | (Cloth.LONG << Cloth.LENGTH_SHIFT)
			check(Cloth.valid(bits | Cloth.HIDE_HELMET) and Cloth.cut(bits | Cloth.HIDE_HELMET) == Cloth.LONG,
					"Helmet flag changed cape length")
			check(Cloth.valid(bits) and Cloth.read(bits, slot) == i and Cloth.cut(bits) == Cloth.LONG,
					"Lost a treatment on the wire")
