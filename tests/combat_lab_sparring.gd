extends SceneTree
const Editor := preload("res://tools/combat_lab_beta/combat_lab_beta.tscn")
const A := preload("res://tools/combat_lab_beta/training_stage.gd").Action
var failed := false
var editor
var arena
var stage
var duel
var config
var t


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func advance(n: int) -> void:
	for i in n: stage.tick_world()
	stage.update_view()
	arena._refresh()


func history(word: String) -> bool:
	return word in "\n".join(duel.events)


func run() -> void:
	editor = Editor.instantiate()
	editor.settings_path = "res://.godot/sparring-%s.cfg" % OS.get_process_id()
	root.add_child(editor)
	current_scene = editor
	await physics_frame
	await process_frame
	editor.set_physics_process(false)
	var original: Dictionary = editor.preview.snapshot()
	editor.tabs[3].pressed.emit()
	arena = editor.playtest
	arena.set_physics_process(false)
	stage = arena.rig
	t = stage.trial
	check(stage.camera_mode == 0, "Training dummy opens in orbit")
	arena.tabs[3].pressed.emit()
	check("Combat Lab Beta" in root.title, "Embedded knight preserves the beta window title")
	duel = stage.duel
	config = arena.fighters.values
	check(stage.fighting and duel.bot.visible and arena.monitor.visible, "Sparring runs the active opponent")
	check(stage.camera_mode == 1 and stage.body.eye.current and stage.body.shoulder is SpringArm3D, "Game camera")
	check(t.hp == [150.0, 150.0] and not stage.opts.endless, "Original starting health")
	await capture("beta-sparring")
	arena._play()
	advance(72)
	await capture("beta-sparring-live")
	arena.key_press(KEY_ESCAPE)
	check(not arena.captured and not arena.running, "Escape releases controls")
	advance(410)
	check(t.damage[1] > 0 and duel.events.size() > 5, "Knight attacks and monitor")
	check(arena.monitor.history.item_count == duel.events.size(), "Live event history")
	arena._player()
	arena.fighters.fields.player_hp.value = 225
	arena.fighters.fields.player_stamina.value = 125
	check(t.hp[0] == 225 and t.maximum == 125, "Player setup")
	await capture("beta-sparring-player")
	arena._collapse(true)
	arena.fighters.fields.bot_hp.value = 200
	check(t.hp[1] == 200 and not arena.editing_player, "Independent opponent setup")
	arena.fighters.show_setup(false, 2)
	await capture("beta-sparring-defence")
	arena.fighters.fields.bot_read_min.value = 575
	check(config.bot_read_max == 575, "Valid reaction range")
	config.merge({"gap":2.0, "bot_pressure":0, "bot_notice":100, "bot_accuracy":100,
		"bot_read_min":100, "bot_read_max":100, "bot_error":0, "bot_parry":100, "bot_defend":1}, true)
	arena._reset()
	advance(5)
	stage.request(A.HEAVY)
	advance(150)
	check(history("Knight parried"), "Perception and directional defence")
	config.bot_parry = 0
	arena._reset()
	advance(5)
	stage.request(A.HEAVY)
	advance(150)
	check(history("Dodge"), "AI chooses a dodge")
	await weapons()
	await movement()
	arena.select(1)
	check(stage.study.enemy and stage.body.eye.current and not stage.duelling and not duel.bot.visible, "Gameplay NPC camera")
	await capture("beta-game-camera")
	arena.select(2)
	check(stage.camera_mode == 1 and not arena.captured, "Encounter defaults to gameplay and stays a prototype")
	arena.select(0)
	check(stage.camera_mode == 0 and stage.camera.current and not stage.duelling, "Back to orbit")
	check(original == editor.preview.snapshot(), "Beta draft untouched")
	arena.select(3)
	arena._play()
	editor.tabs[0].pressed.emit()
	check(not arena.captured and not arena.running, "Leaving releases the mouse")
	editor.free()
	if not failed: print("PASS: original knight AI, defence, axe and sword contacts, setup, movement, camera, lock, input and isolation")
	quit(int(failed))


