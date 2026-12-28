extends RefCounted
## Active-only controller. Both fighters run the lab's own 60 Hz moveset.
## Each invisible target capsule follows the other fighter at combat tick resolution.
const Score := preload("res://tools/combat_lab/spar_hud.gd")
var player
var bot
var score := Score.new()
var defence := preload("res://tools/combat_lab/knight_defence.gd").new()
var _player_stagger := 0
var rng := RandomNumberGenerator.new()
var health := Vector2i.ZERO
var maximum := Vector2i.ZERO
var damage := Vector2i.ZERO
var finished := false
var _reset_ticks := 0
var _delay := 0
var _reaction := 0
var _backpedal := 0
var _occupied := false
var _chain := false
var _event := ""
var _event_ticks := 0
var _stagger := 0


func _init(stage) -> void:
	player = stage
	bot = load("res://tools/combat_lab/play_stage.tscn").instantiate()
	bot.get_node("Studio").free()
	bot.embedded = true
	bot.cpu = true
	bot.duel = self
	bot.tuning = stage.tuning
	stage.add_child(bot)
	stage.camera.current = true
	stage.hud.add_child(score)
	score.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func reset(stage) -> void:
	score.visible = stage.fighting
	bot.visible = stage.fighting
	if not stage.fighting:
		return
	var v: Dictionary = stage.tuning.values
	rng.seed = int(v.bot_seed)
	# Defence uses its own stream outside the 1–999 attack seed range.
	defence.reset(int(v.bot_seed) + 1000)
	_player_stagger = 0
	maximum = Vector2i(v.player_hp, v.bot_hp)
	health = maximum
	damage = Vector2i.ZERO
	finished = false
	_stagger = 0
	_delay = 0
	_backpedal = 0
	_occupied = false
	_chain = false
	_reaction = roundi(v.bot_reaction * 0.06)
	_event_ticks = 0
	_event = ""
	bot.reset()
	bot.actor.position = stage.target.position
	bot.target.position = stage.actor.position
	bot.steering = Vector2.ZERO
	bot._walk(Vector2.ZERO)
	_refresh()


func _refresh() -> void:
	var v: Dictionary = player.tuning.values
	var cue := ""
	if finished:
		cue = "Draw" if health == Vector2i.ZERO else ("Knight wins" if health.x == 0 else "You win")
		cue += "   ·   R to reset"
	elif _event_ticks > 0:
		cue = _event
	elif _player_stagger:
		cue = "You are staggered"
	elif _stagger:
		cue = "Knight staggered"
	elif player.hud.guide_enabled and _attacking(bot) and not bot.attack._hit and bot.attack.phase_progress() < 0.6:
		cue = "%s   ·   %s + RMB" % [bot.NAMES[bot.action], bot.KEYS[_direction(bot)]]
	score.decision = defence.message if v.bot_debug and v.bot_defend and not finished else ""
	score.update_score(health, maximum, damage, bool(v.endless), cue)


func _attacking(fighter) -> bool:
	var a = fighter.Action
	return fighter.action in [a.LIGHT, a.HEAVY, a.OVERHEAD, a.FINISH, a.RISE]


func _direction(fighter) -> int:
	if fighter.action in [fighter.Action.OVERHEAD, fighter.Action.FINISH]:
		return 2
	if fighter.action == fighter.Action.RISE:
		return 3
	return int(fighter.strike_side())


func _feedback(message: String) -> void:
	_event = message
	_event_ticks = 22
	player._note(message)


# Called once per swept weapon contact. Damage never clears either fighter's
# input, attack or chain. The attacker still gets the usual impact response.
func contact(source) -> bool:
	var a = source.Action
	var incoming: bool = source == bot
	var defender = player if incoming else bot
	if defender.action == a.DODGE and defender.dodge.evading:
		_feedback("Dodged" if incoming else "Knight dodged")
		return false
	if _attacking(source) and defender.action == a.PARRY and defender._parrying():
		var offset: Vector3 = defender.actor.position - source.actor.position
		var facing: bool = defender.actor.basis.z.dot(offset.normalized()) > 0.45
		if facing and defender.grip_axis(defender.guard.direction) == source.DIRECTIONS[_direction(source)]:
			defender.guard.recoil = 0
			if incoming:
				_stagger = defender.defence.stagger
				_chain = false
				_feedback("Parried")
			else:
				_player_stagger = defender.defence.stagger
				_feedback("Knight parried")
			source.parried = true
			if source.action == a.LIGHT:
				source.reacting = false
			source.queued = false
			source.follow = a.IDLE
			return false
	var base: int = {a.LIGHT: 12, a.HEAVY: 28, a.RISE: 22, a.OVERHEAD: 32,
			a.FINISH: 32, a.BASH: 6, a.KICK: 8}.get(source.action, 0)
	var v: Dictionary = player.tuning.values
	var amount := roundi(base * (v.bot_power if incoming else v.player_power) * 0.01)
	var side := 0 if incoming else 1
	damage[side] += amount
	if not v.endless:
		health[side] = maxi(0, health[side] - amount)
	_feedback(("You   −%d" if incoming else "Knight   −%d") % amount)
	return true


