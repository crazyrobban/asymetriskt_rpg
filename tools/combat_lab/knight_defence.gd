extends RefCounted
## Perception receives only the two visible body transforms and the axe pose.
## A read is a guess about direction and time to contact, never a request for
## the opponent's action, input, animation clock or actual strike deadline.
enum Cue { NONE, CUT, DIAGONAL, HIGH, LOW }
const LABELS := ["", "Side draw", "Deep draw", "High lift", "Low load"]
# Typical remaining ticks from these silhouettes at two metres. These are
# deliberately rough: changed tempos, distance and feints can fool the knight.
const ARRIVAL := [0, 23, 58, 29, 38]
const SIDES := [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]
const GUARDS := ["right", "left", "high", "low"]

var rng := RandomNumberGenerator.new()
var read := Cue.NONE
var parry := false
var direction := 0
var reaction := 0
var wait := 0
var pending := false
var message := ""
var _display := 0
var _latched := Cue.NONE
var _previous := Vector3.ZERO
var _seen := false
var _ready_ticks := 0


func reset(seed_value: int) -> void:
	rng.seed = seed_value
	clear()


func clear() -> void:
	_seen = false
	_latched = Cue.NONE
	read = Cue.NONE
	_ready_ticks = 0
	pending = false
	wait = 0
	reaction = 0
	_display = 0
	message = ""


func _roll(chance: int) -> bool:
	return rng.randi_range(1, 100) <= chance


func report(text: String) -> void:
	message = text
	_display = 32


func _recognise(head: Vector3, shaft: Vector3, motion: Vector3) -> Cue:
	# Return through guard rearms detection. Latching prevents repeated
	# attempts during a single draw or its follow-through on the other side.
	if head.z < -0.32 and absf(head.x) > 0.85 and head.y > 1.18 and head.y < 1.55:
		_ready_ticks += 1
		if _ready_ticks >= 3:
			_latched = Cue.NONE
	else:
		_ready_ticks = 0
	if _latched == Cue.NONE:
		if head.z > -0.13 and absf(head.x) > 0.91 and absf(shaft.x) > 0.27 and motion.z > 0.01:
			# During a grip switch the head passes through shoulder height
			# on the way down. Wait until it clears the shoulder.
			if motion.y < -0.035 and head.y >= 1.27 and head.z < 0.4:
				return Cue.NONE
			return Cue.DIAGONAL if head.y < 1.27 else Cue.CUT
		if head.y < 0.76 and head.z < -1.5 and shaft.y < 0.85 and motion.y < -0.01:
			return Cue.LOW
	# Follow-ups can change direction without passing through idle. A low
	# head drawing inward near the floor differs from lifting back to guard.
	if _latched == Cue.DIAGONAL and head.y < 0.33 and head.z < -1.82 and absf(head.x) < 0.75 \
			and motion.x * head.x < -0.003 and motion.z > 0.0:
		return Cue.LOW
	if _latched == Cue.CUT and head.y < 1.12 and head.z > 0.25 and motion.z > 0.02:
		return Cue.DIAGONAL
	if _latched == Cue.LOW and shaft.z > 0.0 and head.z > 0.25 and shaft.y > 1.6 and motion.z > 0.02:
		return Cue.HIGH
	if _latched == Cue.NONE and shaft.y > 1.28 and head.y > 1.76 \
			and head.z > -0.24 and motion.z > 0.01 and shaft.z > -0.26:
		return Cue.HIGH
	return Cue.NONE


func _plan(cue: Cue, head: Vector3, v: Dictionary) -> void:
	var estimate: int = ARRIVAL[cue]
	if _latched == Cue.DIAGONAL and cue == Cue.LOW:
		estimate = 27
	_latched = cue
	if not _roll(v.bot_notice):
		report("Missed the cue")
		return
	read = cue
	direction = 0 if head.x > 0.0 else 1
	if cue == Cue.HIGH:
		direction = 2
	elif cue == Cue.LOW:
		direction = 3
	if not _roll(v.bot_accuracy):
		direction = (direction + rng.randi_range(1, 3)) % 4
	parry = _roll(v.bot_parry)
	reaction = ceili(rng.randi_range(v.bot_read_min, v.bot_read_max) * 0.06)
	var lead := int(v.parry_start + v.parry_active * 0.5) if parry else int(v.dodge_start + v.dodge_active * 0.5)
	var error := roundi(rng.randf_range(-v.bot_error, v.bot_error) * 0.06)
	wait = maxi(reaction, estimate - lead + error)
	pending = true


# True reserves the knight's next action only after the reaction delay.
# Once seen, a feint cannot be un-seen or retargeted to a replacement attack.
func observe(eyes: Transform3D, body: Transform3D, axe: Transform3D, v: Dictionary) -> bool:
	if not v.bot_defend:
		clear()
		return false
	if _display > 0:
		_display -= 1
	else:
		message = "Watching"
	if pending:
		reaction = maxi(0, reaction - 1)
		wait = maxi(0, wait - 1)
	var line := body.origin - eyes.origin
	var visible := line.length() <= 3.25 and -eyes.basis.z.dot(line.normalized()) > 0.4 \
			and body.basis.z.dot(line.normalized()) > 0.25
	if visible:
		var local := body.affine_inverse() * axe
		var head := local * Vector3(0, 0.95, 0)
		if _seen and not pending:
			var cue := _recognise(head, local.origin, head - _previous)
			if cue != Cue.NONE:
				_plan(cue, head, v)
		_previous = head
	_seen = visible
	if not pending:
		return false
	var state := "Reading" if reaction > 0 else ("Parry" if parry else "Dodge")
	message = "%s  ·  %s  ·  %d ms" % [LABELS[read], state, roundi((reaction if reaction > 0 else wait) / 0.06)]
	return reaction == 0


func act(bot, v: Dictionary) -> bool:
	if not pending or wait > 0:
		return false
	pending = false
	var a = bot.Action
	var move = a.PARRY if parry else a.DODGE
	var axis: Vector2 = SIDES[direction]
	if not parry:
		# Step across a vertical line, back away from a broad cut.
		axis = Vector2.DOWN
		if direction >= 2:
			axis = Vector2.RIGHT if _roll(50) else Vector2.LEFT
			var landing: Vector3 = bot.actor.position + bot.actor.basis.x * axis.x * v.dodge_distance
			if landing.length() > bot.LIMIT:
				axis = -axis
		if bot.dodge_wait > 0:
			report("Dodge cooling down")
			return false
	if bot._hold > 0:
		report("In hitstop")
		return false
	if bot.action != a.IDLE:
		if not bot.can_cancel(move, axis) or not _roll(v.bot_redirect):
			report("Committed")
			return false
	bot.steering = Vector2.ZERO
	bot.request(move, axis)
	if bot.action != move:
		report("Too late")
		return false
	report("Parry " + GUARDS[direction] if parry else ("Step back" if axis.y else "Sidestep"))
	return true
