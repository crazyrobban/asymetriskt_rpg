@tool
extends "res://tools/armor/limbs.gd"
## Interleaved metal plates protect the joints. The iron set carries
## square riveted bands, the steel set tapers to pointed gold ridges.

var steel: bool:
	get: return family == Livery.STEEL


func _vambrace() -> void:
	band(994, 208, 8, PLATE, 36, 16, 10)
	# Wrist and elbow turn independently, the vambrace flares over both.
	for j in 2:
		var y := 922 + j * 139
		band(y, 25, 13, BARK | SEWN, 36, 3, 10)
		buckle(Vector3(-62, y, 16), Vector2(33, 25), 4, false, EDGE)
	panel(Vector2(158, 232), 18, 19, PLATE | TOOLED, func(u: float, v: float) -> Vector3:
		var t := u * 2.0 - 1.0
		var y := 905.0 - 13.0 * t * t + v * (214.0 - (51.0 if steel else 21.0) * absf(t))
		return Vector3(69.0 + t * (65.0 + v * 24.0), y, 17.0 + 9.0 * (1.0 - absf(t)))
	, 12)
	for v in [-1, 1]:
		stud(Vector3(69 + v * 48, 916, 20), 4.6, EDGE)
		stud(Vector3(69 + v * 66, 1057, 20), 4.6, EDGE)
	if steel:
		line(Vector3(69, 917, 29), Vector3(69, 1104, 29), 8, EDGE, 17, 7.0)
		compass(Vector3(69, 1040, 29), 41)
	else:
		patch(Vector3(69, 1002, 27), Vector2(24, 153), IRON | TOOLED, 9, 6, 4, 14)
		diamond(Vector3(69, 1030, 31), Vector2(52, 65), IRON | TOOLED, 5)
		stud(Vector3(69, 1030, 36), 7, BRONZE)
	panel(Vector2(167, 107), 18, 11, PLATE | TOOLED, func(u: float, v: float) -> Vector3:
		var t := u * 2.0 - 1.0
		var arc := 42.0 * absf(t)
		return Vector3(131.0 + t * 88.0, 1069.0 + arc + (76.0 - arc) * v, 13.0 + 11.0 * (1.0 - absf(t)))
	, 9)


func _hand() -> void:
	band(892, 34, 15, PLATE | TOOLED, 28, 4, 13)
	for j in 3:
		panel(Vector2(94, 42), 14, 5, PLATE | TOOLED, func(u: float, v: float) -> Vector3:
			var t := u * 2.0 - 1.0
			return Vector3(56.0 + t * 49.0, 786.0 + j * 29.0 + t * t * 10.0 + 44.0 * v, 12.0 + j * 2.0 - v * 7.0)
		, 8)
	for i in 4:
		stud(Vector3(25 + i * 20, 800, 12), 5.7, EDGE)


func _thigh() -> void:
	for y in [644, 761, 917]:
		band(y, 29, 9, BARK | SEWN, 42, 4, 10)
		buckle(Vector3(256, y, 13), Vector2(38, 29), 4.7, false, EDGE)
	# Cuisses have a narrow inside return, leaving room between thighs.
	panel(Vector2(285, 277), 30, 20, PLATE | TOOLED, func(u: float, v: float) -> Vector3:
		var t := u * 2.0 - 1.0
		var x := 58.0 + t * (126.0 + 22.0 * v)
		var y := 570.0 + (t + 0.32) * (t + 0.32) * 36.0 + 243.0 * v
		return Vector3(x, y, 14.0 + 9.0 * (1.0 - absf(t + 0.32)))
	, 10)
	for i in 3:
		_tasset(i)
	if steel:
		for i in 3:
			line(Vector3(-22 + i * 33, 607, 23), Vector3(-42 + i * 58, 756, 23), 6.0, EDGE, 9, 8)
	else:
		patch(Vector3(104, 664, 24), Vector2(29, 149), IRON | TOOLED, 8, 8, 4, 11)
		for y in [608, 657, 706]:
			stud(Vector3(104, y, 25), 5.0, BRONZE)


