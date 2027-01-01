@tool
extends "res://tools/armor/limbs.gd"
## Splinted leather and mail chausses under a split riding tabard.


func _vambrace() -> void:
	band(978, 188, 6, BARK | SEWN, 32, 13, 9)
	band(1013, 155, 10, MAIL, 32, 10, 7)
	band(1086, 24, 13, BARK | SEWN, 32, 3, 8)
	for i in 5:
		var x := 61.0 + (i - 2) * 31.0
		panel(Vector2(24, 167), 5, 10, PLATE, func(u: float, v: float) -> Vector3:
			var t := u * 2.0 - 1
			var y := lerpf(903 + 9 * t * t, 1075 - 9 * t * t - 8 * abs(i - 2), v)
			return Vector3(x + (v - .5) * 6 * (i - 2) + (11 + 3 * v) * t, y, 15 - 3 * t * t)
		, 7)
		for y in [958, 1024]:
			stud(Vector3(x, y, 15), 3.4, BRONZE)
	for y in [929, 1047]:
		band(y, 21, 17, BARK | SEWN, 32, 3, 9)
		buckle(Vector3(89, y, 21), Vector2(29, 22), 4, false, EDGE)


func _hand() -> void:
	band(882, 27, 8, HIDE | TOOLED, 28, 4, 10)
	patch(Vector3(58, 832, 6), Vector2(92, 83), MAIL, 30, 7, 10, 7)
	band(808, 21, 7, BARK | SEWN, 24, 3)
	for x in [36, 51, 66, 81]:
		stud(Vector3(x, 809, 8), 3.8, EDGE)


func _thigh() -> void:
	# A split hauberk. Each outside hem flexes with its own leg.
	panel(Vector2(358, 255), 27, 15, MAIL, func(u: float, v: float) -> Vector3:
		var t := 2.0 * u - 1.0
		var y := 729.0 + 44.0 * pow(absf(t), 5.0)
		return Vector3(122.0 + (169.0 + 17.0 * v) * t, lerpf(y, 997.0, v),
				18 - 12 * v + 3 * cos(TAU * u * 4.0) - 5.5 * (1.0 - smoothstep(0, .34, u)))
	, 10)
	panel(Vector2(341, 39), 28, 4, WOOL | SEWN, func(u: float, v: float) -> Vector3:
		var t := 2.0 * u - 1.0
		return Vector3(122.0 + 169.0 * t, 717.0 + 41 * pow(absf(t), 5.0) + 39 * v,
				22 - 4.0 * v + 3.0 * cos(TAU * u * 4.0))
	, 12)
	band(673, 34, 8, HIDE | SEWN, 32, 4, 9)
	buckle(Vector3(82, 673, 11), Vector2(34, 32), 4.5, false, EDGE)
	_split_tabard()


func _split_tabard() -> void:
	use(chart, _tail)
	panel(Vector2(112, 389), 16, 36, WOOL | SEWN, func(u: float, v: float) -> Vector3:
		var low := 608.0 + 22.0 * u + 8.0 * sin(TAU * u + chart.side) + 10 * pow(2 * u - 1, 6)
		return Vector3(3.0 + u * 113.0 + (1.0 - v) * 5.0, lerpf(low, 1002, v), 0.0)
	, 5)


func _tail(p: Vector3) -> PackedVector3Array:
	# Leave ease at the split for the near leg to come forward. The
	# upper outside corner follows the curved edge of the waist belt.
	var pos := chart.at(Vector3(-33.0 + 0.4 * p.x, p.y, 0.0))
	var flare := 1.0 - smoothstep(646, 992, p.y)
	pos[0].x = chart.side * (p.x + 14.0 * flare)
	var gather := (3.0 + flare * 6.5) * cos(p.x * 0.113 + flare * 1.6)
	# Ride over the mail binding and then fall back towards the leg.
	var fold := smoothstep(50, 124, p.x) * (1.0 - smoothstep(765, 792, p.y))
	var tuck := 10.0 * (1.0 - smoothstep(627, 715, p.y))
	pos[0].z = minf(-124.0, pos[0].z) - 22.0 + gather - p.z + tuck
	pos[0].z += 12.0 * smoothstep(58, 140, p.x) - 15.0 * fold
	pos[0].z -= 9.0 * smoothstep(79, 110, p.x) * (1.0 - smoothstep(766, 790, p.y))
	for k in range(1, pos.size()):
		pos[k].x *= 0.32
		pos[k].z = minf(pos[k].z, 1.0) * (1.0 - 0.73 * flare)
	return pos


func _shin() -> void:
	band(276, 291, 7, HIDE | SEWN, 36, 17, 11)
	band(338, 172, 10, MAIL, 32, 12, 8)
	band(399, 41, 15, HIDE | SEWN, 32, 4, 11)
	band(419, 13, 14, BARK, 32, 2, 6)
	for i in 2:
		var dir := 1.0 if i == 0 else -1.0
		panel(Vector2(chart.width * 1.57, 21), 56, 4, BARK | SEWN, func(u: float, v: float) -> Vector3:
			var x := chart.width * 1.55 * (u - 0.5)
			return Vector3(x, 285.0 + dir * (u - 0.5) * 206.0 + (v - 0.5) * 28.0, 12 + i * 3)
		, 6)
	for y in [183, 389]:
		band(y, 25, 18, HIDE | SEWN, 36, 4, 12)
		buckle(Vector3(69, y, 22), Vector2(29, 25), 4.0, false, EDGE)
	stud(Vector3(0, 285, 16), 6.0, EDGE)
