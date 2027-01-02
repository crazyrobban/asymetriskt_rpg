extends SceneTree

const Gear := preload("res://inventory/gear.gd")
const Slots := preload("res://characters/slots.gd")
const RATINGS := {
	"Robes": 10, "Shirt": 15, "Cutthroat": 11, "Nightjar": 12, "IronChain": 20, "Brigandine": 22, "IronScale": 25,
	"Oriental": 30, "Celestial": 40, "Infernal": 42, "Death": 39, "IronPlate": 35, "SteelPlate": 40,
}
var saves := DirAccess.create_temp("armor")
var failed := false


func _initialize() -> void:
	run.call_deferred()
	create_timer(15.0).timeout.connect(func(): quit(1))


func check(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		failed = true


func run() -> void:
	Slots.directory = saves.get_current_dir()
	check(Slots.create(0, "Rook", "Warrior", {"gender": "Female", "fat": 80}) == OK, "Save slot")
	var path := Slots.slot_path(0).path_join("inventory.json")
	check_upgrade(path)
	check(Slots.write_json(path, {"Shirt": "worn", "Pants": "worn"}) == OK, "Legacy save")
	change_scene_to_file("res://levels/block_practice.tscn")
	await scene_changed
	var panel: Node = current_scene.inventory
	var player: CharacterBody3D = panel.player
	var gear: Gear = panel.gear
	check(Gear.armor_rating(gear.worn) == 19 and gear.cells.size() == Gear.STARTER_COUNT - 2,
			"Legacy shirt should be leather")
	for piece: String in Gear.RELIC_ITEMS:
		check(gear.discover(piece, Vector3.ZERO, 100) and gear.pickup(piece, Vector3.ZERO)
				and gear.transfer(piece), "Find and store " + piece)
	for item in gear.cells.keys():
		check(gear.transfer(item), "Clear pack for fittings")
	panel.open()
	check_inspection(panel)
	check_fitting(panel, path)
	check_crests(panel)
	panel._toggle("Sword")
	panel._toggle("Shield")
	for item in RATINGS:
		pack_for_test(gear, [item, "Pants"])
		panel.board.refresh()
		panel.board.get_node(item).activated.emit()
		var tier := "Light" if RATINGS[item] <= 15 else ("Medium" if RATINGS[item] <= 25 else "Heavy")
		check(Gear.ARMOR[item].tier == tier, "Wrong tier for " + item)
		check(gear.worn == (Gear.ITEMS[item] | Gear.ITEMS.Sword | Gear.ITEMS.Shield), "Bad swap " + item)
		check(panel.board.get_node(item).position == panel.board.POSITIONS.Shirt, "Wrong slot " + item)
		for actor in [player.model, panel.preview.model]:
			var rig = actor.human
			check(not rig._body.visible and rig._shirt.visible, "Missing fitted shirt")
			var mesh: MeshInstance3D = rig.outer_mesh("Shirt")
			var name := "LeatherVest" if item == "Shirt" else String(item)
			check(mesh.name == name and mesh.visible and mesh.skin == rig._shirt.skin \
					and mesh.get_skin_reference() != null and rig._shirt.material_override == null,
					"Missing fitted armor for " + item)
		var loaded := Gear.new(Slots.active)
		check(loaded.worn == gear.worn and loaded.cells == gear.cells, "Save changed " + item)
		check(gear.cells.size() == 2 and loaded.owns(item), "Lost gear swapping " + item)
		check(gear.cells.has("Pants"), "Pants were lost")
		if item == "Robes":
			check(not gear.toggle("Pants") and not loaded.toggle("Pants"), "Robes allowed pants")
			var data := {"equipped": false, "item": "Pants"}
			check(not panel.board._can_drop_data(panel.board.POSITIONS.Pants + Vector2.ONE, data),
					"Drag target should be disabled")
			check(panel.board._legs_label.text == "Locked", "Missing lock label")
		else:
			check(panel.board._legs_label.text == "Legs", "Lock survived armor swap")
		player.health = 100
		player.take_damage(100)
		check(player.health == RATINGS[item], "Incorrect protection " + item)
	# Exercise the real attack and damage feedback as well as direct test hits.
	player.health = 100
	panel.close()
	await physics_frame
	var enemy: Node = current_scene.raider
	player.position = enemy.position + Vector3(0, 0, 1.3)
	var result: String = await enemy.strike
	check(result == "-6 HP" and player.health == 94, "Steel plate impact did not match HP")
	panel.open()
	panel.board.get_node("SteelPlate").drop_requested.emit()
	check(gear.ground.has("SteelPlate") and not player.model.human.skeleton.get_node("SteelPlate").visible, "Drop failed")
	player.take_damage(10)
	check(player.health == 84, "Protection survived drop")
	check(gear.pickup("SteelPlate", player.position), "Armor pickup failed")
	panel._toggle("Pants")
	panel._toggle("Robes")
	check(gear.worn & Gear.ITEMS.Robes and gear.cells.has("Pants"), "Robes failed to stow pants")
	panel._toggle("Robes")
	check(gear.toggle("Pants"), "Pants stayed locked after removal")
	check(not Gear.valid_loadout(Gear.ITEMS.Shirt | Gear.ITEMS.IronPlate), "Two chest slots")
	check(not Gear.valid_loadout(Gear.ITEMS.Robes | Gear.ITEMS.Pants), "Invalid robe save")
	check_sets(panel)
	if not failed:
		print("PASS: all full armor sets, mixed gear, cloak crests, previews, robe lock, damage, swaps, drops and saves")
	quit(1 if failed else 0)


func check_inspection(panel: Node) -> void:
	var turntable: Control = panel.preview
	var camera: Camera3D = turntable.camera
	var start := camera.position
	var view: Control = turntable.get_node("View")
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	# Follow the boot rather than the portrait's usual head close-up.
	panel._toggle("BrigandineBoots")
	for i in 4:
		wheel.position = camera.unproject_position(Vector3(0.13, 0.21, 0))
		view.gui_input.emit(wheel)
	check(camera.position.y < 0.36, "Scroll missed the greave")
	var boot := camera.position
	var drag := InputEventMouseMotion.new()
	drag.button_mask = MOUSE_BUTTON_MASK_RIGHT
	drag.position = view.size * 0.5
	drag.relative = Vector2(59, 130)
	view.gui_input.emit(drag)
	check(camera.position.y > boot.y and camera.position.x > boot.x, "Could not pan up the leg")
	var detail := camera.position
	panel._toggle("CutthroatBoots")
	check(camera.position.is_equal_approx(detail), "Changing boots lost the close-up")
	panel._toggle("CutthroatBoots")
	panel._toggle("Greatsword")
	check(camera.position.is_equal_approx(detail) and view.material != null,
			"Wide weapon framing changed a close-up")
	panel._toggle("Greatsword")
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	for i in 4:
		view.gui_input.emit(wheel)
	check(camera.position.is_equal_approx(start) and view.material == null, "Could not return to the whole outfit")


func check_fitting(panel: Node, path: String) -> void:
	var board = panel.board
	var gear: Gear = panel.gear
	var turntable = panel.preview.model.human
	var live = panel.player.model.human
	var key := InputEventKey.new()
	key.keycode = KEY_SHIFT
	for item in ["Dagger", "SecondDagger", "Cape"]:
		panel._toggle(item)
	var original := gear.worn
	var on_disk := FileAccess.get_file_as_bytes(path)
	for style: String in Gear.SETS:
		var pieces: Array = Gear.SETS[style]
		var expected := original & (Gear.WEAPONS | Gear.ITEMS.Cape)
		for piece: String in pieces:
			expected |= Gear.ITEMS[piece]
		board._inspect(pieces[2])
		key.pressed = true
		board._input(key)
		check(turntable.equipment == expected and not board.details.visible, "Preview failed for " + style)
		check(board.get_node(pieces[4]).previewed and board._heading.text.contains("Preview"),
				"Matching items missing from trial")
		board._dismiss(pieces[2])
		board._inspect("Robes")
		check(turntable.equipment == expected, "Pointer changed the pinned set")
		check(live.equipment == original and gear.worn == original and FileAccess.get_file_as_bytes(path) == on_disk,
				"Preview changed real equipment or save")
		key.pressed = false
		board._input(key)
		check(turntable.equipment == original and not board._heading.text.contains("Preview")
				and not board.get_node(pieces[4]).previewed, "Preview stuck after release")
	key.pressed = true
	board._inspect("Cutthroat")
	board._input(key)
	board.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	check(turntable.equipment == original, "Focus loss left a preview active")
	board._input(key)
	check(turntable.equipment != original, "Could not repeat preview")
	panel._leave_page()
	check(turntable.equipment == original, "Leaving the inventory kept the preview")
	pack_for_test(gear, ["CutthroatHood"])
	board.get_node("CutthroatHood").drop_requested.emit()
	board._inspect("Cutthroat")
	board._input(key)
	check(turntable.equipment == original, "Preview used a dropped hood")
	check(gear.pickup("CutthroatHood", panel.player.position), "Hood pickup")
	for item in ["Cape", "SecondDagger", "Dagger"]:
		panel._toggle(item)


func check_crests(panel: Node) -> void:
	var tile: Control = panel.board.get_node("Cape")
	var plain: Texture2D = tile.icon
	check(maxi(plain.get_width(), plain.get_height()) == 256, "Plain cape icon size")
	panel._toggle("Cape")
	for item: String in RATINGS:
		pack_for_test(panel.gear, [item])
		panel._toggle(item)
		check(tile.icon.resource_path.ends_with("/cloaks/" + item.to_snake_case() + ".png"),
				"Back slot shows the wrong crest for " + item)
		check(maxi(tile.icon.get_width(), tile.icon.get_height()) == 256, "Cloak icon size for " + item)
		panel.board._inspect("Cape")
		var match_found := false
		for label in panel.board.details.find_children("*", "Label", true, false):
			match_found = match_found or label.text == "Matches   " + Gear.item_name(item)
		check(match_found, "Tooltip lost the cloak style for " + item)
	panel._toggle("SteelPlate")
	check(tile.icon == plain, "Removing chest armor should restore the brown cape")
	panel._toggle("Shirt")
	panel._toggle("Pants")
	panel._toggle("Cape")
	check(tile.icon == plain and not tile.equipped, "Stored cape kept its crest")


func check_sets(panel: Node) -> void:
	var gear: Gear = panel.gear
	var player: CharacterBody3D = panel.player
	var totals := {"Shirt": 25, "Cutthroat": 20, "Nightjar": 23, "IronChain": 35, "Brigandine": 40, "IronScale": 45,
			"Oriental": 55, "Celestial": 78, "Infernal": 78, "Death": 78, "IronPlate": 65, "SteelPlate": 75}
	for style in totals:
		pack_for_test(gear, Gear.SETS[style] + ["Robes"])
		var expected: int = Gear.ITEMS.Sword | Gear.ITEMS.Shield
		for item in Gear.SETS[style]:
			if not gear.wearing(item):
				panel._toggle(item)
			expected |= Gear.ITEMS[item]
			var key := Gear.slot(item)
			check(panel.board.get_node(item).position == panel.board.POSITIONS[key], "Slot for " + item)
			for actor in [player.model, panel.preview.model]:
				var node: MeshInstance3D = actor.human.skeleton.get_node(item)
				check(node.visible and node.get_skin_reference() != null, "Missing " + item)
		check(gear.worn == expected and Gear.armor_rating(expected) == totals[style], "Wrong total " + style)
		check(gear.cells.size() <= 7 and gear.relics.size() == 15, "Lost piece in " + style)
		panel.board._inspect(Gear.SETS[style][0])
		var worn_set := false
		for label in panel.board.details.find_children("*", "Label", true, false):
			if label.text.begins_with(Gear.PROFILES[style].name) and label.text.ends_with("5/5 worn"):
				worn_set = true
		check(worn_set, "Missing full set count " + style)
		var loaded := Gear.new(Slots.active)
		check(loaded.worn == expected and loaded.cells == gear.cells, "Set did not persist " + style)
		player.health = 100
		player.take_damage(100)
		check(player.health == totals[style], "Set failed to protect " + style)
		panel._toggle("Robes")
		check(gear.cells.has(Gear.SETS[style][3]) and not gear.worn & Gear.SLOT_MASKS.Pants, "Leg slot occupied")
		for other in Gear.SETS:
			var pants: String = Gear.SETS[other][3]
			check(not gear.toggle(pants), "Robes allowed " + pants)
		check(gear.worn == ((expected & ~Gear.SLOT_MASKS.Pants & ~Gear.SLOT_MASKS.Shirt) | Gear.ITEMS.Robes),
				"Robes removed unrelated gear")
	pack_for_test(gear, ["IronScale", "ChainPants", "OrientalGloves", "Hat"])
	panel._toggle("IronScale")
	panel._toggle("ChainPants")
	panel._toggle("OrientalGloves")
	check(Gear.armor_rating(gear.worn) == 50, "Mixed set did not add ratings")
	panel._toggle("Hat")
	check(Gear.armor_rating(gear.worn) == 43 and not player.model.human.skeleton.get_node("SteelHelm").visible,
			"Cosmetic hat kept helmet protection")
	panel.board.get_node("SteelBoots").drop_requested.emit()
	check(gear.ground.has("SteelBoots") and Gear.armor_rating(gear.worn) == 36, "Boot drop")
	check(gear.pickup("SteelBoots", player.position), "Boot pickup")
	check(not Gear.valid_loadout(Gear.ITEMS.IronPants | Gear.ITEMS.ChainPants), "Two pairs of pants")
	check(not Gear.valid_loadout(Gear.ITEMS.Hat | Gear.ITEMS.SteelHelm), "Hat and helmet")


func check_upgrade(path: String) -> void:
	# Populate every column of the old 16 × 16 bag, including the column
	# used for each new set when starting with an empty bag.
	var old := {}
	var x := 0
	for style in ["Shirt", "IronChain", "IronScale", "Oriental", "IronPlate", "SteelPlate"]:
		var y := 0
		for item in Gear.SETS[style]:
			old[item] = [x, y]
			y += Gear.footprint(item).y
		x += 2
	old.Robes = [12, 0]
	old.Torch = [14, 0]
	old.Hat = [14, 14]
	check(Slots.write_json(path, {"cells": old, "Sword": "worn", "Shield": [-2, 1]}) == OK, "Save pack")
	var gear := Gear.new(Slots.active)
	for item in old:
		var point := Vector2i(old[item][0], old[item][1])
		if Rect2i(Vector2i.ZERO, Gear.GRID).encloses(Rect2i(point, Gear.footprint(item))):
			check(gear.cells.get(item) == point, "Moved legal old item " + item)
		else:
			check(gear.stored(item) or gear.cells.has(item), "Lost overflow " + item)
	for piece in gear.cells:
		check(gear.fits(piece, gear.cells[piece]), "Overlapping migration")
	check(gear.worn == Gear.ITEMS.Sword and gear.ground.has("Shield"), "Lost a weapon during upgrade")
	for spec in [["Brigandine", 16, "Medium", 40], ["Cutthroat", 18, "Light", 20]]:
		pack_for_test(gear, Gear.SETS[spec[0]])
		for item in Gear.SETS[spec[0]]:
			check(gear.fits(item, gear.cells[item]), "Missing space for " + item)
			check(gear.toggle(item), "Could not put on " + item)
			check(Gear.ARMOR[item].tier == spec[2], "Wrong weight for " + item)
		check(Gear.armor_rating(gear.worn) == spec[3], "Wrong protection on upgrade")
		check(Gear.new(Slots.active).worn == gear.worn, "Upgraded set did not round-trip")
		for item in Gear.SETS[spec[0]]:
			check(gear.toggle(item), "Could not take off " + item)
		check(Gear.armor_rating(gear.worn) == 0 and gear.worn == Gear.ITEMS.Sword, "Stale protection")


func pack_for_test(gear: Gear, items: Array) -> void:
	for packed in gear.cells.keys():
		check(gear.transfer(packed), "Store " + packed)
	for item in items:
		if gear.stored(item):
			check(gear.transfer(item), "Withdraw " + item)
