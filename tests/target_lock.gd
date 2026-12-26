extends SceneTree

const Imp := preload("res://enemies/demon_imp.tscn")
const Gear := preload("res://inventory/gear.gd")
const Blade := preload("res://player/one_handed_blade.gd")
var player: CharacterBody3D
var raider: CharacterBody3D
var lock_on: Control
var failed := false


func _initialize() -> void:
	run.call_deferred()
	create_timer(40.0).timeout.connect(func(): quit(1))


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func tap(key: Key, echo := false) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = true
	event.echo = echo
	root.push_input(event)
	event.pressed = false
	root.push_input(event)


func release_lock() -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_MIDDLE
	event.pressed = true
	root.push_input(event)
	event.pressed = false
	root.push_input(event)


func distance() -> float:
	return player.position.distance_to(raider.position)


func facing() -> bool:
	var to_enemy := player.position.direction_to(raider.position)
	return -player.model.global_basis.z.dot(to_enemy) > 0.999 \
			and -player.orbit.global_basis.z.dot(to_enemy) > 0.999


func run() -> void:
	change_scene_to_file("res://levels/block_practice.tscn")
	await scene_changed
	player = current_scene.player
	raider = current_scene.raider
	lock_on = player.target_lock
	raider.target = null
	raider.position = Vector3(2, 0, -4)
	raider.rotation.y = PI
	await frames(8)
	player.set_controls_enabled(false)
	tap(KEY_TAB)
	check(not lock_on.target, "Menu selected an enemy")
	player.set_controls_enabled(true)
	tap(KEY_TAB)
	await frames(30)
	check(lock_on.target == raider and lock_on.visible and facing(), "Failed to acquire and face raider")
	var centre := root.get_visible_rect().get_center()
	check(absf(lock_on.position.x - centre.x) < 15, "Camera did not center the target")
	var mouse := InputEventMouseMotion.new()
	mouse.screen_relative = Vector2(220, -200)
	var yaw: float = player.orbit.rotation.y
	var pitch: float = player.shoulder.rotation.x
	root.push_input(mouse)
	check(player.orbit.rotation.y == yaw and player.shoulder.rotation.x == pitch, "Mouse broke camera lock")
	raider.position = Vector3(-2, 0, -4)
	await frames(5)
	check(facing(), "Camera lost moving target")
	var start := player.position
	var radius := distance()
	Input.action_press("move_right")
	await frames(120)
	check(distance() > radius - 0.02 and distance() < radius + 0.02 and facing(), "D drifted off circle")
	check(player.position.distance_to(start) > 5.0, "Did not circle")
	Input.action_release("move_right")
	await frames(15)
	Input.action_press("move_left")
	await frames(120)
	Input.action_release("move_left")
	await frames(15)
	check(player.position.distance_to(start) < 0.03 and facing(), "A did not reverse the orbit")
	Input.action_press("move_forward")
	await frames(30)
	Input.action_release("move_forward")
	await frames(15)
	check(distance() < radius - 1.5 and facing(), "W failed to approach")
	Input.action_press("move_back")
	await frames(30)
	Input.action_release("move_back")
	await frames(15)
	check(player.position.distance_to(start) < 0.03 and facing(), "S failed to retreat")
	var right: Vector3 = player.orbit.global_basis.x
	tap(KEY_D)
	tap(KEY_D)
	await frames(35)
	check(player.position.distance_to(start + right * 1.65) < 0.05 and facing(), "Target-relative dodge")
	player.position = Vector3.ZERO
	raider.position = Vector3(0, 0, -4)
	player.model.human.wear(Gear.ITEMS.Sword)
	await frames(24)
	var imp := Imp.instantiate()
	imp.position = Vector3(1.7, 0, -2.4)
	imp.rotation.y = PI
	current_scene.get_node("Imps").add_child(imp)
	await frames(10)
	check(current_scene.get_node("HUD/EnemyHP").text.begins_with("Raider"), "Nearer imp stole HP bar")
	if "--capture" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://docs/screenshots/target-lock.png")
	tap(KEY_TAB)
	await frames(30)
	check(lock_on.target == imp and current_scene.get_node("HUD/EnemyHP").text.begins_with("Demon Imp"),
			"Tab did not cycle the marker and health bar")
	tap(KEY_TAB, true)
	check(lock_on.target == imp, "Held Tab cycled again")
	tap(KEY_TAB)
	check(lock_on.target == raider, "Cycle did not wrap")
	release_lock()
	check(not lock_on.target and not lock_on.visible, "Middle click did not release")
	tap(KEY_TAB)
	check(lock_on.target == imp, "First lock should prefer the nearer on-screen enemy")
	imp.queue_free()
	await frames(4)
	check(not is_instance_valid(lock_on.target) and not lock_on.visible, "Freed enemy kept lock")
	check(current_scene.get_node("HUD/EnemyHP").text.begins_with("Raider"), "HUD kept the freed imp")
	raider.position = Vector3.FORWARD * 15
	tap(KEY_TAB)
	check(not lock_on.target, "Acquired distant enemy")
	raider.position = Vector3.FORWARD * 12
	tap(KEY_TAB)
	raider.position = Vector3.FORWARD * 16
	await frames(3)
	check(lock_on.target == raider, "Lock flickered at acquisition boundary")
	raider.position = Vector3.FORWARD * 19
	await frames(3)
	check(not lock_on.target, "Distant target stayed locked")
	raider.position = Vector3(1.3, 0, 0)
	tap(KEY_TAB)
	await frames(30)
	for action in ["move_left", "move_right", "move_forward", "move_back"]:
		var hp: int = raider.health
		Input.action_press(action)
		Input.action_press("attack")
		await frames(3)
		Input.action_release("attack")
		Input.action_release(action)
		var axis := {"move_left": Vector2.LEFT, "move_right": Vector2.RIGHT,
				"move_forward": Vector2.UP, "move_back": Vector2.DOWN}
		check(player.attack.move == Blade.select_move(axis[action]), "Wrong attack for " + action)
		await frames(55)
		check(raider.health == hp - 10 and facing(), "Missed locked strike with " + action)
	raider.take_damage(raider.health)
	await frames(3)
	check(not lock_on.target and not lock_on.visible, "Death did not release lock")
	await frames(25)
	check(absf(player.shoulder.rotation.y) < 0.01, "Shoulder did not return to free look")
	tap(KEY_TAB)
	check(not lock_on.target, "Dead enemy could be selected")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	if not failed:
		print("PASS: lock, orbit, camera, movement, dodge, cycle, HUD, attacks and release")
	quit(1 if failed else 0)
