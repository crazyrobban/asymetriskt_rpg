extends RefCounted
## Animate the existing human rig. The collision capsule must clear the whole
## edge before crossing it. The hips, hands and knees cross at different times.

const Motion := preload("res://player/climbing/motion.gd")
const Ledge := preload("res://player/climbing/ledge.gd")
const Footwork := preload("res://player/footwork.gd")
const Gear := preload("res://inventory/gear.gd")

var _hips: Node3D
var _feet: Array[Node3D] = []
var _toes: Array[Node3D] = []
var _upper: Vector3
var _lower: Vector3
var _shoulder: Vector3
var _socket: Vector3
var _thigh: float
var _shin: float
var _waist: Vector3
var _chest: Vector3
var _bones: Array[Node3D] = []
var _previous: Array[Quaternion] = []
var _origin: Vector3
var _last := Motion.FREE
var _blend := 0.0
var _duration := 0.0
var _impact := 0.0


func _init(model) -> void:
	var human: Node3D = model.human
	_hips = human.get_node("Hips")
	for side in ["Left", "Right"]:
		_feet.append(human.get_node(side + "Foot"))
		_toes.append(human.get_node(side + "Toes"))
	_bones = [_hips, model.torso, model.head, model.left_arm, model.right_arm,
			model.left_forearm, model.right_forearm, model.left_hand, model.right_hand,
			model.left_thigh, model.right_thigh, model.left_shin, model.right_shin,
			_feet[0], _feet[1], _toes[0], _toes[1]]
	var rig: Skeleton3D = model.human.skeleton
	_waist = rig.get_bone_rest(rig.find_bone("Hips")).origin
	_chest = rig.get_bone_rest(rig.find_bone("Torso")).origin
	_socket = rig.get_bone_rest(rig.find_bone("RightThigh")).origin
	_thigh = rig.get_bone_rest(rig.find_bone("RightShin")).origin.length()
	_shin = rig.get_bone_rest(rig.find_bone("RightFoot")).origin.length()
	_shoulder = rig.get_bone_rest(rig.find_bone("RightArm")).origin
	_upper = rig.get_bone_rest(rig.find_bone("RightForearm")).origin
	_lower = rig.get_bone_rest(rig.find_bone("RightHand")).origin


func reset() -> void:
	_last = Motion.FREE
	_impact = 0.0
	_blend = 0.0


static func approach(model, weight: float) -> void:
	# Tuck the leading knee outward. Hands come up beside the head before
	# the player arrives, even when a drawn dagger had them facing sideways.
	model.rig.position = model.rig.position.lerp(Vector3(0, 0, 0.11), weight)
	model.torso.rotation = model.torso.rotation.lerp(Vector3(-0.15, 0.0, 0.0), weight)
	model.head.rotation.x = lerpf(model.head.rotation.x, 0.37, weight)
	for side in [-1, 1]:
		var arm: Node3D = model.left_arm if side < 0 else model.right_arm
		var elbow: Node3D = model.left_forearm if side < 0 else model.right_forearm
		arm.rotation = arm.rotation.lerp(Vector3(0.94, 0, side * 0.94), weight)
		elbow.rotation = elbow.rotation.lerp(Vector3(1.65, 0, -side * 0.28), weight)
	model.left_thigh.rotation = model.left_thigh.rotation.lerp(Vector3(0.64, 0.52, -0.31), weight)
	model.left_shin.rotation.x = lerpf(model.left_shin.rotation.x, -1.32, weight)
	model.right_thigh.rotation = model.right_thigh.rotation.lerp(Vector3(0.88, -0.59, 0.54), weight)
	model.right_shin.rotation.x = lerpf(model.right_shin.rotation.x, -1.45, weight)


