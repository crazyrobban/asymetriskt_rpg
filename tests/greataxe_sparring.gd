extends SceneTree
## Exercise the same live controls and weapon traces as the playable lab.
const Lab := preload("res://tools/combat_lab/playtest.gd")
const A := Lab.Action
var b
var player
var duel
var bot
var failed := false


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)


func advance(count: int) -> void:
	for i in count:
		b._physics_process(Lab.STEP)


func workspace() -> void:
	b.configure()
	var c = b.config
	c.select_action(12)
	c.select_tab(1)
	c._fields.bot_min[0].value = 1900
	check(b.tuning.values.bot_max == 1900, "Inverted pause range")
	c._reset_tab()
	c.select_action(13)
	for key in ["bot_heavy", "bot_overhead", "bot_light"]:
		c._fields[key][0].value = 0
	check(b.tuning.values.bot_light == 1, "No available opener")
	c._fields.bot_right[0].value = 100
	c.select_action(14)
	c._fields.bot_parry[0].value = 75
	c._fields.bot_debug[0].button_pressed = true
	c.select_tab(1)
	c._fields.bot_read_min[0].value = 525
	check(b.tuning.values.bot_read_max == 525, "Inverted perception range")
	c.select_action(11)
	c.select_tab(1)
	c._fields.endless[0].button_pressed = true
	var path := "user://spar_%d.json" % Time.get_ticks_usec()
	var t = b.tuning
	check(t.export_profile(path), "Export")
	t.reset()
	check(t.import_profile(path) and t.values.bot_right == 100 and t.values.endless, "Round trip")
	check(t.values.bot_parry == 75 and t.values.bot_read_min == 525 and t.values.bot_debug, "Defence profile")
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	for key in Lab.Tuning.SPARRING + Lab.Tuning.BOT_DEFENCE:
		data.settings.erase(key)
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	check(t.import_profile(path) and t.values.bot_right == Lab.Tuning.BASE.bot_right, "Migration")
	check(not t.values.bot_defend, "Legacy profile should retain attack-only mode")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	b.start_sparring()
	player = b.live
	duel = player.duel
	bot = duel.bot
	check(b.running and b.testing and player.fighting and bot.visible and not c.visible, "Launch")


func attacks() -> void:
	var v = b.tuning.values
	v.bot_defend = 0
	v.bot_pressure = 0
	for move in [A.LIGHT, A.HEAVY, A.OVERHEAD]:
		# Two overhead lunges close the gap by 72 cm. Start farther
		# apart so both axe heads, rather than the shafts, meet a body.
		v.range = 2.4 if move == A.OVERHEAD else 2.0
		player.reset()
		player.request(move)
		bot.request(move)
		var frames := 0
		while duel.damage == Vector2i.ZERO and frames < 110:
			advance(1)
			frames += 1
		var amount: int = {A.LIGHT: 12, A.HEAVY: 28, A.OVERHEAD: 32}[move]
		check(duel.damage == Vector2i(amount, amount), "Trade damage " + str(move))
		check(player.action == move and bot.action == move, "Basic hit interrupted a strike")
		advance(125)
		check(duel.damage == Vector2i(amount, amount) and bot.action == A.IDLE and player.action == A.IDLE,
				"Duplicate contact or unfinished recovery")
		if move == A.LIGHT:
			defend(frames)
	v.range = 2.0
	player.reset()
	player.request(A.OVERHEAD)
	bot.request(A.OVERHEAD)
	advance(72)
	check(duel.damage == Vector2i.ZERO, "Overextended shafts counted as blade hits")
	player.reset()
	player.request(A.HEAVY)
	advance(9)
	bot.request(A.LIGHT)
	advance(37)
	check(duel.damage.x == 12 and player.action == A.HEAVY, "Damage cancelled the slower heavy")
	advance(48)
	check(duel.damage.y == 28, "Heavy never reached contact after an earlier light hit")


func defend(contact: int) -> void:
	for direction in [Vector2.RIGHT, Vector2.LEFT]:
		player.reset()
		bot.request(A.LIGHT)
		advance(contact - 14)
		var side := "move_right" if direction == Vector2.RIGHT else "move_left"
		var button := InputEventMouseButton.new()
		button.button_index = MOUSE_BUTTON_RIGHT
		Input.action_press(side)
		button.pressed = true
		b._input(button)
		Input.action_release(side)
		advance(14)
		check(player.can_kick() == (direction == Vector2.RIGHT), "Directional parry")
		check(duel.damage.x == (0 if direction == Vector2.RIGHT else 12), "Parry damage")
		button.pressed = false
		b._input(button)
		check(not player.queued, "Releasing the held parry initiated a kick")
		button.pressed = true
		b._input(button)
		button.pressed = false
		b._input(button)
		advance(8)
		check((player.action == A.KICK) == (direction == Vector2.RIGHT), "Kick must require a successful parry")
	player.reset()
	bot.request(A.LIGHT)
	advance(contact - 8)
	player.request(A.DODGE, Vector2.UP)
	advance(8)
	check(player.dodge.evading and duel.damage.x == 0, "Dodge did not protect player")


