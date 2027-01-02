extends SceneTree
## Exercise private combat drops, the practice rack and the actual saved kit.

const Gear := preload("res://inventory/gear.gd")
const Slots := preload("res://characters/slots.gd")
const Cinders := preload("res://player/armor/cinders.gd")
var saves := DirAccess.create_temp("relics")
var failed := false


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)


func _initialize() -> void:
	run.call_deferred()
	create_timer(30, true, false, true).timeout.connect(func(): quit(1))


func run() -> void:
	Slots.directory = saves.get_current_dir()
	check(Slots.create(0, "Wren", "Rogue") == OK, "Could not save")
	var path := Slots.slot_path(0).path_join("inventory.json")
	check_catalog(path)
	check_odds()
	check(Slots.write_json(path, {"Nightjar": "worn", "Cape": "worn", "Sword": [4, 3], "Dagger": "worn",
			"dyes": {"Nightjar": 8}, "cape_length": 2}) == OK, "Practice fixture")
	change_scene_to_file("res://levels/block_practice.tscn")
	await scene_changed
	var panel: Node = current_scene.inventory
	check_trial(panel, path)
	await check_defeat(panel)
	if not failed:
		print("PASS: rare rolls, one award per defeat, F pickup, mixed sets, trial isolation and recovery")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit(1 if failed else 0)


func check_catalog(path: String) -> void:
	var kit := Gear.new({})
	check(kit.cells.size() == Gear.STARTER_COUNT and Gear.RELIC_ITEMS.size() == 15, "Incorrect starting inventory")
	check(kit.cells.has("Staff") and kit.cells.has("FireboltStaff"), "Missing a starter staff")
	for piece: String in Gear.RELIC_ITEMS:
		check(not kit.owns(piece) and not kit.cells.has(piece), "Free " + piece)
		check(not kit.toggle(piece) and not kit.drop(piece, Vector3.ZERO, 0), "Could use missing " + piece)
		check(not kit.tailor({piece: 2}, 0) and not kit.move_to_bag(piece, Vector2i(0, 18)),
				"Could manufacture missing " + piece)
	kit.recover_drops()
	check(kit.cells.size() == Gear.STARTER_COUNT, "Drop recovery granted armor")
	var data := {"relics": ["Death", "Death", "Sword", 15, {}, "Bad"],
			"Infernal": "worn", "CelestialHelm": [1, 0], "cells": {"InfernalGloves": [21, 12]},
			"dyes": {"Death": 7, "InfernalPants": 2}, "durability": {"InfernalHelm": 0}}
	check(Slots.write_json(path, data) == OK, "Malformed fixture")
	var loaded := Gear.new(Slots.active)
	check(loaded.relics == ["Death"] and loaded.dyes == {"Death": 7} and loaded.durability.InfernalHelm == 100
			and loaded.worn == 0 and loaded.ground.is_empty() and loaded.cells.size() == Gear.STARTER_COUNT + 1,
			"A stray worn, dropped or bagged flag granted an unowned item")
	check(not loaded.discover("Death", Vector3.ZERO, 90), "Allowed duplicate find")
	check(not loaded.discover("Hat", Vector3.ZERO, 90), "Allowed extra hood")
	var missing := Gear.new({"slot": 3})
	check(not missing.discover("Infernal", Vector3.ZERO, 12) and not missing.owns("Infernal")
			and missing.durability.Infernal == 100 and not missing.ground.has("Infernal"), "Save rollback")


func check_odds() -> void:
	var kit := Gear.new({})
	var rng := RandomNumberGenerator.new()
	rng.seed = 3187
	var counts := {"Celestial": 0, "Infernal": 0, "Death": 0}
	var seen := {}
	for i in 200000:
		var item := kit.roll_relic(rng)
		if item:
			counts[Gear.ARMOR[item].style] += 1
			seen[item] = true
	check(seen.size() == 15 and Gear.RELIC_ODDS == 500, "Some relics cannot drop")
	for style in counts:
		check(absi(counts[style] - 400) < 110, "Drop rate changed for " + style)
	print("200,000 seeded rolls: ", counts)
	for family in Gear.RELICS.size():
		for j in Gear.PIECES.size():
			seed_family(rng, family)
			var item := kit.roll_relic(rng)
			check(item in Gear.SETS[Gear.RELICS[family]] and kit.discover(item, Vector3.ZERO, 52),
					"Roll failed to give a missing piece")
		seed_family(rng, family)
		check(kit.roll_relic(rng) == "", "Completed set rerolled")
	check(kit.ground.size() == 15, "Missed a find")
	kit.recover_drops()
	check(kit.ground.is_empty() and kit.relics.size() == Gear.RELIC_ITEMS.size(), "Lost a recovered relic")
	for piece in Gear.RELIC_ITEMS:
		check(kit.owns(piece) and (kit.cells.has(piece) or kit.stored(piece)), "Unreachable relic")
	for item in kit.cells:
		check(kit.fits(item, kit.cells[item]), "Recovered pieces overlap")


# Force a winning draw without weakening the in-game odds or using a
# separate reward path. Also used in the migration test.
static func seed_family(rng: RandomNumberGenerator, family: int) -> void:
	for i in 20000:
		rng.seed = i
		if rng.randi_range(0, Gear.RELIC_ODDS - 1) == family:
			rng.seed = i
			return
	assert(false, "Could not exercise drop family")