func prepare(model, pose: Motion, delta: float, jumping: bool) -> void:
	# Sink into the gait solver's planted crouch, then let it blend into
	# walking or sneaking. A landing never locks the next movement input.
	if jumping:
		_impact = 0.0
	elif pose.move == Motion.FREE and _last == Motion.DROP:
		_impact = 0.12
		model._jump = 0.0
	if _impact > 0.0:
		_impact = maxf(0.0, _impact - delta)
		model.crouch = maxf(model.crouch, 0.96 * (1.0 - smoothstep(0.0, 0.12, _impact)))
	if _last == pose.move:
		return
	# Capture the actual outgoing controls, including interrupted turns and
	# one-frame braces. The first airborne frame can have either foot leading.
	_duration = 0.0
	match pose.move:
		Motion.BRACE, Motion.KICK: _duration = 0.085
		Motion.CATCH, Motion.VAULT: _duration = 0.075
		Motion.DROP: _duration = 0.12
		Motion.FREE:
			if _last == Motion.VAULT:
				model._jump = 0.0
				_duration = 0.088
			elif _last == Motion.PULL:
				model._jump = 0.0
			elif _impact > 0.0:
				_duration = 0.075
			else:
				_duration = 0.13
	_blend = _duration
	_last = pose.move
	if _duration > 0.0:
		_origin = model.rig.position + Vector3.UP * model.position.y
		_previous.clear()
		for bone in _bones:
			_previous.append(bone.quaternion)


# Ease limbs out to their physical length. An exact cutoff whips the knee or
# elbow straight on the last frame of a long reach.
func _soft_reach(offset: Vector3, limit: float, ease: float) -> Vector3:
	var beyond := offset.length() - (limit - ease)
	if ease <= 0.0001:
		return offset.limit_length(limit)
	if beyond <= 0.0:
		return offset
	return offset.normalized() * (limit - ease * exp(-beyond / ease))


func _arm(model, side: float, wrist: Vector3, lean: float, release: float, flat := false) -> void:
	var arm: Node3D = model.left_arm if side < 0 else model.right_arm
	var forearm: Node3D = model.left_forearm if side < 0 else model.right_forearm
	var hand: Node3D = model.left_hand if side < 0 else model.right_hand
	var mirror := Vector3(side, 1, 1)
	var chest: Basis = _hips.basis * model.torso.basis
	var root := _waist + _hips.basis * _chest + chest * (_shoulder * mirror)
	var a := _upper * mirror
	var b := _lower * mirror
	var reach := _soft_reach(wrist - root, a.length() + b.length() - 0.001, 0.018 + 0.063 * lean)
	var distance := maxf(reach.length(), 0.001)
	var line := reach / distance
	var along := (distance * distance + a.length_squared() - b.length_squared()) / (2.0 * distance)
	# Keep the elbows out beside the ribs as the shoulders rise above the hands.
	var bend := Vector3(side * 0.74, -0.5 + lean * 0.48, 0.88).slide(line).normalized()
	var elbow := line * along + bend * sqrt(maxf(0.0, a.length_squared() - along * along))
	var palm := Basis(side * Vector3.UP, Vector3.BACK, side * Vector3.RIGHT)
	if flat:
		palm = Basis(side * Vector3.BACK, Vector3.DOWN, side * Vector3.RIGHT)
	# Start with the arm forward. An overhead reach can be almost exactly
	# opposite the rest direction, making a rotation from rest ambiguous.
	var front := Basis(Vector3.RIGHT, 1.4)
	var upper := Basis(Quaternion((front * a).normalized(), elbow.normalized())) * front
	# Carry part of the roll in the forearm, leaving the palm flat on the stone.
	var guide := upper.slerp(palm, 0.70)
	var lower := Basis(Quaternion((guide * b).normalized(), (reach - elbow).normalized())) * guide
	var free_arm := Basis.from_euler(Vector3(0.24 - lean * 0.26, 0.21 * side, 0.21 * side))
	var free_elbow := Basis.from_euler(Vector3(0.34 + 0.65 * lean, 0, -0.14 * side))
	var free_hand := Basis.from_euler(Vector3(-0.1, 0.13 * side, 0))
	arm.basis = (chest.inverse() * upper).slerp(free_arm, release)
	forearm.basis = (upper.inverse() * lower).slerp(free_elbow, release)
	hand.basis = (lower.inverse() * palm).slerp(free_hand, release)