func knight_defence() -> void:
	var v = b.tuning.values
	v.bot_pressure = 0
	v.bot_defend = 1
	v.bot_notice = 100
	v.bot_accuracy = 100
	v.bot_read_min = 100
	v.bot_read_max = 100
	v.bot_error = 0
	v.bot_parry = 100
	v.bot_redirect = 100
	for sample in [[A.LIGHT, 0, 40], [A.HEAVY, 0, 76], [A.OVERHEAD, 2, 45], [A.DRAW, 3, 60],
			[A.HEAVY, 1, 94], [A.LIGHT, 1, 44]]:
		player.reset()
		player.request(sample[0], Vector2.LEFT if sample[1] == 1 else Vector2.RIGHT)
		advance(sample[2])
		check(bot.action == A.PARRY and duel.defence.direction == sample[1], "Guard " + str(sample))
		check(player.parried and duel.damage == Vector2i.ZERO and not player._window(), "Catch " + str(sample))
		check(duel._player_stagger > 0 and duel._stagger == 0, "Wrong fighter staggered")
	# The same visible motion should elicit a response with no input event.
	player.reset()
	advance(40)
	check(bot.action == A.IDLE and not duel.defence.pending, "Idle read as an attack")
	player.request(A.HEAVY)
	advance(12)
	check(duel.defence.pending and bot.action == A.IDLE, "No delayed decision")
	var remaining: int = duel.defence.wait
	b.configure()
	advance(10)
	check(duel.defence.wait == remaining, "Perception clock advanced while paused")
	b.configure()
	player.request(A.DODGE, Vector2.RIGHT)
	check(player.action == A.DODGE, "Feint must be a legal player cancellation")
	advance(remaining)
	check(bot.action == A.PARRY and bot.guard.direction == Vector2.RIGHT, "Knight read the replacement")
	# Ignored motion, wrong guess and late response must all be punishable.
	for failure in ["notice", "direction", "delay"]:
		player.reset()
		v.bot_notice = 0 if failure == "notice" else 100
		v.bot_accuracy = 0 if failure == "direction" else 100
		v.bot_read_min = 600 if failure == "delay" else 100
		v.bot_read_max = v.bot_read_min
		player.request(A.LIGHT)
		advance(35)
		check(duel.damage.y == 12, "Unfair defence despite " + failure)
		if failure == "delay":
			check(bot.action == A.IDLE, "Defended before reaction delay")
	v.bot_read_min = 100
	v.bot_read_max = 100
	v.bot_parry = 0
	for move in [A.HEAVY, A.OVERHEAD]:
		player.reset()
		player.request(move)
		advance(71 if move == A.HEAVY else 41)
		check(bot.action == A.DODGE and duel.damage.y == 0, "Dodge against " + str(move))
		check(absf(bot.actor.position.x) > 0.3 if move == A.OVERHEAD else bot.actor.position.z < -0.3,
				"Wrong dodge axis")
	player.reset()
	bot.dodge_wait = 80
	player.request(A.LIGHT)
	advance(35)
	check(duel.damage.y == 12 and bot.action == A.IDLE, "Knight bypassed cooldown")
	v.bot_parry = 100
	for mode in [Lab.Rules.Mode.COMMITTED, Lab.Rules.Mode.BALANCED]:
		b.tuning.apply_rules(mode)
		player.reset()
		player.request(A.HEAVY)
		advance(45)
		bot.request(A.HEAVY)
		advance(10)
		var allowed: bool = mode == Lab.Rules.Mode.BALANCED
		check((bot.action == A.PARRY) == allowed and bot.cancel_count == int(allowed),
				"Defence bypassed preset " + str(mode))
	player.reset()
	player.request(A.HEAVY)
	advance(15)
	bot.request(A.HEAVY)
	advance(40)
	check(bot.action == A.HEAVY, "Defence broke a committed swing")
	b.tuning.reset()


func movement() -> void:
	var v = b.tuning.values
	v.range = 3.4
	v.bot_pressure = 100
	v.bot_reaction = 0
	v.bot_chain = 0
	v.bot_light = 100
	v.bot_heavy = 0
	v.bot_overhead = 0
	v.bot_right = 100
	v.endless = 1
	player.reset()
	advance(12)
	check(bot.actor.position.z > 0.3 and bot.action == A.IDLE, "Approach")
	b.configure()
	var spot: Vector3 = bot.actor.position
	advance(10)
	check(bot.actor.position == spot, "Configuration advanced the simulation")
	b.configure()
	advance(32)
	check(bot.action == A.LIGHT and bot.strike_side() == Lab.Tuning.Grip.LEFT, "Left grip opener")
	advance(88)
	check(duel.damage.x == 12 and duel.health.x == 150, "Unlimited health")
	v.range = 2.0
	v.bot_right = 0
	v.bot_power = 250
	v.endless = 0
	v.player_hp = 25
	player.reset()
	advance(60)
	check(duel.finished and duel.health.x == 0, "Round end")
	advance(105)
	check(not duel.finished and duel.health.x == 25, "Auto reset")
	b.mode(false)
	check(not b.demo.fighting and not b.testing, "Sparring leaked into playback")
	b.mode(true)
	b.target_changed(Lab.Target.RETREAT)
	check(not bot.visible and not bot.target.collision_layer and player.target.model.visible, "Restore dummy")
	b.select_opponent(1, "knight")
	check(player.has_knight() and not player.fighting, "Restore scripted knight")
	b.select_opponent(2, "knight")
	check(player.fighting and not player.has_knight() and bot.visible, "Re-enter sparring")


func run() -> void:
	change_scene_to_file("res://tools/combat_lab/combat_lab.tscn")
	await scene_changed
	b = current_scene
	b.set_physics_process(false)
	await physics_frame
	workspace()
	attacks()
	knight_defence()
	movement()
	if not failed:
		print("PASS: live sparring, trades, knight perception, feints, defence, movement, timing, rounds, modes and profile migration")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit(1 if failed else 0)
