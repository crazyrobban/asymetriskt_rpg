extends SceneTree
## Exercise controller input and real physics queries in the solo sandbox.

const Level := preload("res://levels/test_level.tscn")
const Door := preload("res://spells/dimension_door.gd")
var player: CharacterBody3D
var failed := false


func _initialize() -> void:
	run.call_deferred()
	create_timer(25.0).timeout.connect(func(): quit(1))


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)


func frames(count := 3) -> void:
	for i in count:
		await physics_frame


func key(code: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.pressed = pressed
		root.push_input(event)


func click(button: MouseButton, down := true) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func aim(x: float, y: float) -> void:
	if DisplayServer.get_name() == "headless":
		# The dummy display cannot capture a cursor.
		player.look(Vector2(x, y))
		return
	var event := InputEventMouseMotion.new()
	event.screen_relative = Vector2(x, y)
	root.push_input(event)


func wall(point: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	body.position = point
	current_scene.add_child(body)
	return body


func start(role: String) -> void:
	var level := Level.instantiate()
	level.get_node("Player").character = {"name": "Vale", "base_class": role}
	change_scene_to_node(level)
	await scene_changed
	player = level.player
	await frames(8)


func run() -> void:
	for role in ["Warrior", "Rogue"]:
		await start(role)
		key(KEY_1)
		await frames()
		check(not player.door and not player.spell_ready, role + " could ready the spell")
	await start("Mage")
	var door: Door = player.door
	var start_point := player.position
	key(KEY_1)
	await frames()
	check(door.armed and door.entrance.visible and not door.channeling and player.mana == 100,
			"Ready should show a free placement preview")
	click(MOUSE_BUTTON_LEFT)
	await frames()
	var fixed := door.entrance.global_position
	check(door.channeling and not door.linked and not door.exit.visible, "Entrance must start unpaired")
	for action in ["move_forward", "sprint", "jump", "sneak", "skill_q", "skill_e", "block"]:
		Input.action_press(action)
	key(KEY_A)
	key(KEY_A)
	aim(280, -130)
	await frames(60)
	check(door.linked and door.exit.visible and door.exit.global_position.y > 1.0
			and door.exit.global_position.x > 2.0, "Mouse failed to place the floating exit")
	check(door.entrance.global_position.is_equal_approx(fixed) and player.position.is_equal_approx(start_point)
			and not player.sneaking and not player.jumping and not player.is_blocking
			and not player.dodge.active and player.attack.progress == 1.0, "Movement or melee leaked during focus")
	check(player.mana == 96 and player.hud.values.z == 96, "Wrong mana drain or stale HUD")
	check(not player.hud.hotbar.visible and player.hud._spell_hint != "", "Skills should yield to casting")
	for action in ["move_forward", "sprint", "jump", "sneak", "skill_q", "skill_e", "block"]:
		Input.action_release(action)
	var before := door.exit.global_position.distance_to(player.position)
	click(MOUSE_BUTTON_WHEEL_UP)
	await frames()
	check(door.exit.global_position.distance_to(player.position) > before + 0.6, "Wheel did not extend range")
	click(MOUSE_BUTTON_WHEEL_DOWN)
	aim(-280, 130)
	await frames()
	check(door.channeling and not door.linked and not door.exit.visible, "Overlap did not disable both ends")
	aim(-290, 0)
	await frames()
	check(door.linked and door.exit.visible, "Separating the pair did not restore travel")
	click(MOUSE_BUTTON_LEFT, false)
	Input.action_press("move_forward")
	await frames(10)
	check(not door.channeling and not door.armed and not door.entrance.visible and not door.exit.visible
			and player.position.z < -0.05, "Mouse release did not restore control")
	Input.action_release("move_forward")
	await frames(150)
	check(player.mana > 96, "Mana did not recharge")
	await obstruction()
	await interruptions()
	if not failed:
		print("PASS: Mage input, preview, fixed entrance, aim, elevation, range, overlap, control lock, mana and solids")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit(1 if failed else 0)


func obstruction() -> void:
	await start("Mage")
	var door: Door = player.door
	# A high lintel must stop the arch even though a central aiming ray would miss it.
	var lintel := wall(Vector3(0, 2.36, -4.5), Vector3(6, 0.12, 0.06))
	await frames()
	key(KEY_1)
	await frames()
	check(door.blocked and door.entrance.visible and door.entrance.global_position.z > -3.69,
			"Full aperture passed through the lintel")
	click(MOUSE_BUTTON_LEFT)
	await frames()
	var fixed := door.entrance.global_position
	for i in 12:
		click(MOUSE_BUTTON_WHEEL_UP)
	await frames()
	check(not door.linked and door.blocked and door.entrance.global_position == fixed, "Scrolled through a solid")
	lintel.queue_free()
	await frames()
	check(door.linked and door.exit.global_position.z < -10.0, "Exit did not recover after the obstruction cleared")
	# Both endpoints have line of sight to the caster. A thin wall crosses
	# the chord between them, so a fast mouse jump must still be clipped.
	var fence := wall(Vector3(4, 1.4, -11), Vector3(0.06, 3.0, 6.0))
	await frames()
	aim(320, 0)
	await frames()
	check(door.exit.global_position.x < 3.20 and door.blocked, "Exit swept through the thin wall")
	fence.queue_free()
	await frames()
	check(door.exit.global_position.x > 8.0, "Exit failed to move into cleared space")
	click(MOUSE_BUTTON_LEFT, false)


func interruptions() -> void:
	await start("Mage")
	var door: Door = player.door
	player.mana = 1
	key(KEY_1)
	click(MOUSE_BUTTON_LEFT)
	await frames(20)
	check(player.mana == 0 and not door.channeling and not door.entrance.visible,
			"Running out of mana did not abort")
	key(KEY_1)
	check(not door.armed, "A Mage with no mana could cast")
	click(MOUSE_BUTTON_LEFT, false)
	player.mana = 100
	key(KEY_1)
	click(MOUSE_BUTTON_LEFT)
	await frames()
	current_scene.inventory.open()
	check(not door.armed and not door.channeling, "Inventory did not break focus")
	current_scene.inventory.close()
	click(MOUSE_BUTTON_LEFT, false)
	await frames()
	key(KEY_1)
	click(MOUSE_BUTTON_LEFT)
	await frames()
	player.take_damage(1000)
	check(not door.armed and not door.channeling, "Death did not break focus")
	click(MOUSE_BUTTON_LEFT, false)
