@tool
extends "res://tools/armor/limbs.gd"
## Scale skirts over flexible quilted trousers. Keep the inside seams
## clear so that the plates on opposite knees can pass one another.


func _vambrace() -> void:
	band(979, 202, 7, BARK | SEWN, 32, 12, 9)
	for i in 6:
		scales(Vector3(61, 904 + 25 * i, 9 + 0.3 * i), 6 if i % 2 else 7, Vector2(29, 41))
	band(1067, 29, 14, BARK | SEWN, 36, 4, 12)
	for i in 7:
		stud(Vector3(63 + (i - 3) * 32, 1067, 15), 3.5, BRONZE)
	for y in [939, 1018]:
		patch(Vector3(-99, y, 12), Vector2(131, 25), BARK | SEWN, 0, 7, 12)
		buckle(Vector3(-100, y, 16), Vector2(31, 25), 3.8, false, EDGE)


func _hand() -> void:
	band(890, 32, 10, BARK | SEWN, 26, 5, 11)
	for j in 3:
		scales(Vector3(56, 788 + j * 25, 4 + j), 3, Vector2(26.0, 45.0))


func _thigh() -> void:
	panel(Vector2(293, 332), 24, 21, FOLD | SEWN, func(u: float, v: float) -> Vector3:
		var t := 2.0 * u - 1.0
		return Vector3(95 + (139.0 + v * 13.0) * t, 640.0 + 338.0 * v + 22.0 * t * t, 9.0)
	, 9)
	for i in 11:
		var w := 29.5 + 0.32 * i
		var h := 633.0 + i * 30.0
		scales(Vector3(86, h, 11), 9 if i % 2 else 8, Vector2(w, 51))
	for x in [9, 168]:
		patch(Vector3(x, 951, 19), Vector2(39, 77), BARK | SEWN, 16, 11)
		stud(Vector3(x, 934, 20), 6, EDGE)
	for y in [689, 831]:
		band(y, 30, 8, BARK | SEWN, 40, 4, 10)
		buckle(Vector3(254, y, 12), Vector2(32, 29), 4, false, EDGE)
	patch(Vector3(227, 822, 18), Vector2(26, 289), BARK | SEWN, 18, 12, 4, 20)
	for y in [705, 817, 929]:
		stud(Vector3(227, y, 19), 4, BRONZE)


func _shin() -> void:
	band(270, 291, 7, BARK | SEWN, 36, 19, 10)
	for y in [161, 299, 369]:
		band(y, 22, 10, HIDE | SEWN, 36, 4, 6)
		buckle(Vector3(145, y, 14), Vector2(29, 23), 3.6, false, BRONZE)
	for i in 8:
		scales(Vector3(0, 159 + 29 * i, 11.0), 6 if i % 2 else 7, Vector2(30, 48))
	band(402, 39, 14, HIDE | SEWN, 36, 4, 11)
	for j in 3:
		var x := 59.0 * (j - 1)
		panel(Vector2(33, 248), 6, 20, PLATE | TOOLED, func(u: float, v: float) -> Vector3:
			var t := u * 2.0 - 1.0
			return Vector3(x * (0.8 + 0.24 * v) + t * (14.0 + 5.0 * v),
					lerpf(160 + 11 * t * t, 403 - 8 * t * t, v), 18.0 + 3.8 * (1.0 - t * t))
		, 8)
		for y in [182, 386]:
			stud(Vector3(x * (0.82 if y < 250 else 1.02), y, 22), 3.8, BRONZE)


func _toe() -> void:
	for i in 2:
		panel(Vector2(180, 51), 24, 7, PLATE | TOOLED, func(u: float, v: float) -> Vector3:
			var t := 2.0 * u - 1.0
			var x := t * (109.0 - 10.0 * i - 22.0 * v)
			var y := 33.0 + i * 30.0 + v * (47.0 - 20.0 * t * t)
			return Vector3(x, y, 8.0 + 4.0 * i - 4.0 * v)
		, 8)
	band(115, 36, 12, PLATE | TOOLED, 36, 4, 10)
	for s in [-1, 1]:
		stud(Vector3(s * 63, 115, 14), 5, EDGE)
