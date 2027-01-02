extends RefCounted
## A stride starts at left contact. Distances are in the unscaled rig, with -Z forward.
## The player and remote companions share the same clock, leg solver and contact cues.

const Footwork := preload("res://player/footwork.gd")
const REST_PHASE := 0.75
const REST_ANGLE := 0.029
const WALK_SPEED := 3.4
const SNEAK_SPEED := 1.65

# One cycle is two steps. The contact cue lasts one physics tick.
var phase := REST_PHASE
var stride_length: float:
	get:
		return _stride
var touchdown := -1  # -1 for no contact, 0 for left, 1 for right
var curl := 0.0
var _heading := Vector3.FORWARD
var _direction := Vector3.FORWARD
var _extra_drop := 0.0
var _hips: Node3D
var _legs: Array[Leg] = []
var _run := 0.0
var _side := 0.0
var _reverse := 0.0
var _weight := 0.0
var _low := 0.0
var _stride := 0.0  # Distance travelled per cycle, in rig metres.
var _support := 0.0  # Fraction of a cycle that each foot carries weight.
var _braking := 0.0
var _restart := 0.0
var _last_wave := 0.0
var _gait := 0.0
var _rear_side := 1.0  # +1 when the right foot trails, -1 for the left.
var _ready := 0.0
var _guard := 0.0
var _stance := Vector3.ZERO
var _crouch := 0.0
var _normal := Vector3.UP
var _slope := Vector3.UP
var _grade := 0.0
var _last_frame := Basis.IDENTITY
var _counter := Vector3.ZERO
var _steer := 0.0
var _curve := 0.0
var _female := false
var _walk := 0.0  # Blend the narrower footfall pattern out of shuffles and sprints.
var _pace_ratio := 0.0
var _rest_angle := REST_ANGLE


class Leg:
	var sign_x: float
	var thigh: Node3D
	var shin: Node3D
	var foot: Node3D
	var toes: Node3D
	var socket: Vector3
	var pelvis: Vector3
	var upper: float
	var lower: float
	var height: float
	var ball: Vector3
	var sole := Vector3.ZERO
	var ankle: Vector3
	var basis: Basis
	var yaw: float
	var knee_yaw: float
	var twist := 0.0
	var support := 0.0
	var progress := 1.0
	var air := 0.0
	var planted := false
	var adjustment := Vector3.ZERO
	var last_step: Vector3
	var last_yaw: float
	var roll_state: Vector3  # Ankle pitch, toe flexion and sole clearance.
	var last_roll: Vector3
	var rest_yaw: float
	var rest_lift: float

	func _init(human, side: String, hip: Node3D, knee: Node3D) -> void:
		thigh = hip
		shin = knee
		foot = human.joint(side + "Foot")
		toes = human.joint(side + "Toes")
		var rig: Skeleton3D = human.skeleton
		var knee_id := rig.find_bone(shin.name)
		var ankle_id := rig.find_bone(foot.name)
		pelvis = rig.get_bone_global_rest(rig.find_bone("Hips")).origin
		socket = rig.get_bone_rest(rig.find_bone(thigh.name)).origin
		upper = rig.get_bone_rest(knee_id).origin.length()
		lower = rig.get_bone_rest(ankle_id).origin.length()
		height = rig.get_bone_global_rest(ankle_id).origin.y
		ball = rig.get_bone_rest(rig.find_bone(toes.name)).origin
		sign_x = signf(socket.x)

	func remember_pose() -> void:
		last_step = sole
		last_yaw = yaw
		last_roll = roll_state

	func roll(pitch: float, flex: float, lift: float, floor_normal: Vector3) -> void:
		# Hinge about the heel at landing, then about the ball and finally
		# the tips of the toes. Both shoe and bare foot use this same chain.
		roll_state = Vector3(pitch, flex, lift)
		var turn := Basis(Quaternion(Vector3.UP, floor_normal)) * Basis(Vector3.UP, yaw)
		var heel := Vector3(0, -height, 0.068)
		var pivot := heel if pitch > 0 else ball
		var tip := Vector3(0, -height - ball.y, -0.074)
		basis = turn * Basis(Vector3.RIGHT, pitch)
		toes.rotation.x = flex
		ankle = sole + turn * (Vector3.UP * height + pivot) - basis * pivot
		if pitch < 0:
			ankle += turn * tip - basis * toes.basis * tip
		ankle.y += lift - sole.dot(floor_normal) / floor_normal.y

	func reach_limit(hip: Vector3, weight: float) -> float:
		var gap := ankle - hip
		# Keep a little flex at full extension. Move the pelvis, never stretch a bone.
		var length := upper + lower - 0.006 * weight
		var limit := -gap.y - sqrt(maxf(0.0, length * length - gap.x * gap.x - gap.z * gap.z))
		return limit - 0.40 * air

	func bend(hip: Vector3, pelvis_basis: Basis, weight: float, rest_angle: float) -> void:
		# Decelerate the swinging shin before the knee extends completely.
		# This stops a foot in the air tugging the supporting hip down.
		var target := ankle - hip
		var length := upper + lower - 0.006 * weight
		if target.length() > length and air <= 0.0:
			# During a sudden reversal let the foot slide in, keeping the
			# sole at floor height instead of straightening the knee past it.
			var planar := Vector2(target.x, target.z)
			var border := sqrt(maxf(0.0, length * length - target.y * target.y))
			planar = planar.limit_length(border)
			target = Vector3(planar.x, target.y, planar.y)
		var ease := 0.068 * air
		if ease > 0.0 and target.length() > length - ease:
			var excess := (target.length() - length + ease) / ease
			target = target.normalized() * (length - ease * exp(-excess))
		if weight > 0.0:
			var pose := Footwork.solve(target, knee_yaw * weight, upper, lower)
			thigh.quaternion = pelvis_basis.get_rotation_quaternion().inverse() * pose[0]
			shin.quaternion = pose[1]
		else:
			thigh.rotation = Vector3.BACK * sign_x * rest_angle
			shin.rotation = Vector3.ZERO
		foot.basis = (pelvis_basis * thigh.basis * shin.basis).inverse() * basis