func _leg(model, side: float, ankle: Vector3, yaw: float, pitch: float, ease := 0.085) -> void:
	var thigh: Node3D = model.left_thigh if side < 0 else model.right_thigh
	var shin: Node3D = model.left_shin if side < 0 else model.right_shin
	var foot := _feet[0 if side < 0 else 1]
	var socket := _waist + _hips.basis * (_socket * Vector3(side, 1, 1))
	var lift := 0.98 * smoothstep(-0.49, -0.02, ankle.y - socket.y)
	var reach := _soft_reach(ankle - socket, _thigh + _shin - 0.001, ease)
	var leg := Footwork.solve(reach, yaw, _thigh, _shin, lift)
	thigh.quaternion = _hips.quaternion.inverse() * leg[0]
	shin.quaternion = leg[1]
	var shoe := Basis(Vector3.UP, yaw * 0.38) * Basis(Vector3.RIGHT, pitch)
	foot.basis = (_hips.basis * thigh.basis * shin.basis).inverse() * shoe


func _ankle(model, side: float, rim: Vector3, pose: Motion, slide: float, step: float) -> void:
	var t := pose.ascent
	var lead := side > 0
	var ankle := Vector3(side * 0.20 + slide, -1.43 if lead else -1.62, 0.187 if lead else 0.204)
	if not model.human.equipment & Gear.SLOT_MASKS.Shoes:
		ankle.z -= 0.008 if lead else 0.019
	ankle.z += step * 0.08
	var yaw := 1.18 if lead else 0.87
	var pitch := 0.64 if lead else 0.33
	ankle.y += 0.10 * step
	if pose.open_below:
		# Let the boots trail the hips on a beam. Tuck both legs just
		# before the leading knee swings up and over the edge.
		var swing := sin(4.0 * PI * pose.phase) * 0.045 if pose.move == Motion.HANG else 0.0
		if pose.move == Motion.CATCH:
			swing = -0.21 * sin(pose.phase * PI)
		var loose := 1.0 - smoothstep(0.06, 0.37, t)
		var trail := Vector3(side * 0.118 - slide * 0.58, -1.60 if lead else -1.73, 0.72 if lead else 0.53)
		trail.z += swing + 0.12 * step
		ankle = ankle.lerp(trail, loose)
		yaw = lerpf(yaw, 0.31 if lead else 0.16, loose)
		pitch = lerpf(pitch, -0.69 if lead else -0.50, loose)
	# Drive off the left boot, bring the right knee around the elbow and
	# plant that foot on the coping before the second foot leaves the wall.
	if lead:
		ankle = ankle.lerp(Vector3(0.38, -0.36, 0.33), smoothstep(0.06, 0.44, t))
		ankle = ankle.lerp(Vector3(0.45, 0.122, 0.31), smoothstep(0.37, 0.55, t))
		ankle = ankle.lerp(Vector3(0.302, 0.092, -0.42), smoothstep(0.514, 0.724, t))
		yaw = lerpf(yaw, 1.34, smoothstep(0.08, 0.48, t))
		pitch = lerpf(pitch, -0.34, smoothstep(0.16, 0.45, t))
		pitch *= 1.0 - smoothstep(0.45, 0.68, t)
	else:
		ankle = ankle.lerp(Vector3(-0.22, -0.59, 0.208), smoothstep(0.08, 0.45, t))
		ankle = ankle.lerp(Vector3(-0.20, -0.16, 0.43), smoothstep(0.43, 0.63, t))
		ankle = ankle.lerp(Vector3(-0.23, 0.235, 0.32), smoothstep(0.59, 0.765, t))
		# Open the trailing knee to clear the wall as the hips move over it.
		yaw += 0.29 * smoothstep(0.15, 0.43, t) * (1.0 - smoothstep(0.51, 0.72, t))
		pitch = lerpf(pitch, -0.88, smoothstep(0.40, 0.66, t))
		pitch *= 1.0 - smoothstep(0.75, 0.94, t)
	var finish := smoothstep(0.76, 0.985, t)
	ankle = ankle.lerp(Vector3(side * 0.13, 0.092, -Ledge.STEP_IN), finish)
	yaw = lerpf(yaw, 0.09, smoothstep(0.58 if lead else 0.72, 0.98, t))
	_leg(model, side, rim + ankle, -side * yaw, pitch, 0.11 * (1.0 - finish))