func weapons() -> void:
	config.merge({"bot_reaction":0, "bot_defend":0, "bot_retreat":0, "bot_pressure":100,
		"bot_min":0, "bot_max":0, "bot_light":0, "bot_heavy":100, "bot_overhead":0, "bot_chain":100}, true)
	arena._reset()
	advance(200)
	check(history("Underhand") and t.damage[1] > 0, "Axe combo")
	arena._camera(0)
	arena.fighters.show_setup(false)
	arena.fighters.fields.bot_weapon.item_selected.emit(1)
	arena._player()
	arena.fighters.fields.player_weapon.item_selected.emit(1)
	arena._collapse(true)
	check(stage.sword and duel.bot.sword, "Both sword weapons selected")
	for high in 2:
		config.sword_sweep = 1 - high
		config.sword_high = high
		arena._reset()
		stage.request(A.OVERHEAD if high else A.LIGHT)
		advance(71)
		if not high: await capture("beta-sparring-sword")
		advance(90)
		check(t.hits[0] == 1 and t.hits[1] == 1, "Sword contacts %s / %s" % [high, t.hits])
		check(history("Overhead" if high else "Sweeping cut"), "Sword moveset")
	config.bot_pressure = 0
	arena._reset()
	stage.request(A.PARRY, Vector2.UP)
	duel.bot.request(A.PARRY, Vector2.LEFT)
	advance(22)
	check(stage.action == A.PARRY and duel.bot.action == A.PARRY, "Both sword guards")
	advance(90)
	config.bot_weapon = 0
	config.player_weapon = 0
	config.bot_pressure = 0
	arena._reset()
	arena._camera(1)


func movement() -> void:
	var body = stage.body
	arena._play()
	var pos: Vector3 = stage.actor.position
	Input.action_press("sprint")
	Input.action_press("move_forward")
	for i in 19:
		await physics_frame
		advance(1)
	check(body.velocity.length() > 5.5, "Sprint uses the game movement speed")
	Input.action_release("sprint")
	Input.action_release("move_forward")
	arena._reset()
	arena._play()
	await physics_frame
	advance(1)
	Input.action_press("toggle_walk")
	await physics_frame
	advance(1)
	Input.action_release("toggle_walk")
	check(body.slow_walk_enabled, "Walk toggle")
	Input.action_press("sneak")
	await physics_frame
	advance(1)
	Input.action_release("sneak")
	check(body.sneaking, "Sneak toggle")
	arena._reset()
	arena._play()
	var motion := InputEventMouseMotion.new()
	motion.screen_relative = Vector2(-450, 0)
	root.push_input(motion, true)
	check(body.orbit.rotation.y > 0.9, "Captured mouse reaches the game camera")
	Input.action_press("move_forward")
	for i in 12:
		await physics_frame
		advance(1)
	Input.action_release("move_forward")
	check(stage.actor.position.x < pos.x - 0.1 and body.position.is_equal_approx(stage.actor.position), "Camera-relative game travel")
	var tab := InputEventKey.new()
	tab.keycode = KEY_TAB
	tab.pressed = true
	root.push_input(tab, true)
	check(body.target_lock.target == stage.target, "Lock selects only this knight")
	var middle := InputEventMouseButton.new()
	middle.pressed = true
	middle.button_index = MOUSE_BUTTON_MIDDLE
	root.push_input(middle, true)
	check(not body.target_lock.target, "Middle click unlocks")
	body.tap_direction(1)
	body.tap_direction(1)
	check(stage.action == A.DODGE, "Double-tap sidestep")
	arena.key_press(KEY_ESCAPE)
	arena._reset()


func capture(name: String) -> void:
	if "--screenshot" in OS.get_cmdline_user_args():
		await physics_frame
		await physics_frame
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/" + name + ".png")
