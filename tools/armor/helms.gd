@tool
extends "res://tools/armor/headpiece.gd"
## Metal headgear follows the forehead and ear measurements from Headpiece.
## The bridge and closed visors stand off the face at the largest nose size.

const Livery := preload("res://player/armor/livery.gd")
var family: int


func cut(rig: Skeleton3D, style: int) -> void:
	family = style
	use(_measure(rig), _shell)
	match family:
		Livery.BRIGANDINE: _kettle()
		Livery.SCALE: _scale_helm()
		Livery.SAMURAI: _kabuto()
		_: _nasal_helm()


func _shell(p: Vector3) -> PackedVector3Array:
	var data := _helmet(p)
	# Raise the apex to a shallow cone. Match the round cap at the brow.
	var t := smoothstep(1722, 1895, p.y)
	if family == Livery.BRIGANDINE:
		data[0].y -= 7.0 * t
		data[0].z += 8.0 * t
		return data
	if family == Livery.SAMURAI:
		data[0].y -= t * 9.0
		data[0].z += t * 18.0
		return data
	if family == Livery.SCALE:
		data[0].y += t * 9.0
		data[0].z += t * 11.0
		return data
	var cone := 27.0 * t - 10 * sin(PI * t)
	data[0].y += cone
	data[0].z += 19 * t
	return data


func _cap(style: int, depth := 3.0) -> void:
	panel(Vector2(chart.width, 184), 60, 16, style, func(u: float, v: float) -> Vector3:
		return Vector3((u - 0.5) * chart.width, 1709.0 + 185.0 * v, depth)
	, 8, true)


func _nasal_helm() -> void:
	_cap(PLATE)
	for j in 8:
		var x := chart.width * j / 8.0
		var broad := j % 2 == 0
		var span := 19.0 if broad else 9.5
		panel(Vector2(span, 169), 4, 17, IRON | TOOLED if broad else IRON,
				func(u: float, v: float) -> Vector3:
					return Vector3(x + (u - 0.5) * span * (1 + v * v), 1721.0 + 167 * v, 7.0)
		, 6)
		for y in [1752, 1812]:
			stud(Vector3(x, y, 7.0), 3.5, BRASS)
	band(1878, 31, 8, IRON, 32, 5, 6)
	band(1870, 7, 11, PLATE, 32, 3, 4)
	band(1739, 14, 5, WOOL | SEWN, 64, 3, 5)
	band(1717, 33, 10, IRON | TOOLED, 64, 6, 9)
	for i in 12:
		stud(Vector3(i * chart.width / 12.0, 1717, 11), 3.9, BRONZE)
	# Draped aventail. Keep the centre of the face and beard free.
	var mid := chart.width * 0.5
	panel(Vector2(449, 168), 42, 16, MAIL, func(u: float, v: float) -> Vector3:
		var t := u * 2.0 - 1.0
		var edge := 1523.0 + 91.0 * pow(absf(t), 4.0)
		return Vector3(mid + t * (224.0 - 9.0 * v), lerpf(edge, 1711.0, v),
				6.0 + pow(1 - v, 2.0) * (53.0 + 5.2 * sin(TAU * u * 10.0)))
	, 9)
	for s: int in [-1, 1]:
		line(Vector3(s * 85, 1612, 11), Vector3(s * 90, 1705, 7), 12, BARK, 9, 9, 4)
		line(Vector3(s * 145, 1645, 18), Vector3(s * 145, 1710, 10),
				24, IRON | TOOLED, 8, 8, 4)
		stud(Vector3(s * 145, 1654, 17), 5, EDGE)
	_nasal()


func _nasal() -> void:
	panel(Vector2(38, 112), 8, 15, PLATE | TOOLED, func(u: float, v: float) -> Vector3:
		var x := 2.0 * u - 1.0
		var w := 7.5 + 10.0 * pow(v, 3) + 3.0 * pow(1.0 - v, 7)
		var z := 41.0 - 28.0 * v + 4.0 * (1.0 - absf(x))
		return Vector3(x * w, 1635.0 + v * 95 + 5 * x * x, z)
	, 10)
	for s in [-1, 1]:
		stud(Vector3(s * 9, 1721, 16), 3.6, BRONZE)


