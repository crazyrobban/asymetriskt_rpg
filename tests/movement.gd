extends SceneTree
## Exercise the physical key bindings in the test level with isolated character saves.

const Slots := preload("res://characters/slots.gd")
var saves := DirAccess.create_temp("movement")
var failed := false


func _initialize() -> void:
	run.call_deferred()
	create_timer(20.0).timeout.connect(func(): quit(1))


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
	if not failed:
		print("PASS: Space, Rogue jump pose, landing and class restrictions")
	quit(1 if failed else 0)


func check_jump(player: CharacterBody3D, rogue: bool) -> void:
	key(KEY_SPACE, true)
	await frames(14)
	key(KEY_SPACE, false)
	if not rogue:
		check(player.is_on_floor() and not player.jumping, "Only Rogues may jump")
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