func _support(model, pose: Motion) -> void:
	var scale: Vector3 = model.rig.scale
	var t := pose.ascent
	var high := smoothstep(0.0, 0.45, t)
	var across := smoothstep(0.36, 0.65, t)
	var stand := smoothstep(0.61, 1.0, t)
	var lean := smoothstep(0.21, 0.59, t) * (1.0 - smoothstep(0.66, 0.99, t))
	var phase := pose.phase
	var breath := sin(TAU * phase) if pose.move == Motion.HANG else 0.0
	var step := 0.0
	if pose.move == Motion.LEFT or pose.move == Motion.RIGHT:
		step = -1.0 if pose.move == Motion.LEFT else 1.0
	var stride := step * sin(phase * PI)
	var load := sin(t * PI)
	var impact := sin(phase * PI) if pose.move == Motion.CATCH else 0.0
	var sway := breath * 0.011 + stride * 0.032 + 0.04 * load
	var lift := -0.89 + 0.865 * high + 0.25 * across + 0.695 * stand
	var depth := 0.44 - 0.13 * smoothstep(0.05, 0.32, t) - 0.12 * across
	depth -= 0.77 * smoothstep(0.57, 0.98, t)
	if pose.move == Motion.CATCH:
		# Let the body swing below the hands as they arrest the fall.
		# A short Rogue can reach a high lip without stretching through it.
		lift = maxf(_waist.y - pose.height / scale.y - 0.13 * impact, -0.89 + 0.038 * impact)
		depth += 0.046 * impact
	lift += 0.012 * breath + 0.064 * absf(stride)
	var rim := Vector3(0, pose.height / scale.y, -pose.distance / scale.z)
	var shift := rim + Vector3(sway, lift - _waist.y, depth)
	model.rig.position = shift * scale
	model.position.y = 0.0
	_hips.rotation = Vector3(-0.25 * lean, -0.245 * load, 0.052 * (1.0 - stand) + 0.10 * stride)
	var pitch := -0.27 * (1.0 - stand) - 0.95 * lean
	model.torso.basis = _hips.basis.inverse() * Basis.from_euler(Vector3(pitch, -0.13 * stride, -0.03 * load))
	model.head.rotation = Vector3(0.60 * (1.0 - stand) + 0.18 * lean, -0.32 * stride, 0)
	var rest := 0.033 if model.human.equipment & Gear.SLOT_MASKS.Gloves else 0.047
	for side in [-1.0, 1.0]:
		var lead: bool = side == step
		var hand_t := smoothstep(0.0, 0.44, phase) if lead else smoothstep(0.55, 1.0, phase)
		var slide := step * Ledge.STEP * (hand_t - smoothstep(0.0, 1.0, phase))
		var reach := absf(step) * sin(PI * hand_t)
		var wrist := rim + Vector3(side * 0.294 + slide, rest + 0.059 * reach, 0.042 + 0.04 * reach)
		var release := smoothstep(0.59, 0.79, t) if side > 0 else smoothstep(0.64, 0.82, t)
		wrist.y += 0.045 * smoothstep(0.0, 0.30, release)
		_arm(model, side, wrist - shift, lean, release)
		_ankle(model, side, rim - shift, pose, slide, reach)


