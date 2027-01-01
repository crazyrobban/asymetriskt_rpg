@tool
extends "res://tools/armor/visors.gd"
## Closed helmets with actual eye openings. Both jaws attach to the
## sculpted visor, so the profile and temple hardware share its morphs.


var _horn_side: int


func cut(rig: Skeleton3D, style: int) -> void:
	family = style
	steel = family != Livery.INFERNAL
	use(_measure(rig), _surface_point)
	var top := 1832 if steel else 1921
	band((1703 + top) * .5, top - 1703, 0, PLATE, 64, 21, 7)
	band(1611, 120, 4, PLATE, 62, 16, 8)
	patch(Vector3(chart.width * .5, 1634, 1), Vector2(chart.width - 157, 184), PLATE, 14, 8, 48, 17)
	band(1556, 24, 9, WOOL | SEWN, 62, 5, 9)
	band(1568, 9, 10, EDGE, 62, 3, 6)
	# Brow is higher at the outside. Taper the underside of the peak
	# away from the top lashes, including the widest eye-spacing morph.
	panel(Vector2(319, 53), 46, 9, PLATE | TOOLED, func(u: float, v: float) -> Vector3:
		var t := 2.0 * u - 1
		var brow := 1702 + 17 * pow(absf(t), 1.6)
		return Vector3(158 * t, brow + 51 * v, 14 - 9 * v + 3 * (1 - absf(t)))
	, 14)
	for s: int in [-1, 1]:
		var pivot := Vector3(s * 143, 1690, 15)
		patch(Vector3(s * 114, 1675, 10), Vector2(70, 127), PLATE | TOOLED, 18, 12, 9, 14)
		ring(pivot, 24, 23, IRON, 22)
		ring(pivot + Vector3(0, 0, 2), 21, 4, EDGE, 22)
		stud(pivot + Vector3(0, 0, 2), 11, EDGE, 12)
		lancet(Vector3(s * 93, 1622, 14), Vector3(s * 247, 1588, 4), 46, 7, WOOL | SEWN)
	for j in 2:
		panel(Vector2(271, 75), 33, 9, PLATE | TOOLED, func(u: float, v: float) -> Vector3:
			var t := u * 2 - 1
			var y := 1521 + j * 44 + 61 * t * t + v * 74
			return Vector3(chart.width * .5 + t * 136, y, 22 + j * 3 - 13 * v - 10 * t * t)
		, 12)
	match family:
		Livery.CELESTIAL: _sallet()
		Livery.INFERNAL: _horned_helm()
		Livery.DEATH: _death_mask()


func _sallet() -> void:
	# Two swept wings attach behind the hinge. Their tips follow the
	# skull instead of projecting into the cloak or the camera.
	band(1744, 33, 7, WOOL | SEWN, 64, 6, 8)
	for s: int in [-1, 1]:
		for i in 4:
			var a := Vector3(135 * s, 1689 + 12 * i, 19 + 3 * i)
			var b := Vector3((267 - 29 * i) * s, 1720 + 31 * i, 10 + 11 * i)
			lancet(a, b, 52, 12, PLATE | TOOLED, 17 * s, 16)
			lancet(a + Vector3(0, 0, 1), b + Vector3(0, 0, 5), 10, 14, EDGE, 17 * s, 16)
		lancet(Vector3(0, 1710, 21), Vector3(s * 139, 1738, 17), 21, 6, EDGE, 4 * s)
		for j in 4:
			var a := Vector3(s * (19 + j * 14), 1613 + j * 6, 9)
			var b := a + Vector3(s * 9, 48 - j * 7, 0)
			line(a, b, 10, EDGE, 7, 7)
			line(a + Vector3(0, 0, 1), b + Vector3(0, 0, 1), 5, WELT, 7)
		lancet(Vector3(0, 1572, 8), Vector3(129 * s, 1661, 17), 46, 5, PLATE | TOOLED, 11 * s, 17)
	lancet(Vector3(0, 1706, 21), Vector3(0, 1831, 7), 45, 10, EDGE, 0, 17)
	cabochon(Vector3(0, 1737, 27), 10)
	lancet(Vector3(0, 1578, 7), Vector3(0, 1671, 11), 24, 6, EDGE)
	line(Vector3(-85, 1669, 9), Vector3(85, 1669, 9), 6, EDGE, 35, 7)


