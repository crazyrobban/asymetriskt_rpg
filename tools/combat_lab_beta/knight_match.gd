extends "res://tools/combat_lab/sparring.gd"
## Preserve the original decision loop, perception, guard timing and weapon
## contacts. Only the fighter adapters, temporary HP and monitor live here.
const Bot := preload("res://tools/combat_lab_beta/sparring_bot.gd")
const Sword := preload("res://tools/combat_lab_beta/sword_study.gd")
const Scene := preload("res://tools/combat_lab/play_stage.tscn")
const LIMIT := 160
var events := PackedStringArray()
var sequence := 0
var state := ""
var previous := ""
var thought := ""
var last_player := -1
var setup: Dictionary
var enabled := false


func _init(stage) -> void:
	player = stage
	bot = Scene.instantiate()
	bot.set_script(Bot)
	bot.get_node("Studio").free()
	bot.embedded = true
	bot.cpu = true
	bot.duel = self
	bot.tuning = stage.tuning
	bot.trial = stage.trial
	# The original stage sets a standalone window title during startup.
	var title: String = stage.get_window().title
	stage.add_child(bot)
	stage.get_window().title = title
	stage.hud.add_child(score)
	score.hide()


func reset(stage) -> void:
	enabled = stage.fighting
	if not enabled:
		bot.hide()
		score.hide()
		finished = false
		return
	setup = stage.match_options
	var v: Dictionary = stage.tuning.values
	for key in stage.Tuning.SPARRING + stage.Tuning.BOT_DEFENCE:
		v[key] = setup[key]
	if setup.bot_weapon:
		v.bot_light = setup.sword_sweep
		v.bot_heavy = 0
		v.bot_overhead = setup.sword_high
		v.bot_chain = 0
	v.auto_reset = 0
	v.endless = 1
	bot.sword = bool(setup.bot_weapon)
	bot.credit = 0
	Sword.equip(bot, bot.sword, setup.bot_armour)
	bot.tuning = stage.tuning
	stage.actor.position = Vector3.BACK * setup.gap * 0.5
	stage.target.position = -stage.actor.position
	super.reset(stage)
	score.hide()
	stage.trial.hp_cap = [float(maximum.x), float(maximum.y)]
	stage.trial.hp = stage.trial.hp_cap.duplicate()
	events.clear()
	state = ""
	thought = ""
	last_player = -1
	note("Round started   ·   Seed %d" % v.bot_seed)
	_observe()


func note(message: String) -> void:
	var tick: int = player.trial.elapsed
	events.append("%02d:%02d.%d   %s" % [tick / 3600, tick / 60 % 60, tick / 6 % 10, message])
	if events.size() > LIMIT: events.remove_at(0)
	sequence += 1


func _feedback(message: String) -> void:
	super._feedback(message)
	if "−" in message: return
	if message == "Parried": player.trial.parries += 1
	if message == "Dodged": player.trial.dodges += 1
	note(message)


func contact(source) -> bool:
	var before := damage
	if not super.contact(source): return false
	var side := 1 if source == bot else 0
	var victim := 1 - side
	var t = player.trial
	var amount: float = damage[victim] - before[victim]
	if side == 0 and player.lab_profile and not player.sword:
		var id: int = player._move(source.action)
		if player.Balance.DAMAGE.has(id): amount = player.impact(id).damage
	t.strike(side, amount)
	damage[victim] = before[victim] + roundi(t.last_amount[victim])
	health[victim] = ceili(t.hp[victim])
	_event = ("Player" if victim == 0 else "Knight") + "  −%d HP" % t.last_amount[victim]
	note(_event)
	return true


func move_name(fighter) -> String:
	var sword: bool = bot.sword if fighter == bot else bool(setup.player_weapon)
	if sword and fighter.action == fighter.Action.LIGHT: return "Sweeping cut"
	return player.action_title(fighter.action)


func _observe() -> void:
	var next := move_name(bot)
	if bot.action == bot.Action.IDLE:
		next = "Watching"
		if bot.steering.y < 0: next = "Closing the gap"
		if bot.steering.y > 0: next = "Backing away"
		if defence.pending: next = "Reading your swing"
	if _stagger > 0: next = "Staggered"
	if player.trial.factor(1, 5) == 0: next = "Stunned"
	if player.trial.finished: next = "Round over"
	if state != next:
		previous = state
		state = next
		note("Knight  ·  " + state)
	if player.action != last_player and player.action != player.Action.IDLE:
		note("Player  ·  " + move_name(player))
	last_player = player.action
	var decision: String = defence.message
	if defence.pending: decision = defence.LABELS[defence.read] + " spotted"
	if decision != thought:
		thought = decision
		if thought not in ["", "Watching"]: note(thought)


func _decide(v: Dictionary) -> void:
	if player.trial.factor(1, 5) != 0:
		super._decide(v)


func tick(stage) -> void:
	health = Vector2i(ceili(stage.trial.hp[0]), ceili(stage.trial.hp[1]))
	if not stage.trial.finished: super.tick(stage)
	finished = stage.trial.finished
	_observe()


func hint() -> String:
	if finished: return ("Knight wins" if health.x <= 0 else "You win") + "   ·   R to reset"
	if _event_ticks: return _event
	if _player_stagger: return "You are staggered"
	if _stagger: return "Knight staggered"
	if _attacking(bot) and player.opts.cue and not bot.attack._hit and bot.attack.phase_progress() < 0.6:
		return "%s   ·   %s + right click to parry" % [move_name(bot), bot.KEYS[_direction(bot)]]
	return "Knight   ·   " + state
