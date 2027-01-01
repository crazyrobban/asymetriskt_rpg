extends "res://player/armor/saddler.gd"
## One shared drop mesh per armor tier. Stay inside the 120 mm pickup radius.
## Heavier bundles have more retaining straps, even at a distance in the dark.

const PROFILE := [
	Vector2(76, 0), Vector2(93, 8), Vector2(101, 28), Vector2(105, 50),
	Vector2(107, 90), Vector2(104, 115), Vector2(101, 149), Vector2(91, 172),
	Vector2(86, 191), Vector2(69, 207), Vector2(48, 221), Vector2(46, 234),
	Vector2(53, 246), Vector2(59, 272), Vector2(64, 290), Vector2(54, 287),
	Vector2(41, 254), Vector2(0, 227),
]


func tie(bands: int) -> ArrayMesh:
	_panel(32, PROFILE.size() - 1, Vector2(590, 341), WOOL | SEWN, func(u: float, v: float) -> Vector3:
		var step := roundi(v * (PROFILE.size() - 1))
		var course: Vector2 = PROFILE[step]
		var a := u * TAU
		var r := _gather(step, a, bands)
		var lip := smoothstep(241, 290, course.y)
		return Vector3(r * sin(a) + 10 * lip, course.y + 13 * lip * cos(4 * a), r * cos(a) * .93)
	, true)
	_tube([Vector3(0, 0, 0), Vector3(82, 0, 76), Vector3(99, 10, 92),
			Vector3(105, 29, 98), Vector3(101, 32, 94)], BARK | SEWN)
	for i in bands:
		var y := 111 + (2 * i - bands + 1) * 24
		# Wrap tight to the same folds, including the taper at the neck.
		var style := HIDE if bands < 3 else BARK
		_panel(32, 6, Vector2(620, 29), style | SEWN, func(u: float, v: float) -> Vector3:
			var a := TAU * u
			var h := y + clampf(v * 1.5 - 0.75, -.5, .5) * 22 + 2.4 * sin(a * 2)
			var r := _radius(h, a, bands) + (4 if v > 0 and v < 1 else -3)
			return Vector3(r * sin(a), h, r * .93 * cos(a))
		, true)
		_rivet(Vector3(0, y, (_radius(y, 0, bands) + 4) * .93), 5, BRONZE)
	for j in 3:
		_panel(28, 6, Vector2(347, 34), LINEN, func(u: float, v: float) -> Vector3:
			var a := u * TAU
			var radius := 54.0 + 5.4 * cos(v * TAU) + 1.4 * cos(4 * a)
			var y := 221.0 + 9.5 * j + 5.4 * sin(v * TAU) + 3.4 * cos(a + j)
			return Vector3(radius * sin(a), y, radius * cos(a) * .96)
		, true)
	# Knot and two uneven ends of the drawcord.
	_tube([Vector3(4, 218, 4), Vector3(13, 225, 11), Vector3(11, 238, 10),
			Vector3(4, 242, 4)], TAN, Transform3D(Basis.IDENTITY, Vector3(0, 0, 55)), 10)
	for s in [-1, 1]:
		var end := Vector3(23 * s, 144 + 18 * s, 103 - 5 * s)
		_panel(6, 8, Vector2(26, 111), LINEN, func(u: float, v: float) -> Vector3:
			var p := end.bezier_interpolate(Vector3(29 * s, 187, 105),
					Vector3(13 * s, 204, 74), Vector3(5 * s, 229, 61), v)
			return p + Vector3(4.5 * sin(u * TAU), 0, 4.5 * cos(u * TAU))
		, true)
		_tube([Vector3(1, -6, 1), Vector3(5, -4, 5), Vector3(5, 6, 5), Vector3(2, 6, 2)],
				BRONZE, Transform3D(Basis.IDENTITY, end), 7)
	return _finish()


func _gather(step: int, a: float, bands: int) -> float:
	var course: Vector2 = PROFILE[step]
	var v := float(step) / (PROFILE.size() - 1)
	var fold := sin(7 * a + v * 3.8) + .56 * cos(11 * a - v)
	var r := course.x + fold * (1.45 + smoothstep(143, 251, course.y) * 6.3)
	for index in bands:
		var y := 111 + (index * 2 - bands + 1) * 24
		r -= 3 * (1 - smoothstep(9, 23, absf(course.y - y)))
	return maxf(r, 0.0)


func _radius(y: float, a: float, bands: int) -> float:
	var i := 0
	while PROFILE[i + 1].y < y:
		i += 1
	return lerpf(_gather(i, a, bands), _gather(i + 1, a, bands),
			inverse_lerp(PROFILE[i].y, PROFILE[i + 1].y, y))
