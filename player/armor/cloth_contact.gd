extends RefCounted
## One-sided back contact in skeleton space. Each leg contributes two
## capsules. A cloth point can slide past the outside of a raised leg
## without being forced to the depth of the other boot.

const Livery := preload("res://player/armor/livery.gd")


class Capsule:
	var start: Vector3
	var axis: Vector3
	var radius_sq: float
	var radius: float
	var inverse_length_sq: float
	var top: float
	var end_z: float
	var inverse: float
	var slope: float

	func place(a: Vector3, b: Vector3, thickness: float) -> void:
		start = a
		axis = b - a
		radius = thickness
		radius_sq = thickness * thickness
		inverse_length_sq = 1.0 / maxf(0.000001, axis.length_squared())
		top = maxf(a.y, b.y) + thickness
		end_z = maxf(a.z, b.z) + thickness
		var run := axis.x * axis.x + axis.y * axis.y
		inverse = 1.0 / maxf(0.000001, run)
		slope = axis.z * sqrt(inverse * inverse_length_sq)

	func slide(p: Vector3) -> Vector3:
		if p.z >= end_z or p.y > top:
			return p
		# Slide over the top of a raised heel instead of jumping to
		# the far side of the foot as soon as the cloth grazes it.
		var t := clampf((p - start).dot(axis) * inverse_length_sq, 0.0, 1.0)
		var center := start + t * axis
		var offset := p - center
		var squared := offset.length_squared()
		if squared >= radius_sq:
			return p
		offset.z = maxf(offset.z, radius * 0.13)
		return center + radius * offset.normalized()

	func contact(p: Vector3) -> float:
		if p.z >= end_z or p.y > top:
			return p.z
		# Intersect the ray through the cloth along the rearward axis
		# with the capsule, including the two spherical end caps.
		var dx := p.x - start.x
		var dy := p.y - start.y
		var dot_xy := dx * axis.x + dy * axis.y
		var t := dot_xy * inverse
		var room := radius_sq - dx * dx - dy * dy + dot_xy * t
		if room <= 0.0:
			return p.z
		t = clampf(t + slope * sqrt(room), 0.0, 1.0)
		dx -= axis.x * t
		dy -= axis.y * t
		room = radius_sq - dx * dx - dy * dy
		if room <= 0.0:
			return p.z
		return maxf(p.z, start.z + axis.z * t + sqrt(room))


var floor_axis := Vector3.UP
var torso := Transform3D.IDENTITY
var family := Livery.PLAIN
var tuck := 0.0
var rake := 0.1
var tension := 0.0
var shield := false
var _scabbard: Capsule
var _head: Capsule
var _plate: float
var _bulk: float
var _backstop: float
var _rig: Skeleton3D
var _spine: int
var _rest_inverse: Transform3D
var _to_back: Transform3D
var _bones := PackedInt32Array()
var _legs: Array[Capsule] = []
var _hips: float
var _depth: float
var _thigh: float
var _shin: float


func _init(rig: Skeleton3D, fit: float, fat: float) -> void:
	_rig = rig
	_spine = rig.find_bone("Torso")
	_rest_inverse = rig.get_bone_global_rest(_spine).affine_inverse()
	for side in ["Left", "Right"]:
		for part in ["Thigh", "Shin", "Foot"]:
			_bones.append(rig.find_bone(side + part))
		_legs.append(Capsule.new())
		_legs.append(Capsule.new())
	_bulk = 0.03 * fit + 0.012 * fat
	_depth = 0.171 + 0.032 * fit + 0.046 * fat
	_hips = 0.181 + 0.035 * fit + 0.058 * fat
	_thigh = 0.168 + 0.022 * fit + 0.049 * fat
	_shin = 0.113 + 0.011 * fit + 0.021 * fat


func pose(pace := 0.0) -> void:
	torso = _rig.get_bone_global_pose(_spine) * _rest_inverse
	_to_back = torso.affine_inverse()
	_plate = 0.037 if family in [Livery.IRON, Livery.STEEL] else 0.011
	# Gear bears down on the cloth along a plane tangent to the back.
	# Let the hips and knees take priority when they push into the plane.
	tuck = smoothstep(0.28, 0.91, -torso.basis.y.z)
	rake = clampf(0.068 - 0.76 * torso.basis.y.z + pace * 0.011, 0.06, 0.48)
	var shoulder := torso * Vector3(0, 1.42, _depth + _plate)
	_backstop = shoulder.z + 0.021
	var robe := family == Livery.ROBE
	for side in 2:
		var hip := _rig.get_bone_global_pose(_bones[3 * side]).origin
		var knee := _rig.get_bone_global_pose(_bones[3 * side + 1]).origin
		var foot := _rig.get_bone_global_pose(_bones[3 * side + 2]).origin
		_legs[2 * side].place(hip, knee, _thigh + (0.058 if robe else 0.0))
		_legs[2 * side + 1].place(knee, foot, _shin + (0.121 if robe else 0.0))


# In this projection the sheath runs along the vertical/depth axes.
# The same capsule test returns the limit on the inside of its shaft.
func hip_gear(start: Vector3, end: Vector3, radius: float, head := 0.0) -> void:
	if radius <= 0.0:
		_scabbard = null
		_head = null
		return
	if not _scabbard:
		_scabbard = Capsule.new()
	var tip := Vector3(end.z, end.y, end.x)
	_scabbard.place(Vector3(start.z, start.y, start.x), tip, radius)
	if head > 0.0:
		if not _head:
			_head = Capsule.new()
		_head.place(tip, tip, head)
	else:
		_head = null


func has_scabbard() -> bool:
	return _scabbard != null


func resolve(p: Vector3, floor_y: float) -> Vector3:
	if tension > 0.0:
		var restraint := tension * (1.0 - tuck) * (smoothstep(0.61, 0.8, p.y) if shield else 1.0)
		var limit := _backstop + (1.42 - p.y) * rake
		p.z = lerpf(p.z, minf(p.z, limit), 0.17 * restraint)
	if p.y > 0.88:
		var q := _to_back * p
		# The high edge tucks under the shoulder seam and must fit the
		# same attachment arc on a heavy cuirass as on a thin shirt.
		var depth := lerpf(_depth + _plate, 0.156 + _bulk, smoothstep(1.28, 1.43, q.y))
		depth -= 1.36 * q.x * q.x
		if q.z < depth:
			p += torso.basis.z * ((depth - q.z) * smoothstep(0.88, 1.1, q.y))
	# During a roll the back becomes nearly horizontal. The shoulder
	# seam is then above the knees, on the far side of the hip plane.
	if p.y < 1.23 - 0.13 * tuck:
		var hips := _hips + (0.036 if family == Livery.ROBE else 0.0)
		var bulge := smoothstep(0.59, 0.87, p.y) * (1.0 - smoothstep(0.99, 1.22, p.y))
		p.z = maxf(p.z, (0.052 + (hips - 0.052) * bulge) - 1.28 * p.x * p.x)
		for leg in _legs:
			p = leg.slide(p)
	if _scabbard and p.x < -0.04:
		p.x = _scabbard.contact(Vector3(p.z, p.y, p.x))
		if _head:
			p.x = _head.contact(Vector3(p.z, p.y, p.x))
	return p + floor_axis * maxf(0.0, floor_y - floor_axis.dot(p))
