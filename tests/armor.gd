extends SceneTree

const Gear := preload("res://inventory/gear.gd")
const Slots := preload("res://characters/slots.gd")
const RATINGS := {
	"Robes": 10, "Shirt": 15, "IronChain": 20, "IronScale": 25,
	"Oriental": 30, "IronPlate": 35, "SteelPlate": 40,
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
	check(Slots.write_json(path, {"Shirt": "worn", "Pants": "worn"}) == OK, "Legacy save")
	change_scene_to_file("res://levels/block_practice.tscn")
	await scene_changed
	var panel: Node = current_scene.inventory
	var player: CharacterBody3D = panel.player
	var gear: Gear = panel.gear
	check(Gear.armor_rating(gear.worn) == 15 and gear.cells.size() == Gear.ITEMS.size() - 2,
			"Legacy shirt should be leather")
	panel.open()
	panel._toggle("Sword")
	panel._toggle("Shield")
	for item in RATINGS:
		panel.board.get_node(item).activated.emit()
		var tier := "Light" if RATINGS[item] <= 15 else ("Medium" if RATINGS[item] <= 25 else "Heavy")
		check(Gear.ARMOR[item].tier == tier, "Wrong tier for " + item)
		check(gear.worn == (Gear.ITEMS[item] | Gear.ITEMS.Sword | Gear.ITEMS.Shield), "Bad swap " + item)
		check(panel.board.get_node(item).position == panel.board.POSITIONS.Shirt, "Wrong slot " + item)
		for actor in [player.model, panel.preview.model]:
			var rig = actor.human
			check(not rig._body.visible and rig._shirt.visible, "Missing fitted shirt")
			if item == "Shirt":
				check(not is_instance_valid(rig.armor) and rig._shirt.material_override == null, "Old shell")
			else:
				check(rig.armor.name == item and rig.armor.visible and rig.armor.skin == rig._shirt.skin \
						and rig.armor.get_skin_reference() != null,
						"Missing fitted armor for " + item)
		var loaded := Gear.new(Slots.active)
		check(loaded.worn == gear.worn and loaded.cells == gear.cells, "Save changed " + item)
		check(gear.cells.size() == Gear.ITEMS.size() - 3, "Lost gear swapping " + item)
		check(gear.cells.has("Pants"), "Pants were lost")
		if item == "Robes":
			check(not gear.toggle("Pants") and not loaded.toggle("Pants"), "Robes allowed pants")
			var data := {"equipped": false, "item": "Pants"}
			check(not panel.board._can_drop_data(panel.board.POSITIONS.Pants + Vector2.ONE, data),
					"Drag target should be disabled")
			check(panel.board._legs_label.text == "Locked", "Missing lock label")
		else:
			check(panel.board._legs_label.text == "Pants", "Lock survived armor swap")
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
	check(gear.ground.has("SteelPlate") and not is_instance_valid(player.model.human.armor), "Drop failed")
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
	if not failed:
		print("PASS: seven armor ratings, combat feedback, previews, swaps, robe lock, drops and reload")
	quit(1 if failed else 0)
