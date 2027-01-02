extends "res://tests/tailoring.gd"
## Exercise the same hit, garment, tooltips, fitting mirror and save paths as play.


func run() -> void:
	Slots.directory = saves.get_current_dir()
	check(Slots.create(0, "Finch", "Rogue") == OK, "Could not create test slot")
	combinations()
	change_scene_to_file("res://levels/test_level.tscn")
	await scene_changed
	await physics_frame
	var panel: Node = current_scene.inventory
	viewport.size = Vector2i(1280, 720)
	viewport.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child(viewport)
	panel.reparent(viewport)
	viewport.notify_mouse_entered()
	var gear: Gear = panel.gear
	var player: CharacterBody3D = panel.player
	var live = player.model.human
	gear.durability.SteelPlate = 31
	gear.durability.Cape = 90
	gear.durability.Hat = 1
	gear.durability.Shirt = 0
	gear.durability.Nightjar = 30
	check(gear.tailor({"SteelPlate": 6, "Cape": 7}, Cloth.LONG), "Fixture dye")
	for item in ["SteelPlate", "Cape", "Hat", "Sword", "Shield"]:
		panel._toggle(item)
	check(gear.protection(gear.worn) == 40 and gear.needs_mending(), "Starting armor")
	var start := gear.durability.duplicate()
	player.dodge.move = 1
	player.dodge.phase = 0.3
	player.take_damage(100)
	player.dodge.move = 0
	player.take_damage(0)
	check(start == gear.durability, "A dodge or zero damage caused wear")
	Input.action_press("block")
	player.take_damage(10)
	Input.action_release("block")
	check(player.health == 100 and gear.durability.Shield == 99 and gear.durability.Cape == 90
			and gear.durability.SteelPlate == 31, "A full block wore clothing")
	var blade = live.carrier
	var fabric = live.cloak
	player.take_damage(100)
	check(player.health == 40 and gear.durability.Shield == 99, "Wrong protection on last Normal hit")
	check(gear.durability.Hat == 0 and gear.durability.Cape == 89 and gear.durability.SteelPlate == 30
			and gear.durability.Nightjar == 30, "Wear crossed slots")
	check(live.cloak == fabric and live.carrier == blade and live.cloak.length == Cloth.LONG,
			"Wear rebuilt weapon or cape")
	check(live.tailoring == gear.tailoring(gear.worn) and Cloth.grade(live.tailoring, "Cape") == Cloth.NORMAL
			and Cloth.grade(live.tailoring, "Shirt") == Cloth.DAMAGED, "Threshold did not update live finish")
	check(live.skeleton.get_node("SteelPlate").get_active_material(0).get_shader_parameter("wear_grade")
			== Cloth.DAMAGED, "Damaged plate rendered incorrectly")
	player.health = 100
	player.take_damage(100)
	check(player.health == 30 and gear.durability.Hat == 0, "Wrong Damaged reduction or negative durability")
	var saved := Gear.new(Slots.active)
	check(saved.durability == gear.durability and saved.dyes == gear.dyes and saved.protection(saved.worn) == 30,
			"Combat did not persist")
	check(gear.transfer("Nightjar"), "Could not take damaged item from storage")
	check(gear.drop("Nightjar", player.position, 0), "Could not set a damaged item aside")
	panel.refresh_drops()
	await repairs(panel)
	await panel.close()
	viewport.free()
	await preload("res://tests/audio_cleanup.gd").drain(self)
	if not failed:
		print("PASS: hit wear, shield absorption, damage thresholds, preview, repairs, ratings and reloading")
	quit(1 if failed else 0)


