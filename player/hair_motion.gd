extends RefCounted
## Cosmetic spring chains in head space. Each joint rotates, so a lock
## keeps its length when the character steps, turns or changes speed.

const STEP := 1.0 / 120.0
const PROFILES := {
	# Number of moving links at the nape, behind each ear and beside each cheek.
	"Ponytail": Vector3i(5, 0, 2),
	"Bun": Vector3i(0, 0, 2),
	"Bob": Vector3i(0, 3, 2),
	"LongBraid": Vector3i(5, 0, 2),
	"TwinBraids": Vector3i(0, 0, 5),
	"CrownBraid": Vector3i(0, 0, 2),
	"LooseWaves": Vector3i(5, 5, 5),
	"Ringlets": Vector3i(3, 3, 2),
}

var _rig: Skeleton3D
var _head: int
var _torso: int
var _chains: Array[Chain] = []
var _style := ""
var _cape := false
var _bulk := 0.0
var _mantle := 0.0
var _female := false
var _tilt := 0.0
var _shell := Vector2.ZERO
var _chest := 0.0
var _last_frame: Transform3D
var _started := false


class Chain:
	var bones := PackedInt32Array()
	var rest := PackedVector3Array()
	var angles := PackedVector2Array()
	var rates := PackedVector2Array()
	var velocity := Vector3.ZERO
	var front: bool
	var stiffness: float
	var tail := false

	func _init(rig: Skeleton3D, section: String, count: int) -> void:
		front = section.ends_with("Curl")
		stiffness = 21.0 if count <= 3 else 15.0
		for i in count:
			var id := rig.find_bone("Hair" + section + str(i + 1))
			bones.append(id)
			rest.append(rig.get_bone_global_rest(id).origin)
		rest.append(rest[-1] + Vector3.DOWN * 0.077)
		angles.resize(count)
		rates.resize(count)

	func clear(rig: Skeleton3D) -> void:
		for id in bones:
			rig.set_bone_pose_rotation(id, Quaternion.IDENTITY)
		rates.fill(Vector2.ZERO)
		angles.fill(Vector2.ZERO)
		velocity = Vector3.ZERO

	func integrate(delta: float, impulse: Vector3, target: Vector2) -> void:
		# A change of head velocity kicks each chain once. Damped springs
		# transmit the bend toward the ends with a small delay per link.
		var kick := Vector2(impulse.x, impulse.z - 0.26 * impulse.y)
		if tail:
			# The high tie pivots behind the skull. As the body falls, the
			# free end floats outward. Landing damps it against the mantle.
			kick = Vector2(impulse.x * 1.65, impulse.z + impulse.y * 0.61)
		var steps := ceili(delta / STEP)
		var dt := delta / steps
		for step in steps:
			var parent := target
			for i in bones.size():
				var t := float(i + 1) / bones.size()
				var freq := stiffness * (1.42 - 0.55 * t)
				if step == 0:
					rates[i] += kick * (0.78 + 1.35 * t)
				var goal := target.lerp(parent, 0.52)
				var accel := (goal - angles[i]) * freq * freq - rates[i] * (1.13 * freq)
				rates[i] += accel * dt
				# The free tail can sweep almost level with its tie on
				# descent. Keep the much shorter face locks close to skin.
				var limit := (0.50 + 0.97 * t) if tail else (0.13 + 0.38 * t)
				angles[i] = (angles[i] + rates[i] * dt).limit_length(limit)
				parent = angles[i]


func _init(rig: Skeleton3D) -> void:
	_rig = rig
	_head = rig.find_bone("Head")
	_torso = rig.find_bone("Torso")


func configure(look: Dictionary, hat: bool, cape: bool, shell: Vector2) -> void:
	var fit: float = look.fit / 100.0
	var fat: float = look.fat / 100.0
	_bulk = 0.032 * fit + 0.066 * fat
	_mantle = 0.028 * fit + 0.017 * fat - 0.016 * fit * fat
	_female = look.gender == "Female"
	_chest = 0.00044 * look.breast_size if _female else 0.0
	_cape = cape
	_shell = shell
	var style: String = "" if hat else look.hair
	if style == _style:
		return
	reset()
	_style = style
	_chains.clear()
	var links: Vector3i = PROFILES.get(style, Vector3i.ZERO)
	if links.x:
		var back := Chain.new(_rig, "Back", links.x)
		if style == "Ponytail":
			back.tail = true
			back.stiffness = 12.3
		_chains.append(back)
	for side in ["Left", "Right"]:
		if links.y:
			_chains.append(Chain.new(_rig, side + "Fall", links.y))
		if links.z:
			_chains.append(Chain.new(_rig, side + "Curl", links.z))


func reset() -> void:
	for chain in _chains:
		chain.clear(_rig)
	_started = false