func _scale_helm() -> void:
	_cap(PLATE)
	var mid := chart.width * 0.5
	# A shallow brow over the eyes and a dark leather binding at the nape.
	panel(Vector2(chart.width, 41), 68, 6, IRON | TOOLED, func(u: float, v: float) -> Vector3:
		var x := chart.width * (u - 0.5)
		var brow := smoothstep(.44, .99, cos(x / chart.radius))
		return Vector3(x, 1696 + 45 * v + 6 * brow, 11 + brow * 16 * (1.0 - v) - 5 * v)
	, 10, true)
	# A colored wool brow strip, sewn down between the rivets.
	panel(Vector2(chart.width, 16), 68, 3, WOOL | SEWN, func(u: float, v: float) -> Vector3:
		var x := chart.width * (u - 0.5)
		var brow := smoothstep(.44, .99, cos(x / chart.radius))
		var t := .34 + .36 * v
		return Vector3(x, 1696 + 45 * t + 6 * brow, 13 + brow * 16 * (1.0 - t) - 5 * t)
	, 3, true)
	for j in 6:
		var x := chart.width * j / 6.0
		panel(Vector2(15, 151), 4, 17, PLATE | TOOLED, func(u: float, v: float) -> Vector3:
			return Vector3(x + (u - 0.5) * 14.0 * (1 + 2.0 * v * v),
					1736.0 + 157.0 * v, 6.8 + 1.6 * sin(PI * u))
		, 6)
		for y in [1752, 1812]:
			stud(Vector3(x, y, 8), 3.2, EDGE)
	patch(Vector3(mid, 1640, 6), Vector2(394, 149), BARK | SEWN, 19, 8, 34, 15)
	for i in 4:
		scales(Vector3(mid, 1568 + 31 * i, 9.0), 12 if i % 2 else 11, Vector2(32, 49))
	for side: int in [-1, 1]:
		# Rounded cheek flaps pivot below the temples.
		panel(Vector2(112, 142), 16, 13, PLATE | TOOLED, func(u: float, v: float) -> Vector3:
			var t := 2.0 * u - 1.0
			var x := side * (106 + 36 * v) + t * (33 + 26 * v)
			return Vector3(x, lerpf(1570 + 52 * t * t, 1712, v), 16 - 4 * v + 4 * (1.0 - t * t))
		, 9)
		var base := Vector3(side * 139, 1689, 17)
		ring(base, 14, 14, IRON, 18)
		stud(base + Vector3(0, 0, 2), 8, BRONZE, 12)
		for x in [88, 174, 241]:
			stud(Vector3(x * side, 1720, 11), 4, EDGE)