func repairs(panel: Node) -> void:
	var gear: Gear = panel.gear
	panel.online = true
	panel.open()
	await process_frame
	var page: Tailor = panel.tailor
	var board: Control = panel.board
	var live = panel.player.model.human
	var trial = panel.preview.model.human
	board._inspect("SteelPlate")
	check(board.get_node("SteelPlate").damaged and board.get_node("SteelPlate").rating == 30,
			"No damage on tile")
	check(board._heading.text.contains("30%"), "Wrong inventory summary")
	panel.player.take_damage(1)
	var info := ""
	for line in board.details.find_children("*", "Label", true, false):
		info += line.text
	check(info.contains("28 / 100") and info.contains("40% when mended"), "Stale tooltip after a co-op hit")
	var path := Slots.slot_path(0).path_join("inventory.json")
	var before := FileAccess.get_file_as_bytes(path)
	await tap(panel.get_node("Screen/Kit/Tailor"))
	await tap(page.get_node("MendAll"))
	check(Cloth.grade(trial.tailoring, "Shirt") == Cloth.PRISTINE and live.tailoring != trial.tailoring
			and gear.durability.Hat == 0, "Repair preview leaked into gear")
	await tap(page.get_node("MendAll"))
	check(trial.tailoring == live.tailoring, "Undo mend failed")
	await tap(page.get_node("MendAll"))
	await press(KEY_ESCAPE)
	check(before == FileAccess.get_file_as_bytes(path) and not page.visible, "Cancelling mended or wrote data")
	await tap(panel.get_node("Screen/Kit/Tailor"))
	await tap(page.get_node("Chest"))
	await tap(page.get_node("Crimson"))
	await tap(page.get_node("MendAll"))
	await tap(page.get_node("Damaged"))
	check(Cloth.grade(trial.tailoring, "Shirt") == Cloth.DAMAGED, "Mend suppressed condition preview")
	panel.player.take_damage(1)
	check(page.visible and page._mend and gear.durability.SteelPlate == 27, "Hit discarded pending edits")
	await tap(page.get_node("Apply"))
	var loaded := Gear.new(Slots.active)
	check(loaded.durability == gear.durability and loaded.durability.Shirt == 100 and loaded.dyes.SteelPlate == 1
			and loaded.durability.Shield == 99 and loaded.durability.Nightjar == 30 and not loaded.needs_mending(),
			"Repair scope or dye invalid")
	check(loaded.protection(loaded.worn) == 40 and trial.tailoring == live.tailoring
			and loaded.tailoring(loaded.worn) == live.tailoring and not board.get_node("SteelPlate").damaged,
			"Mending did not restore stats and appearance")
	check(loaded.pickup("Nightjar", panel.player.position) and loaded.needs_mending(), "Lost wear on pickup")
	loaded._path = path.path_join("unwritable")
	check(not loaded.tailor({"Shield": 8}, 0, true) and not loaded.tailor({"Nightjar": 2}, 0, true)
			and loaded.durability.Nightjar == 30 and not loaded.dyes.has("Nightjar")
			and loaded.cape_length == Cloth.LONG, "Failed writes partially mended or dyed gear")


func combinations() -> void:
	var kit := Gear.new({})
	kit.relics.assign(Gear.RELIC_ITEMS)
	var count := 0
	for item: String in Gear.PACK_ORDER:
		if not Gear.can_dye(item):
			continue
		var place := Gear.slot(item)
		var bit: int = Gear.ITEMS[item]
		var full := Gear.armor_rating(bit)
		for points: int in [0, 30, 31, 89, 90, 100]:
			var grade := Cloth.DAMAGED if points < 31 else (Cloth.NORMAL if points < 90 else Cloth.PRISTINE)
			kit.durability[item] = points
			var rating := kit.protection(bit)
			check(rating < full if full and grade == Cloth.DAMAGED else rating == full, "Rating " + item)
			for dye in Cloth.DYES.size():
				var packet := kit.tailoring(bit, {item: dye})
				check(Cloth.valid(packet) and Cloth.grade(packet, place) == grade
						and Cloth.read(packet, place) % Cloth.DYES.size() == dye, "Finish " + item)
				count += 1
	print("%d combinations of pieces, condition boundaries and dyes" % count)
