extends RefCounted
## One-sided back contact in skeleton space. Independent capsules
## let the sheet slide over a bent elbow or a raised boot. The robe
## adds another pair on each side for its split skirt.

const Obstacles := preload("res://player/armor/cloth_obstacles.gd")
const Livery := preload("res://player/armor/livery.gd")


# Allow for armor, straps and the gathered hood over the shoulder blades.
const EASE := {
	Livery.PLAIN: 0.0, Livery.RANGER: 0.031, Livery.CHAIN: 0.026, Livery.SCALE: 0.036,
	Livery.SAMURAI: 0.037, Livery.IRON: 0.043, Livery.STEEL: 0.039, Livery.ROBE: 0.036,
	Livery.BRIGANDINE: 0.032, Livery.CUTTHROAT: 0.030, Livery.NIGHTJAR: 0.038,
	Livery.CELESTIAL: 0.045, Livery.INFERNAL: 0.049, Livery.DEATH: 0.045,
}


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
var paired_daggers := false
var long_cloak := false
var _scenery := Obstacles.new()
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
var _feet: Array[Capsule] = [Capsule.new(), Capsule.new()]
var _arms: Array[Capsule] = []
var _skirt: Array[Capsule] = []
var _bind: Array[Transform3D] = []
var _sleeve: float
var _hips: float
var _depth: float
var _thigh: float
var _shin: float


func _init(rig: Skeleton3D, fit: float, fat: float, female: bool) -> void:
	_rig = rig
	_spine = rig.find_bone("Torso")
	_rest_inverse = rig.get_bone_global_rest(_spine).affine_inverse()
	for side in ["Left", "Right"]:
		for part in ["Thigh", "Shin", "Foot", "Arm", "Forearm", "Hand"]:
			var bone := rig.find_bone(side + part)
			_bones.append(bone)
			if part in ["Thigh", "Shin"]:
				_bind.append(rig.get_bone_global_rest(bone).affine_inverse())
		for i in 2:
			_legs.append(Capsule.new())
			_arms.append(Capsule.new())
			_skirt.append(Capsule.new())
	_sleeve = 0.101 + 0.017 * fit + 0.021 * fat
	_bulk = 0.03 * fit + 0.012 * fat
	_depth = 0.135 + 0.009 * fit + 0.020 * fat
	_hips = 0.171 + 0.013 * fit + 0.031 * fat + (0.014 if female else 0.0)
	_thigh = 0.169 + 0.017 * fit + 0.044 * fat
	_shin = 0.114 + 0.010 * fit + 0.014 * fat


func pose(pace := 0.0) -> void:
	_scenery.sample(_rig)
	torso = _rig.get_bone_global_pose(_spine) * _rest_inverse
	_to_back = torso.affine_inverse()
	_plate = EASE[family]
	# Gear bears down on the cloth along a plane tangent to the back.
	# Let the hips and knees take priority when they push into the plane.
	tuck = smoothstep(0.28, 0.91, -torso.basis.y.z)
	rake = clampf(0.068 - 0.76 * torso.basis.y.z + pace * 0.011, 0.06, 0.48)
	var shoulder := torso * Vector3(0, 1.42, _depth + _plate)
	_backstop = shoulder.z + 0.021
	var robe := family == Livery.ROBE
	for side in 2:
		var i := 6 * side
		var j := 2 * side
		var hip := _rig.get_bone_global_pose(_bones[i])
		var knee := _rig.get_bone_global_pose(_bones[i + 1])
		var foot := _rig.get_bone_global_pose(_bones[i + 2])
		_legs[j].place(hip.origin, knee.origin, _thigh + (0.047 if robe else 0.0))
		_legs[j + 1].place(knee.origin, foot.origin, _shin + (0.127 if robe else 0.0))
		if long_cloak:
			# The stacked heel sweeps well outside the ankle as the shoe
			# rolls. Include clearance for the folds between grid points.
			_feet[side].place(foot * Vector3(0, -0.058, 0.039), foot * Vector3(0, -0.055, -0.139), 0.113)
		var arm := _rig.get_bone_global_pose(_bones[i + 3]).origin
		var elbow := _rig.get_bone_global_pose(_bones[i + 4]).origin
		var hand := _rig.get_bone_global_pose(_bones[i + 5]).origin
		_arms[j].place(arm, elbow, _sleeve + 0.027)
		_arms[j + 1].place(elbow, hand, _sleeve + (0.069 if robe else 0.0))
		if robe:
			_skirt_seam(j, hip * _bind[j], knee * _bind[j + 1])


