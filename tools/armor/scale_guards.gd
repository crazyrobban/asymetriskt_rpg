@tool
extends "res://tools/armor/limbs.gd"
## Scale skirts over flexible quilted trousers. Keep the inside seams
## clear so that the plates on opposite knees can pass one another.


func _vambrace() -> void:
	band(979, 202, 7, BARK | SEWN, 32, 12, 9)
	for i in 4:
		scales(Vector3(61, 904 + 35 * i, 9 + 0.6 * i), 4 if i % 2 else 5, Vector2(41, 58))
	band(1067, 37, 17, PLATE | TOOLED, 32, 4, 17)
	patch(Vector3(68, 1073, 21), Vector2(113, 63), PLATE | TOOLED, 38, 6, 12)
	diamond(Vector3(66, 1076, 24), Vector2(40, 45), EDGE)
	stud(Vector3(66, 1076, 28), 7, GEM)
	for y in [939, 1018]:
		patch(Vector3(-99, y, 12), Vector2(131, 25), WOOL | SEWN, 0, 7, 12)
		buckle(Vector3(-100, y, 16), Vector2(31, 25), 3.8, false, EDGE)


func _hand() -> void:
	band(892, 39, 12, PLATE | TOOLED, 26, 5, 11)
	for j in 3:
		scales(Vector3(56, 788 + j * 25, 4 + j), 3, Vector2(26.0, 45.0))


func _thigh() -> void:
	panel(Vector2(293, 332), 24, 21, FOLD | SEWN, func(u: float, v: float) -> Vector3:
		var t := 2.0 * u - 1.0
		return Vector3(95 + (139.0 + v * 13.0) * t, 640.0 + 338.0 * v + 22.0 * t * t, 9.0)
	, 9)
	for i in 7:
		var w := 45.0 + 0.83 * i
		var h := 627.0 + i * 44.0
		var count := 5 if i % 2 == 0 else 6
		scales(Vector3(97, h, 11), count, Vector2(w, 76), PLATE | (TOOLED if i == 0 else 0))
	for x in [9, 168]:
		patch(Vector3(x, 951, 24), Vector2(39, 77), BARK | SEWN, 16, 11)
		stud(Vector3(x, 934, 25), 6, EDGE)
	for y in [689, 831]:
		band(y, 30, 8, BARK | SEWN, 40, 4, 10)
		buckle(Vector3(254, y, 12), Vector2(32, 29), 4, false, EDGE)
	patch(Vector3(231, 822, 19), Vector2(28, 289), WOOL | TOOLED, 18, 12, 4, 20)
	for y in [705, 817, 929]:
		stud(Vector3(231, y, 21), 4, BRONZE)


func _knee() -> void:
	super()
	diamond(Vector3(0, 534, 26), Vector2(98, 119), PLATE | TOOLED, 6.0, 11.0)
	diamond(Vector3(0, 534, 33), Vector2(35, 54), BRONZE)
	stud(Vector3(0, 534, 37), 8, GEM)


func _shin() -> void:
	band(270, 291, 7, FOLD | SEWN, 32, 17, 10)
	for i in 6:
		scales(Vector3(0, 145 + 41 * i, 9.0), 4 if i % 2 else 5, Vector2(43.0, 70.0))
	for y in [187, 339]:
		band(y, 22, 10, BARK | SEWN, 32, 3, 8)
	band(400, 37, 14, PLATE | TOOLED, 32, 4, 11)
	panel(Vector2(129, 263), 12, 16, PLATE | TOOLED, func(u: float, v: float) -> Vector3:
		var t := u * 2.0 - 1.0
		var y := 164.0 + v * (278.0 - 39.0 * absf(t)) + 36.0 * t * t * (1.0 - v)
		return Vector3(t * (34.0 + 18.0 * v), y, 21.0 + 7.0 * (1.0 - absf(t)))
	, 9)
	for y in [213, 302, 395]:
		stud(Vector3(0, y, 28), 5, EDGE)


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
