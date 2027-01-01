@tool
extends "res://tools/armor/limbs.gd"
## Dark cloth bindings, leather palm guards and soft boots. The knee
## patches and walking soles have no exposed metal hardware.


func _vambrace() -> void:
	band(994, 216, 6, FOLD, 38, 17, 8)
	# Overlapping wraps cross at the inside of the forearm.
	for i in 7:
		var color := FOLD if i % 2 else WOOL
		if i == 1 or i == 6:
			color = BARK | SEWN
		panel(Vector2(chart.width, 48), 37, 6, color, func(u: float, v: float) -> Vector3:
			var x := chart.width * (u - .5)
			var slope := -1.0 if i % 2 else 1.0
			var y := 886.0 + 28 * i + v * 45.0 + slope * 12 * sin(TAU * u + .26 * i)
			var fold := 1.2 * sin(TAU * v + cos(TAU * u))
			return Vector3(x, y, 13.0 - 4.7 * v + fold)
		, 7, true)
	# Hand-stitched leather on the outside, narrow at the wrist.
	panel(Vector2(111, 204), 17, 18, HIDE | SEWN, func(u: float, v: float) -> Vector3:
		var t := u * 2 - 1
		var x := 76.0 + t * (44 + 21 * v)
		var y := lerpf(918 + 18 * t * t, 1104 - 33 * t * t, v)
		return Vector3(x, y, 17.0 + 2.8 * (1.0 - t * t))
	, 7)
	for y in [950, 1058]:
		patch(Vector3(81, y, 22), Vector2(133, 16), BARK | SEWN, 4, 12, 14, 4)
		stud(Vector3(51, y, 23), 3.2, IRON)


func _hand() -> void:
	band(882, 29, 8, BARK | SEWN, 28, 4, 9)
	panel(Vector2(97, 86), 14, 10, HIDE | SEWN, func(u: float, v: float) -> Vector3:
		var t := u * 2.0 - 1
		var y := lerpf(792 + 15 * pow(t, 4), 877, v)
		return Vector3(57 + t * (46 - 12 * v), y, 6.0)
	, 7)
	for x in [36, 50, 64, 78]:
		line(Vector3(x, 810, 8), Vector3(57 + (x - 57) * .68, 853, 8), 3.2, BARK, 6)


func _thigh() -> void:
	var mid := chart.width * .25
	panel(Vector2(chart.width, 269), 48, 21, FOLD, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var crease := 2.5 * sin(a * 2 + 31 * v + .72 * sin(a * 4.0))
		return Vector3(chart.width * (u - .5), 723 + 275 * v, 9.7 + crease)
	, 8, true)
	# The short split skirts part over the leg in a crouch.
	panel(Vector2(267, 213), 27, 21, WOOL | SEWN, func(u: float, v: float) -> Vector3:
		var t := 2.0 * u - 1
		var y := 791.0 + t * t * 43.0 - t * 22.0 + 4.5 * sin(t * PI * 4.0)
		var fold := 3 * sin(11 * t + v)
		return Vector3(mid + t * (128 - 18 * v), lerpf(y, 1009, v), 22.0 - 5.0 * v + fold)
	, 7)
	# Two slim straps hold a waxed leather pocket clear of the joint.
	if chart.side > 0:
		for i in 2:
			panel(Vector2(396, 21), 40, 4, BARK | SEWN, func(u: float, v: float) -> Vector3:
				var x := mid + (u - .5) * 389
				var y := 694.0 + 72.0 * i + 21.0 * v + 13.0 * cos(x / chart.radius)
				return Vector3(x, y, 14.0 + 4 * i)
			, 11)
		patch(Vector3(mid, 739, 23), Vector2(99, 116), HIDE | SEWN, 32, 18, 12, 12)
		patch(Vector3(mid, 767, 28), Vector2(97, 51), BARK | SEWN, 17, 10, 12, 7)
		patch(Vector3(mid, 736, 31), Vector2(17, 45), HIDE, 6, 8)
		stud(Vector3(mid, 723, 32), 4, BRONZE)
	else:
		# Reinforce the outer seam below the skirt.
		panel(Vector2(135, 205), 17, 15, FOLD | SEWN, func(u: float, v: float) -> Vector3:
			var t := u * 2.0 - 1
			var y := lerpf(616 + 42 * t * t, 822, v)
			return Vector3(mid + 67 * t, y, 6 + 8 * v + 2.3 * sin(9.0 * v + 3 * t))
		, 9)


func _knee() -> void:
	for y in [476, 591]:
		band(y, 23, 5, BARK | SEWN, 36, 5, 9)
	panel(Vector2(167, 162), 25, 16, BARK | SEWN, func(u: float, v: float) -> Vector3:
		var t := u * 2 - 1
		var a := v * 2 - 1
		var pad := (1.0 - t * t) * (1.0 - a * a)
		return Vector3(t * (85 - 26 * a * a), 534 + a * (81 - 23 * t * t), 9 + 12 * pad)
	, 11)
	for j in 3:
		panel(Vector2(135, 32), 17, 5, HIDE, func(u: float, v: float) -> Vector3:
			var t := u * 2 - 1
			var fall := (1 - j) * 2 * t * t
			return Vector3(t * 66, 488 + j * 31 + 32 * v + fall,
					14 + (11.0 - 4.5 * absf(j - 1)) * (1 - t * t) + 1.7 * sin(v * PI))
		, 9)


func _shin() -> void:
	# Soft gaiters with a turned cuff and cord winding up the outside.
	band(265, 290, 6, BARK, 40, 23, 9)
	for j in 6:
		panel(Vector2(chart.width, 59), 42, 6, FOLD if j % 2 else WOOL, func(u: float, v: float) -> Vector3:
			var y := 142 + j * 37 + 58 * v + 17 * sin(TAU * u + .81 * j)
			return Vector3(chart.width * (u - .5), y, 13.0 - 4.0 * v + 1.8 * sin(PI * v))
		, 9, true)
	panel(Vector2(124, 249), 16, 23, BARK | SEWN, func(u: float, v: float) -> Vector3:
		var t := u * 2.0 - 1
		return Vector3(t * (38 + 25 * v), 139 + v * (257 - 20 * t * t), 17 + 3 * (1.0 - t * t))
	, 9)
	for j in 6:
		var y := 162.0 + 33 * j
		for s: int in [-1, 1]:
			var x := (23 + j * 4) * s
			line(Vector3(x, y, 22), Vector3(-x, y + 28, 22), 4.9, HIDE, 9, 5)
			ring(Vector3(x, y, 20), 5, 2, IRON, 8)
	band(143, 38, 19, HIDE | SEWN, 44, 5, 10)
	panel(Vector2(chart.width, 66), 47, 7, HIDE | SEWN, func(u: float, v: float) -> Vector3:
		var ripple := 6.0 * cos(TAU * u)
		return Vector3(chart.width * (u - .5), 368 + 61.0 * v + ripple, 22 + 4.5 * (1 - v))
	, 13, true)


func _toe() -> void:
	panel(Vector2(188, 69), 24, 9, BARK | SEWN, func(u: float, v: float) -> Vector3:
		var t := 2.0 * u - 1
		return Vector3(t * (98 - 15 * v), lerpf(32, 99 - 22 * t * t, v), 6.0 + 3 * sin(PI * v))
	, 9)
	patch(Vector3(chart.width * .5, 72, 6), Vector2(174, 76), BARK | SEWN, 19, 8, 15, 9)
	band(116, 35, 10, HIDE | SEWN, 36, 5, 9)
