@tool
extends "res://tools/armor/helms.gd"
## Closed helms. The iron helm has an almost flat top and two oculars.
## The steel one carries a high comb and a pointed, hinged visor.

var steel: bool


func cut(rig: Skeleton3D, style: int) -> void:
	steel = style == Livery.STEEL
	use(_measure(rig), _surface_point)
	if steel:
		_armet()
	else:
		_great_helm()


func _profile(p: Vector3, sex: int) -> Vector3:
	var h := p.y
	var a := p.x / chart.radius
	var c := cos(a)
	var s := sin(a)
	var front := maxf(c, 0.0)
	var jaw := 1.0 - smoothstep(1540, 1640, h)
	var top := smoothstep(1710, 1825, h)
	var r := _ears[sex].x + 10.0 - (17.0 if steel else 10.0) * jaw
	var f := _brow[sex].y + 22.0
	var b := _brow[sex].z + 11.0
	var ridge := pow(front, 5.0) * (1.0 - absf(s))
	if steel:
		f -= 13.0 * jaw
		r -= 5.0 * smoothstep(1650, 1720, h)
		b -= 15.0 * jaw
		if h >= 1702:
			var curve := minf(PI * 0.5, (h - 1702.0) / 82.0)
			var radius := cos(curve)
			var crown := sin(curve)
			var center := (b - f) * 0.5
			return Vector3(s * (r + p.z) * radius, 1702.0 + (131.0 + p.z) * crown,
					center - c * (0.5 * (f + b) + p.z) * radius + 19.0 * crown)
		var prow := clampf(1.0 - absf(h - 1658.0) / 103.0, 0.0, 1.0)
		f += 48.0 * prow * (0.22 + 0.78 * ridge)
	else:
		r -= top * 14.0
		f += 18.0 * ridge - 12.0 * top - 14.0 * jaw
		b -= 8.0 * top
		var bevel := smoothstep(1810.0, 1832.0, h)
		r -= 13.0 * bevel
		f -= 12.0 * bevel
		b -= 12.0 * bevel
		if h > 1832.0:
			var cap := minf(1.0, (h - 1832.0) / 95.0)
			return Vector3(s * r * (1.0 - cap), 1832.0 + 8.0 * cap + p.z, (b - f) * 0.5 - c * (b + f) * 0.5 * (1.0 - cap))
	var z := (b - f) * 0.5 - c * ((b + f) * 0.5 + p.z)
	var y := h + 18.0 * jaw * (1.0 - front)
	return Vector3(s * (r + p.z), y, z)


func _surface_point(p: Vector3) -> PackedVector3Array:
	var base := _profile(p, 0)
	var bulge := 1.0 - smoothstep(6, 48, absf(p.y - 1665.0))
	chart.weights = Vector4(1, 0, 0, 0)
	return PackedVector3Array([base, _profile(p, 1) - base,
			Vector3(sin(p.x / chart.radius) * bulge * 6.0, 0, 0)])


func _great_helm() -> void:
	# Leave the oculars open. The projecting brows shade the eyes.
	band(1811.0, 232.0, 0.0, PLATE, 56, 22, 6)
	band(1615.0, 121.0, 0.0, PLATE, 56, 12, 9)
	patch(Vector3(chart.width * 0.5, 1685, 0), Vector2(chart.width - 153, 32), PLATE, 0, 6, 48)
	band(1803, 25, 4, IRON | TOOLED, 56, 4, 7)
	band(1707, 26, 6, EDGE, 56, 4, 9)
	band(1564, 26, 5, IRON | TOOLED, 56, 5, 9)
	# Brow, nasal and cheek straps form a single cross.
	patch(Vector3(0, 1679, 9), Vector2(32, 235), EDGE, 12, 12, 6, 20)
	patch(Vector3(0, 1668, 5), Vector2(179, 18), EDGE, 6, 7, 24, 3)
	patch(Vector3(0, 1718, 10), Vector2(114, 12), EDGE, 4, 6, 16, 3)
	for j in 12:
		var x := chart.width * j / 12.0
		for y in [1565, 1706, 1802]:
			stud(Vector3(x, y, 10 if j == 0 else 6), 4, BRONZE)
	for s: int in [-1, 1]:
		# Rounded ends to the slits. Recessed breath holes in the lower plate.
		patch(Vector3(s * 84, 1686, 4), Vector2(22, 51), EDGE, 5, 10, 4, 8)
		for j in 4:
			for k in 3:
				var pos := Vector3(s * (27 + 18 * j), 1644 - 21 * k - j * 4, 0.9)
				_vent(pos, 5.6)
		for x in [166, 261]:
			line(Vector3(x * s, 1580, 4), Vector3(x * s, 1792, 4), 19, IRON, 18, 8)
			for y in [1591, 1653, 1757]:
				stud(Vector3(x * s, y, 5), 4, EDGE)
	for y in [1584, 1654, 1778]:
		stud(Vector3(0, y, 11), 4.7, BRONZE)
	diamond(Vector3(0, 1710, 12), Vector2(47, 64), IRON | TOOLED)
	stud(Vector3(0, 1710, 16), 6, EDGE)


