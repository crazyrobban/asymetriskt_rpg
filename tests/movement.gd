extends SceneTree
## Exercise the physical key bindings in the test level with isolated character saves.

const Detection := preload("res://enemies/detection.gd")
const Slots := preload("res://characters/slots.gd")
var saves := DirAccess.create_temp("movement")
var failed := false


func _initialize() -> void:
	run.call_deferred()
	create_timer(65.0).timeout.connect(func(): quit(1))


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error("%s: %s" % [Slots.active.name, message])
		failed = true


func key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func frames(count: int) -> void:
	for i in count:
		await physics_frame


func run() -> void:
	Slots.directory = saves.get_current_dir()
	for i in Slots.CLASSES.size():
		var role: String = Slots.CLASSES[i]
		if Slots.create(i, role, role) != OK:
			quit(1)
			return
		change_scene_to_file("res://levels/test_level.tscn")
		await scene_changed
		await frames(5)
		await check_jump(current_scene.player, role == "Rogue")
		if role == "Rogue":
			await check_takeoff(current_scene.player)
		await check_sneak(current_scene.player, role == "Rogue")
		await check_walk(current_scene.player)
		await check_sprint(current_scene.player)
	if not failed:
		print("PASS: Rogue-only jumps, locked flight, stamina limits, landing, V walk toggle, C toggle, sneak poses, speed and detection range for all classes")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit(1 if failed else 0)


func check_jump(player: CharacterBody3D, rogue: bool) -> void:
	key(KEY_SPACE, true)
	await frames(14)
	key(KEY_SPACE, false)
	if not rogue:
		check(player.is_on_floor() and not player.jumping and player.stamina.current == 100,
				"Only Rogues may spend stamina on a jump")
		return
	check(player.jumping and player.position.y > 0.6, "Space should launch a Rogue")
	check(player.model.left_thigh.rotation.x > 1.0, "Airborne knee should tuck")
	var rising_speed := player.velocity.y
	await frames(2)
	key(KEY_SPACE, true)
	await frames(5)
	check(player.velocity.y < rising_speed, "Airborne Space should not jump again")
	await frames(60)
	check(player.is_on_floor() and not player.jumping, "Holding Space should not repeat a jump")
	check(is_zero_approx(player.model.left_thigh.rotation.x), "Landing should restore the idle pose")
	key(KEY_SPACE, false)
	await frames(3)
	key(KEY_SPACE, true)
	await frames(5)
	key(KEY_SPACE, false)
	check(player.jumping, "Rogue should jump again after landing")
	await frames(75)
	# Exercise the full sequence of consecutive jumps with a fresh bar.
	player.stamina.current = player.stamina.MAXIMUM
	for attempt in 3:
		if attempt == 1:
			key(KEY_W, true)
		key(KEY_SPACE, true)
		await frames(2)
		key(KEY_SPACE, false)
		var peak := 0.0
		var ticks := 2
		while player.jumping and ticks < 80:
			peak = maxf(peak, player.position.y)
			if ticks == 12:
				check(player.model.left_thigh.rotation.x > 1.0, "Immediate jump lost the knee tuck")
				check(absf(player.model.left_arm.rotation.z) < 0.7, "Jump spread the arms into a T-pose")
			await physics_frame
			ticks += 1
		check(peak > 1.26 and peak < 1.37 and ticks < 52, "Jump height or air time changed")
	key(KEY_W, false)
	await frames(16)
	player.stamina.current = player.stamina.MAXIMUM


func check_takeoff(player: CharacterBody3D) -> void:
	await process_frame
	player.stamina.current = 29.99
	key(KEY_SPACE, true)
	await frames(2)
	key(KEY_SPACE, false)
	check(player.is_on_floor() and player.stamina.current >= 29.99, "Jump below 30 stamina")
	for pace in [0.0, player.slow_walk_speed, player.walk_speed, player.sprint_speed]:
		player.stamina.current = 100.0
		player.slow_walk_enabled = pace == player.slow_walk_speed
		if pace:
			Input.action_press("move_forward")
		if pace == player.sprint_speed:
			Input.action_press("sprint")
		await frames(20)
		await process_frame
		player.stamina.current = 30.0
		key(KEY_SPACE, true)
		await frames(2)
		key(KEY_SPACE, false)
		var launched := player.velocity.slide(Vector3.UP)
		check(player.jumping and is_equal_approx(launched.length(), pace * player.JUMP_RATE)
				and player.stamina.current == 0.0, "Takeoff cost or speed at %s" % pace)
		Input.action_release("move_forward")
		Input.action_release("sprint")
		await frames(4)
		check(player.velocity.slide(Vector3.UP).is_equal_approx(launched), "Release braked in midair")
		player.orbit.rotation.y += 0.77
		Input.action_press("move_right")
		Input.action_press("sprint")
		key(KEY_SPACE, true)
		await frames(12)
		key(KEY_SPACE, false)
		check(player.velocity.slide(Vector3.UP).is_equal_approx(launched)
				and player.stamina.current == 0.0, "Air control changed the launch vector")
		Input.action_release("sprint")
		await frames(42)
		check(player.is_on_floor() and player.velocity.dot(player.orbit.basis.x) > 1.0,
				"Landing did not restore movement")
		Input.action_release("move_right")
		await frames(15)
	player.slow_walk_enabled = false
	player.orbit.rotation.y = 0.0
	player.stamina.current = player.stamina.MAXIMUM


