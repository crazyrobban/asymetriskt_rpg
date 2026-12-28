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
	c.select_action(11)
	c.select_tab(1)
	c._fields.endless[0].button_pressed = true
	var path := "user://spar_%d.json" % Time.get_ticks_usec()
	var t = b.tuning
	check(t.export_profile(path), "Export")
	t.reset()
	check(t.import_profile(path) and t.values.bot_right == 100 and t.values.endless, "Round trip")
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	for key in Lab.Tuning.SPARRING:
		data.settings.erase(key)
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	check(t.import_profile(path) and t.values.bot_right == Lab.Tuning.BASE.bot_right, "Migration")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	b.start_sparring()
	player = b.live
	duel = player.duel
	bot = duel.bot
	check(b.running and b.testing and player.fighting and bot.visible and not c.visible, "Launch")


func attacks() -> void:
	var v = b.tuning.values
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
		player.request(A.PARRY, direction)
		advance(14)
		check(player.can_kick() == (direction == Vector2.RIGHT), "Directional parry")
		check(duel.damage.x == (0 if direction == Vector2.RIGHT else 12), "Parry damage")
	player.reset()
	bot.request(A.LIGHT)
	advance(contact - 8)
	player.request(A.DODGE, Vector2.UP)
	advance(8)
	check(player.dodge.evading and duel.damage.x == 0, "Dodge did not protect player")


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
	movement()
	if not failed:
		print("PASS: live sparring, trades, defence, movement, timing, rounds, modes and profile migration")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit(1 if failed else 0)
