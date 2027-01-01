@tool
extends "res://tools/armor/helms.gd"
## A domed great helm with a riveted cross and a close-fitting steel armet.
## The eye openings are actual gaps, carried on the head and ear morphs.

var steel: bool


func cut(rig: Skeleton3D, style: int) -> void:
	family = style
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
		f += 34.0 * prow * (0.22 + 0.78 * ridge)
	else:
		f += 17.0 * ridge - 13.0 * jaw
		r -= 5.0 * smoothstep(1689.0, 1750.0, h)
		if h > 1740.0:
			# Eased crown. The last ring is nearly closed at the centre.
			var turn := minf(PI * .5, (h - 1740.0) / 115.0)
			var radius := cos(turn)
			var arc := sin(turn)
			var center := (b - f) * 0.5
			return Vector3(s * (r + p.z) * radius, 1740.0 + (108.0 + p.z) * arc,
					center - c * (0.5 * (b + f) + p.z) * radius + 10 * arc)
	var z := (b - f) * 0.5 - c * ((b + f) * 0.5 + p.z)
	var y := h + 18.0 * jaw * (1.0 - front)
	return Vector3(s * (r + p.z), y, z)


func _surface_point(p: Vector3) -> PackedVector3Array:
	var base := _profile(p, 0)
	var female := _profile(p, 1)
	# Roll the slit away from the lash tips at full eye size and tilt.
	# Keep the hinge, back plate and crown in their original positions.
	var front := smoothstep(34, 96, -base.z)
	var brow := smoothstep(1680, 1693, p.y) * (1.0 - smoothstep(1694, 1736, p.y))
	if family in [Livery.IRON, Livery.STEEL]:
		var cheek := smoothstep(1630, 1669, p.y) * (1.0 - smoothstep(1680, 1688, p.y))
		base.y -= 5.2 * cheek * front
		female.y += (10.4 * brow - 3.9 * cheek) * front
	elif family == Livery.INFERNAL:
		female.y += 4.0 * brow * front
	var bulge := 1.0 - smoothstep(6, 48, absf(p.y - 1665.0))
	chart.weights = Vector4(1, 0, 0, 0)
	return PackedVector3Array([base, female - base,
			Vector3(sin(p.x / chart.radius) * bulge * 6.0, 0, 0)])


