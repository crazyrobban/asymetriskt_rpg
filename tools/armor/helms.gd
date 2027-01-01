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
	var cone := 38.0 * t - 13 * sin(PI * t)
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
		var span := 24.0 if broad else 9.0
		panel(Vector2(span, 169), 4, 17, IRON | TOOLED if broad else IRON,
				func(u: float, v: float) -> Vector3:
					return Vector3(x + (u - 0.5) * span * (1 + v * v), 1721.0 + 167 * v, 7.0)
		, 6)
		for y in [1752, 1812]:
			stud(Vector3(x, y, 7.0), 3.5, BRASS)
	band(1879, 28, 12, IRON, 32, 4, 9)
	band(1871, 10, 15, EDGE, 32, 3, 5)
	band(1719, 39, 10, IRON | ETCHED, 56, 6, 12)
	for i in 12:
		stud(Vector3(i * chart.width / 12.0, 1719, 11), 4, BRASS)
	# Draped aventail. Keep the centre of the face and beard free.
	var mid := chart.width * 0.5
	panel(Vector2(449, 168), 42, 16, MAIL, func(u: float, v: float) -> Vector3:
		var t := u * 2.0 - 1.0
		var edge := 1541.0 + 82.0 * pow(absf(t), 4.0)
		return Vector3(mid + t * (224.0 - 9.0 * v), lerpf(edge, 1711.0, v),
				6.0 + pow(1 - v, 2.0) * (42.0 + 4.0 * sin(TAU * u * 10.0)))
	, 9)
	for s: int in [-1, 1]:
		line(Vector3(s * 87, 1617, 29), Vector3(s * 90, 1705, 6), 19, HIDE | SEWN, 9, 9, 4)
		patch(Vector3(s * 145, 1671, 11), Vector2(28, 87), IRON | TOOLED, 16, 8)
		stud(Vector3(s * 145, 1646, 12), 6, EDGE)
	_nasal()


func _nasal() -> void:
	panel(Vector2(38, 112), 8, 15, PLATE | TOOLED, func(u: float, v: float) -> Vector3:
		var x := 2.0 * u - 1.0
		var w := 8.0 + 12.0 * pow(v, 3) + 4.0 * pow(1.0 - v, 7)
		var z := 49.0 - 36.0 * v + 5.0 * (1.0 - absf(x))
		return Vector3(x * w, 1635.0 + v * 95 + 5 * x * x, z)
	, 10)
	diamond(Vector3(0, 1723, 19), Vector2(46, 46), EDGE)
	stud(Vector3(0, 1723, 22), 6, BRONZE)


func _scale_helm() -> void:
	_cap(PLATE)
	var mid := chart.width * 0.5
	# Angular brow with a pendant polished stone.
	panel(Vector2(chart.width, 39), 64, 6, IRON | TOOLED, func(u: float, v: float) -> Vector3:
		var x := chart.width * (u - 0.5)
		var dip := 19.0 * pow(cos(x / chart.radius * 3.0), 6.0) * (1.0 - smoothstep(8.0, 85.0, absf(x)))
		return Vector3(x, 1703.0 + v * 42.0 - dip * (1.0 - v), 15.0 - 9.0 * v)
	, 14, true)
	for x in [0.0, mid]:
		patch(Vector3(x, 1811, 7), Vector2(30, 147), BRONZE | TOOLED, 4, 8, 5, 15)
	diamond(Vector3(0, 1720, 14), Vector2(53, 61), EDGE, 3.0, 12.0)
	diamond(Vector3(0, 1721, 18), Vector2(23, 35), GEM, 6.0)
	# Swept nape with scales and hinged cheek pieces.
	patch(Vector3(mid, 1652, 5), Vector2(390, 129), FOLD, 18, 8, 32, 12)
	for i in 3:
		scales(Vector3(mid, 1574 + 39 * i, 9), 8 if i % 2 else 7, Vector2(51, 69))
	for side: int in [-1, 1]:
		panel(Vector2(111, 153), 15, 13, PLATE | ETCHED, func(u: float, v: float) -> Vector3:
			var t := 2.0 * u - 1.0
			var x := side * (98 + 36 * v) + t * (31 + 32 * v)
			return Vector3(x, 1563 + 62 * t * t + v * (149 - 62 * t * t), 17 - 9 * v)
		, 10)
		var base := Vector3(side * 132, 1689, 13)
		stud(base, 21, BRONZE, 14)
		ring(base + Vector3(0, 0, 11), 18, 4, EDGE)
		stud(base + Vector3(0, 0, 13), 9, GEM)
	# Each side has three tapered, swept-back vanes. Chart depth is
	# perpendicular to the wing, so the rims have a solid silhouette.
	use(chart, _wing)
	for s: int in [-1, 1]:
		chart.side = s
		for i in 3:
			panel(Vector2(43, 149), 6, 12, EDGE if i == 0 else PLATE | TOOLED,
					func(u: float, v: float) -> Vector3:
						var x := 2.0 * u - 1.0
						var span := 22.0 * (1.0 - 0.98 * pow(v, 1.3))
						var height := 1685.0 + (157.0 - i * 24) * v
						return Vector3(12 * i + (82.0 + i * 8) * v + span * x,
								height - x * span * 0.56, 6.0+ 7.0 * (1.0 - absf(x)) - i * 3.0)
			, 10)
		ring(Vector3(15, 1702, 14), 17, 5, EDGE)
		stud(Vector3(15, 1702, 16), 10, GEM, 12)