func _tasset(j: int) -> void:
	var start := 735 + j * 68
	var width := 148 + 5 * j
	var mid := 92.0
	panel(Vector2(width * 2.0, 117), 32, 9, PLATE | (ETCHED if j == 0 and steel else TOOLED),
			func(u: float, v: float) -> Vector3:
		var t := u * 2.0 - 1.0
		var dip := 42.0 * absf(t) if steel else 22.0 * t * t
		var ribs := 7.0 * pow(absf(cos(3.0 * t * PI)), 3.0) if steel else 0.0
		var y := start + dip * (1.0 - v) + 115.0 * v
		return Vector3(mid + t * width, y, 31.0 - 13.0 * v + ribs)
	, 13)
	for s: int in [-1, 1]:
		stud(Vector3(mid + s * (width - 21), start + (48 if steel else 31), 30), 5.4, EDGE)
		if j == 2:
			var center := Vector3(mid + s * 82, 939, 34)
			patch(center, Vector2(39, 93), WOOL | TOOLED if steel else BARK | SEWN, 12, 14, 5, 8)
			stud(center + Vector3(0, -29, 1), 6, EDGE)
			stud(center + Vector3(0, 29, 1), 6, EDGE)


func _knee() -> void:
	super()
	# The projecting fan only sits on the outside of the joint.
	panel(Vector2(106, 154), 10, 14, PLATE | TOOLED, func(u: float, v: float) -> Vector3:
		var t := 2.0 * v - 1.0
		var x := 45.0 + u * (105.0 - 48.0 * absf(t))
		return Vector3(x, 532.0 + t * (48.0 + 30.0 * u), 23.0 + 15.0 * u - 11.0 * absf(t))
	, 13)
	stud(Vector3(104, 532, 32), 8, EDGE)
	if steel:
		compass(Vector3(0, 533, 29), 45.0)
	else:
		diamond(Vector3(0, 534, 30), Vector2(68, 109), IRON | TOOLED, 5, 10)
		stud(Vector3(0, 534, 36), 7.5, BRONZE)


func _shin() -> void:
	band(274, 302, 8, PLATE, 36, 21, 10)
	for y in [166, 362]:
		band(y, 29, 12, BARK | SEWN, 36, 3, 8)
		buckle(Vector3(138, y, 15), Vector2(38, 26), 4.0, false, EDGE)
	panel(Vector2(212, 333), 26, 22, PLATE | TOOLED, func(u: float, v: float) -> Vector3:
		var t := u * 2.0 - 1.0
		var x := t * (87.0 + 30.0 * v)
		var y := 107.0 + 32.0 * t * t + v * (352.0 - t * t * 86.0)
		var lift := (7.0 + v * 9.0) * (1.0 - absf(t))
		var flutes := 4.0 * pow(absf(cos(t * PI * 3.0)), 3.0) if steel else 0.0
		return Vector3(x, y, 17.0 + lift + flutes)
	, 12)
	for s in [-1, 1]:
		for j in 3:
			stud(Vector3((69 + j * 10) * s, 157 + j * 112, 21), 4.0, EDGE)
	if steel:
		line(Vector3(0, 129, 31), Vector3(0, 453, 39), 8, EDGE, 22, 8)
		diamond(Vector3(0, 381, 39), Vector2(63, 107), EDGE, 4.0, 13.0)
		diamond(Vector3(0, 381, 43), Vector2(32, 59), GEM)
	else:
		patch(Vector3(0, 385, 34), Vector2(117, 41), IRON | TOOLED, 16, 19, 12)
		stud(Vector3(0, 385, 35), 7.0, BRONZE)


func _toe() -> void:
	# Three overlapping sabaton plates, separate from the ankle cuff.
	for j in 3:
		panel(Vector2(195, 43), 24, 6, PLATE | TOOLED, func(u: float, v: float) -> Vector3:
			var t := 2.0 * u - 1.0
			var x := t * (111.0 - 10.0 * j - 17.0 * v)
			var y := 32.0 + j * 24.0 + v * (41.0 - 14.0 * t * t)
			return Vector3(x, y, 10.0 + 3.0 * j - 5.0 * v)
		, 9)
	band(118, 34, 15.0, PLATE | TOOLED, 36, 5, 13)
	patch(Vector3(chart.width * 0.5, 71, 8), Vector2(174, 76), PLATE | TOOLED, 20, 10, 14, 6)
	for s in [-1, 1]:
		stud(Vector3(s * 69, 117, 17), 5.5, EDGE)