func _great_helm() -> void:
	# Leave the oculars open. The projecting brows shade the eyes.
	band(1808.0, 226.0, 0.0, PLATE, 64, 24, 6)
	band(1615.0, 121.0, 0.0, PLATE, 56, 12, 9)
	patch(Vector3(chart.width * 0.5, 1685, 0), Vector2(chart.width - 153, 32), PLATE, 0, 6, 48)
	# Bind the brow with a narrow favor under the cross and side stays.
	band(1733, 29, 1.9, WOOL | SEWN, 72, 5, 3.2)
	band(1760, 21, 4, IRON | TOOLED, 64, 4, 6)
	band(1705, 23, 5, PLATE | TOOLED, 64, 4, 8)
	band(1566, 22, 5, IRON | TOOLED, 64, 5, 8)
	# Brow, nasal and cheek straps form a single cross.
	panel(Vector2(33, 223), 8, 24, EDGE, func(u: float, v: float) -> Vector3:
		var width := 11.0 + 8.0 * pow(absf(2.0 * v - 1.0), 5)
		var t := u * 2.0 - 1.0
		return Vector3(t * width, 1563 + 214 * v + t * t * 5, 8 + 5 * (1.0 - absf(t)))
	, 10)
	patch(Vector3(0, 1668, 5), Vector2(179, 18), EDGE, 6, 7, 24, 3)
	patch(Vector3(0, 1705, 7), Vector2(175, 19), EDGE, 4, 6, 22, 3)
	for j in 12:
		var x := chart.width * j / 12.0
		for y in [1566, 1705, 1760]:
			stud(Vector3(x, y, 13 if j == 0 else 6), 3.65, BRONZE)
	for s: int in [-1, 1]:
		# Rounded ends to the slits. Recessed breath holes in the lower plate.
		patch(Vector3(s * 84, 1686, 4), Vector2(22, 51), EDGE, 5, 10, 4, 8)
		for j in 5:
			for k in 3:
				var pos := Vector3(s * (23 + 15 * j), 1644 - 19 * k - j * 3 + (j % 2) * 8, 1.1)
				_vent(pos, 4.5)
		for x in [166, 261]:
			line(Vector3(x * s, 1575, 3), Vector3(x * s, 1762, 3), 15, IRON, 18, 7)
			for y in [1591, 1653, 1757]:
				stud(Vector3(x * s, y, 5), 4, EDGE)
	for y in [1584, 1654, 1737]:
		stud(Vector3(0, y, 13), 4.3, BRONZE)
	for x in [0.0, chart.width * 0.5]:
		panel(Vector2(30, 151), 6, 19, IRON, func(u: float, v: float) -> Vector3:
			var t := u * 2.0 - 1.0
			return Vector3(x + t * 14.0 * (1 + v * v * 3.0),
					1764 + v * 154, 4.0 + 2.5 * (1.0 - t * t))
		, 6)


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
		# Hinge strap, washer and peened pivot. The pegs at the jaw lock
		# the cheek plates against the lower edge of the visor.
		var pivot := Vector3(side * 144, 1684, 18)
		line(Vector3(side * 112, 1665, 16), Vector3(side * 153, 1690, 15),
				29, PLATE | TOOLED, 6, 14, 5)
		ring(pivot - Vector3(0, 0, 3), 22, 22, IRON, 20, 2)
		ring(pivot, 19, 5, EDGE, 18)
		stud(pivot + Vector3(0, 0, 1), 10, BRONZE, 12)
		line(Vector3(side * 183, 1624, 7), Vector3(side * 105, 1585, 8),
				20, BARK | SEWN, 9, 9, 5)
		stud(Vector3(side * 119, 1592, 10), 5.5, BRONZE)
		for j in 4:
			_vent(Vector3(side * (157.0 + 17 * (j % 2)), 1655.0 - 16 * (j / 2), 5), 4.9)
	# A low rolled comb continues down the nape.
	for x in [0.0, chart.width * 0.5]:
		panel(Vector2(38, 126), 10, 18, PLATE, func(u: float, v: float) -> Vector3:
			var t := u * 2.0 - 1.0
			return Vector3(x + t * 16.0 * (1.0 + 2.0 * v), 1715.0 + 116.0 * v,
					4.0 + (6.0 + 8.0 * v) * pow(1.0 - absf(t), 1.7))
		, 10)
		# Sew a tapered welt along either side of the comb. Keep the
		# polished visor, hinges and engraved metal free of dye.
		for side in [-1, 1]:
			panel(Vector2(15, 103), 4, 17, VELVET, func(u: float, v: float) -> Vector3:
				var t := .19 + .68 * v
				var half_width := 16.0 * (1.0 + 2.0 * t)
				return Vector3(x + side * (half_width - .7 + u * (11.0 + 8.0 * sin(PI * v))),
						1715.0 + 116.0 * t, 3.6 + sin(u * PI))
			, 4)
	# A transverse roll covers the ends of the comb at the crown.
	band(1829, 5, 14, PLATE, 32, 3, 12)
	var nape := chart.width * 0.5
	for i in 2:
		panel(Vector2(238, 62), 26, 7, PLATE | TOOLED, func(u: float, v: float) -> Vector3:
			var t := u * 2.0 - 1.0
			return Vector3(nape + t * (117 - i * 6), 1532 + i * 38 + 28 * t * t + 61 * v,
					12 + 6 * (1.0 - t * t) + 2 * i - 12 * v)
		, 8)
		for s in [-1, 1]:
			stud(Vector3(nape + 89 * s, 1564 + i * 38, 12 + i * 2), 4.3, BRONZE)
