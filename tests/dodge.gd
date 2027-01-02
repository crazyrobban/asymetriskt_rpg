extends SceneTree
## Exercise real A/D bindings, local combat and per-slot perk data.

const Dodge := preload("res://player/dodge.gd")
const Stamina := preload("res://player/stamina.gd")
const Slots := preload("res://characters/slots.gd")
const ROLES := ["Warrior", "Rogue", "Mage", "Mage"]
const KINDS := [Dodge.Kind.HOP, Dodge.Kind.ROLL, Dodge.Kind.STEP, Dodge.Kind.BLINK]
var saves := DirAccess.create_temp("dodge")
var failed := false


func _initialize() -> void:
	run.call_deferred()
	create_timer(90.0).timeout.connect(func(): quit(1))


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func key(code: Key, down: bool, echo := false) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	event.echo = echo
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func tap(code: Key) -> void:
	key(code, true)
	key(code, false)


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func run() -> void:
	Slots.directory = saves.get_current_dir()
	var first := Stamina.new()
	var other := Stamina.new()
	check(first.spend(100.0) and not first.spend(1.0) and not first.spend(-1.0), "Invalid spending")
	check(first.current == 0 and other.current == 100, "Stamina leaked between players")
	first.advance(1.5)
	check(first.current == 10.0, "Incorrect recovery after rest")
	first.advance(10.0)
	check(first.current == 100.0, "Recovery exceeded maximum")
	for i in ROLES.size():
		check(Slots.create(i, ROLES[i], ROLES[i]) == OK, "Creation")
		if i != 2:
			check(Slots.write_json(Slots.slot_path(i).path_join("perks.json"),
					{"unlocked": ["teleport_dodge"]}) == OK, "Cannot write perk fixture")
		check(Slots.select(i), "Selection")
		change_scene_to_file("res://levels/test_level.tscn")
		await scene_changed
		await frames(5)
		await exercise(current_scene.player, KINDS[i])
	check(Slots.select(2) and not Slots.active.get("teleport_dodge", false), "Perk leaked across slots")
	change_scene_to_file("res://levels/block_practice.tscn")
	await scene_changed
	await frames(5)
	await impact()
	await preload("res://tests/audio_cleanup.gd").drain(self)
	if not failed:
		print("PASS: class dodges, double taps, stamina, unlocks, evasion, camera direction and wall collision")
	quit(1 if failed else 0)


func exercise(player: CharacterBody3D, kind: int) -> void:
	tap(KEY_A)
	await frames(19)
	tap(KEY_A)
	tap(KEY_D)
	key(KEY_D, true, true)
	key(KEY_D, false)
	await frames(18)
	check(not player.dodge.active and player.stamina.current == 100, "Slow, opposite or repeat triggered dodge")
	tap(KEY_A)
	player.set_controls_enabled(false)
	tap(KEY_D)
	tap(KEY_D)
	player.set_controls_enabled(true)
	tap(KEY_A)
	await frames(18)
	check(player.stamina.current == 100, "Buffered dodge across menu")
	key(KEY_D, true)
	await frames(3)
	key(KEY_D, true, true)
	await frames(6)
	key(KEY_D, false)
	await frames(18)
	check(player.stamina.current == 100, "Holding a movement key triggered a dodge")
	for action in ["block", "attack", "jump"]:
		if action == "jump" and kind != Dodge.Kind.ROLL:
			continue
		Input.action_press(action)
		await frames(4)
		tap(KEY_D)
		tap(KEY_D)
		await frames(4)
		var cost := 30 if action == "jump" else (4 if action == "attack" else 0)
		check(player.stamina.current == 100 - cost and not player.dodge.active, "Dodged during " + action)
		Input.action_release(action)
		await frames(160 if action == "jump" else 90)
	for code in [KEY_A, KEY_D, KEY_A, KEY_D]:
		var side := -1 if code == KEY_A else 1
		var start: Vector3 = player.position
		player.orbit.rotation.y = side * PI / 2.0
		var amount: float = player.stamina.current
		tap(code)
		await frames(5)
		tap(code)
		await frames(5)
		if amount < Dodge.COST:
			check(not player.dodge.active and player.stamina.current == amount, "Insufficient stamina")
			break
		check(player.dodge.move == side * kind, "Wrong move for " + player.model.base_class)
		player.orbit.rotation.y = 0.0
		check(player.dodge.evading and player.stamina.current == amount - Dodge.COST, "Incorrect spend")
		player.take_damage(5)
		check(player.health == 100, "Hit mid dodge")
		Input.action_press("attack")
		await frames(4)
		Input.action_release("attack")
		check(player.attack.progress == 1.0, "Attacked while dodging")
		match kind:
			Dodge.Kind.HOP: check(player.model.position.y > 0.14, "No hop")
			Dodge.Kind.ROLL: check(absf(player.model.rig.rotation.z) > 0.2, "No roll")
			Dodge.Kind.STEP: check(player.model.position.y < -0.07, "No step")
			Dodge.Kind.BLINK: check(not player.model.rig.visible, "Mage did not vanish")
		await frames(31)
		check(not player.dodge.active and player.model.rig.visible, "Dodge never ended")
		check(player.position.distance_to(start + Vector3.FORWARD * Dodge.DISTANCE[kind]) < 0.04,
				"Unexpected travel %s for %s" % [player.position - start, kind])
		check(player.stamina.current == amount - Dodge.COST, "Charged more than once")
	check(player.stamina.current == 10, "Expected three dodges")
	await frames(355)
	check(player.stamina.current == 100, "No recovery")
	# Repeat with equipment to exercise the moving grip and cloak during the roll.
	for item in ["Sword", "Cape"]:
		current_scene.inventory.board.get_node(item).activated.emit()
	var wall := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.1, 3.0, 5.0)
	collider.shape = box
	wall.add_child(collider)
	current_scene.add_child(wall)
	wall.position = player.position + Vector3(1, 1, 0)
	player.orbit.rotation.y = 0
	await frames(3)
	var before: Vector3 = player.position
	tap(KEY_D)
	tap(KEY_D)
	await frames(42)
	check(player.model.human.weapon.visible and player.model.human.cloak != null, "Lost equipment")
	check(player.position.x - before.x < 0.65 and player.position.x > before.x, "Crossed wall")


func impact() -> void:
	var enemy: CharacterBody3D = current_scene.raider
	var player: CharacterBody3D = current_scene.player
	enemy.position = Vector3.FORWARD
	enemy.rotation.y = PI
	enemy.state = enemy.State.SWING
	enemy.elapsed = enemy.windup - 0.1
	tap(KEY_D)
	tap(KEY_D)
	await frames(10)
	check(player.health == 100 and current_scene.result.text == "Dodged", "Raider did not miss")
	await frames(24)
	player.take_damage(5)
	check(player.health == 95, "Invulnerability outlasted the dodge")