func _init(model) -> void:
	_hips = model.human.joint("Hips")
	_legs.append(Leg.new(model.human, "Left", model.left_thigh, model.left_shin))
	_legs.append(Leg.new(model.human, "Right", model.right_thigh, model.right_shin))


func _pace(speed: float, delta: float, velocity: Vector3, scale: Vector3) -> void:
	if not velocity.is_zero_approx():
		# During a reversal the feet pass under the pelvis before reaching
		# the other way. A normalized direction would flip in a single tick.
		var heading := velocity.normalized()
		var follow := 1.0 if _weight < 0.04 else 1.0 - exp(-22.0 * delta)
		_heading = _heading.lerp(heading, follow)
		_direction = _direction.lerp(_heading, follow)
		_side = lerpf(_side, smoothstep(0.26, 1.0, absf(heading.x)), follow)
	_reverse = smoothstep(0.0, 0.8, _direction.z)
	# At the default 3.4 m/s, recover the heel and leave the ground
	# between supports. Reserve the full arm drive and lean for Shift.
	var jog := smoothstep(1.95, WALK_SPEED, speed)
	var sprint := smoothstep(WALK_SPEED, 6.4, speed)
	_run = move_toward(_run, 0.54 * jog + 0.46 * sprint, delta * 6.0)
	_walk = float(_female) * (1.0 - _run) * (1.0 - _side) * (1.0 - 0.72 * _low)
	_walk *= (1.0 - 0.75 * _reverse) * (1.0 - 0.64 * _curve)
	_pace_ratio = smoothstep(0.45, WALK_SPEED, speed)
	# At full pace the stride lengthens and there is a short flight phase.
	# Sideways travel calls for a quicker, shorter step to keep the feet apart.
	var length := lerpf(0.36, 0.95, smoothstep(0.0, WALK_SPEED, speed))
	# Relax the walk by keeping a natural step length at 1.35 m/s.
	# Contacts, shoe sounds and arm swings all use this distance.
	var relaxed := 0.71 * smoothstep(0.0, 1.35, speed)
	length = lerpf(maxf(length, relaxed), length, smoothstep(0.05, 0.2, _grade))
	length = lerpf(length, 1.435, _run)
	length -= 0.095 * jog * (1.0 - sprint)
	length = lerpf(length, 0.41 + 0.30 * smoothstep(0.0, SNEAK_SPEED, speed), _low)
	length *= 1.0 - 0.055 * _walk
	# A taller model takes slightly longer steps at the same game speed.
	length *= lerpf(1.0, scale.y / scale.z, 0.4)
	_stride = 2.0 * length * (1.0 - (0.256 + 0.168 * _low) * _side)
	_stride *= 1.0 - 0.09 * _reverse
	_stride *= 1.0 - 0.48 * _grade
	_stride *= 1.0 - (0.104 + 0.08 * _run) * _curve
	_support = lerpf(lerpf(0.5, 0.26, _run), 0.594, _low)
	_support += 0.041 * _walk * (1.0 - _pace_ratio) * (1.0 - _low)
	_support -= 0.036 * _run * _reverse
	var shuffle := lerpf(lerpf(0.267, 0.164, _run), 0.506, _low)
	_support = lerpf(_support, shuffle, _side)


