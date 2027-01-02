extends SceneTree
## Use a SubViewport so Godot tracks synthetic drag positions even without a desktop.

const Gear := preload("res://inventory/gear.gd")
const Slots := preload("res://characters/slots.gd")
var saves := DirAccess.create_temp("grid")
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


func drag(tile: Control, target: Vector2) -> void:
	var start := tile.get_global_rect().get_center()
	await mouse(start)
	await mouse(start, MOUSE_BUTTON_LEFT, true)
	await mouse(start + Vector2(14, 11), 0, true)
	await mouse(target, 0, true)
	check(viewport.gui_is_dragging(), "No drag started")
	await mouse(target, MOUSE_BUTTON_LEFT)


func run() -> void:
	Slots.directory = saves.get_current_dir()
	check(Slots.create(0, "Sigrid", "Rogue") == OK, "Could not create test slot")
	var path := Slots.slot_path(0).path_join("inventory.json")
	check(Slots.write_json(path, {"relics": Gear.RELIC_ITEMS}) == OK, "Full catalog fixture")
	change_scene_to_file("res://levels/test_level.tscn")
	await scene_changed
	await physics_frame
	var panel: Node = current_scene.inventory
	viewport.size = Vector2i(1280, 720)
	viewport.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child(viewport)
	panel.reparent(viewport)
	viewport.notify_mouse_entered()
	panel.open()
	await process_frame
	var gear: Gear = panel.gear
	var board: Control = panel.board
	var hat: Control = board.get_node("Hat")
	var sword: Control = board.get_node("Sword")
	check(Gear.GRID == Vector2i(9, 8), "Backpack dimensions")
	# Inspect the entire collection through the real, limited grid.
	for item in gear.cells.keys():
		check(gear.transfer(item), "Could not store " + item)
	for item in Gear.ITEMS:
		check(gear.transfer(item), "Could not fetch " + item)
		board.refresh()
		var expected := Vector2i(2, 2) if Gear.slot(item) in ["Hat", "Gloves", "Shoes"] else Vector2i(2, 3)
		if item == "Torch":
			expected = Vector2i(1, 3)
		check(Gear.footprint(item) == expected and gear.fits(item, gear.cells[item]), "Bad fit " + item)
		var tile: Control = board.get_node(item)
		check(tile.icon != null and tile.size == Vector2(expected) * board.CELL, "Missing tile " + item)
		if Gear.ARMOR.has(item) or item == "Hat":
			check(tile.icon.resource_path.ends_with("/" + item.to_snake_case() + ".png"),
					"Missing fitted render for " + item)
			check(maxi(tile.icon.get_width(), tile.icon.get_height()) == 256,
					"Incorrect icon dimensions for " + item)
		check(gear.durability.get(item) == 100, "Starting durability for " + item)
		await mouse(tile.get_global_rect().get_center())
		check(board.details.visible, "Hover did not show stats for " + item)
		var text := ""
		for label in board.details.find_children("*", "Label", true, false):
			text += label.text
		check(text.contains("Durability   100 / 100"), "Missing durability on " + item)
		var rect: Rect2 = board.details.get_global_rect()
		check(Rect2(Vector2.ZERO, viewport.size).encloses(rect) and not tile.get_global_rect().intersects(rect),
				"Inspection panel clipped or hid " + item)
		if Gear.ARMOR.has(item):
			var icons: Array[Node] = board.details.find_children("*", "TextureRect", true, false)
			check(icons.size() == 1 and icons[0].texture == tile.icon and icons[0].size.x >= 100,
					"Missing detail icon for " + item)
			check(text.contains("Total if equipped   %d%%" % Gear.ARMOR[item].rating), "Wrong preview " + item)
			if Gear.SETS.has(Gear.ARMOR[item].style):
				check(text.contains("0/5 worn") and text.contains("Hold Shift"), "Missing set on " + item)
				check(rect.end.x <= board.get_global_rect().end.x, "Tooltip covered the portrait for " + item)
		var bit: int = Gear.ITEMS[item]
		if bit & (Gear.PRIMARY | Gear.ITEMS.SecondDagger):
			check_weapon(item, text)
		else:
			check(not text.contains("Base damage"), "Unexpected damage on " + item)
		await mouse(Vector2(815, 500))
		check(gear.transfer(item), "Return to chest " + item)
	for item in ["Sword", "Mace", "Dagger", "Brigandine", "Hat", "CutthroatBoots"]:
		check(gear.transfer(item), "Drag fixture " + item)
	board.refresh()
	await mouse(Vector2(815, 500))
	check(not board.details.visible, "Stats did not close on exit")
	# Hold a set while crossing another item to reach the turntable.
	await mouse(board.get_node("CutthroatBoots").get_global_rect().get_center())
	var shift := InputEventKey.new()
	shift.physical_keycode = KEY_SHIFT
	shift.pressed = true
	viewport.push_input(shift, true)
	await mouse(board.get_node("Brigandine").get_global_rect().get_center())
	await mouse(Vector2(1050, 320))
	check(Gear.armor_rating(panel.preview.model.human.equipment) == 20 and not gear.worn,
			"Mouse movement replaced the preview or actually equipped the set")
	shift.pressed = false
	viewport.push_input(shift, true)
	check(not board.details.visible and not panel.preview.model.human.equipment, "Shift release kept a preview")
	var last_cell := Gear.GRID - Gear.footprint("Hat")
	var corner: Vector2 = board.global_position + board.BAG + Vector2(Gear.GRID - Vector2i.ONE) * board.CELL
	await drag(hat, corner)
	check(gear.cells.Hat == last_cell, "Move to last cells failed")
	check(Gear.new(Slots.active).cells == gear.cells, "Bag layout changed on reload")
	await drag(hat, sword.get_global_rect().get_center())
	await drag(hat, board.global_position + board.POSITIONS.Shirt + board.SLOT_SIZE / 2)
	check(gear.cells.Hat == last_cell and gear.worn == 0, "Overlap or wrong slot accepted")
	check(not gear.move_to_bag("Sword", Gear.GRID - Vector2i(1, 2)), "Overhang accepted")
	await drag(hat, board.global_position + board.POSITIONS.Hat + board.SLOT_SIZE / 2)
	check(gear.worn == Gear.ITEMS.Hat and not gear.cells.has("Hat"), "Could not drag to head")
	await drag(hat, corner)
	check(gear.worn == 0 and gear.cells.Hat == last_cell, "Could not drag back to bag")
	await drag(hat, board.global_position + board.DROP.get_center())
	check(gear.ground.has("Hat") and not gear.cells.has("Hat") and not hat.visible, "Drop zone failed")
	check(not gear.move_to_bag("Hat", last_cell), "Moved a dropped item without pickup")
	await mouse(sword.get_global_rect().get_center())
	await mouse(last, MOUSE_BUTTON_LEFT, true)
	await mouse(last, MOUSE_BUTTON_LEFT)
	check(gear.worn == Gear.ITEMS.Sword, "Click did not equip")
	var previous := "Sword"
	for item in ["Mace", "Dagger", "Sword"]:
		var vacated := gear.cells[item]
		await drag(board.get_node(item), board.get_node(previous).get_global_rect().get_center())
		check(gear.worn == Gear.ITEMS[item] and not gear.cells.has(item), "Could not equip " + item)
		check(gear.cells.get(previous) == vacated, "Swap lost " + previous)
		var saved := Gear.new(Slots.active)
		check(saved.cells == gear.cells and saved.worn == gear.worn, "Reload lost " + item)
		previous = item
	await mouse(sword.get_global_rect().get_center())
	await mouse(last, MOUSE_BUTTON_RIGHT, true)
	await mouse(last, MOUSE_BUTTON_RIGHT)
	check(gear.ground.has("Sword") and not gear.worn, "Right-click did not drop")
	# Paired weapons persist, and two-handed swaps must never lose a displaced item.
	check(not gear.toggle("Shield") and not gear.toggle("SecondDagger"), "Orphan off-hand equipment")
	for piece in gear.cells.keys():
		check(gear.transfer(piece), "Store before pairing")
	for piece in ["Axe", "Mace", "Dagger", "Shield", "SecondDagger", "Greatsword", "Torch"]:
		check(gear.transfer(piece), "Fetch before pairing")
	for main in ["Axe", "Mace", "Dagger"]:
		var other := "SecondDagger" if main == "Dagger" else "Shield"
		check(gear.toggle(main) and gear.toggle(other), "Pairing failed " + main)
		check(gear.worn == (Gear.ITEMS[main] | Gear.ITEMS[other]), "Lost pair " + main)
		check(Gear.new(Slots.active).worn == gear.worn, "Pair changed on reload")
		check(gear.toggle("Greatsword") and gear.worn == Gear.ITEMS.Greatsword, "Two-hand swap")
		check(gear.cells.has(main) and gear.cells.has(other), "Displaced gear missing")
		check(gear.toggle("Greatsword"), "Return greatsword")
	var kit := Gear.new({})
	for piece in kit.cells.keys():
		check(kit.transfer(piece), "Store before torch test")
	for piece in ["Sword", "Dagger", "Shield", "SecondDagger", "Greatsword", "Torch", "Staff"]:
		check(kit.transfer(piece), "Fetch before torch test")
	check(kit.toggle("Staff") and kit.toggle("Sword") and Gear.off_hand(kit.worn) == Gear.ITEMS.Staff,
			"Cannot pair a staff with a sword")
	check(kit.toggle("Sword") and kit.worn == Gear.ITEMS.Staff, "Staff did not return to main hand")
	check(kit.toggle("Torch") and kit.worn == Gear.ITEMS.Torch and kit.cells.has("Staff"),
			"Torch did not replace the two-handed staff")
	check(kit.toggle("Dagger") and kit.worn == Gear.ITEMS.Dagger | Gear.ITEMS.Torch,
			"Torch did not pair with a dagger")
	check(kit.toggle("SecondDagger") and kit.worn == Gear.ITEMS.Dagger | Gear.ITEMS.SecondDagger
			and kit.cells.has("Torch"), "Off-hand dagger did not replace the torch")
	check(kit.toggle("Torch") and kit.cells.has("SecondDagger"), "Torch did not replace the off-hand dagger")
	check(kit.toggle("Greatsword") and kit.worn == Gear.ITEMS.Greatsword
			and kit.cells.has("Torch") and kit.cells.has("Dagger"), "Two-handed swap lost torch or dagger")
	check(kit.toggle("Sword") and kit.toggle("Shield") and kit.toggle("Torch")
			and kit.worn == Gear.ITEMS.Sword | Gear.ITEMS.Torch and kit.cells.has("Shield"),
			"Torch did not replace the shield")
	check(kit.toggle("Shield") and kit.cells.has("Torch"), "Shield did not replace the torch")
	check(gear.toggle("Torch") and gear.toggle("Axe"), "Could not equip torch and axe")
	board.refresh()
	board.highlight_slot("Shield")
	check(board.get_node("Shield").suggested, "Shield swap was not suggested while holding a torch")
	var saved_torch := Gear.new(Slots.active)
	check(saved_torch.worn == gear.worn and saved_torch.off_hand(saved_torch.worn) == Gear.ITEMS.Torch,
			"Torch equipment did not persist")
	check(gear.drop("Torch", Vector3.ZERO, 0) and not gear.worn & Gear.ITEMS.Torch,
			"Dropping torch did not unequip it")
	check(gear.pickup("Torch", Vector3.ZERO) and gear.cells.has("Torch"),
			"Dropped torch could not be collected")
	check(Slots.write_json(path, {"Cape": "worn", "Hat": [1.0, 0.0]}) == OK, "Legacy fixture failed")
	var legacy := Gear.new(Slots.active)
	check(legacy.cells.size() == Gear.STARTER_COUNT - 2 and legacy.worn == Gear.ITEMS.Cape and legacy.ground.has("Hat"),
			"Legacy inventory lost ownership")
	check(Slots.write_json(path, {"Sword": "worn", "Mace": "worn", "Dagger": "worn"}) == OK,
			"Could not write duplicate weapon fixture")
	var repaired := Gear.new(Slots.active)
	check(repaired.worn == Gear.ITEMS.Sword and repaired.cells.has("Mace") and repaired.cells.has("Dagger"),
			"Conflicting weapon flags lost gear or equipped multiple weapons")
	check_durability(path)
	if not failed:
		print("PASS: icons, weapon damage, durability, drag placement, equipment, drops and legacy saves")
	quit(1 if failed else 0)


