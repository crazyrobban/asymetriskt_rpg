@tool
extends "res://tools/armor/limbs.gd"
## Closed harness with hinged vambraces, sliding lames and shaped greaves.
## Steel is fluted. The iron plates are plain with reinforced outer seams.

var steel: bool:
	get: return family == Livery.STEEL


# Low raised flutes disappear into the turned edges of the sheet.
func _ribs(t: float, v: float) -> float:
	var ridge := pow(maxf(0, 1.0 - absf(t)), 4.0)
	var flutes := pow(0.5 + 0.5 * cos(PI * t * 5), 3) * maxf(0, 1.0 - t * t)
	return (3.4 * ridge + (5.7 * flutes if steel else 0.0)) * sin(PI * v)


func _vambrace() -> void:
	band(994, 208, 6, PLATE, 36, 16, 8)
	for y in [924, 1061]:
		band(y, 21, 10, BARK | SEWN, 36, 3, 7)
		buckle(Vector3(-62, y, 13), Vector2(30, 22), 3.8, false, BRONZE)
	panel(Vector2(162, 228), 26, 19, PLATE | TOOLED, func(u: float, v: float) -> Vector3:
		var t := u * 2.0 - 1.0
		var bottom := 901.0 + 8.0 * t * t
		var top := 1118.0 - 34.0 * t * t
		var w := lerpf(63, 91, v) - 7.0 * pow(2.0 * v - 1.0, 8)
		var relief := 12.5 + 6.0 * (1.0 - t * t) + _ribs(t, v)
		return Vector3(69.0 + t * w, lerpf(bottom, top, v), relief)
	, 8)
	for s in [-1, 1]:
		stud(Vector3(69 + s * 49, 924, 15), 4, EDGE)
		stud(Vector3(69 + s * 69, 1061, 15), 4, EDGE)
	# Cap the outside of the elbow. The crook remains flexible mail.
	panel(Vector2(172, 91), 22, 12, PLATE | TOOLED, func(u: float, v: float) -> Vector3:
		var t := 2.0 * u - 1.0
		var a := 2.0 * v - 1.0
		return Vector3(131.0 + t * (88.0 - 21 * a * a),
				1107 + a * (44.0 - 19.0 * t * t), 15.0 + 15.0 * (1.0 - a * a) * (1.0 - t * t))
	, 8)
	stud(Vector3(61, 1107, 21), 5, BRONZE)


func _hand() -> void:
	band(887, 26, 11, PLATE | TOOLED, 34, 4, 8)
	for j in 4:
		panel(Vector2(98, 36), 16, 5, PLATE | TOOLED, func(u: float, v: float) -> Vector3:
			var t := 2.0 * u - 1.0
			var y := 785.0 + j * 22.0 + t * t * 15.0 + (35.0 - 9 * t * t) * v
			return Vector3(56.0 + t * 49, y, 10.0 + j * 1.3 - v * 5.2 + sin(PI * v))
		, 6)
	for i in 4:
		stud(Vector3(25 + i * 20, 795 + 6 * absf(i - 1.5), 10), 4.4, EDGE)


func _thigh() -> void:
	for y in [645, 765, 919]:
		band(y, 26, 7, BARK | SEWN, 42, 4, 8)
		buckle(Vector3(250, y, 11), Vector2(35, 26), 4.4, false, BRONZE)
	# Cut the inside return short, leaving room between the thighs.
	panel(Vector2(272, 279), 36, 21, PLATE | TOOLED, func(u: float, v: float) -> Vector3:
		var t := u * 2.0 - 1.0
		var x := 58.0 + t * (119.0 + 20.0 * v)
		var y := 567.0 + (t + 0.31) * (t + 0.31) * 36.0 + 244.0 * v
		var arris := _ribs(t + 0.34, v)
		return Vector3(x, y, 11.0 + 6.0 * (1.0 - t * t) + arris)
	, 9)
	for i in 3:
		_tasset(i)
	for y in [632, 693, 754]:
		stud(Vector3(158, y, 14), 3.9, EDGE)