func _vent(pos: Vector3, r: float) -> void:
	ring(pos, r, r, WELT, 10, 0.1)
	ring(pos + Vector3(0, 0, 1), r * 1.17, 1.45, IRON, 10, 0.74)


func _armet() -> void:
	band(1764, 134, 1, PLATE, 68, 18, 8)
	patch(Vector3(chart.width * 0.5, 1625, 0), Vector2(chart.width - 159, 184), PLATE, 16, 10, 46, 16)
	band(1612, 124, 3, PLATE, 68, 16, 9)
	band(1563, 25, 9, IRON | TOOLED, 60, 4, 10)
	# A visor with rolled lips above and beneath its slit.
	panel(Vector2(293, 42), 38, 6, PLATE | TOOLED, func(u: float, v: float) -> Vector3:
		var t := 2.0 * u - 1.0
		return Vector3(t * 147, 1694.0 + 23.0 * t * t + 39.0 * v, 19.0 - 14.0 * v)
	, 14)
	panel(Vector2(305, 96), 40, 10, PLATE | TOOLED, func(u: float, v: float) -> Vector3:
		var t := 2.0 * u - 1.0
		var low := 1578.0 + absf(t) * 69.0
		return Vector3(151.0 * t, lerpf(low, 1677.0 + 22.0 * t * t, v), 7.0 + 10.0 * v)
	, 11)
	for side: int in [-1, 1]:
		# Sloping breathing slots parallel the drawn ridge of the visor.
		for j in 5:
			var x := side * (19.0 + j * 14.0)
			var a := Vector3(x, 1622.0 + j * 6.0, 13)
			var b := Vector3(x + side * 7.0, 1662.0 + j * 2.0, 17)
			line(a, b, 10, IRON, 5, 4)
			line(a + Vector3(0, 0, 1.3), b + Vector3(0, 0, 1.3), 6, WELT, 5, 2)
		# Lamellar neck and engraved temple pivot with swept feathers.
		for j in 3:
			var start := Vector3(side * 145.0, 1682 + j * 9, 16)
			var end := Vector3(side * (244.0 - 19.0 * j), 1742.0 + j * 24.0, 13)
			panel(Vector2(29, 114), 5, 10, EDGE, func(u: float, v: float) -> Vector3:
				var t := u * 2.0 - 1.0
				return start.lerp(end, v) + Vector3((16.0 - 15.0 * v) * t, -side * t * (10.0 - 9.0 * v) - 12.0 * sin(v * PI),
						3.0 * (1.0 - absf(t)))
			, 9)
		var pivot := Vector3(side * 142, 1683, 24)
		ring(pivot, 33, 33, IRON, 24)
		ring(pivot + Vector3(0, 0, 3), 32, 6, EDGE)
		stud(pivot + Vector3(0, 0, 4), 16, BRONZE, 14)
		stud(pivot + Vector3(0, 0, 12), 9, GEM, 12)
	# A low rolled comb continues down the nape.
	for x in [0.0, chart.width * 0.5]:
		panel(Vector2(47, 126), 10, 16, EDGE, func(u: float, v: float) -> Vector3:
			var t := u * 2.0 - 1.0
			return Vector3(x + t * 20.0 * (1.0 + v), 1706.0 + 125.0 * v,
					7.0 + (14.0 + 18.0 * v) * pow(1.0 - absf(t), 1.7))
		, 10)
	# A transverse roll covers the ends of the comb at the crown.
	band(1829, 5, 24, EDGE, 32, 3, 20)
	diamond(Vector3(0, 1726, 26), Vector2(45, 50), EDGE)
	diamond(Vector3(0, 1726, 32), Vector2(23, 31), GEM)
