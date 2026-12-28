extends SceneTree

const Skills := preload("res://characters/skill_slots.gd")
const Nameplates := preload("res://multiplayer/nameplates.gd")
const Slots := preload("res://characters/slots.gd")
var saves := DirAccess.create_temp("hud")
var failed := false


func _initialize() -> void:
	run.call_deferred()
	create_timer(15.0).timeout.connect(func(): quit(1))


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func tap(key: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.keycode = key
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await process_frame
	await process_frame


func check_party_labels() -> void:
	var bounds := Rect2(8, 8, 1264, 704)
	var occupied: Array[Rect2] = [Rect2(20, 20, 292, 226)]
	check(not Nameplates.place(Vector2(160, 140), 135, occupied, bounds).has_area(),
			"Party tag should not cover the roster")
	for i in 3:
		var tag := Nameplates.place(Vector2(1268, 364), 190 - i * 40, occupied, bounds)
		check(tag.has_area() and bounds.encloses(tag), "Party tag clipped by the viewport")
		for other in occupied:
			check(not other.intersects(tag), "Names overlap when teammates line up")
		occupied.append(tag)


func run() -> void:
	check_party_labels()
	Slots.directory = saves.get_current_dir()
	check(Slots.create(0, "Eirik", "Warrior") == OK, "Warrior slot")
	if "--capture" in OS.get_cmdline_user_args():
		await capture()
		await preload("res://tests/audio_cleanup.gd").drain(self)
		quit(1 if failed else 0)
		return
	check(Slots.create(1, "The Wayfarer", "Mage") == OK, "Mage slot")
	for slot in [0, 1]:
		check(Slots.select(slot), "Choose saved character")
		change_scene_to_file("res://levels/test_level.tscn")
		await scene_changed
		await process_frame
		await process_frame
		var player: CharacterBody3D = current_scene.player
		var hud: Control = player.hud
		check(hud.visible and hud.nickname == Slots.active.name and hud.role == Slots.active.base_class,
			"HUD should follow the selected slot")
		check(hud.values == Vector4i(100, 100, 100, 0) and hud.limits == Vector4i(100, 100, 100, 100),
			"Initial resources, including full stamina")
		check(hud.weapon_action.is_empty(), "Unarmed shortcut should be disabled")
		var keys: Control = hud.hotbar
		check(keys.ids == PackedStringArray([Skills.SWEEP, Skills.TRAUMA])
				and keys.hints == PackedStringArray(["Equip weapon", "Equip dagger"]), "Unarmed hotbar")
		player.take_damage(18)
		player.stamina.spend(30)
		player.mana = 63
		player.gain_xp(121)
		await process_frame
		await process_frame
		check(hud.level == 2 and hud.values == Vector4i(82, 70, 63, 21) and hud.limits.w == 150, "Resource changes")
		await tap(KEY_V)
		check(hud.walking, "Walk hint")
		Input.action_press("sprint")
		await process_frame
		await process_frame
		check(hud.running and not hud.walking, "Run overrides walk")
		Input.action_release("sprint")
		await tap(KEY_I)
		check(not hud.visible and current_scene.inventory.get_node("Screen").visible, "Inventory hides HUD")
		current_scene.inventory._toggle("Sword")
		current_scene.inventory._toggle("Shield")
		await tap(KEY_I)
		await physics_frame
		await physics_frame
		await process_frame
		check(hud.visible and hud.weapon_action == "Sheathe" and hud.walking, "Resume equipped")
		check(hud._weapon == "Sword" and hud._offhand == "Shield" and hud._durability == 100,
				"Weapon and shield condition")
		check(keys.available == [true, false] and keys.hints[1] == "Equip dagger", "Skill readiness")
		Input.action_press("block")
		await process_frame
		await process_frame
		check(keys.hints[0] == "Lower guard" and not keys.available[0], "Guard restricts Sweep")
		player.take_damage(10)
		Input.action_release("block")
		await process_frame
		await process_frame
		check(hud._durability == 99 and keys.available[0], "Live shield wear and guard release")
		await tap(KEY_H)
		check(hud.weapon_action == "Draw" and keys.hints[0] == "H to draw", "Sheathing changes the hints")
		await tap(KEY_ESCAPE)
		check(not hud.visible, "Menu hides HUD")
		await tap(KEY_ESCAPE)
		await create_timer(0.35).timeout
		check(hud.visible, "Resume restores HUD")
	if not failed:
		print("PASS: character HUD, resource changes, walk, run, equipment and menu visibility")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit(1 if failed else 0)


func capture() -> void:
	var level: Node = load("res://levels/world/valley.tscn").instantiate()
	level.world_seed = 681
	change_scene_to_node(level)
	await scene_changed
	for item in ["Shirt", "Pants", "Gloves", "Shoes", "Cape", "Sword"]:
		level.inventory._toggle(item)
	level.player.gain_xp(90)
	level.player.gain_xp(50)
	level.player.take_damage(24)
	level.player.stamina.spend(30)
	for i in 24:
		await process_frame
	RenderingServer.force_draw()
	check(root.get_texture().get_image().save_png("res://docs/screenshots/player-hud.png") == OK, "HUD capture")