func check_trial(panel: Node, path: String) -> void:
	var actual: Gear = panel.gear
	var saved := FileAccess.get_file_as_bytes(path)
	var human = panel.player.model.human
	human.sheathed = true
	human.stow = 1.0
	var live: int = human.equipment
	var cloth: int = human.tailoring
	panel.open()
	var loan: Button = panel.get_node("Screen/Kit/Relics")
	check(loan.is_visible_in_tree() and not panel.board.get_node("Death").visible, "Trial controls")
	loan.pressed.emit()
	check(panel.gear != actual and panel.player.gear == panel.gear and panel.board.gear == panel.gear,
			"Practice kit leaked")
	var wear: PopupMenu = panel.get_node("Screen/Kit/Rack/Condition").get_popup()
	check(wear.item_count == 3, "Missing practice conditions")
	for style: String in Gear.RELICS:
		panel.get_node("Screen/Kit/Rack/" + style).pressed.emit()
		for piece: String in Gear.SETS[style]:
			check(panel.gear.wearing(piece), "Missing loan " + piece)
		check(Gear.armor_rating(human.equipment) == 78, "Loan protection")
		check((human.cinders != null) == (style == "Infernal"), "Stale particle emitter")
		if human.cinders:
			check(human.cinders.amount == 6 and human.cinders.emission_points.size() == 10,
					"Wrong number of sparks or anchors")
		for i in wear.item_count:
			var grade := wear.get_item_id(i)
			wear.id_pressed.emit(grade)
			for slot in Gear.Tailoring.SHIFTS:
				check(Gear.Tailoring.grade(human.tailoring, slot) == grade, "Wrong loan condition for " + slot)
			var protection := Gear.armor_rating(human.equipment, human.tailoring)
			check(protection < 78 if grade == Gear.Tailoring.DAMAGED else protection == 78,
					"Practice condition left wrong protection")
	panel._toggle("Axe")
	check(not human.sheathed, "New weapon was not drawn")
	panel._toggle("InfernalGloves")
	check(human.cinders is Cinders and human.cinders.emission_points.size() == 2, "Solo ember sources")
	panel._open_tailor("Death")
	panel.tailor._paint(1)
	panel.tailor.apply()
	panel.board.get_node("Death").drop_requested.emit()
	panel.board.get_node("Sword").drop_requested.emit()
	check(panel.bundles.get_node("Sword").position != actual.ground.Sword, "Loan reused personal drop")
	panel.combat_reward(50, current_scene.raider)
	check(panel.gear.ground.has("Death") and panel.gear.dyes.Death == 1, "Trial operations")
	check(panel.player.progression.total_xp == 0 and FileAccess.get_file_as_bytes(path) == saved,
			"Trial granted XP or changed inventory.json")
	loan.pressed.emit()
	check(panel.gear == actual and panel.board.gear == actual and panel.player.gear == actual,
			"Failed to restore personal kit")
	check(actual.ground.keys() == ["Sword"] and panel.bundles.has_node("Sword")
			and not panel.bundles.has_node("Death"), "Original drops")
	check(panel.bundles.get_node("Sword").position == actual.ground.Sword, "Did not restore original drop")
	wear.id_pressed.emit(Gear.Tailoring.DAMAGED)
	check(not actual.needs_mending() and FileAccess.get_file_as_bytes(path) == saved, "Trial modified saved wear")
	check(human.sheathed and human.stow == 1.0, "Lost sheathed weapon when returning loan")
	check(human.equipment == live and human.tailoring == cloth and not human.cinders,
			"Returning loan changed outfit")


func check_defeat(panel: Node) -> void:
	await panel.close()
	seed_family(panel._loot, 1)
	var enemy: Node = current_scene.raider
	enemy.take_damage(99)
	check(panel.gear.relics.is_empty(), "Nonlethal contact paid out")
	enemy.take_damage(1)
	enemy.take_damage(100)
	var loot: Array = panel.gear.relics
	check(loot.size() == 1 and panel.player.progression.total_xp == 50, "Missing or duplicate reward")
	if loot.is_empty():
		return
	var piece: String = loot[0]
	check(piece in Gear.SETS.Infernal and panel.bundles.has_node(piece), "Missing ground pouch")
	var saved := Gear.new(Slots.active)
	check(saved.ground.has(piece) and saved.relics == loot and not saved.toggle(piece), "Pouch ownership")
	check(not saved.pickup(piece, Vector3.ONE * 12), "Out of reach")
	panel.player.position = saved.ground[piece]
	var key := InputEventKey.new()
	key.physical_keycode = KEY_F
	key.pressed = true
	root.push_input(key)
	key.pressed = false
	root.push_input(key)
	await process_frame
	check(panel.gear.cells.has(piece) and not panel.bundles.has_node(piece), "F pickup")
	panel.open()
	check(panel.board.get_node(piece).visible and panel.board._trial_outfit("Infernal") == 0,
			"Partial set preview gave access to missing gear")
	panel._toggle(piece)
	var restored := Gear.new(Slots.active)
	check(restored.wearing(piece) and restored.durability[piece] == saved.durability[piece],
			"Pickup lost dropped condition")
	check(Slots.create(1, "Other", "Warrior") == OK and Gear.new(Slots.active).relics.is_empty(),
			"Another slot received the drop")
	await panel.close()
