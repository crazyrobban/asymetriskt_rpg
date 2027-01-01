@tool
extends "res://tools/armor/limbs.gd"
## Field harness. Only the two leather straps encircle the forearm.
## The steel follows the outside of the ulna and stops short of the wrist.

const STRAPS := [938, 1067]


func _vambrace() -> void:
	for y in STRAPS:
		band(y, 24, 8, BARK | SEWN, 36, 4, 8)
		buckle(Vector3(-48, y, 12), Vector2(30, 25), 3.8, false, BRONZE)
		patch(Vector3(-78, y, 11), Vector2(11, 29), HIDE, 4.0, 7.0, 3, 4)
	# A thin hide backing peeks out beyond the rolled edge. The elbow
	# end is wider, with the sides cut away for flexion.
	for pad in [true, false]:
		var lip := 4.0 if pad else 0.0
		panel(Vector2(143, 226), 22, 21, HIDE | SEWN if pad else PLATE | TOOLED,
				func(u: float, v: float) -> Vector3:
			var t := 2.0 * u - 1.0
			var width := 61.0 + 15.0 * v - 7.0 * pow(absf(v * 2 - 1), 8) + lip
			var lower := 905.0 + 16 * pow(t, 4) - lip
			var top := 1123.0 - 39.0 * t * t + lip
			var x := 76.0 - 8.0 * v + width * t
			var depth := 10.0 if pad else 15.0 + 6.0 * (1.0 - t * t)
			var crease := 3.0 * exp(-23.0 * t * t) * sin(v * PI)
			return Vector3(x, lerpf(lower, top, v), depth + crease)
		, 7)
	for i in 2:
		for side in [-1, 1]:
			stud(Vector3(75 - 6 * i + side * (49 + i * 11), STRAPS[i], 18), 4.0, EDGE)


func _hand() -> void:
	band(881, 29, 9, HIDE | SEWN, 32, 4, 9)
	patch(Vector3(55, 831, 6), Vector2(84, 83), BARK | SEWN, 18, 8, 10, 8)
	for i in 3:
		line(Vector3(34 + 20 * i, 803, 8.0), Vector3(44 + 12 * i, 858, 8.0),
				4.5, HIDE, 6, 3.5)


func _thigh() -> void:
	# Two separate skirts split on the outside of each thigh.
	for i in 2:
		var mid := 29.0 + i * 173
		panel(Vector2(180, 246), 18, 19, WOOL | SEWN, func(u: float, v: float) -> Vector3:
			var t := u * 2.0 - 1.0
			var x := mid + (86.0 + 7 * v) * t
			var y := lerpf(752.0 + 23.0 * i + 34 * pow(t, 4), 993, v)
			var ease := 19.0 - 12 * v + 3 * cos(PI * (v * 8.0 + 0.11)) + i * 3
			return Vector3(x, y, ease)
		, 10)
		for j in 3:
			var y := 802.0 + i * 18 + j * 57
			for k in 3:
				var x := mid + (k - 1) * 55.0
				var ease := 20.0 - 3.0 * j + i * 3
				for s in [-1, 1]:
					stud(Vector3(x + s * 7, y, ease), 3.5, EDGE, 6)
		patch(Vector3(mid, 943, 16), Vector2(26, 91), BARK | SEWN, 12, 12, 4, 9)
		stud(Vector3(mid, 915, 17), 4.5, BRONZE)
	band(660, 21, 5, BARK | SEWN, 40, 4, 7)


func _shin() -> void:
	band(268, 294, 6, BARK | SEWN, 40, 25, 10)
	band(403, 39, 10, HIDE | SEWN, 40, 4, 10)
	for y in [192, 362]:
		band(y, 23, 12, HIDE | SEWN, 36, 4, 8)
		buckle(Vector3(135, y, 15), Vector2(32, 24), 4, false, BRONZE)
	panel(Vector2(166, 288), 24, 21, PLATE | TOOLED, func(u: float, v: float) -> Vector3:
		var t := 2.0 * u - 1.0
		var x := t * (62.0 + 32.0 * v)
		var y := lerpf(149 + 23 * t * t, 426 - 44 * t * t, v)
		var flute := exp(-18.0 * pow(t + 0.1, 2)) * 4.0 * sin(v * PI)
		return Vector3(x, y, 16.0 + flute + 9.0 * (1.0 - t * t))
	, 9)
	for i in 2:
		for s in [-1, 1]:
			stud(Vector3(s * (53 + i * 21), 192 + i * 170, 19.5), 4.0, EDGE)
