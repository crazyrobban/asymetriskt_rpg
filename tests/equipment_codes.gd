extends SceneTree
## The names in inventory.json can outlive a network representation.

const Gear := preload("res://inventory/gear.gd")
const Slots := preload("res://characters/slots.gd")
var saves := DirAccess.create_temp("gear-codes")
var failed := false


func check(ok: bool, message: String) -> void:
	if not ok and not failed:
		failed = true
		push_error(message)


func _initialize() -> void:
	var all := 0
	var seen := {}
	var count := 0
	for name in Gear.ITEMS:
		var id: int = Gear.ITEMS[name]
		check(id > 0 and not seen.has(id) and Gear.BY_ID[id] == name, "Duplicate code for " + name)
		seen[id] = true
		all |= id
		for other in Gear.ITEMS:
			if other != name:
				check(not Gear.equipped(id, Gear.ITEMS[other]), "Alias %s and %s" % [name, other])
		if not Gear.can_dye(name):
			continue
		var place := Gear.slot(name)
		check(Gear.valid_loadout(id) and Gear.garment(id, place) == name, "Bad slot for " + name)
		for other in Gear.ITEMS:
			if other == name or not Gear.can_dye(other):
				continue
			var pair: int = id | Gear.ITEMS[other] | Gear.ITEMS.Dagger | Gear.ITEMS.SecondDagger
			var compatible := place != Gear.slot(other) and not Gear.locked(other, id) \
					and not Gear.locked(name, Gear.ITEMS[other])
			check(Gear.valid_loadout(pair) == compatible, "Bad pair %s and %s" % [name, other])
			if compatible:
				check(Gear.garment(pair, place) == name, "Lost garment from pair")
				check(Gear.main_hand(pair) == Gear.ITEMS.Dagger and Gear.off_hand(pair) == Gear.ITEMS.SecondDagger,
						"Armor occupies a weapon slot")
			count += 1
	check(all == Gear.ALL and not Gear.valid_loadout(-1), "Code outside mask")
	for shift in [Gear.HEAD, Gear.HANDS, Gear.LEGS, Gear.FEET, Gear.CHEST]:
		check(not Gear.valid_loadout(1 << shift), "Partial gear code admitted")
	Slots.directory = saves.get_current_dir()
	check(Slots.create(0, "Iris", "Mage") == OK, "Creation")
	var kit := Gear.new(Slots.active)
	var fitted: Array = Gear.SETS.Cutthroat + ["Cape", "Sword", "Shield"]
	for item in fitted:
		check(kit.toggle(item), "Equip " + item)
	var snapshot := kit.worn
	for item in kit.cells.keys():
		check(kit.transfer(item), "Unable to stow " + item)
	for item: String in Gear.SETS.Brigandine:
		check(kit.transfer(item), "Unable to take " + item)
		check(kit.move_to_bag(item, kit.cells[item]) and kit.worn == snapshot, "Moving bagged gear changed mask")
		check(kit.drop(item, Vector3.ZERO, 0) and kit.worn == snapshot, "Dropping changed worn gear")
		check(kit.pickup(item, Vector3.ZERO) and kit.worn == snapshot, "Recovering changed worn gear")
	var loaded := Gear.new(Slots.active)
	check(loaded.worn == snapshot and loaded.cells == kit.cells, "Set failed to round-trip")
	for item in Gear.ITEMS:
		check(loaded.wearing(item) == (item in fitted), "Wrong item after loading " + item)
	if not failed:
		print("PASS: %d item codes, %d ordered garment pairs and mixed-kit persistence" % [seen.size(), count])
	quit(1 if failed else 0)