func _horned_helm() -> void:
	band(1745, 29, 6, IRON | TOOLED, 58, 6, 8)
	# A raised ridge draws the bowl into a shallow point.
	for j in 6:
		var x := chart.width * j / 6
		lancet(Vector3(x, 1732, 9), Vector3(x, 1918, 8), 37, 13, IRON | TOOLED, 0, 20)
	for s: int in [-1, 1]:
		lancet(Vector3(0, 1705, 19), Vector3(s * 104, 1767, 12), 36, 12, EDGE, 9 * s, 14)
		for j in 3:
			lancet(Vector3(s * 8, 1570 + 29 * j, 15), Vector3(s * 105, 1631 + 18 * j, 15),
					43, 8, PLATE | TOOLED, 12 * s, 12)
			for k in 3:
				_vent(Vector3(s * (33 + 16 * k), 1574 + 30 * j + k * 8, 23), 4.5)
	# Narrow nasal guard leaves both eye openings clear.
	panel(Vector2(42, 171), 10, 25, IRON | TOOLED, func(u: float, v: float) -> Vector3:
		var t := u * 2 - 1
		var w := 8.0 + 23.0 * (1.0 - smoothstep(.08, .53, v)) + 11 * smoothstep(.79, .95, v)
		return Vector3(t * w, 1575 + v * 159, 21.0 + (1.0 - absf(t)) * 11)
	, 21)
	for s in [-1, 1]:
		_horn_side = s
		use(chart, _horn)
		panel(Vector2(192, 221), 22, 27, IRON, func(u: float, v: float) -> Vector3:
			return Vector3(u * TAU, v, 0)
		, 0, true)
		for k in 4:
			panel(Vector2(190 - 31 * k, 19), 22, 5, EDGE if k == 0 else PLATE, func(u: float, v: float) -> Vector3:
				return Vector3(u * TAU, .058 + .157 * k + v * (.105 - .021 * k), 4.0 - v * 2.5)
			, 6, true)


# A short ridged horn curves up and back. The root follows the temple.
func _horn(p: Vector3) -> PackedVector3Array:
	var t := p.y
	var side := _horn_side
	var anchor := Vector3(side * 113, 1741, -8)
	var root := _surface_point(anchor)
	var center := Vector3(side * (60 * sin(t * PI * .84)), t * (54 + 74 * t), 137 * t)
	var axis := Vector3(side * 158 * cos(t * PI * .84), 54 + 148 * t, 137).normalized()
	var normal := axis.cross(Vector3.UP).normalized()
	var binormal := axis.cross(normal)
	var r := 35.0 * pow(1.0 - t, .73) * (1.0 + .066 * cos(p.x * 7)) + p.z
	root[0] += center + (normal * cos(p.x) + binormal * sin(p.x)) * r
	return root


func _death_mask() -> void:
	# A parade burgonet. Separate ridges form the cheekbones, nasal
	# cavity and breather bars, with dark steel recessed between them.
	band(1741, 27, 8, FOLD | SEWN, 64, 6, 8)
	for s: int in [-1, 1]:
		lancet(Vector3(9 * s, 1705, 22), Vector3(117 * s, 1728, 18), 29, 11, EDGE, -9 * s, 14)
		lancet(Vector3(23 * s, 1715, 15), Vector3(88 * s, 1794, 11), 44, 9, PLATE | TOOLED, -9 * s)
		lancet(Vector3(104 * s, 1688, 17), Vector3(23 * s, 1643, 12), 41, 10, EDGE, -9 * s, 14)
		lancet(Vector3(102 * s, 1661, 18), Vector3(38 * s, 1580, 12), 34, 9, EDGE, 13 * s)
		lancet(Vector3(103 * s, 1673, 19), Vector3(32 * s, 1605, 8), 26, 8, IRON, 8 * s)
		for i in 3:
			lancet(Vector3(154 * s, 1663 - 23 * i, 12), Vector3((241 + i * 18) * s, 1739 - i * 29, 9),
					35, 9, PLATE | TOOLED, -11 * s)
	# Dark socket for the teeth and a rolled jaw.
	patch(Vector3(0, 1603, 10), Vector2(101, 58), WELT, 32, 8, 19, 9)
	for j in 8:
		var t := (j - 3.5) / 3.5
		var y := 1599 + 8 * t * t
		var x := t * 42.0
		lancet(Vector3(x, y + 23.0, 15), Vector3(x * .91, y - 16.0, 14), 10.7, 4, EDGE)
	for s in [-1, 1]:
		lancet(Vector3(0, 1579, 17), Vector3(67 * s, 1606, 15), 18, 4, EDGE, s * 4)
		lancet(Vector3(0, 1621, 14), Vector3(49 * s, 1633, 13), 13, 3, EDGE, s * 4)
	lancet(Vector3(0, 1725, 20), Vector3(0, 1634, 15), 16, 7, EDGE)
	for s in [-1, 1]:
		lancet(Vector3(11 * s, 1620, 13), Vector3(2 * s, 1658, 18), 17, 4, WELT)
	lancet(Vector3(0, 1708, 20), Vector3(0, 1831, 7), 21, 6, EDGE)
	cabochon(Vector3(0, 1742, 25), 6)
