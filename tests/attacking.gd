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
		await check_guard(current_scene.player)
		await check_punch(current_scene.player, enemy, role)
		await check_misses(current_scene.player, enemy)
	await check_live_encounter()
	if not failed:
		print("PASS: class punches, cooldowns, guard, contact, misses and raider defeat")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit(1 if failed else 0)


func check_guard(player: CharacterBody3D) -> void:
	var model: Node3D = player.model
	var skeleton: Skeleton3D = model.human.skeleton
	var arms := [model.left_arm, model.right_arm, model.left_forearm, model.right_forearm,
			model.left_hand, model.right_hand]
	var rest := arms.map(func(joint: Node3D): return joint.basis)
	Input.action_press("block")
	await frames(4)
	check(player.is_blocking and model.left_arm.rotation.x > 0.0 and model.left_arm.rotation.x < 1.0,
			"Guard should rise smoothly while protection starts immediately")
	await frames(10)
	for side in ["Left", "Right"]:
		var wrist := skeleton.get_bone_global_pose(skeleton.find_bone(side + "Hand")).origin
		var chin := skeleton.get_bone_global_pose(skeleton.find_bone("Head")).origin
		check(wrist.y > chin.y - 0.08 and wrist.z < chin.z - 0.1, "Fists should protect the face")
	Input.action_release("block")
	await frames(4)
	check(not player.is_blocking and model.right_forearm.rotation.x > 0.2,
			"Release should drop protection before the arms finish lowering")
	await frames(12)
	for i in arms.size():
		check(arms[i].basis.is_equal_approx(rest[i]), "Guard should return to idle")


func check_punch(player: CharacterBody3D, enemy: CharacterBody3D, role: String) -> void:
	var arm: Node3D = player.model.left_arm if role == "Mage" else player.model.right_arm
	var rest := arm.basis
	Input.action_press("block")
	await frames(12)
	await click()
	Input.action_release("block")
	check(player.attack.progress == 1.0, "Blocking should prevent an attack")
	await click()
	check(player.attack.progress < 0.3 and enemy.health == 100, "Damage before contact")
	await frames(2)
	await click()
	await frames(4 if role == "Rogue" else 9)
	check(arm.rotation.x > 1.35, "Punching arm should visibly extend")
	check(enemy.health == 95, "Rapid clicks should produce one hit")
	check(current_scene.get_node("HUD/Cooldown").visible, "Cooldown bar missing")
	await frames(17 if role == "Rogue" else 12)
	# At 27 ticks (0.45 seconds) only the Rogue can attack again.
	mouse(true)
	await frames(50)
	mouse(false)
	var expected := 90 if role == "Rogue" else 95
	check(enemy.health == expected, "Wrong cooldown or repeated attack on hold")
	check(arm.basis.is_equal_approx(rest) and player.attack.progress == 1.0, "Recovery failed")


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
	enemy.health = 5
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
	enemy.health = 25
	for i in 5:
		await click()
		await frames(40)
		check(enemy.health == 25 - 5 * (i + 1), "Live encounter damage mismatch")
	var remaining: int = player.health
	await frames(140)
	check(remaining < 100 and player.health == remaining, "Only a live raider can strike")
