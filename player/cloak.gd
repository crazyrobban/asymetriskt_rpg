extends MeshInstance3D
## A Verlet cloth grid in unscaled skeleton coordinates. The first row
## follows the mantle. The rest trails under gravity, air drag and body contact.

const Cut := preload("res://player/armor/cloak_cut.gd")
const FABRIC := preload("res://player/cloak.gdshader")
const COLS := 7
const ROWS := 9
const COUNT := ROWS * COLS
const MAX_STEP := 1.0 / 60.0

var points := PackedVector3Array()
var _previous := PackedVector3Array()
var _rest := PackedVector3Array()
var _target := PackedVector3Array()
var _clearance := PackedFloat32Array()
var _links: Array[Vector2i] = []
var _lengths := PackedFloat32Array()
var _vertical := PackedFloat32Array()
var _last_frame: Transform3D
var _rig: Skeleton3D
var _torso: int
var _knees: Array[int]
var _ankles: Array[int]
var _bulk: float
var _fabric := ShaderMaterial.new()


func _init(rig: Skeleton3D, look: Dictionary) -> void:
	name = "Drape"
	_rig = rig
	_torso = rig.find_bone("Torso")
	for side in ["Left", "Right"]:
		_knees.append(rig.find_bone(side + "Shin"))
		_ankles.append(rig.find_bone(side + "Foot"))
	var panel := PlaneMesh.new()
	panel.subdivide_width = 35
	panel.subdivide_depth = 15
	mesh = panel
	custom_aabb = AABB(Vector3(-1.3, -0.2, -0.7), Vector3(2.6, 2.2, 2.4))
	_fabric.shader = FABRIC
	_fabric.set_shader_parameter("weave", preload("res://player/skin/relief.png"))
	material_override = _fabric
	cast_shadow = SHADOW_CASTING_SETTING_DOUBLE_SIDED
	_build_grid(look)
	reset()


func _build_grid(look: Dictionary) -> void:
	var fat: float = look.fat / 100.0
	var fit: float = look.fit / 100.0
	_bulk = 0.066 * fat + 0.032 * fit
	var female: bool = look.gender == "Female"
	var shoulder := Cut.width(fit, fat, female)
	for row in ROWS:
		var t := float(row) / (ROWS - 1)
		var width := lerpf(shoulder, 0.29 + 0.45 * _bulk, sqrt(t))
		for col in COLS:
			var u := 2.0 * col / (COLS - 1) - 1.0
			var depth := 0.155 + 0.18 * t + _bulk - 0.06 * u * u
			if row == 0:
				_rest.append(Cut.pin(u, fit, fat, female))
				continue
			var i := _rest.size()
			_rest.append(Vector3(u * width, 1.42 - 0.89 * t, depth))
			_vertical.append(_rest[i].distance_to(_rest[i - COLS]))
			_link(i, i - COLS)
			if col > 0:
				_link(i, i - 1)
				_link(i, i - COLS - 1)
				_link(i - 1, i - COLS)
	_target.resize(COUNT)
	_clearance.resize(COUNT)


func _link(a: int, b: int) -> void:
	_links.append(Vector2i(a, b))
	_lengths.append(_rest[a].distance_to(_rest[b]))


func use_ranger_colors(active: bool) -> void:
	_fabric.set_shader_parameter("ranger", active)


func _body() -> void:
	var torso := _rig.get_bone_global_pose(_torso) * _rig.get_bone_global_rest(_torso).affine_inverse()
	var knee := 0.0
	var ankle := Vector3.ZERO
	for i in 2:
		knee = maxf(knee, _rig.get_bone_global_pose(_knees[i]).origin.z)
		var foot := _rig.get_bone_global_pose(_ankles[i]).origin
		if foot.z > ankle.z:
			ankle = foot
	for i in COUNT:
		var p := _rest[i]
		var upper := smoothstep(0.96, 1.37, p.y)
		_target[i] = p.lerp(torso * p, upper)
		# A conservative back surface spanning both moving legs keeps the
		# fabric outside the thighs even between adjacent grid columns.
		var thigh := knee * smoothstep(0.0, 0.43, 0.94 - p.y)
		var shin := ankle.z * smoothstep(0.0, 0.28, ankle.y + 0.28 - p.y)
		var lower := 0.185 + _bulk + maxf(thigh, shin)
		var back := torso * Vector3(p.x, p.y, 0.20 + 0.72 * _bulk - 1.25 * p.x * p.x)
		_clearance[i] = lerpf(lower, back.z, upper)


