@tool
extends "res://tools/armor/wraps.gd"
## Keep the padded palms, knee hinges and quiet soles. Short articulated
## leather leaves protect the outside of the forearm, thigh and instep.


func _vambrace() -> void:
	band(991, 220, 7, FOLD, 38, 17, 8)
	var mid := chart.width * .25
	for j in 4:
		panel(Vector2(171, 83), 18, 9, (BARK if j % 2 else HIDE) | SEWN,
				func(u: float, v: float) -> Vector3:
			var t := u * 2 - 1
			var y := 893 + j * 46 + v * 86 + 15 * (1.0 - absf(t))
			return Vector3(mid + t * (68 + 7 * j), y, 11 + 6 * v + 3 * sin(PI * v))
		, 10)
		stud(Vector3(mid, 980 + j * 46, 18), 3.3, EDGE)
	for y in [921, 1075]:
		band(y, 18, 13, HIDE | SEWN, 35, 4, 9)
		patch(Vector3(mid, y, 22), Vector2(158, 19), BARK | SEWN, 8, 11, 17)
		buckle(Vector3(mid - 53, y, 27), Vector2(22, 16), 3.6, false, EDGE)


func _thigh() -> void:
	var mid := chart.width * .25
	band(842, 300, 9, FOLD, 46, 21, 8)
	# Fitted thigh pieces taper behind the knee. The sash tails hang
	# from the outside so the player can crouch with either leg forward.
	panel(Vector2(215, 307), 24, 26, HIDE | SEWN, func(u: float, v: float) -> Vector3:
		var t := u * 2 - 1
		var point := 618 + 84 * t * t
		return Vector3(mid + t * (82 + 31 * v), lerpf(point, 929, v), 10 + 3.5 * v)
	, 9)
	for j in 2:
		band(704 + 68 * j, 19, 17, BARK | SEWN, 47, 5, 10)
		buckle(Vector3(38, 704 + 68 * j, 20), Vector2(24, 19), 3.5, false, EDGE)
	for j in 3:
		panel(Vector2(152, 203), 18, 22, WOOL | SEWN if j < 1 else BARK | SEWN,
				func(u: float, v: float) -> Vector3:
			var t := u * 2 - 1
			var x := mid + (1 - j) * 55 + t * (59 + 8 * v)
			var tip := 739.0 + 51.0 * j - 22 * t + 42 * absf(t)
			var fold := 2.0 * sin(t * PI + v)
			return Vector3(x, lerpf(tip, 1002, v), 23 + j * 4 - 9 * v + fold)
		, 8)
		stud(Vector3(mid + (1 - j) * 55, 758 + 51 * j, 24 + j * 4), 3.3, EDGE)


func _shin() -> void:
	var mid := chart.width * .25
	band(266, 300, 8, HIDE, 44, 27, 8)
	panel(Vector2(180, 299), 22, 26, BARK | SEWN, func(u: float, v: float) -> Vector3:
		var t := u * 2 - 1
		return Vector3(t * (59 + 32 * v), lerpf(103.0 + 55 * absf(t), 416 - 24 * t * t, v), 14 + 2 * cos(PI * t))
	, 8)
	# The straps wrap under the smooth front stay, away from the instep.
	for j in 3:
		var y := 162.0 + j * 98
		band(y, 25, 16, BARK | SEWN, 43, 5, 9)
		patch(Vector3(mid, y, 19), Vector2(57, 22), OXBLOOD | SEWN, 8, 7)
		buckle(Vector3(mid, y, 22), Vector2(29, 21), 3.3, false, EDGE)
	for j in 3:
		panel(Vector2(129, 128), 15, 11, (HIDE if j != 2 else WOOL) | SEWN,
				func(u: float, v: float) -> Vector3:
			var t := u * 2 - 1
			var y := 127.0 + j * 92 + v * 129 + 27 * absf(t)
			return Vector3(t * (47 + j * 8 + 5 * v), y, 22 - 7 * v + 2 * cos(t * PI))
		, 10)
		stud(Vector3(0, 144 + j * 92, 23), 3.5, EDGE)
	band(414, 34, 24, FOLD | SEWN, 46, 6, 15)