func _tasset(j: int) -> void:
	var start := 748 + j * 63
	var width := 134 + 6 * j
	var mid := 82.0
	panel(Vector2(width * 2.0, 115), 36, 10, PLATE | TOOLED,
			func(u: float, v: float) -> Vector3:
		var t := u * 2.0 - 1.0
		var sweep := 17 * pow(t, 6) + 35 * pow(t, 2) - 12 * t
		var y := start + sweep * (1.0 - .78 * v) + 113.0 * v
		var z := 25.0 - 12.0 * v + 3.0 * sin(PI * v) + _ribs(t + .33, v) * .63
		return Vector3(mid + t * (width - 6 * pow(v * 2 - 1, 6)), y, z)
	, 10)
	for s: int in [-1, 1]:
		stud(Vector3(mid + s * (width - 23), start + 46 - s * 8, 24), 4.3, EDGE)
		if j == 2:
			var center := Vector3(mid + s * 80, 939, 25)
			patch(center, Vector2(34, 88), BARK | SEWN, 10, 11, 6, 8)
			stud(center + Vector3(0, -27, 1), 5, BRONZE)
			stud(center + Vector3(0, 27, 1), 5, BRONZE)


func _knee() -> void:
	super()
	# The small fan on the outside guards the exposed hinge. Round its
	# corners so the leading edge clears the cuisse in a low stance.
	panel(Vector2(100, 145), 15, 16, PLATE | TOOLED, func(u: float, v: float) -> Vector3:
		var t := 2.0 * v - 1.0
		var x := 49.0 + 11 * t * t + u * (94.0 - 55.0 * t * t)
		var height := 47.0 + 24.0 * sin(u * PI) - 19.0 * pow(u, 5)
		var lift := 19.0 + 9.0 * sin(PI * u) - 8.0 * t * t
		return Vector3(x, 532.0 + t * height, lift)
	, 9)
	stud(Vector3(101, 532, 29), 6, BRONZE)
	for i in 2:
		var y := 439.0 + i * 39.0
		panel(Vector2(183, 63), 22, 7, PLATE | TOOLED, func(u: float, v: float) -> Vector3:
			var t := u * 2.0 - 1.0
			return Vector3(t * (87.0 + 4 * v), y + 59 * v + 15 * t * t, 14.0 - 8 * v)
		, 8)


func _shin() -> void:
	# Two halves close behind the shin. The front follows the tibial
	# crest, then draws in above the ankle instead of ending in a box.
	band(280, 296, 5, PLATE, 42, 25, 7)
	for y in [166, 363]:
		band(y, 22, 8, BARK | SEWN, 40, 4, 7)
		buckle(Vector3(133, y, 12), Vector2(32, 24), 4, false, BRONZE)
	panel(Vector2(191, 332), 32, 26, PLATE | TOOLED, func(u: float, v: float) -> Vector3:
		var t := u * 2.0 - 1.0
		var x := t * (67.0 + 39.0 * v - 6.0 * pow(v, 6))
		var y := lerpf(118 + 28 * t * t, 452 - 41 * pow(t, 4), v)
		var crest := (4.0 + v * 6.0) * (1.0 - t * t)
		return Vector3(x, y, 10.0 + crest + _ribs(t + .07, v))
	, 8)
	for s in [-1, 1]:
		for j in 3:
			stud(Vector3((57 + j * 13) * s, 166 + j * 100, 12), 3.9, EDGE)


func _toe() -> void:
	for j in 4:
		panel(Vector2(188, 37), 24, 6, PLATE | TOOLED, func(u: float, v: float) -> Vector3:
			var t := u * 2.0 - 1.0
			var x := t * (106.0 - 9.0 * j - 14.0 * v)
			var y := 33.0 + j * 18.0 + v * (35.0 - 13.0 * t * t)
			return Vector3(x, y, 7.0 + 1.6 * j - 4.8 * v)
		, 7)
	band(118, 27, 10.0, PLATE | TOOLED, 40, 4, 10)
	patch(Vector3(chart.width * 0.5, 68, 6), Vector2(167, 69), PLATE | TOOLED, 20, 9, 14, 6)
	for s in [-1, 1]:
		stud(Vector3(s * 69, 117, 12), 4.5, EDGE)