func _wing(p: Vector3) -> PackedVector3Array:
	chart.weights = Vector4(1, 0, 0, 0)
	var pos := Vector3((97.0 + 0.46 * p.x + 0.89 * p.z) * chart.side, p.y, 0.89 * p.x - 0.46 * p.z - 23.0)
	var shift := chart.side * (_brow[1].x - _brow[0].x)
	return PackedVector3Array([pos, Vector3(shift, 0, 0), Vector3.ZERO])


func _kabuto() -> void:
	_cap(IRON, 8.0)
	for j in 16:
		var x := chart.width * j / 16.0
		line(Vector3(x, 1722, 12), Vector3(x, 1881, 13), 6, BRONZE if j % 4 == 0 else PLATE, 13, 6)
		stud(Vector3(x, 1766, 14), 3.8, EDGE)
	band(1879, 29, 15, BRONZE | TOOLED, 34, 4, 10)
	band(1870, 9, 18, EDGE, 32, 2, 6)
	# Four splayed, laced lames protect the sides and nape.
	for j in 4:
		panel(Vector2(443, 61), 42, 6, PLATE | CORDED if j else IRON | ETCHED,
				func(u: float, v: float) -> Vector3:
					var t := 2.0 * u - 1.0
					var x := chart.width * 0.5 + t * (202.0 + j * 7.0)
					var y := 1551.0 + j * 36.0 + v * 57.0 + 39.0 * pow(t, 4.0)
					return Vector3(x, y, 80.0 - j * 18.0 - 16.0 * v)
		, 11)
	# Broad peak and turned-back fukigaeshi. Keep the eyebrows visible.
	panel(Vector2(chart.width, 51), 64, 8, IRON | TOOLED, func(u: float, v: float) -> Vector3:
		var x := chart.width * (u - 0.5)
		var brow := smoothstep(-0.4, 0.84, cos(x / chart.radius))
		return Vector3(x, 1699.0 + 40.0 * v - 13.0 * (1.0 - brow), 19.0 + brow * 48.0 * (1.0 - v) - v * 8.0)
	, 12, true)
	for s: int in [-1, 1]:
		panel(Vector2(97, 88), 12, 9, PLATE | TOOLED, func(u: float, v: float) -> Vector3:
			var t := 2.0 * u - 1.0
			var x := s * (104.0 + 17.0 * v) + t * (41.0 - 9.0 * v)
			var y := 1660.0 + 69.0 * v + s * t * 19.0 + 12.0 * t * t
			return Vector3(x, y, 49.0 + 12.0 * v + 12.0 * t * s)
		, 12)
		blossom(Vector3(s * 115, 1700, 61), 22.0)
	use(chart, _crest)
	panel(Vector2(386, 57), 52, 6, EDGE, func(u: float, v: float) -> Vector3:
		var t := 2.0 * u - 1.0
		var a := t * 1.395
		var r := 176.0 - v * (49.0 - 48.0 * absf(t))
		return Vector3(r * sin(a), 1906.0 - r * cos(a), 1.0 + 5.0 * sin(v * PI))
	, 10.0)
	patch(Vector3(0, 1743, 6), Vector2(52, 62), IRON | TOOLED, 37.0, 56.0, 10, 10)
	blossom(Vector3(0, 1755, 10), 30.0)


func _crest(p: Vector3) -> PackedVector3Array:
	chart.weights = Vector4(1, 0, 0, 0)
	return PackedVector3Array([Vector3(p.x, p.y, -165.0 + 0.0017 * p.x * p.x - p.z),
			Vector3(0, 0, _brow[0].y - _brow[1].y), Vector3.ZERO])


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
		var edge := 1565.0 + 29.0 * pow(absf(t), 6)
		var pleat := sin(13.0 * PI * t)
		return Vector3(chart.width * 0.5 + 211.0 * t, lerpf(edge, 1718, v),
				9.7 + 7.0 * (1.0 - v) + 1.6 * pleat)
	, 8)
	for s in [-1, 1]:
		line(Vector3(s * 104, 1581, 21), Vector3(s * 157, 1709, 13), 20, BARK | SEWN, 13, 9, 4)
		stud(Vector3(s * 133, 1652, 20), 4.0, BRONZE)
	use(chart, _brim)
	panel(Vector2(chart.width * 1.4, 74), 80, 8, PLATE, func(u: float, v: float) -> Vector3:
		return Vector3(u * chart.width, 74 * v, 0)
	, 4, true)
	band(4, 9, 2.0, IRON | TOOLED, 80, 4, 8)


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