func _resume() -> void:
	# A quick second tap interrupts the return to idle. Start on the
	# supporting shoe and ease the other shoe into its next swing.
	var left := _legs[0]
	var right := _legs[1]
	var support := left if left.roll_state.z < right.roll_state.z else right
	if maxf(left.roll_state.z, right.roll_state.z) < 0.002:
		support = left if left.sole.dot(_direction) > right.sole.dot(_direction) else right
	var lead := support.sole.dot(_direction)
	_last_wave = phase * TAU
	phase = (0.0 if support == left else 0.5) + clampf(0.235 - 0.33 * lead, 0.14, 0.35)
	_restart = 1.0
	for leg in _legs:
		leg.remember_pose()
		leg.planted = leg == support
		leg.adjustment = Vector3.ZERO
		leg.twist = 0.0
		leg.support = _support


func _advance(speed: float, delta: float, travel_speed: float) -> void:
	# Motion includes the actual travel between network snapshots. Use the
	# announced pace for choosing a gait but cover only the distance moved.
	var distance := minf(travel_speed, 1.8 * speed) * delta
	_restart = move_toward(_restart, 0.0, 7.5 * delta)
	if _weight <= 0.0:
		_braking = 0.0
		_restart = 0.0
	elif speed > 0.01:
		if _braking > 0.0:
			_resume()
		_braking = 0.0
	elif _braking == 0.0:
		_restart = 0.0
		_braking = _gait
		# Settle into a crouch with whichever shoe is already ahead.
		_rear_side = 1.0 if _legs[0].sole.z < _legs[1].sole.z else -1.0
		if _ready > 0.0:
			_rear_side = signf(_stance.y)
		for leg in _legs:
			leg.remember_pose()
	var previous := phase
	phase = fposmod(phase + distance / _stride, 1.0)
	touchdown = -1
	if _weight <= 0.0:
		if _ready > 0.0 and _low == 0.0:
			_rear_side = signf(_stance.y)
		# Step off with the rear foot, keeping the lead foot planted.
		phase = 0.25 if _rear_side > 0.0 and (_ready > 0.0 or _low > 0.0) else REST_PHASE
		phase -= 0.068 * _ready * (1.0 - _low)
	elif phase < previous:
		touchdown = 0
	elif previous < 0.5 and phase >= 0.5:
		touchdown = 1


func _rest_position(leg: Leg) -> Vector3:
	# Lowering at rest is one small step back. The leading foot stays
	# under the player's weight throughout the crouch and rise.
	var rear := leg.sign_x == _rear_side
	var step := smoothstep(0.08, 0.96, _low) if rear else 0.0
	var width := absf(leg.socket.x) + (leg.upper + leg.lower) * sin(_rest_angle)
	var rest := Vector3(leg.sign_x * lerpf(width, 0.173, step), 0, 0.205 * step)
	leg.rest_lift = 0.036 * sin(PI * step)
	leg.rest_yaw = -leg.sign_x * (0.088 if _female else 0.23)
	if _ready > 0.0:
		# The combat stance is wider. Take two short steps to gather
		# the feet, leading shoe first, keeping the other one down.
		var gather := smoothstep(0.5, 1.0, _crouch) if rear else smoothstep(0.0, 0.5, _crouch)
		var combat := Vector3(leg.socket.x + leg.sign_x * _stance.x, 0, leg.sign_x * _stance.y)
		var low := Vector3(leg.sign_x * 0.173, 0, 0.205) if rear else Vector3(leg.sign_x * width, 0, 0)
		rest = rest.lerp(combat.lerp(low, gather), _ready)
		leg.rest_lift = lerpf(leg.rest_lift, 0.028 * sin(PI * gather), _ready)
		var angle := Footwork.toe_angle(_stance, leg.sign_x, _guard)
		leg.rest_yaw = lerpf(leg.rest_yaw, angle, (1.0 - gather) * _ready)
	return rest


