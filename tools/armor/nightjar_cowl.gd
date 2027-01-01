@tool
extends "res://tools/armor/masked_hood.gd"
## A close wool hood with a reinforced peak, flared gorget and two
## stiffened cheek panels. Share the eye and nose fit with the linen mask.


func hood(rig: Skeleton3D) -> void:
	use(_measure(rig), _cloth)
	panel(Vector2(680, 375), 62, 60, FOLD, func(u: float, v: float) -> Vector3:
		return Vector3(680.0 * (u - .5), 1476 + 375 * v, 0)
	, 8)
	for s: int in [-1, 1]:
		# Swept, inset side gores terminate either side of the crown seam.
		panel(Vector2(247, 301), 31, 37, WOOL | SEWN, func(u: float, v: float) -> Vector3:
			var t := u if s > 0 else 1 - u
			var x := lerpf(30 + 51 * v, 313 - 149 * pow(v, 3.0), t)
			var y := lerpf(1511 + 27 * t, 1828 - 37 * t, v)
			return Vector3(s * x, y, 4)
		, 6)
		panel(Vector2(45, 296), 9, 53, BARK | SEWN, func(u: float, v: float) -> Vector3:
			var width := lerpf(45, 6, smoothstep(.47, .83, v))
			return Vector3(s * (340.0 - width * .5) + width * (u - .5), 1533 + v * 312,
					7.0 + 1.8 * sin(PI * u))
		, 9)
		panel(Vector2(6, 233), 3, 43, EDGE, func(u: float, v: float) -> Vector3:
			var width := lerpf(31, 4, smoothstep(.49, 1, v)) * (1.0 - smoothstep(.88, 1, v))
			return Vector3(s * (340.0 - width) + 4.5 * (u - .5), 1568 + v * 226, 10.5)
		, 4)
		# The small temple scales are sewn from back to front.
		for j in 3:
			panel(Vector2(151, 46), 21, 7, HIDE | SEWN, func(u: float, v: float) -> Vector3:
				var t := u if s > 0 else 1.0 - u
				var x := lerpf(115.0 + 30 * j, 314, t)
				return Vector3(s * x, 1671 - 59 * t - j * 24 + v * (4 + 39 * t), 9 + j * 2 - 3 * v)
			, 7)
			stud(Vector3(s * 298, 1632 - j * 24, 10 + j * 2), 3.7, EDGE)
	line(Vector3(0, 1493, 7), Vector3(0, 1846, 3), 24, BARK | SEWN, 44, 8, 5)
	for j in 2:
		panel(Vector2(680, 77), 67, 10, (WOOL if j == 0 else BARK) | SEWN,
				func(u: float, v: float) -> Vector3:
			var y := 1465 + 34 * j + 72 * v + 24 * sin(PI * u) - 13 * cos(4 * PI * u)
			return Vector3(680 * (u - .5), y, 30.0 - 12 * v + 3 * j)
		, 13, true)
	use(chart, _mask)
	panel(Vector2(214, 126), 42, 18, BARK, func(u: float, v: float) -> Vector3:
		return Vector3((u - .5) * 214, v, 2)
	, 8)
	for j in 3:
		panel(Vector2(198, 60), 38, 9, HIDE | SEWN if j < 2 else PLATE, func(u: float, v: float) -> Vector3:
			var t := u * 2 - 1
			var wing := .32 * absf(t) * (1.0 - v)
			var height := lerpf(.02 + .22 * j, .50 + .245 * j, v) + wing
			return Vector3(t * 98, height, 8.0 + 2.5 * j - 5 * v + 3 * sin(PI * v))
		, 7)
	# Tapered bronze beak along the bridge.
	panel(Vector2(26, 85), 8, 13, EDGE, func(u: float, v: float) -> Vector3:
		var t := u * 2 - 1
		return Vector3((2 + 11 * v) * t, .29 + .695 * v, 14.0 - 3 * v + 6 * (1.0 - absf(t)))
	, 8)


func _cloth(p: Vector3) -> PackedVector3Array:
	var surface := super(p)
	var front := smoothstep(224, 340, absf(p.x))
	var peak := exp(-pow((p.y - 1718) / 20.0, 2))
	surface[0].z -= 13.0 * peak * front
	surface[0].z += 19.0 * smoothstep(1770, 1851, p.y)
	return surface