func _skirt_seam(j: int, thigh: Transform3D, shin: Transform3D) -> void:
	# Two raised lengths of braid run down the back of the split
	# skirt, well inside the calves. Follow each leg independently.
	var x := -0.066 if j == 0 else 0.066
	var upper := thigh * Vector3(x, 0.760, 0.064)
	var fold := Vector3(x, 0.530, 0.111)
	var knee := (thigh * fold).lerp(shin * fold, 0.40)
	var low := shin * Vector3(x, 0.295, 0.132)
	_skirt[j].place(upper, knee, 0.171)
	_skirt[j + 1].place(knee, low, 0.171)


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


func resolve(p: Vector3, floor_y: float) -> Vector3:
	var incoming := p
	if tension > 0.0:
		var restraint := tension * (1.0 - tuck) * (smoothstep(0.61, 0.8, p.y) if shield else 1.0)
		var limit := _backstop + (1.42 - p.y) * rake
		# A compliant strap lets a heel lift the pack a little, without
		# pinching the cloth between the weapon and the moving leg.
		p.z = lerpf(p.z, minf(p.z, limit), 0.025 * restraint)
	if p.y > 0.88:
		# Let a backswing fold the edge in towards the spine.
		var arm := 0 if p.x < 0.0 else 2
		p = _arms[arm].slide(p)
		p = _arms[arm + 1].slide(p)
		var q := _to_back * p
		# The high edge tucks under the shoulder seam and must fit the
		# same attachment arc on a heavy cuirass as on a thin shirt.
		var depth := lerpf(_depth + _plate, 0.156 + _bulk, smoothstep(1.28, 1.43, q.y))
		depth -= 0.97 * q.x * q.x
		if q.z < depth:
			p += torso.basis.z * ((depth - q.z) * smoothstep(0.88, 1.1, q.y))
	# During a roll the back becomes nearly horizontal. The shoulder
	# seam is then above the knees, on the far side of the hip plane.
	if p.y < 1.23 - 0.13 * tuck:
		var hips := _hips + (0.029 if family == Livery.ROBE else 0.0)
		if family == Livery.RANGER:
			# The rear belt loops sit proud of the rotating hip.
			hips += 0.029 * smoothstep(0.94, 1.03, p.y)
		var bulge := smoothstep(0.59, 0.87, p.y) * (1.0 - smoothstep(1.06, 1.22, p.y))
		p.z = maxf(p.z, (0.052 + (hips - 0.052) * bulge) - 0.88 * p.x * p.x)
		if family == Livery.ROBE and p.y < 0.94:
			for seam in _skirt:
				p = seam.slide(p)
		for leg in _legs:
			p = leg.slide(p)
		if long_cloak:
			for shoe in _feet:
				if p.z < shoe.end_z:
					p.z = shoe.contact(p)
					# Carry a sharp heel lift into neighbouring folds instead of
					# pulling a single vertex through a whole row in one frame.
					var gap := p - shoe.start
					var reach := 0.139 - sqrt(1.19 * gap.x * gap.x + 0.55 * gap.y * gap.y)
					p.z = maxf(p.z, shoe.start.z + minf(shoe.radius, reach))
	if _scabbard and p.x < -0.04:
		p.x = _scabbard.contact(Vector3(p.z, p.y, p.x))
		if _head:
			p.x = _head.contact(Vector3(p.z, p.y, p.x))
	elif paired_daggers and _scabbard and p.x > 0.04:
		# Both cases swing on the same angle. Reflect the contact plane.
		p.x = -_scabbard.contact(Vector3(p.z, p.y, -p.x))
	if _scenery.count:
		p = _scenery.project(incoming, p)
	return p + floor_axis * maxf(0.0, floor_y - floor_axis.dot(p))
