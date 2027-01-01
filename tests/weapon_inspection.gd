extends "res://tests/tailoring.gd"
## Use the live journal. Keep the two daggers at different grades, and
## compare the inventory, portrait, loadout panel, drops and saved slot.

const Tile := preload("res://inventory/item_tile.gd")
const G := Gear.ITEMS
var panel: Node
var gear: Gear


func run() -> void:
	Slots.directory = saves.get_current_dir()
	check(Slots.create(0, "Sable", "Rogue") == OK, "Could not create test slot")
	change_scene_to_file("res://levels/test_level.tscn")
	await scene_changed
	await physics_frame
	panel = current_scene.inventory
	viewport.size = Vector2i(1280, 720)
	viewport.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child(viewport)
	panel.reparent(viewport)
	viewport.notify_mouse_entered()
	gear = panel.gear
	gear.durability.Dagger = 31
	gear.durability.SecondDagger = 90
	gear.durability.RoundShield = 0
	gear.durability.Sword = 14
	gear.durability.Greataxe = 62
	for item in ["Dagger", "SecondDagger", "Hat", "Cape"]:
		panel._toggle(item)
	var human = panel.player.model.human
	human.sheathed = true
	human.stow = 1.0
	panel.open()
	await process_frame
	await inspect_every_item()
	await check_live_update()
	await check_repair()
	await check_ground()
	viewport.free()
	await preload("res://tests/audio_cleanup.gd").drain(self)
	if not failed:
		print("PASS: named gear, live ratings, inspection, both hands, repair preview, cancellation and pickup")
	quit(1 if failed else 0)


func inspect_every_item() -> void:
	var page: Tailor = panel.tailor
	var trial = panel.preview.model.human
	var live = panel.player.model.human
	var path := Slots.slot_path(0).path_join("inventory.json")
	var before := FileAccess.get_file_as_bytes(path)
	var outfit := gear.worn
	for item: String in Gear.PACK_ORDER:
		if not Gear.has_weapon_finish(item):
			continue
		var tile: Tile = panel.board.get_node(item)
		await mouse(tile.get_global_rect().get_center())
		check(panel.board.inspected_item() == item and tile.accessibility_name == gear.display_name(item),
				"Missing label on " + item)
		check(tile.icon == Tile.weapon_icon(item, gear.condition(item)), "Wrong inventory icon " + item)
		check(tile.damaged == (gear.durability[item] <= 30), "Wrong wear warning on " + item)
		check(text().contains(gear.display_name(item)), "Missing condition in tooltip on " + item)
		if item == "Sword":
			check(text().contains("Base damage   7") and text().contains("10 when mended"),
					"Missing damaged rating or repair strength")
	await press(KEY_T)
	check(page.visible and page.item == "RoundShield", "T over shield")
	await tap(page.get_node("Next"))
	check(page.item == "Sword", "Wrap selection to sword")
	var seen := {}
	for i in Gear.WEAPON_DAMAGE.size() + Gear.SHIELD_STATS.size():
		var item := page.item
		seen[item] = true
		check(not page.get_node("Original").visible and not page.get_node("MatchOutfit").visible,
				"Weapon exposes dye controls")
		check(Gear.valid_loadout(trial.equipment) and trial.equipment & G[item] and not trial.sheathed,
				"Invalid sample pair for " + item)
		check(page._view.visible and page._view.art.name == item, "Missing 3D sample for " + item)
		for grade: int in [Cloth.DAMAGED, Cloth.PRISTINE, Cloth.NORMAL]:
			await tap(page.get_node(Cloth.CONDITIONS[grade]))
			var mesh: MeshInstance3D = trial.weapons[item].get_child(0)
			var art: MeshInstance3D = page._view.art.get_child(0)
			check(mesh.material_override.get_shader_parameter("wear_grade") == grade
					and mesh.material_override == art.material_override
					and mesh.get_blend_shape_value(0) == art.get_blend_shape_value(0),
					"Portrait and close-up disagree for " + item)
			check(live.equipment == outfit and live.sheathed and live.tailoring == gear.tailoring(outfit),
					"Leaked preview into game")
		await tap(page.get_node("Next"))
	check(seen.size() == 10 and page.item == "Sword", "Missing or duplicate weapons")
	panel.preview.model.rotation.y = 0.79
	await tap(page.get_node("Damaged"))
	check(is_equal_approx(panel.preview.model.rotation.y, 0.79), "Sampling reset the portrait rotation")
	var point := page._view.get_global_rect().get_center()
	var orientation: Basis = page._view.art.basis
	var width: float = page._view.camera.size
	await mouse(point)
	await mouse(point, MOUSE_BUTTON_LEFT, true)
	await mouse(point + Vector2(30, 0), 0, true)
	await mouse(point, MOUSE_BUTTON_LEFT)
	await mouse(point, MOUSE_BUTTON_WHEEL_UP, true)
	await mouse(point, MOUSE_BUTTON_WHEEL_UP)
	check(page._view.art.basis != orientation and page._view.camera.size < width, "Cannot rotate or zoom")
	await tap(page.get_node("Head"))
	check(not page._view.visible and page.get_node("Original").visible and trial.equipment == outfit
			and trial.sheathed, "Leaving armory did not restore pair")
	await tap(page.get_node("Weapons"))
	check(page.item == "Dagger", "Weapons did not select the equipped dagger")
	await tap(page.get_node("MendAll"))
	await press(KEY_ESCAPE)
	check(not page.visible and trial.equipment == live.equipment and trial.tailoring == live.tailoring
			and trial.sheathed and live.sheathed and before == FileAccess.get_file_as_bytes(path),
			"Cancel changed the game or save")


