@tool
extends "res://tools/armor/headpiece.gd"
## A close-cut hood with a low peak and a separate linen face wrap.
## The forehead and chin follow the head. The bib stays on the collar.

const CUT := [
	[1476, 143, 125, 115, 0], [1518, 131, 117, 110, 0],
	[1540, 123, 123, 107, 28], [1580, 118, 115, 104, 51],
	[1630, 117, 110, 104, 69], [1660, 117, 119, 105, 70],
	[1685, 113, 135, 108, 69], [1699, 109, 149, 109, 61],
	[1709, 106, 157, 110, 32], [1716, 105, 162, 111, 0],
	[1726, 103, 154, 111, 0], [1735, 102, 144, 111, 0],
	[1760, 97, 129, 110, 0], [1788, 92, 107, 108, 0],
	[1810, 82, 83, 106, 0], [1830, 62, 49, 98, 0],
	[1840, 42, 16, 86, 0], [1847, 23, -8, 70, 0],
	[1851, 0, -46, 46, 0],
]


func hood(rig: Skeleton3D) -> void:
	use(_measure(rig), _cloth)
	panel(Vector2(680, 375), 62, 60, WOOL, func(u: float, v: float) -> Vector3:
		return Vector3(680.0 * (u - .5), 1476 + 375 * v, 0)
	, 8)
	# Reinforced facing around the face. Let the strips meet above the
	# brow and narrow into a flat seam over the back of the crown.
	for s in [-1, 1]:
		panel(Vector2(33, 187), 7, 38, FOLD | SEWN, func(u: float, v: float) -> Vector3:
			var width := lerpf(33, 9, smoothstep(.82, 1, v))
			return Vector3(s * (340.0 - width * .5) + width * (u - .5),
					1532 + v * 192, 4.5 + 2.4 * sin(PI * u))
		, 8)
		line(Vector3(337 * s, 1720, 3), Vector3(337 * s, 1844, 1), 10, FOLD, 19, 5, 3)
	line(Vector3(0, 1510, 4), Vector3(0, 1844, 2), 17, FOLD | SEWN, 35, 7, 4)
	# Felling stitches hold down the hood's side gores. A small tab
	# next to each cheek secures the face wrap under the hood.
	for s in [-1, 1]:
		panel(Vector2(15, 298), 4, 33, WOOL | SEWN, func(u: float, v: float) -> Vector3:
			var x := 205.0 + 52.0 * cos(PI * v)
			return Vector3(s * x + 15.0 * (u - .5), 1533.0 + 290 * v, 2.75)
		, 4)
		patch(Vector3(s * 282, 1613, 5), Vector2(75, 29), BARK | SEWN, 19, 9, 10, 4)
		for j in [263, 302]:
			stud(Vector3(s * j, 1613, 6), 4.3, BRONZE)
	# Pooled fabric sits between the head turn and the moving shoulders.
	for i in 3:
		panel(Vector2(680, 47), 64, 7, WOOL if i else FOLD | SEWN, func(u: float, v: float) -> Vector3:
			var a := u * TAU
			var y := 1471 + 18 * i + 46 * v + 12 * sin(2 * a + .68 * i)
			var fold := 6 + 3 * i + 8.5 * sin(PI * v)
			return Vector3(680 * (u - .5), y, fold)
		, 9, true)
	use(chart, _mask)
	panel(Vector2(216, 138), 40, 20, FOLD, func(u: float, v: float) -> Vector3:
		var t := 2.0 * u - 1
		return Vector3(107 * t, v, 0)
	, 7)
	for i in 4:
		panel(Vector2(216, 44), 40, 7, FOLD | SEWN if i == 3 else FOLD,
				func(u: float, v: float) -> Vector3:
			var t := u * 2.0 - 1
			var slant := (.23 if i % 2 else -.20) * t
			var y := lerpf(.04 + i * .203 + slant, .399 + i * .20 + slant * (1.0 - .333 * i), v)
			return Vector3(t * 106, y, 4 + 3.5 * sin(v * PI) + i * .74)
		, 7)


func _cloth(p: Vector3) -> PackedVector3Array:
	var cut := hood_panel(p, CUT)
	# The female lids sit higher and farther out toward the temples.
	var brow := smoothstep(1660, 1696, p.y) * (1.0 - smoothstep(1702, 1750, p.y))
	var edge := brow * smoothstep(240, 324, absf(p.x))
	cut[1].x += 9.0 * clampf(cut[0].x / 48.0, -1.0, 1.0) * edge
	cut[1].y += 10.5 * edge
	return cut


func _mask(p: Vector3) -> PackedVector3Array:
	var t := p.x / 107.0
	var a := t * 1.31
	var nose := exp(-18.0 * t * t)
	var top := 1643 + 20 * nose + 16 * pow(absf(t), 4)
	var y := lerpf(1540 + 8 * t * t, top, p.y)
	var bridge := smoothstep(1577, 1647, y)
	# The wrap follows the head, not the nose sliders. Clear the widest tip
	# under the flat lining as well as the raised pleats on both hoods.
	var reach := 130.0 + 24 * nose * bridge - 30 * (1.0 - smoothstep(1540, 1586, y))
	var pleat := 1.4 * sin(14 * t - 3 * p.y)
	var front := cos(a)
	var base := Vector3((86 + p.z) * sin(a), y, -20.0 - (reach + p.z + pleat - 20.0) * front)
	var female := Vector3(-7 * sin(a), -3 * nose, (14 + 4 * bridge) * front)
	var head := smoothstep(1508, 1600, y)
	chart.weights = Vector4(head, 1.0 - head, 0, 0)
	return PackedVector3Array([base, female, Vector3.ZERO])
