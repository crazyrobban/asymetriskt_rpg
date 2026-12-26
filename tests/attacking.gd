extends SceneTree
## Use a stationary raider for repeatable contact, timing and miss checks at 60 Hz.

const Slots := preload("res://characters/slots.gd")
var saves := DirAccess.create_temp("punches")
var failed := false


func _initialize() -> void:
	run.call_deferred()
	create_timer(30.0).timeout.connect(func(): quit(1))


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error("%s: %s" % [Slots.active.name, message])
		failed = true


func frames(count: int) -> void:
	for i in count:
		await physics_frame


func mouse(down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func click() -> void:
	mouse(true)
	await frames(2)
	mouse(false)


func run() -> void:
	Slots.directory = saves.get_current_dir()
	for i in Slots.CLASSES.size():
		var role: String = Slots.CLASSES[i]
		if Slots.create(i, role, role) != OK:
			quit(1)
			return
		change_scene_to_file("res://menu/main_menu.tscn")
		await scene_changed
		current_scene.get_node("Actions/Practice").pressed.emit()
		await scene_changed
		var enemy: CharacterBody3D = current_scene.raider
		enemy.set_physics_process(false)
		enemy.position = Vector3(0, 0, -1.25)
		await frames(5)
		await check_punch(current_scene.player, enemy, role)
		await check_misses(current_scene.player, enemy)
	await check_live_encounter()
	if not failed:
		print("PASS: class punches, cooldowns, guard, contact, misses and raider defeat")
	quit(1 if failed else 0)


func check_punch(player: CharacterBody3D, enemy: CharacterBody3D, role: String) -> void:
	var arm: Node3D = player.model.left_arm if role == "Mage" else player.model.right_arm
	Input.action_press("block")
	await click()
	Input.action_release("block")
	check(player.punch.progress == 1.0, "Blocking should prevent an attack")
	await click()
	check(player.punch.progress < 0.3 and enemy.health == 100, "Damage before contact")
	await frames(2)
	await click()
	await frames(4 if role == "Rogue" else 9)
	check(arm.rotation.x > 1.35, "Punching arm should visibly extend")
	check(enemy.health == 80, "Rapid clicks should produce one hit")
	check(current_scene.get_node("HUD/Cooldown").visible, "Cooldown bar missing")
	await frames(17 if role == "Rogue" else 12)
	# At 27 ticks (0.45 seconds) only the Rogue can attack again.
	mouse(true)
	await frames(50)
	mouse(false)
	var expected := 60 if role == "Rogue" else 80
	check(enemy.health == expected, "Wrong cooldown or repeated attack on hold")
	check(is_zero_approx(arm.rotation.x) and player.punch.progress == 1.0, "Recovery failed")


func check_misses(player: CharacterBody3D, enemy: CharacterBody3D) -> void:
	var before: int = enemy.health
	for destination in [Vector3.BACK, Vector3.RIGHT, Vector3.FORWARD * 2.0]:
		enemy.position = destination
		await click()
		await frames(42)
		check(enemy.health == before, "Hit an enemy outside forward reach")
	enemy.position = Vector3.FORWARD * 1.2
	await click()
	enemy.position = Vector3.FORWARD * 3.0
	await frames(42)
	check(enemy.health == before, "Enemy moved away before contact")
	enemy.position = Vector3.FORWARD * 1.2
	enemy.health = 20
	await click()
	await frames(42)
	check(enemy.health == 0 and not enemy.visible and enemy.get_node("Collision").disabled,
		"Defeated enemy should leave combat")
	check(current_scene.result.visible and player.health == 100, "Missing victory feedback")


func check_live_encounter() -> void:
	change_scene_to_file("res://levels/block_practice.tscn")
	await scene_changed
	var player: CharacterBody3D = current_scene.player
	var enemy: CharacterBody3D = current_scene.raider
	player.position = enemy.position + Vector3.BACK * 4.0
	await frames(75)
	for i in 5:
		await click()
		await frames(40)
		check(enemy.health == 100 - 20 * (i + 1), "Live encounter damage mismatch")
	var remaining: int = player.health
	await frames(140)
	check(remaining < 100 and player.health == remaining, "Only a live raider can strike")