func text() -> String:
	var result := ""
	for label in panel.board.details.find_children("*", "Label", true, false):
		result += label.text + "\n"
	return result


func check_live_update() -> void:
	var tile: Tile = panel.board.get_node("Dagger")
	await mouse(tile.get_global_rect().get_center())
	panel.player.wear_weapon(G.Dagger, false)
	check(tile.damaged and text().contains("Damaged dagger") and text().contains("Base damage   11")
			and text().contains("Durability   30 / 100"), "Contact did not update open tooltip")
	panel.player.model.human.sheathed = false
	panel.player.model.human.stow = 0.0
	panel.open(panel.Nav.Page.CHARACTER)
	await process_frame
	var main = panel.screen.sheet.get_node("Sword")
	var other = panel.screen.sheet.get_node("Shield")
	check(main.title == "Damaged dagger" and main.detail == "11 dmg"
			and other.title == "Pristine off-hand dagger" and other.detail == "15 dmg",
			"Character sheet mixes up hands")
	panel.open(panel.Nav.Page.SKILLS)
	var skills = panel.screen.skills
	skills.select(skills.Move.SWING)
	for i in 12:
		skills.demo.advance(panel.preview.model, 0.1)
	var model = panel.preview.model.human
	check(Cloth.hand_grade(model.tailoring, false) == Cloth.DAMAGED
			and Cloth.hand_grade(model.tailoring, true) == Cloth.PRISTINE
			and gear.durability.Dagger == 30 and gear.durability.SecondDagger == 90,
			"Skill preview mixed up or spent weapon condition")
	await panel.close()
	# One full HUD tick after the journal restores player controls.
	await process_frame
	await process_frame
	var hud = panel.player.hud
	check(hud._base_damage == 11 and hud._icon == tile.icon
			and hud._second == Tile.weapon_icon("SecondDagger", Cloth.PRISTINE), "Stale HUD")
	panel.player.wear_weapon(G.Dagger, true)
	await process_frame
	check(hud._off_grade == Cloth.NORMAL and hud._grade == Cloth.DAMAGED, "Off-hand HUD stayed pristine")


func check_repair() -> void:
	# A final co-op confirmation can arrive after moving the item to the ground.
	gear.durability.Sword = 90
	panel.open()
	await process_frame
	panel.board.get_node("Sword").drop_requested.emit()
	var ground = panel.get_node("Screen/Kit/Ground")
	check(ground.accessibility_name.contains("Pristine arming sword"), "Drop lost its name")
	panel.player.wear_weapon(G.Sword, false)
	check(ground.accessibility_name.contains("Normal arming sword"), "Drop list missed the final hit")
	await mouse(panel.board.get_node("Dagger").get_global_rect().get_center())
	await press(KEY_T)
	var page: Tailor = panel.tailor
	await tap(page.get_node("MendAll"))
	var trial = panel.preview.model.human
	check(Cloth.hand_grade(trial.tailoring, false) == Cloth.PRISTINE
			and Cloth.hand_grade(trial.tailoring, true) == Cloth.PRISTINE
			and gear.durability.Dagger == 30, "Mend preview did not preserve live state")
	await tap(page.get_node("MendAll"))
	check(Cloth.hand_grade(trial.tailoring, false) == Cloth.DAMAGED
			and Cloth.hand_grade(trial.tailoring, true) == Cloth.NORMAL, "Undo mend")
	await tap(page.get_node("MendAll"))
	await tap(page.get_node("Damaged"))
	await tap(page.get_node("Apply"))
	var saved := Gear.new(Slots.active)
	check(saved.durability.Dagger == 100 and saved.durability.SecondDagger == 100
			and saved.durability.Greataxe == 100 and saved.durability.Sword == 89
			and saved.durability.RoundShield == 0 and saved.dyes.is_empty(), "Repair scope or save")
	await panel.close()
	# One full HUD tick after the journal restores player controls.
	await process_frame
	await process_frame
	check(panel.player.hud._base_damage == 15 and not panel.board.get_node("Dagger").damaged,
			"Repair left damaged HUD or icon")


func check_ground() -> void:
	await process_frame
	check(panel.bundles.get_node("Sword").label.text == "Normal arming sword", "Wrong focused item")
	gear.durability.Sword = 31
	panel.player.wear_weapon(G.Sword, false)
	await process_frame
	await process_frame
	check(panel.bundles.get_node("Sword").label.text == "Damaged arming sword"
			and panel.get_node("Prompt").text.contains("Pick up damaged arming sword"), "Drop label or prompt")
	await press(KEY_F)
	check(panel.get_node("Prompt").text.contains("Picked up damaged arming sword")
			and gear.cells.has("Sword") and Gear.new(Slots.active).durability.Sword == 30, "Pickup or condition")