func _brace(model, t: float) -> void:
	var coil := smoothstep(0.0, 0.32, t)
	var slip := smoothstep(0.58, 1.0, t)
	model.rig.position = Vector3(0, -0.07 * coil, 0.11)
	model.position.y = 0.0
	_hips.rotation = Vector3(-0.02, 0.22, -0.06)
	model.torso.rotation = Vector3(-0.14, -0.49, -0.13)
	model.head.rotation = Vector3(0.29, -0.86 * coil, 0.0)
	var wall: float = -0.32 - model.rig.position.z
	var palm: float = wall + (0.033 if model.human.equipment & Gear.SLOT_MASKS.Gloves else 0.047)
	_arm(model, -1.0, Vector3(-0.33, 1.36 - 0.05 * slip, palm), 0.15, 0.0, true)
	_arm(model, 1.0, Vector3(0.31, 1.67 - 0.08 * slip, palm), 0.0, 0.0, true)
	var heel := 0.13 if model.human.equipment & Gear.SLOT_MASKS.Shoes else 0.141
	_leg(model, 1.0, Vector3(0.24, 0.57 - 0.12 * slip, wall + heel), -1.24, 1.18)
	_leg(model, -1.0, Vector3(-0.20, 0.185, -0.08 + 0.12 * coil), 0.38, -0.35)


func _spring(model, t: float) -> void:
	var press := smoothstep(0.0, 0.28, t)
	var turn := smoothstep(0.11, 0.59, t)
	var reach := smoothstep(0.53, 0.87, t)
	model.rig.position = Vector3(0, -0.084 * (1.0 - press), 0.09 * (1.0 - press))
	model.position.y = 0.0
	_hips.rotation = Vector3(0, 0.25 * sin(t * PI), -0.11 * (1.0 - press))
	model.torso.rotation = Vector3(-0.175 + sin(PI * t) * 0.23, -0.6 * (1.0 - turn), -0.18 * sin(PI * t))
	model.head.rotation = Vector3(0.25, -0.64 * (1.0 - turn), 0.0)
	# Compress one leg against the wall, then extend and sweep it behind.
	model.right_thigh.rotation = Vector3(1.40 - 1.79 * press + 0.61 * reach,
			-0.65 * (1.0 - press), 0.39 - 0.30 * press)
	model.right_shin.rotation.x = -1.92 + 1.73 * press - 0.97 * reach
	model.left_thigh.rotation = Vector3(0.38 + 0.82 * press - 0.72 * reach, 0.14, -0.17)
	model.left_shin.rotation.x = -0.92 - 0.47 * press + 0.88 * reach
	_feet[0].rotation.x = -0.42
	_feet[1].rotation.x = 0.86 - 1.42 * press
	model.left_arm.rotation = Vector3(0.65 - 1.21 * press + 2.45 * reach, 0.25, -0.57)
	model.right_arm.rotation = Vector3(1.04 + 0.53 * press + 0.39 * reach, -0.32, 0.58)
	model.left_forearm.rotation = Vector3(1.02 - 0.65 * press, 0, 0.09)
	model.right_forearm.rotation = Vector3(1.23 - 0.87 * press, 0, -0.20)


func _fall(model, t: float) -> void:
	var release := smoothstep(0.0, 0.72, t)
	var land := smoothstep(0.4, 1.0, t)
	model.rig.position = Vector3.ZERO
	model.position.y = 0.0
	_hips.rotation = Vector3(0.0, -0.14 * sin(PI * t), 0.07 * (1.0 - land))
	model.torso.rotation = Vector3(-0.16 + 0.26 * sin(PI * t), 0, 0)
	model.head.rotation = Vector3(0.29 - 0.42 * release, 0, 0)
	model.left_arm.rotation = Vector3(2.30 - 2.28 * release, 0.0, -0.44 - 0.62 * release)
	model.right_arm.rotation = Vector3(2.53 - 2.27 * release, 0.0, 0.34 + 0.54 * release)
	model.left_forearm.rotation.x = 0.48 - 0.24 * release
	model.right_forearm.rotation.x = 0.36
	model.left_thigh.rotation = Vector3(0.36 - 0.26 * land, 0, -0.15)
	model.right_thigh.rotation = Vector3(1.08 - 0.72 * land, 0, 0.17)
	model.left_shin.rotation.x = -0.89 + 0.57 * land
	model.right_shin.rotation.x = -1.61 + 1.18 * land
	_feet[1].rotation.x = -0.42
	_feet[0].rotation.x = -0.27


