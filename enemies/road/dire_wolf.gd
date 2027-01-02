extends "res://enemies/road/road_enemy.gd"
## A pounce commits to a landing point. The rig lifts the paws and spine
## while the body sweeps along the ground, so walls still stop the leap.

const LAUNCH := 10.0 / Motion.FPS
const LAND := 16.5 / Motion.FPS
const COOLDOWN := 4.5
const WAKE_TIME := 0.46

var sleeping := false
var _waking := 0.0
var _slope := Quaternion.IDENTITY
var _cooldown := 0.0
var _travel := Vector3.ZERO
var _guarded := false


func _ready() -> void:
	super()
	strike.connect(_impact)


func rest(phase: float) -> void:
	sleeping = true
	$Collision.shape.height = body_radius * 2.0
	$Collision.position.y = body_radius
	$Flank.position.y = $Flank.shape.radius
	motion.player.play(Motion.SLEEP, 0.0)
	motion.sleep(phase)


func lie_on(normal: Vector3) -> void:
	# Tilt just the resting mesh. Keep the physics body upright so that
	# waking on a hillside cannot push it through the terrain.
	_slope = Quaternion(Vector3.UP, (global_basis.inverse() * normal).normalized())
	$Model.quaternion = _slope


func wake() -> void:
	if not sleeping:
		return
	sleeping = false
	$Collision.shape.height = body_height
	$Collision.position.y = body_height * 0.5
	$Flank.position.y = 0.61 * body_height
	_waking = WAKE_TIME
	motion.player.play(Motion.IDLE, WAKE_TIME)


func combat_hint() -> String:
	if sleeping:
		return "Sleeping"
	if state == State.SWING and motion.swing == Motion.POUNCE:
		return "Pounce"
	return super()


func _react_to_hit() -> void:
	wake()
	super()


func _animate(delta: float) -> void:
	if sleeping:
		motion.sleep(delta)
		return
	if _waking > 0.0:
		_waking = maxf(0.0, _waking - delta)
		$Model.quaternion = Quaternion.IDENTITY.slerp(_slope, smoothstep(0.0, WAKE_TIME, _waking))
	_cooldown = maxf(0.0, _cooldown - delta)
	super(delta)


func _fight(delta: float, offset: Vector3, distance: float) -> void:
	if _waking > 0.0:
		return
	if state == State.CHASE:
		if motion.swing == Motion.POUNCE:
			choose_strike(false)
		if patrol.is_valid() and _cooldown <= 0.0 and distance >= 2.5 and distance <= 4.7 \
				and absf(target.global_position.y - global_position.y) < 1.2 and _line_clear():
			rotation.y = atan2(-offset.x, -offset.z)
			_travel = offset.normalized() * (offset.length() - 1.37)
			_cooldown = COOLDOWN
			choose_strike(false)
			motion.swing = Motion.POUNCE
			state = State.SWING
			elapsed = 0.0
			return
	if state == State.SWING and motion.swing == Motion.POUNCE:
		# Integrate the authored flight interval even on a partial tick.
		var before := clampf(elapsed - delta, LAUNCH, LAND)
		var after := clampf(elapsed, LAUNCH, LAND)
		velocity = _travel * ((after - before) / ((LAND - LAUNCH) * delta))
		_guarded = target.is_blocking
	super(delta, offset, distance)


func _impact(result: String) -> void:
	# A partial block can still cost HP. The shield may have just broken.
	if motion.swing == Motion.POUNCE and _guarded and result not in ["Miss", "Dodged"] and target.health > 0:
		target.push_back(-global_basis.z)


func _die(impulse: Vector3) -> void:
	if sleeping or _waking > 0.0:
		sleeping = false
		$Model.quaternion = Quaternion.IDENTITY
	super(impulse)