func _place(leg: Leg, t: float, previous: Basis, travel: Vector3) -> void:
	# Acceleration can end support early. Decelerating must never yank
	# an airborne shoe back to the ground during the same step.
	if t < leg.progress or _weight < 0.01:
		leg.support = _support
	elif t < leg.support:
		leg.support = minf(leg.support, _support)
	leg.progress = t
	var flight := maxf(0.0, (t - leg.support) / (1.0 - leg.support))
	var rest := _rest_position(leg)
	var pitch := _roll_angle(leg, flight)
	var clearance := lerpf(lerpf(0.055, 0.214, _run), 0.057, _low)
	clearance -= _walk * (0.021 - 0.012 * _pace_ratio)
	clearance *= 1.0 - 0.115 * _side
	# In a shuffle, clear the ground before pulling the trailing foot in.
	var timing := lerpf(0.735, 0.97, maxf(_side, maxf(_run, _low * 0.5)))
	var arc := lerpf(2.0 - 0.35 * _low, 1.26, _side)
	var lift := clearance * pow(sin(PI * pow(flight, timing)), arc)
	_plant(leg, rest, flight, previous, travel, lift < 0.00115)
	# In flight the ankle follows one arc as the shoe levels. Soften the
	# change of pivot from toe to heel without lifting a planted foot.
	var level := maxf(0.0, 0.25 - absf(pitch))
	lift += _walk * 0.275 * level * level * smoothstep(0.0, 0.013, lift)
	# Keep the knee soft as the foot passes the hip. The heel still has
	# a little downward velocity at contact so the knee can absorb it.
	var descent := maxf(0.0, flight - 0.835) / 0.165
	var reach := smoothstep(0.55, 0.835, flight) * (1.0 - descent * descent * (2.0 - descent))
	lift += 0.04 * _walk * _pace_ratio * reach
	lift *= _weight
	# A crouch step at rest must never pick up the supporting foot after
	# walking starts, even if the player toggles sneak on the same tick.
	lift += leg.rest_lift * (1.0 - smoothstep(0.0, 0.21, _gait))
	leg.air = smoothstep(0.0, 0.387, minf(flight, 1.0 - flight)) * _weight
	var flex := minf(0.72, maxf(-pitch, 0.0)) * (1.0 - smoothstep(0.04, 0.62, flight))
	if _braking > 0.0:
		# Set the trailing foot down first. Only then let the supporting
		# leg take a short step home, instead of sliding both soles in.
		var remaining := _gait / _braking
		var settle := smoothstep(0.0, 0.5, remaining) if t < 0.5 else smoothstep(0.5, 1.0, remaining)
		leg.last_step = previous * leg.last_step - travel
		leg.sole = rest.lerp(leg.last_step, settle)
		leg.yaw = lerpf(leg.rest_yaw, leg.last_yaw, settle)
		leg.knee_yaw = leg.yaw
		pitch = leg.last_roll.x * settle
		flex = leg.last_roll.y * settle
		lift = lerpf(leg.rest_lift, leg.last_roll.z, settle)
		lift += minf(0.04, rest.distance_to(leg.last_step) * 0.21) * sin(PI * settle)
		leg.air = smoothstep(0.0, 0.044, lift)
	elif _restart > 0.0:
		var carry := 1.0 - smoothstep(0.0, 1.0, pow(1.0 - _restart, 0.78))
		leg.last_step = previous * leg.last_step - travel
		leg.sole = leg.sole.lerp(leg.last_step, carry)
		leg.yaw = lerpf(leg.yaw, leg.last_yaw, carry)
		leg.knee_yaw = lerpf(leg.knee_yaw, leg.last_yaw, carry)
		pitch = lerpf(pitch, leg.last_roll.x, carry)
		flex = lerpf(flex, leg.last_roll.y, carry)
		lift = lerpf(lift, leg.last_roll.z, carry if t >= 0.5 else smoothstep(0.66, 1.0, _restart))
		leg.air = smoothstep(0.0, 0.044, lift)
	leg.roll(pitch, flex, lift, _slope)


