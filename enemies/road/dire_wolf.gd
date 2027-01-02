extends "res://enemies/road/road_enemy.gd"
## A pounce commits to a landing point. The rig lifts the paws and spine
## while the body sweeps along the ground, so walls still stop the leap.

const Ragdoll := preload("res://enemies/road/wolf_ragdoll.gd")
const LAUNCH := 10.0 / Motion.FPS
const LAND := 23.0 / Motion.FPS
const CONTACT := 24.0 / Motion.FPS
const BITE_GAP := 1.37
const LEAP := 6.66 # Twice the old 4.70 m approach minus 1.37 m bite gap.
const WALK_SPEED := 1.25
const CIRCLE_TIME := 0.88
const COOLDOWN := 4.5
const WAKE_TIME := 0.46

var sleeping := false
var _waking := 0.0
var _slope := Quaternion.IDENTITY
var _cooldown := 0.0
var _travel := Vector3.ZERO
var _guarded := false
var _circle := CIRCLE_TIME
var _side := 1.0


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
	# Tilt only the mesh. Keep the collision body upright on hillsides.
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


func hunt(side: int) -> void:
	_circle = CIRCLE_TIME
	_side = side
	choose_strike(false)


func pounce() -> void:
	choose_strike(false)
	motion.swing = Motion.POUNCE
	windup = CONTACT
	recovery = motion.swing_length - windup + 0.29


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
	var turn := 0.0
	if state == State.CHASE and velocity.length_squared() > 0.1:
		# A circling animal keeps its gaze on the quarry. The replicated
		# heading and velocity encode which shoulder is facing the player.
		var lateral := global_basis.x.dot(velocity.normalized())
		turn = clampf(lateral * 2.45, -1.0, 1.0)
	motion.look_side = move_toward(motion.look_side, turn, delta * 6.0)
	if sleeping:
		motion.sleep(delta)
		return
	if _waking > 0.0:
		_waking = maxf(0.0, _waking - delta)
		$Model.quaternion = Quaternion.IDENTITY.slerp(_slope, smoothstep(0.0, WAKE_TIME, _waking))
	elif patrol.is_valid():
		# A long, level spine otherwise buries the front paws when walking
		# uphill. Follow the floor through turns, then level for combat so
		# the guest and host agree on the authored bite contact.
		if state == State.IDLE and is_on_floor():
			_slope = Quaternion(Vector3.UP, (global_basis.inverse() * get_floor_normal()).normalized())
		var tilt := _slope if state == State.IDLE else Quaternion.IDENTITY
		$Model.quaternion = $Model.quaternion.slerp(tilt, 1.0 - exp(-13.0 * delta))
	_cooldown = maxf(0.0, _cooldown - delta)
	if state == State.IDLE and velocity.length_squared() > 0.01:
		motion.expression(delta)
		motion.walk(delta, velocity.length() / WALK_SPEED)
		return
	super(delta)


func _fight(delta: float, offset: Vector3, distance: float) -> void:
	if _waking > 0.0:
		return
	if state == State.CHASE:
		if motion.swing == Motion.POUNCE:
			choose_strike(false)
		if patrol.is_valid() and distance <= LEAP + BITE_GAP + 0.1 and _line_clear():
			if _circle > 0.0 and offset.length_squared() > 0.01:
				_flank(delta, offset)
				return
			if _cooldown <= 0.0 and distance >= 2.5 and distance <= LEAP + BITE_GAP \
					and absf(target.global_position.y - global_position.y) < 1.2:
				rotation.y = atan2(-offset.x, -offset.z)
				_travel = offset.normalized() * (offset.length() - BITE_GAP)
				_cooldown = COOLDOWN
				pounce()
				state = State.SWING
				elapsed = 0.0
				return
	if state == State.RECOVER and elapsed >= recovery:
		_side *= -1.0
		_circle = CIRCLE_TIME * 0.8
	if state == State.SWING and motion.swing == Motion.POUNCE:
		# Integrate the authored flight interval even on a partial tick.
		var before := clampf(elapsed - delta, LAUNCH, LAND)
		var after := clampf(elapsed, LAUNCH, LAND)
		velocity = _travel * ((after - before) / ((LAND - LAUNCH) * delta))
		_guarded = target.is_blocking
	super(delta, offset, distance)


func _flank(delta: float, offset: Vector3) -> void:
	var toward := offset.normalized()
	var radius := clampf(offset.length(), 2.2, LEAP + BITE_GAP - 0.025)
	var pace := minf(3.2, radius * 0.95)
	# Follow an arc instead of adding a tangent every tick (which drifts
	# outward). Choose the other flank if a trunk or wall blocks this one.
	var next := toward.rotated(Vector3.UP, _side * pace * delta / radius)
	var step := offset - next * move_toward(offset.length(), radius, 1.35 * delta)
	var probe := global_transform.translated(Vector3.UP * 0.2)
	if test_move(probe, step.normalized() * 0.44):
		_side *= -1.0
		step = toward.rotated(Vector3.UP, -_side * PI / 2.0) * pace * delta
	velocity = step / delta
	var body_angle := atan2(-velocity.x, -velocity.z) + 0.36 * _side
	rotation.y = lerp_angle(rotation.y, body_angle, minf(1.0, delta * 14.0))
	_circle -= delta


func _impact(result: String) -> void:
	# A partial block can still cost HP. The shield may have just broken.
	if motion.swing == Motion.POUNCE and _guarded and result not in ["Miss", "Dodged"] and target.health > 0:
		target.push_back(-global_basis.z)


func _die(impulse: Vector3) -> void:
	sleeping = false
	motion.look_side = 0.0
	if not is_visible_in_tree():
		# A remote kill may occur in an unloaded zone with no terrain.
		# Record a resting pose now, without running a fall through the void.
		$Model.quaternion = Quaternion.IDENTITY
		super(impulse)
		fall_pose(motion.fall_length)
		set_physics_process(false)
		return
	_stop_fighting()
	motion.player.stop(true)
	motion.settle()
	var remains := Ragdoll.new()
	remains.name = "Ragdoll"
	add_child(remains)
	remains.start(motion.rig, impulse, velocity)
	velocity = Vector3.ZERO
