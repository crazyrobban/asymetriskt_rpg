extends "res://tests/movement.gd"
## Use the real practice chest, including its paging controls and save boundary.

const Gear := preload("res://inventory/gear.gd")


func run() -> void:
	Slots.directory = saves.get_current_dir()
	check(Slots.create(0, "Runa", "Rogue") == OK, "Could not create slot")
	check(Gear.GRID == Vector2i(9, 8), "Wrong backpack size")
	change_scene_to_file("res://levels/block_practice.tscn")
	await scene_changed
	await frames(5)
	current_scene.imp_timer.stop()
	current_scene.raider.set_physics_process(false)
	var ui: Node = current_scene.inventory
	var gear: Gear = ui.gear
	var stock: Control = ui.stock
	key(KEY_F, true)
	key(KEY_F, false)
	await process_frame
	check(stock.visible and ui.screen.visible and not ui.preview.visible, "F missed the debug chest")
	if not stock.visible:
		quit(1)
		return
	var catalog := {}
	for tab in 3:
		stock._tabs[tab].pressed.emit()
		while true:
			for row in stock._rows:
				if row.visible:
					catalog[stock._items[stock._page * stock.ROWS + stock._rows.find(row)]] = true
			if stock._next.disabled:
				break
			stock._next.pressed.emit()
	check(catalog.size() == Gear.ITEMS.size(), "Missing items in the debug chest")
	stock.select(3)
	while not stock._items.is_empty():
		var count: int = gear.cells.size()
		stock._rows[0].pressed.emit()
		if gear.cells.size() != count - 1:
			check(false, "Store failed")
			break
	stock.select(2)
	stock._rows[0].pressed.emit()
	var rare: String = stock._items[0]
	check(gear.cells.has(rare) and gear.toggle(rare), "Could not borrow or wear rare item")
	check(not Gear.new(Slots.active).owns(rare), "Loan permanently unlocked a relic")
	check(gear.discover(rare, Vector3.ZERO, 63) and rare not in gear.loans,
			"Real loot failed to replace the loan")
	var earned := Gear.new(Slots.active)
	check(earned.wearing(rare) and earned.durability[rare] == 63 and not earned.ground.has(rare),
			"Earned relic did not survive a reload in place")
	var full := false
	for piece in Gear.PACK_ORDER:
		if gear.stored(piece) and not gear.transfer(piece):
			full = true
			var before := gear.cells.duplicate()
			check(not gear.transfer(piece) and gear.cells == before, "Full bag lost an item")
			break
	check(full, "Expected to reach backpack capacity")
	key(KEY_ESCAPE, true)
	key(KEY_ESCAPE, false)
	await process_frame
	check(not stock.visible and not ui.screen.visible, "Chest would not close")
	var old := FileAccess.open(Slots.slot_path(0).path_join("inventory.json"), FileAccess.WRITE)
	old.store_string(JSON.stringify({"cells": {"Sword": [19, 17], "Cape": [8, 8]},
			"Gloves": "worn", "durability": {"Cape": 47}, "relics": ["DeathBoots"]}))
	old.close()
	var restored := Gear.new(Slots.active)
	check(restored.wearing("Gloves") and restored.owns("DeathBoots")
			and restored.durability.Cape == 47 and restored.cells.has("Sword"), "Lost legacy gear")
	for item: String in restored.cells:
		check(restored.fits(item, restored.cells[item]), "Bad migrated placement for " + item)
	check(restored.transfer("Cape"), "Could not store migrated cape")
	var reopened := Gear.new(Slots.active)
	check(reopened.stored("Cape") and reopened.transfer("Cape") and reopened.durability.Cape == 47,
			"Chest contents or condition lost on reload")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	if not failed:
		print("PASS: 9x8 pack, debug chest catalog, loans, full bag and legacy kit")
	quit(1 if failed else 0)