func _plant(leg: Leg, rest: Vector3, flight: float, previous: Basis, travel: Vector3, contact: bool) -> void:
	var lead := 0.413 + _walk * (0.012 - 0.036 * _pace_ratio)
	lead = lerpf(lerpf(lead, 0.297, _run), 0.463, _low)
	lead = lerpf(lead, 0.515, _reverse)
	lead = lerpf(lead, 0.5, _side)
	# Reach farther onto the high side so the downhill leg stays in range.
	lead -= _direction.dot(_slope) * (0.51 - 0.33 * _side)
	# The shoe decelerates relative to the hips just before touching down.
	# Its velocity relative to the floor is zero at both ends of the arc.
	var arc := smoothstep(0.0, 1.0, flight)
	# Brake the swinging foot before the heel reaches the ground. This
	# leaves the last few frames moving at the same speed as the floor.
	var u := minf(1.0, flight / 0.98)
	var landing := u * u * u * (10.0 + u * (6.0 * u - 15.0))
	arc = lerpf(arc, landing, _walk)
	# Collect the inside foot earlier in a shuffle, then slow it before
	# landing. This correction vanishes smoothly at both ends of flight.
	var arc_shift := 4.2 * _side * (flight * (1.0 - flight)) ** 2 * (1.0 - 2.0 * flight)
	var along := _stride * (lerpf(leg.support, _support, arc) * lead - leg.progress + arc)
	var width := lerpf(0.087, 0.117, _low) + (0.174 - 0.018 * _low) * _side
	width -= 0.022 * _walk
	# Leave room between the knees as the player turns through a diagonal.
	width += lerpf(0.068 + 0.016 * _low, 0.013, _side) * _curve
	var diagonal := smoothstep(0.0, 0.32, absf(_direction.x)) * (1.0 - _side) * (1.0 - _low)
	width += 0.062 * diagonal
	var placement := Vector3(leg.sign_x * width, 0, 0) + _direction * along
	placement.x += _direction.x * _stride * arc_shift
	# Keep the inside shoe clear of its partner during a side shuffle.
	placement.x += leg.sign_x * 0.019 * sin(PI * flight) ** 2 * (1.0 - _side)
	var stagger := (0.11 - 0.039 * _low) * _side * _direction.x * (1.0 - 2.0 * _reverse)
	placement.z += leg.sign_x * stagger
	var gap := 1.0 - smoothstep(0.072, 0.23, absf(placement.z))
	var margin := maxf((0.075 - 0.024 * _side - 0.014 * _walk) * gap, 0.068 * _curve)
	placement.x = leg.sign_x * maxf(placement.x * leg.sign_x, margin)
	placement = rest.lerp(placement, _weight)
	var turn := 0.071 - 0.019 * _walk + 0.10 * _low + (0.175 + 0.105 * _reverse) * _side + 0.145 * diagonal
	var yaw := lerpf(leg.rest_yaw, -leg.sign_x * turn, _weight)
	yaw -= 0.21 * _side * _direction.x * (1.0 - _reverse) * _weight
	# Carry the planted sole and toe direction in world space. Release
	# the correction during flight or if a reversal would cross the legs.
	var aim := _steer * _weight
	if contact and _weight > 0.0:
		if leg.planted:
			var fixed := previous * leg.sole - travel
			var toe := previous * Vector3.FORWARD.rotated(Vector3.UP, leg.yaw)
			leg.twist = clampf(atan2(-toe.x, -toe.z) - yaw, -0.63, 0.63) - aim
			var limit := lerpf(0.49, 0.14 + 0.12 * _low, maxf(_curve, maxf(_side, _reverse)))
			leg.adjustment = (fixed - placement).limit_length(limit)
		else:
			leg.twist = 0.0
			leg.adjustment = Vector3.ZERO
	leg.planted = contact or _weight <= 0.0
	var hold := 1.0 if leg.planted else 1.0 - smoothstep(0.0, 0.71, flight)
	if _weight <= 0.0:
		leg.adjustment = Vector3.ZERO
		leg.twist = 0.0
	leg.sole = placement + leg.adjustment * hold
	leg.sole.x = leg.sign_x * maxf(leg.sign_x * leg.sole.x, margin)
	# Share the turn between knee and ankle. The inward toes must leave
	# space for the other boot, even when pivoting in a low stance.
	var foot_yaw := yaw + aim + leg.twist * hold
	leg.knee_yaw = lerpf(yaw, foot_yaw, 0.225)
	var inward := maxf(0.0, (leg.sign_x * leg.sole.x - 0.067) / 0.206)
	leg.yaw = -leg.sign_x * clampf(-leg.sign_x * foot_yaw, -inward, 0.79)