func check_weapon(item: String, text: String) -> void:
	var stats: Dictionary = Gear.WEAPON_DAMAGE[Gear.ITEMS[item]]
	var cost := preload("res://player/melee.gd").stamina_cost(Gear.ITEMS[item])
	check(text.contains("%d stamina" % cost), item + " shows the wrong stamina cost")
	var total := 0
	for kind in ["piercing", "slashing", "blunt"]:
		var points: int = stats[kind]
		check(points >= 0 and text.contains("%s %d" % [kind.capitalize(), points]), item + " " + kind)
		total += points
	var expected := 10
	if item in ["Dagger", "SecondDagger"]:
		expected = 15
		check(stats.piercing > stats.slashing and stats.slashing > 0 and stats.blunt == 0,
				"Daggers should have mostly piercing damage and some slashing")
	elif item == "Mace":
		expected = 12
	elif item == "FireboltStaff":
		check(text.contains("24 fire damage") and text.contains("15 mana") and text.contains("32 m")
				and text.contains("Left click to cast"), "Staff tooltip missing spell stats")
	check(total == expected and text.contains("Base damage   %d" % total) and text.contains("6 cells"),
			"Wrong damage or size for " + item)
	var cooldowns := {"Sword": "0.70 s", "Mace": "0.96 s", "Dagger": "0.53 s", "SecondDagger": "0.53 s"}
	if cooldowns.has(item):
		check(text.contains(cooldowns[item]), "Wrong cooldown for " + item)


func check_durability(path: String) -> void:
	for values in [[60, 120, 100, 100], [30, 90, 50, 75], [0, 0, 0, 0]]:
		var saved := {"RoundShield": values[0], "Shield": values[1]}
		check(Slots.write_json(path, {"durability": saved}) == OK, "Legacy shield fixture")
		var gear := Gear.new(Slots.active)
		check(gear.durability.RoundShield == values[2] and gear.durability.Shield == values[3],
				"Old shield wear did not convert to 100 points")
		check(gear.durability.Sword == 100 and gear.durability.SteelPlate == 100, "Missing defaults")
		gear.durability.Sword = 81
		gear.durability.SteelPlate = 42
		check(gear.toggle("Sword"), "Could not save durability")
		check(Gear.new(Slots.active).durability == gear.durability, "Durability changed on reload")