func advance(delta: float, speed: float, phase := 0.0, jumping := false, vertical := 0.0) -> void:
	if _chains.is_empty():
		return
	var head := _rig.get_bone_global_pose(_head) * _rig.get_bone_global_rest(_head).affine_inverse()
	var torso := _rig.get_bone_global_pose(_torso) * _rig.get_bone_global_rest(_torso).affine_inverse()
	var frame := _rig.global_transform * head
	if delta > 0.12 or (_started and (frame * _chains[0].rest[0]).distance_to(
			_last_frame * _chains[0].rest[0]) > 1.25):
		reset()
	var inverse := frame.basis.inverse()
	var down := (inverse * Vector3.DOWN).normalized()
	var to_body := torso.affine_inverse() * head
	_tilt = maxf(0.0, to_body.basis.get_euler().x) if _cape or _shell.y > 0.0 else 0.0
	var drag := minf(speed * 0.035, 0.23)
	var target := Vector2(down.x, down.z) * 0.31 + Vector2.DOWN * drag
	for chain in _chains:
		if _started and delta > 0.00001:
			var anchor := chain.rest[0]
			var velocity := (frame * anchor - _last_frame * anchor) / delta
			var impulse := (inverse * (chain.velocity - velocity)).limit_length(2.5)
			chain.velocity = velocity
			var rest := target
			if chain.tail:
				# Use the foot solver's actual contact rhythm. Each plant
				# rolls the bundle sideways and sends a pulse down the tail.
				var pace := smoothstep(0.5, 6.5, speed)
				var wave := TAU * phase
				var stride := 0.0 if jumping else smoothstep(0.4, 3.2, speed)
				rest.x -= sin(wave + 0.54) * stride * (0.18 + 0.07 * pace)
				rest.y += cos(wave * 2.0 + 0.48) * stride * (0.37 + 0.33 * pace)
				if jumping:
					# The controller's vertical speed excludes head bob. Air
					# catches the curl slightly off centre as the body drops.
					var fall := smoothstep(-0.15, 3.4, -vertical)
					rest += Vector2(-0.29 * fall, 1.27 * fall - 0.07 * pace)
				else:
					rest.y += 0.10 * pace + 0.035 * minf(speed, 5.0)
			chain.integrate(delta, impulse, rest)
		_pose(chain, to_body)
	_last_frame = frame
	_started = true


func _pose(chain: Chain, to_body: Transform3D) -> void:
	# The guide for each lock is also the collision proxy. Project its
	# tip onto the outside of the shoulders, preserving the link length.
	var parent := Quaternion.IDENTITY
	var origin := chain.rest[0]
	var normal := Vector3.FORWARD if chain.front else Vector3.BACK
	var inverse := to_body.basis.inverse()
	for i in chain.bones.size():
		var angle := chain.angles[i]
		if not chain.front:
			angle.y += _tilt * 0.51
		var rotation := Quaternion.from_euler(Vector3(-angle.y, 0, angle.x))
		var span := chain.rest[i + 1] - chain.rest[i]
		var offset := rotation * span
		if chain.bones.size() >= 4:
			var end := to_body * (origin + offset)
			var missing := _clearance(end, chain.front) - end.dot(normal)
			if missing > 0.0:
				# Slide up the slope of the mantle instead of folding a
				# whole link horizontally when the shoulders are raised.
				var incline := 0.0
				if (_cape or _shell.y > 0.0) and end.y > 1.3:
					incline = 0.71 if chain.front else 0.58
				var plane := (normal + Vector3.UP * incline).normalized()
				var axis := inverse * plane
				var length := span.length()
				var distance := minf(offset.dot(axis) + missing * normal.dot(plane), length * 0.92)
				var tangent := offset.slide(axis).normalized()
				var safe := axis * distance + tangent * sqrt(maxf(0.0, length * length - distance * distance))
				rotation = Quaternion(offset.normalized(), safe.normalized()) * rotation
				offset = safe
		_rig.set_bone_pose_rotation(chain.bones[i], parent.inverse() * rotation)
		origin += offset
		parent = rotation


func _clearance(point: Vector3, front: bool) -> float:
	if front:
		var bust := 1.0 - smoothstep(1.30, 1.49, point.y)
		var depth := 0.065 + (0.065 + _chest + 0.42 * _bulk) * bust
		var rim := clampf((1.56 - point.y) / 0.19, 0.0, 1.0)
		if _cape:
			# Account for the fitted front panel and the raised piping.
			var cloth := _mantle - 0.012 * float(_female) + 0.43 * _chest * bust
			depth = 0.104 + 0.12 * rim + cloth * (1.0 - smoothstep(1.48, 1.55, point.y))
		if _shell.x > 0.0:
			depth = maxf(depth, lerpf(0.083, _shell.x + 0.012, rim))
		if _style == "LooseWaves":
			# The loose bundle is thicker than the tightly woven braids.
			depth += 0.010 * (1.0 - smoothstep(1.47, 1.56, point.y))
		return depth * (1.0 - smoothstep(1.534, 1.61, point.y))
	var back := 0.096 + (0.017 + _mantle) * (1.0 - smoothstep(1.38, 1.56, point.y))
	if _shell.y > 0.0:
		back = lerpf(0.103, _shell.y + 0.033, 1.0 - smoothstep(1.4, 1.58, point.y))
		if _style == "LooseWaves":
			back += 0.018
	if _cape:
		var shoulder := clampf((1.56 - point.y) / 0.18, 0.0, 1.0)
		var drape := 1.0 - smoothstep(1.30, 1.42, point.y)
		back = 0.16 + 0.073 * shoulder + _mantle * smoothstep(0., 0.47, shoulder)
		back += (0.60 * _bulk + 0.18 * _tilt) * drape - 0.022 * smoothstep(1.55, 1.63, point.y)
		if _style == "LooseWaves":
			back += 0.019 + 0.23 * absf(point.x) + 0.084 * _tilt * smoothstep(1.38, 1.53, point.y)
	if _style == "Ponytail":
		# Its high tie sets the bundle behind the guide, away from the head.
		back -= 0.035
	return back - point.x * point.x