func _roll_angle(leg: Leg, flight: float) -> float:
	var t := leg.progress
	var contact := minf(1.0, t / leg.support)
	var advance := smoothstep(-0.88, 0.88, -_direction.z)
	var heel := lerpf(0.316, 0.15, _run)
	var toe := lerpf(1.13, 1.29, _run)
	heel -= _walk * (0.202 - 0.166 * _pace_ratio)
	toe -= _walk * (0.63 - 0.555 * _pace_ratio)
	var arrival := lerpf(-0.41 + 0.118 * _run, heel, advance)
	var push := lerpf(0.288, -toe, advance)
	# Sneaking starts on the forefoot and rolls down almost flat.
	arrival = lerpf(arrival, -0.092, _low)
	push = lerpf(push, -0.41 * advance, _low)
	var pitch := arrival * (1.0 - smoothstep(0.0, 0.274 + 0.042 * _reverse, contact))
	pitch += push * smoothstep(leg.support * (0.566 - 0.085 * _walk), leg.support + 0.074, t)
	pitch = lerpf(pitch, arrival, smoothstep(0.145, 0.856 - 0.060 * _run, flight))
	return pitch * (1.0 - 0.87 * _side) * _weight


func _lower_body(model, shift: Vector3, wave: float, delta: float) -> void:
	# Sink into the leading knee after contact, rise over the planted foot.
	# Running reaches its lowest point at mid-stance, then leaves the floor.
	var bounce := lerpf(0.014, 0.025, smoothstep(0.25, 0.80, _pace_ratio))
	var dip := 0.05 + bounce * cos(2.0 * wave + 0.174)
	# Rise onto a straighter supporting leg. A short, slow step needs
	# less knee compression than a full stride at the same gait weight.
	var landing := 0.020 + 0.025 * _pace_ratio + (0.001 + 0.020 * _pace_ratio) * cos(2.0 * wave + 0.61)
	dip = lerpf(dip, landing, _walk)
	dip = lerpf(dip, 0.077 + 0.029 * cos(2.0 * wave - 0.146), _reverse)
	dip = lerpf(dip, 0.084 + 0.023 * cos(2.0 * wave - 1.08), _run)
	dip = lerpf(dip, 0.135 + 0.016 * cos(2.0 * wave + 1.16), _side)
	dip = lerpf(dip, 0.26 + 0.013 * cos(2.0 * wave - 0.52), _low)
	var rest := (_legs[0].upper + _legs[0].lower) * (1.0 - cos(_rest_angle)) + 0.26 * _low
	rest = lerpf(rest, _stance.z + 0.04 * _guard, _ready * (1.0 - _low))
	var drop := lerpf(rest, dip, _weight) + 0.112 * _grade
	var hips := _hips.basis
	var limit := 0.034 + 0.31 * _grade
	var needed := 0.0
	var blend := smoothstep(0.0, 0.65, maxf(_ready, maxf(_low, maxf(_weight, _grade * 3.0))))
	for leg in _legs:
		var hip := shift + leg.pelvis + hips * leg.socket
		needed = maxf(needed, leg.reach_limit(hip, blend) - drop)
	# A leg at full reach may yield a few centimetres as we turn. Ease
	# back into the regular bounce as the foot leaves the ground.
	_extra_drop = move_toward(_extra_drop, minf(limit, needed), delta * (0.54 + _grade))
	drop += _extra_drop
	# Keep the collision body and shoulder camera independent of the weight shift.
	model.position.y = -drop * model.rig.scale.y
	model.rig.position = shift * model.rig.scale
	for leg in _legs:
		var hip := shift + leg.pelvis + hips * leg.socket - Vector3.UP * drop
		leg.bend(hip, hips, blend, _rest_angle)