func check_sneak(player: CharacterBody3D, rogue: bool) -> void:
	var observer := Detection.new()
	current_scene.add_child(observer)
	observer.position = player.position + Vector3(0, 0, -8)
	observer.sight_range = 10.0
	check(observer.in_detection_range(player), "Observer should detect a standing player")
	key(KEY_C, true)
	await frames(24)
	key(KEY_C, false)
	await frames(3)
	check(player.sneaking and player.get_node("PaceIndicator").visible, "C should toggle sneak")
	check(player.model.position.y < -0.2 and player.model.torso.rotation.x < -0.4,
		"Sneak must visibly lower the body at rest")
	check(not observer.in_detection_range(player), "Crouching should reduce detection range")
	if rogue:
		key(KEY_SPACE, true)
		await frames(12)
		key(KEY_SPACE, false)
		check(player.jumping and not player.sneaking, "Stealth should pause while jumping")
		await frames(70)
		check(player.sneaking and player.is_on_floor(), "Landing should restore sneak")
	Input.action_press("move_forward")
	Input.action_press("sprint")
	await frames(24)
	var knee: float = player.model.left_thigh.rotation.x
	await frames(15)
	check(absf(knee - player.model.left_thigh.rotation.x) > 0.02, "Sneak steps should animate")
	check(player.velocity.length() < player.walk_speed and player.velocity.length() > 0.0,
		"Sprint must not override sneak")
	check(not observer.in_detection_range(player), "Distant sneaking player should stay hidden")
	await frames(88)
	check(observer.in_detection_range(player), "Nearby sneaking player should be detectable")
	Input.action_release("sprint")
	key(KEY_C, true)
	await frames(2)
	key(KEY_C, false)
	await frames(18)
	check(not player.sneaking and not player.get_node("PaceIndicator").visible, "C should exit sneak")
	check(is_zero_approx(player.model.crouch) and is_equal_approx(player.velocity.length(), player.walk_speed),
		"Leaving sneak should restore walking")
	Input.action_release("move_forward")


func check_walk(player: CharacterBody3D) -> void:
	var indicator: Label = player.get_node("PaceIndicator")
	key(KEY_W, true)
	await frames(12)
	check(is_equal_approx(-player.velocity.z, player.walk_speed), "W should start at normal pace")
	key(KEY_V, true)
	await frames(19)
	key(KEY_V, false)
	check(is_equal_approx(-player.velocity.z, player.slow_walk_speed) and player.slow_walk_speed < 1.6 and player.walk_speed == 3.4 and player.sprint_speed == 6.5,
		"V should slow forward movement without releasing W")
	check(not player.sneaking and is_zero_approx(player.model.crouch) and not indicator.visible,
			"Walking should stay upright without a popup")
	if "--capture" in OS.get_cmdline_user_args() and Slots.active.base_class == "Warrior":
		RenderingServer.force_draw()
		root.get_texture().get_image().save_png("res://docs/screenshots/walk-toggle.png")
	key(KEY_W, false)
	await frames(12)
	check(player.velocity.is_zero_approx(), "Walk mode should stop on release")
	current_scene.inventory.open()
	key(KEY_V, true)
	await frames(3)
	key(KEY_V, false)
	current_scene.inventory.close()
	key(KEY_W, true)
	await frames(12)
	check(is_equal_approx(-player.velocity.z, player.slow_walk_speed), "Inventory should ignore V")
	Input.action_press("sprint")
	await frames(20)
	check(is_equal_approx(-player.velocity.z, player.sprint_speed) and not indicator.visible,
		"Sprint should temporarily override walking")
	Input.action_release("sprint")
	await frames(20)
	check(is_equal_approx(-player.velocity.z, player.slow_walk_speed), "Release sprint to resume walking")
	key(KEY_C, true)
	await frames(15)
	key(KEY_C, false)
	check(player.sneaking and indicator.text == "Sneaking" and is_equal_approx(-player.velocity.z, player.sneak_speed),
		"Sneak should override walking")
	await frames(2)
	key(KEY_C, true)
	await frames(15)
	key(KEY_C, false)
	check(is_equal_approx(-player.velocity.z, player.slow_walk_speed), "Leave sneak to resume walking")
	key(KEY_V, true)
	await frames(12)
	key(KEY_V, false)
	check(is_equal_approx(-player.velocity.z, player.walk_speed) and not indicator.visible,
		"Second V should restore normal movement")
	key(KEY_W, false)


func check_sprint(player: CharacterBody3D) -> void:
	await frames(18)
	player.stamina.current = player.stamina.MAXIMUM
	Input.action_press("sprint")
	await frames(8)
	check(player.stamina.current == player.stamina.MAXIMUM, "Standing still spent stamina")
	key(KEY_W, true)
	await frames(28)
	check(player.model.torso.rotation.x < -0.32 and player.stamina.current < 99.0, "Missing sprint lean or cost")
	player.stamina.current = 0.25
	await frames(18)
	check(player.stamina.current == 0.0 and player.velocity.length() <= player.walk_speed + 0.01,
			"Exhaustion did not end sprint")
	Input.action_release("sprint")
	key(KEY_W, false)
	await frames(72)
	check(player.stamina.current > 0.0, "No recovery after exhaustion")
