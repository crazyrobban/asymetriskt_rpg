extends SceneTree

const Gear := preload("res://inventory/gear.gd")
const Slots := preload("res://characters/slots.gd")
const G := Gear.ITEMS
var saves := DirAccess.create_temp("shields")
var failed := false


func _initialize() -> void:
	run.call_deferred()
	create_timer(15.0).timeout.connect(func(): quit(1))


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func run() -> void:
	Slots.directory = saves.get_current_dir()
	check(Slots.create(0, "Rook", "Warrior") == OK, "Save slot")
	var path := Slots.slot_path(0).path_join("inventory.json")
	check(Slots.write_json(path, {"Sword": "worn", "Shield": "worn"}) == OK, "Legacy fixture")
	change_scene_to_file("res://levels/block_practice.tscn")
	await scene_changed
	var panel: Node = current_scene.inventory
	var player: CharacterBody3D = panel.player
	var gear: Gear = panel.gear
	check(gear.worn == (G.Sword | G.Shield) and gear.transfer("RoundShield"), "Legacy heater")
	check(gear.transfer("Cape") and gear.transfer("Pants"), "Clear space to try both shields")
	check(gear.durability.RoundShield == 100 and gear.durability.Shield == 100, "Default durability")
	for item in Gear.SHIELD_STATS:
		var bit: int = G[item]
		for partner in [G.Sword, G.Axe, G.Mace]:
			check(Gear.valid_loadout(partner | bit), "Missing shield pairing")
		for invalid in [0, G.Sword | Gear.SHIELDS, G.Greatsword, G.Dagger, G.Staff]:
			check(not Gear.valid_loadout(invalid | bit), "Invalid off-hand pairing")
		panel._toggle(item)
		check(gear.worn == (G.Sword | bit) and player.model.human.off_weapon.visible, "Shield swap")
		var maximum := Gear.MAX_DURABILITY
		player.health = 100
		player.take_damage(10)
		check(player.health == 90 and gear.durability[item] == maximum, "Passive shield armor")
		Input.action_press("block")
		for i in 12:
			await physics_frame
		check(gear.durability[item] == maximum, "Holding block wore shield")
		check(panel.get_node("Prompt").text.contains("%d%%" % Gear.SHIELD_STATS[item].rating), "HUD rating")
		player.attack.progress = 0.1
		player.take_damage(10)
		check(player.health == 80 and gear.durability[item] == maximum, "Interrupted guard")
		player.attack.progress = 1.0
		player.dodge.move = 1
		player.dodge.phase = 0.3
		player.take_damage(100)
		player.dodge.move = 0
		player.take_damage(0)
		check(player.health == 80 and gear.durability[item] == maximum, "Wear on evasion or zero hit")
		player.health = 100
		player.take_damage(100)
		check(player.health == (90 if item == "RoundShield" else 98), "Incorrect shield armor")
		check(Gear.new(Slots.active).durability[item] == maximum - 1, "Wear did not persist")
		player.model.human.sheathed = true
		player.take_damage(10)
		check(player.health == (85 if item == "RoundShield" else 93) and gear.durability[item] == maximum - 1,
				"Stowed shield should leave ordinary guard")
		player.model.human.sheathed = false
		Input.action_release("block")
		var before: int = player.health
		player.take_damage(10)
		check(player.health == before - 10 and gear.durability[item] == maximum - 1, "Release")
		panel.open()
		panel.board._inspect(item)
		var text := ""
		for label in panel.board.details.find_children("*", "Label", true, false):
			text += label.text
		check(text.contains("%d%%" % Gear.SHIELD_STATS[item].rating)
				and text.contains("%d / %d" % [maximum - 1, maximum]), "Tooltip")
		check(panel.board.details.position.y + panel.board.details.size.y <= panel.board.size.y,
				"Tooltip covers controls")
		if "--capture" in OS.get_cmdline_user_args():
			for garment in ["Shirt", "Pants", "Gloves", "Shoes"]:
				panel._toggle(garment)
			panel.board._inspect(item)
			for i in 12:
				await process_frame
			RenderingServer.force_draw()
			root.get_texture().get_image().save_png("res://docs/screenshots/" + item.to_lower() + "-stats.png")
			for garment in ["Shirt", "Pants", "Gloves", "Shoes"]:
				panel._toggle(garment)
		panel.close()
		for i in 4:
			await physics_frame
	check(gear.durability.RoundShield == 99 and gear.durability.Shield == 99, "Swaps reset wear")
	panel.board.get_node("Shield").drop_requested.emit()
	var loaded := Gear.new(Slots.active)
	check(loaded.ground.has("Shield") and loaded.durability.Shield == 99, "Drop lost wear")
	check(gear.pickup("Shield", player.position) and gear.durability.Shield == 99, "Pickup repaired shield")
	panel._toggle("Shield")
	# A raised shield mitigates what gets through the breastplate. Neither
	# carrying the shield nor wearing armor should consume shield durability.
	panel._toggle("SteelPlate")
	player.health = 100
	player.take_damage(100)
	check(player.health == 40 and gear.durability.Shield == 99, "Only body armor applies at rest")
	Input.action_press("block")
	player.health = 100
	player.take_damage(100)
	check(player.health == 99 and gear.durability.Shield == 98, "Steel plate and heater shield")
	panel._toggle("RoundShield")
	player.health = 100
	player.take_damage(100)
	check(player.health == 94 and gear.durability.RoundShield == 98, "Steel plate and round shield")
	Input.action_release("block")
	panel._toggle("Shield")
	panel._toggle("SteelPlate")
	var raider: Node = current_scene.raider
	player.position = raider.position + Vector3(0, 0, 1.3)
	Input.action_press("block")
	var outcome: String = await raider.strike
	check(outcome == "Blocked" and gear.durability.Shield == 97, "Metal guard on a real strike")
	panel._toggle("RoundShield")
	gear.durability.RoundShield = 1
	outcome = await raider.strike
	check(outcome == "-1 HP" and gear.durability.RoundShield == 0, "Last block should still count")
	check(not player.is_blocking and Gear.new(Slots.active).durability.RoundShield == 0, "Broken shield")
	outcome = await raider.strike
	check(outcome == "-10 HP" and gear.durability.RoundShield == 0, "Broken shield still protects")
	Input.action_release("block")
	await physics_frame
	check(panel.get_node("Prompt").text.contains("Shield broken"), "Break warning")
	panel._toggle("RoundShield")
	Input.action_press("block")
	var hp: int = player.health
	player.take_damage(10)
	Input.action_release("block")
	check(player.health == hp - 5, "Removing a broken shield should restore ordinary guard")
	check(Slots.create(1, "Owl", "Mage") == OK and Gear.new(Slots.active).durability.RoundShield == 100,
			"Durability leaked across slots")
	if not failed:
		print("PASS: shield ratings, wear, breakage, real hits, swap, save, drop, pickup and slot isolation")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit(1 if failed else 0)