func _upper_body(model, wave: float, swing: float, sway: float) -> void:
	var pitch := (-0.086 - 0.14 * _run - 0.17 * _run * _run) * _weight * -_direction.z
	pitch -= 0.017 * sin(2.0 * wave - 0.38) * _weight
	pitch += _walk * _weight * (0.032 - 0.011 * _pace_ratio + 0.008 * sin(2.0 * wave - 0.38))
	pitch = lerpf(pitch, -0.57 - 0.022 * cos(2.0 * wave) * _weight, _low)
	var twist := (0.113 + 0.06 * _run - 0.036 * _low) * swing
	var roll := (0.035 + 0.025 * _low) * sway - 0.135 * _weight * _direction.x
	roll -= 0.022 * _walk * sway
	twist -= 0.024 * _walk * swing
	var shoulders := Basis.from_euler(Vector3(pitch, twist, roll))
	model.torso.basis = _hips.basis.inverse() * shoulders
	_counter = Vector3(-pitch * 0.84, -twist * 0.86, -roll * 0.86)
	curl = lerpf(0.14 + 0.47 * _run, 0.15, _low) * _weight
	var rest := (1.0 - _weight) * (1.0 - _low)
	# Opposite arm leads the heel. The elbow folds on the way forward,
	# the hand trails the shoulder, and the rear arm opens at the elbow.
	for side: float in [-1.0, 1.0]:
		var arm: Node3D = model.left_arm if side < 0 else model.right_arm
		var elbow: Node3D = model.left_forearm if side < 0 else model.right_forearm
		var hand: Node3D = model.left_hand if side < 0 else model.right_hand
		var drive := side * swing
		var reach := lerpf(0.324, 0.637, _run) * drive
		var balance := _direction.x * side * _weight * cos(wave - 0.20)
		var fold := lerpf(0.335, 1.23, smoothstep(0.0, 0.73, _run)) * _weight + 0.21 * drive + 0.42 * _side * _weight
		var lift := reach - lerpf(0.145, 0.37, _run) * _weight - pitch + 0.125 * balance
		var spread := (0.068 + 0.194 * _side) * _weight + 0.072 * balance
		var lag := sin(wave - 0.23) * _weight * -_direction.z * side
		# Low, asymmetric balance with one hand ready to reach out.
		var clear_knee := maxf(0.22 * _curve, smoothstep(0.09, 0.78, absf(_direction.x))) * _weight
		lift = lerpf(lift, 0.39 - 0.102 * side + 0.345 * drive + 0.125 * balance + 0.21 * clear_knee, _low)
		fold = lerpf(fold, 1.12 - 0.075 * side + 0.15 * drive, _low)
		spread = lerpf(spread, 0.174 - 0.052 * drive + 0.096 * balance + 0.186 * clear_knee, _low)
		# Let the elbows hang slightly behind the shoulders at rest.
		lift -= 0.081 * rest
		fold += 0.178 * rest
		spread += 0.014 * rest
		# The narrower shoulder leaves the elbow farther inside the wrist
		# at rest. Turn the forearm back under it and relax the hand on
		# the return swing. Retain the wide balancing pose while strafing.
		var tuck := 0.0
		var palm_turn := 0.0
		if _female:
			var passing := _walk * _weight * (1.0 - _low)
			var ease := 1.0 - _pace_ratio
			lift += passing * (0.027 - (0.037 + 0.068 * ease) * drive - 0.033 * lag)
			fold -= passing * (0.038 + 0.047 * ease + 0.051 * drive)
			spread -= 0.027 * passing
			var free := 1.0 if not model.human.weapon_id else smoothstep(0.6, 1.0, model.human.stow)
			# Leave room between the glove and trousers on broader hips.
			spread += 0.000085 * (model.appearance.fat + model.appearance.fit) * rest * free
			# As the stance narrows, let the palm arc around the thigh
			# before the elbow settles back against the ribs.
			spread += 0.19 * _gait * rest * free * (1.0 - _gait) ** 2
			tuck = (0.052 * rest + passing * (0.10 + 0.057 * drive)) * free
			palm_turn = -0.24 * rest * free
		arm.rotation = Vector3(lift, side * (0.14 * _low + 0.14 * drive + 0.029 * rest), side * spread)
		var inward := 0.125 * _low + 0.074 * maxf(0.0, drive) + 0.040 * rest
		elbow.rotation = Vector3(fold + 0.10 * lag, 0, -side * (inward + tuck))
		hand.rotation = Vector3(-0.092 * lag - 0.06 * drive - 0.118 * rest,
				side * (0.21 * curl + 0.38 * tuck + palm_turn), side * (0.59 * tuck - 0.07 * drive))