func _kabuto() -> void:
	_cap(IRON, 8.0)
	for j in 16:
		var x := chart.width * j / 16.0
		line(Vector3(x, 1722, 10), Vector3(x, 1881, 12), 6, PLATE if j % 4 == 0 else IRON, 13, 6)
		stud(Vector3(x, 1766, 11), 3.4, BRONZE)
	band(1879, 29, 13, IRON | TOOLED, 34, 4, 10)
	band(1870, 8, 15, BRONZE, 32, 2, 6)
	# Four splayed, laced lames protect the sides and nape.
	for j in 4:
		panel(Vector2(443, 61), 42, 6, PLATE | CORDED if j else IRON | TOOLED,
				func(u: float, v: float) -> Vector3:
					var t := 2.0 * u - 1.0
					var x := chart.width * 0.5 + t * (202.0 + j * 7.0)
					var y := 1551.0 + j * 36.0 + v * 57.0 + 39.0 * pow(t, 4.0)
					return Vector3(x, y, 61.0 - j * 12.0 - 14.0 * v)
		, 11)
	# Broad peak and turned-back fukigaeshi. Keep the eyebrows visible.
	panel(Vector2(chart.width, 51), 64, 8, IRON | TOOLED, func(u: float, v: float) -> Vector3:
		var x := chart.width * (u - 0.5)
		var brow := smoothstep(-0.4, 0.84, cos(x / chart.radius))
		return Vector3(x, 1699.0 + 40.0 * v - 13.0 * (1.0 - brow), 17.0 + brow * 39.0 * (1.0 - v) - v * 7.0)
	, 12, true)
	for s: int in [-1, 1]:
		panel(Vector2(74, 69), 12, 9, PLATE | TOOLED, func(u: float, v: float) -> Vector3:
			var t := 2.0 * u - 1.0
			var x := s * (108.0 + 14.0 * v) + t * (34.0 - 7.0 * v)
			var y := 1653.0 + 64.0 * v + s * t * 9.0 + 10.0 * t * t
			return Vector3(x, y, 26.0 + 16.0 * v + 10.0 * t * s)
		, 10)
		stud(Vector3(s * 115, 1680, 33), 7.0, BRONZE)
		line(Vector3(81 * s, 1588, 28), Vector3(110 * s, 1685, 23), 12, FOLD, 9, 6, 3)
	# Keep the crest on the forehead as a single low, weathered fitting.
	patch(Vector3(0, 1742, 20), Vector2(63, 66), IRON | TOOLED, 34, 15, 11, 10)
	blossom(Vector3(0, 1743, 22), 25.0)


func _kettle() -> void:
	_cap(PLATE, 4)
	# Two narrow iron strips follow the skull, meeting above the crown.
	for x in [0.0, chart.width * 0.5]:
		panel(Vector2(24, 166), 6, 18, IRON, func(u: float, v: float) -> Vector3:
			return Vector3(x + (u - 0.5) * 24.0 * (1.0 + v * v * 3.0),
					1736.0 + v * 145, 7.0 + sin(PI * u) * 2.2)
		, 6)
		for y in [1759, 1820]:
			stud(Vector3(x, y, 10), 3.7, EDGE)
	band(1731, 23, 8, IRON | TOOLED, 72, 4, 6)
	for i in 12:
		stud(Vector3(chart.width * (i + 0.5) / 12.0, 1731, 9.5), 3.5, EDGE)
	# Padded cap underneath the broad brim. Leave the face open.
	panel(Vector2(411, 151), 48, 16, FOLD | SEWN, func(u: float, v: float) -> Vector3:
		var t := 2.0 * u - 1.0
		var edge := 1567.0 + 17.0 * pow(absf(t), 6)
		var pleat := sin(13.0 * PI * t)
		return Vector3(chart.width * 0.5 + 211.0 * t, lerpf(edge, 1718, v),
				8.6 + 8.0 * (1.0 - v) + 1.1 * pleat + 1.5 * sin(TAU * v))
	, 8)
	for s in [-1, 1]:
		line(Vector3(s * 110, 1587, 18), Vector3(s * 151, 1714, 12), 20, BARK | SEWN, 13, 9, 4)
		stud(Vector3(s * 132, 1652, 14), 3.9, BRONZE)
	use(chart, _brim)
	panel(Vector2(chart.width * 1.4, 74), 80, 8, PLATE, func(u: float, v: float) -> Vector3:
		return Vector3(u * chart.width, 74 * v, 0)
	, 4, true)
	band(3.2, 7.5, 1.8, IRON, 80, 4, 6)


# Fold the edge down more at the nape, but keep the frontal arc above
# the eyes. Depth is now measured vertically to make a proper rolled lip.
func _brim(p: Vector3) -> PackedVector3Array:
	var a := p.x / chart.radius
	var t := 1.0 - p.y / 74.0
	var data := _helmet(Vector3(p.x, 1718, 2))
	var reach := (68.0 + 9.0 * pow(cos(a), 2)) * t
	var fall := 32.0 - 10.0 * cos(a)
	var lip := 3.4 * smoothstep(0.9, 1.0, t)
	data[0] += Vector3(sin(a) * reach, 4.0 - fall * t + lip + p.z, -cos(a) * reach)
	return data