# The capsule clears the whole rail first. Move the hips in a smoother arc,
# planting the left palm while the knees swing past on the right.
func _vault(model, pose: Motion) -> void:
	var scale: Vector3 = model.rig.scale
	var t := pose.phase
	var lean := smoothstep(0.0, 0.28, t) * (1.0 - smoothstep(0.58, 0.98, t))
	var over := smoothstep(0.13, 0.47, t) * (1.0 - smoothstep(0.56, 0.91, t))
	var dip := sin(PI * smoothstep(0.0, 0.27, t)) + sin(PI * smoothstep(0.77, 1.0, t))
	var rail := Vector3(0, pose.height / scale.y, -pose.distance / scale.z)
	var shift := Vector3(0.065 * over, -0.108 * dip, 0)
	# Ease between the two ground positions through a rail-relative frame.
	var weight := smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.89, 1.0, t))
	# Keep the torso independent of the capsule's rapid vertical sweep.
	var rise := lerpf(0.935 / scale.y, _waist.y - 0.356, over)
	shift.y += (rail.y - rise) * weight
	shift.z = (rail.z + lerpf(0.57, -0.75, smoothstep(0.17, 0.85, t))) * lean
	model.rig.position = shift * scale
	model.position.y = 0.0
	_hips.rotation = Vector3(-0.15 * over, -0.58 * over, 0.24 * over)
	model.torso.basis = _hips.basis.inverse() * Basis.from_euler(Vector3(-0.84 * lean, 0.18 * over, 0.59 * over))
	model.head.rotation = Vector3(0.52 * lean, -0.3 * over, -0.25 * over)
	var release := smoothstep(0.47, 0.66, t)
	_arm(model, -1.0, rail - shift + Vector3(-0.39, 0.038, 0), lean, release)
	model.right_arm.rotation = Vector3(-0.42 * lean, -0.18 * over, 0.18 + 0.97 * lean)
	model.right_forearm.rotation = Vector3(0.40 + 0.37 * over, 0, -0.18)
	model.right_hand.rotation = Vector3.ZERO
	for side in [-1.0, 1.0]:
		var lead: bool = side > 0
		var clock: float = t + (0.039 if lead else -0.038)
		var clear := smoothstep(0.13, 0.42, clock) * (1.0 - smoothstep(0.65, 0.92, clock))
		var ankle := Vector3(0.145 * side, 0.092 - shift.y, -0.12 * side - shift.z)
		var tuck := Vector3(0.36 + 0.114 * side, _waist.y - 0.076, 0.15 - 0.19 * side)
		_leg(model, side, ankle.lerp(tuck, clear), -0.09 * side - 0.88 * clear, 0.52 * clear, 0.055 * clear)


func apply(model, pose: Motion, delta: float) -> void:
	if not pose.active and _blend <= 0.0:
		return
	if pose.active:
		for toe in _toes:
			toe.rotation = Vector3.ZERO
	match pose.move:
		Motion.FREE: pass
		Motion.BRACE: _brace(model, pose.phase)
		Motion.KICK: _spring(model, pose.phase)
		Motion.DROP: _fall(model, pose.phase)
		Motion.VAULT: _vault(model, pose)
		_: _support(model, pose)
	if _blend > 0.0:
		_blend = maxf(0.0, _blend - delta)
		var weight := smoothstep(0.0, _duration, _blend)
		for i in _bones.size():
			_bones[i].quaternion = _bones[i].quaternion.slerp(_previous[i], weight)
		model.rig.position = model.rig.position.lerp(_origin - Vector3.UP * model.position.y, weight)