func reset() -> void:
	_body()
	points = _target.duplicate()
	for i in range(COLS, COUNT):
		points[i].z = maxf(points[i].z, _clearance[i])
	_previous = points.duplicate()
	_last_frame = _rig.global_transform
	_fabric.set_shader_parameter("points", points)


func back_mount(socket: Vector3, angle: float) -> Transform3D:
	# Tilt a rigid support plane with the drape, pivoting at mid-back.
	# Work in metres so character proportions never stretch the weapon.
	var size := _rig.global_basis.get_scale()
	var span := (points[COLS / 2] - points[COUNT - 1 - COLS / 2]) * size
	var pitch := clampf(atan2(-span.z, span.y), 0.0, 0.85)
	var tilt := Basis(Vector3.RIGHT, -pitch)
	var pivot := Vector3.UP * 1.16 * size.y
	var depth := 0.0
	for point in points:
		depth = maxf(depth, tilt.z.dot(point * size - pivot))
	# Allow 72 mm for the deepest fitting and 18 mm for the shader folds.
	var offset := tilt * Vector3(socket.x * size.x, socket.y * size.y - pivot.y, depth + 0.095)
	return _rig.global_transform.orthonormalized() * Transform3D(
			tilt * Basis(Vector3.BACK, angle), pivot + offset)


func advance(delta: float, speed: float, floor_y: float) -> void:
	var frame := _rig.global_transform
	# Respawns, remote corrections and long stalls should not fling the cloth.
	if delta <= 0.0 or delta > 0.1 or frame.origin.distance_to(_last_frame.origin) > 1.5:
		reset()
		return
	_body()
	var steps := ceili(delta / MAX_STEP)
	var dt := delta / steps
	var motion := frame.affine_inverse() * _last_frame
	_last_frame = frame
	# Retain a portion of world-space inertia when the wearer turns or moves.
	var shift := motion.origin * Vector3(0.28, 0.12, 0.22) / steps
	var yaw := motion.basis.orthonormalized().get_euler().y
	var turn := Basis(Vector3.UP, clampf(yaw * 0.55 / steps, -3.2 * dt, 3.2 * dt))
	var wind := clampf(speed, 0.0, 7.0)
	var force := Vector3(0, -13.0, wind * 1.45)
	for step in steps:
		_step(dt, turn, shift, force, floor_y)
	_fabric.set_shader_parameter("points", points)


func _step(dt: float, turn: Basis, shift: Vector3, force: Vector3, floor_y: float) -> void:
	var damping := exp(-5.4 * dt)
	for i in COLS:
		points[i] = _target[i]
	for i in range(COLS, COUNT):
		var inertia := 1.0 - 0.65 * smoothstep(0.92, 1.42, _rest[i].y)
		var p := points[i].lerp(turn * points[i] + shift, inertia)
		var velocity := turn * (points[i] - _previous[i]).limit_length(6.0 * dt) * damping
		_previous[i] = p
		var bend := (_target[i] - p) * 17.0
		points[i] = p + velocity + (force + bend) * dt * dt

	# Project stretch and shear constraints. Alternate direction to avoid
	# biasing the hem to one side. The shoulder particles have infinite mass.
	for iteration in 4:
		for j in _links.size():
			var k := j if iteration % 2 == 0 else _links.size() - 1 - j
			var link := _links[k]
			var edge := points[link.y] - points[link.x]
			var correction := edge * (1.0 - _lengths[k] / maxf(edge.length(), 0.00001))
			if link.y >= COLS:
				correction *= 0.5
				points[link.y] -= correction
			points[link.x] += correction
		for i in range(COLS, COUNT):
			var p := points[i]
			if i < 2 * COLS:
				# The seam beneath the mantle is stiffer than the hanging wool.
				p = p.lerp(_target[i], 0.22)
			p.z = maxf(p.z, _clearance[i])
			p.y = maxf(p.y, floor_y)
			points[i] = p

	# A final sweep from the pins down limits stretch under abrupt turns and
	# keeps folds from flipping above the mantle on a landing.
	for i in range(COLS, COUNT):
		var above := points[i - COLS]
		var edge := points[i] - above
		edge.y = minf(edge.y, -0.035)
		var p := above + edge.limit_length(_vertical[i - COLS] * 1.06)
		p.z = maxf(p.z, _clearance[i])
		p.y = maxf(p.y, floor_y)
		points[i] = p