func _decide(v: Dictionary) -> void:
	var a = bot.Action
	bot.steering = Vector2.ZERO
	if bot.action != a.IDLE:
		if _chain and bot._window() and not bot.queued:
			bot.request(a.HEAVY)
			_chain = false
		return
	if _occupied:
		_occupied = false
		_delay = roundi(rng.randi_range(v.bot_min, v.bot_max) * 0.06)
		_reaction = roundi(v.bot_reaction * 0.06)
		_backpedal = 18 if rng.randf() * 100 < v.bot_retreat else 0
	var gap: float = bot.actor.position.distance_to(player.actor.position)
	var desired: float = v.bot_range * 0.01
	var speed: float = v.bot_speed * 0.01
	_delay = maxi(0, _delay - 1)
	if _backpedal > 0:
		_backpedal -= 1
		bot.steering = Vector2.DOWN * speed
		return
	if gap > desired + 0.04:
		bot.steering = Vector2.UP * speed
		_reaction = roundi(v.bot_reaction * 0.06)
		return
	if gap < desired - 0.24 and _delay > 0:
		bot.steering = Vector2.DOWN * speed
	if _reaction > 0:
		_reaction -= 1
		return
	if _delay > 0 or v.bot_pressure == 0:
		return
	if rng.randf() * 100 >= v.bot_pressure:
		_delay = 15
		return
	var roll := rng.randi_range(1, v.bot_light + v.bot_heavy + v.bot_overhead)
	var move = a.LIGHT if roll <= v.bot_light else a.HEAVY
	if roll > v.bot_light + v.bot_heavy:
		move = a.OVERHEAD
	bot.steering = Vector2.ZERO
	_chain = rng.randf() * 100 < v.bot_chain
	var axis := Vector2.ZERO
	if move != a.OVERHEAD:
		axis = Vector2.LEFT if rng.randf() * 100 < v.bot_right else Vector2.RIGHT
	bot.request(move, axis)
	_occupied = true


func tick(stage) -> void:
	var v: Dictionary = stage.tuning.values
	if finished:
		if v.auto_reset:
			_reset_ticks -= 1
			if _reset_ticks <= 0:
				stage.reset()
		return
	_event_ticks = maxi(0, _event_ticks - 1)
	if _stagger == 0:
		var ready := defence.observe(bot.actor.global_transform, stage.actor.global_transform,
				stage.model.human.weapon.global_transform, v)
		if ready and defence.act(bot, v):
			_chain = false
			_occupied = true
		elif ready and defence.pending:
			bot.steering = Vector2.ZERO
		else:
			_decide(v)
	# Resolve both guards on their current tick before the attacking side
	# sweeps the blade. A knight's parry must not be a frame later.
	var defending: bool = bot.action in [bot.Action.PARRY, bot.Action.DODGE] and _stagger == 0
	if defending:
		bot.target.position = stage.actor.position
		bot._step()
	stage.target.position = bot.actor.position
	if _player_stagger > 0:
		_player_stagger -= 1
		if _player_stagger % 3 == 0:
			stage._step()
	else:
		stage._step()
	# The bash and kick move their target. Rebase the knight's authored
	# movement so that the next animation frame retains this displacement.
	var push: Vector3 = stage.target.position - bot.actor.position
	bot.actor.position += push
	bot._start += push
	bot.target.position = stage.actor.position
	# A catch slows the knight's follow-through without holding a static pose.
	if _stagger > 0:
		_stagger -= 1
		if _stagger % 3 == 0:
			bot._step()
	elif not defending:
		bot._step()
	var away: Vector3 = bot.actor.position - stage.actor.position
	if away.length() < 0.86:
		var normal := away.normalized() if not away.is_zero_approx() else Vector3.FORWARD
		var at: Vector3 = (stage.actor.position + normal * 0.86).limit_length(stage.LIMIT)
		bot._start += at - bot.actor.position
		bot.actor.position = at
	stage.target.position = bot.actor.position
	if health.x <= 0 or health.y <= 0:
		finished = true
		_reset_ticks = 120
	stage._view()
	_refresh()