func pose(model, speed: float, delta: float, motion: Vector3, ground: float, normal: Vector3,
		stance_weight: float) -> float:
	var frame: Basis = model.global_basis.orthonormalized()
	var scale: Vector3 = model.rig.scale
	var inverse := frame.inverse()
	var local := inverse * motion
	local.y = 0.0
	if local.is_zero_approx():
		local.z = -speed
	local /= scale
	_gait = model.gait * ground
	_weight = smoothstep(0.0, 1.0, model.gait) * ground
	_crouch = model.crouch
	_low = smoothstep(0.0, 1.0, _crouch) * ground
	_ready = stance_weight
	_guard = model._guard
	_female = model.appearance.gender == "Female"
	_rest_angle = -0.005 if _female else REST_ANGLE
	if _ready > 0.0:
		_stance = Footwork.stance_for(model.human.equipment)
	# Orient both soles to the local ground plane. Ease across triangle
	# boundaries and limit the tilt on sharp edges such as stairs.
	var floor_tilt := Vector3(normal.x, 0, normal.z).limit_length(0.45)
	floor_tilt.y = maxf(normal.y, 0.89)
	_normal = _normal.lerp(floor_tilt, 1.0 - exp(-27.0 * delta))
	_slope = (inverse * _normal * scale).normalized()
	_slope = Vector3.UP.lerp(_slope, ground).normalized()
	_grade = Vector2(_slope.x, _slope.z).length()
	var change := inverse * _last_frame
	var rotation_speed := absf(atan2(change.z.x, change.z.z)) / maxf(delta, 0.001)
	_curve = lerpf(_curve, smoothstep(0.0, 2.45, rotation_speed), 1.0 - exp(-13.0 * delta))
	_pace(speed, delta, local, scale)
	_advance(speed, delta, local.length())
	var wave := phase * TAU
	# Allow the upper body to finish the previous weight transfer even
	# if a new input changes which leg starts the next step.
	var carry := smoothstep(0.0, 1.0, _restart)
	var sway := lerpf(sin(wave - 0.08), sin(_last_wave - 0.08), carry) * _weight
	var swing := lerpf(cos(wave - 0.14), cos(_last_wave - 0.14), carry) * _weight * -_direction.z
	var twist := lerpf(cos(wave + 0.09), cos(_last_wave + 0.09), carry)
	var yaw := twist * _weight * _direction.z * (0.115 + 0.045 * _run + 0.031 * _walk)
	var tilt := sway * (0.048 - 0.025 * _run + 0.023 * _walk)
	_hips.rotation = Vector3(-0.122 * _low, yaw, -tilt)
	var transfer := 0.028 + 0.019 * _low - 0.014 * _run + 0.008 * _walk
	var shift := Vector3(-sway * transfer, 0, 0.057 * _low)
	shift.x += 0.036 * _side * _weight * _direction.x
	shift.z += 0.074 * _low * (1.0 - _weight)
	shift.x -= _rear_side * 0.028 * sin(PI * _low) * (1.0 - _weight)
	var previous := Basis.from_scale(scale.inverse()) * change * Basis.from_scale(scale)
	# Start a turn with the toes pointing into the bend. The body then
	# passes over a planted shoe without twisting the ankle too far.
	var angle := atan2(previous.z.x, previous.z.z)
	var ahead := 0.445 * _stride * _support / maxf(local.length() * delta, 0.001)
	_steer = lerpf(_steer, clampf(-angle * ahead, -0.424, 0.424), 1.0 - exp(-18.0 * delta))
	_last_frame = frame
	_place(_legs[0], phase, previous, local * delta)
	_place(_legs[1], fposmod(phase + 0.5, 1.0), previous, local * delta)
	_lower_body(model, shift, wave, delta)
	_upper_body(model, wave, swing, sway)
	return swing


func steady_head(head: Node3D, weight: float) -> void:
	head.rotation += _counter * weight
