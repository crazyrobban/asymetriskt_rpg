@tool
extends "res://tools/armor/coat.gd"
## Lacquered do and laced sode. Narrow overlapping laths leave the
## waist flexible. Only the raised breast and back carry the large mon.


func cut(forms: Forms) -> void:
	use(forms.chest())
	foundation(FOLD, 8.0)
	use(chart, _lacquer)
	for i in 5:
		var metal := PLATE if i > 0 else IRON
		band(1054 + 56 * i, 67, 16.0, metal | CORDED, 56, 6, 8)
		band(1026 + 56 * i, 11.0, 20.0, IRON, 56, 2, 6)
	var w := chart.width
	for x: float in [0.0, w * 0.5]:
		_breast(x)
	for s: int in [-1, 1]:
		var flank := Vector3(s * w * 0.25, 1172, 24)
		patch(flank, Vector2(49, 254), IRON | TOOLED, 12, 9, 6, 18)
		for j in 5:
			stud(flank + Vector3(0, (j - 2) * 42, 0), 5, BRONZE)
	use(forms.chest())
	_obi()
	collar(forms)
	band(51, 105, 6, FOLD, 48, 9, 10)
	for i in 3:
		band(17 + 29 * i, 37, 13.0 - i * 3, PLATE | TOOLED if i == 0 else IRON | CORDED, 48, 5, 11)
		band(2 + 29 * i, 9, 16.0 - i * 3, IRON, 48, 2, 6)
	band(98, 9, 10, EDGE, 48, 3, 5)
	for s: int in [-1, 1]:
		_sode(forms, s)


func _lacquer(p: Vector3) -> PackedVector3Array:
	var a := p.x / chart.radius
	var t := smoothstep(1220, 1300, p.y)
	p.z += 0.63 * (_shell(p.x, p.y) - 14.0) + 9.0 * t * pow(absf(cos(a)), 3.0)
	return chart.at(p)


func _breast(x: float) -> void:
	panel(Vector2(367, 182), 34, 15, PLATE | TOOLED, func(u: float, v: float) -> Vector3:
		var t := 2.0 * u - 1.0
		var top := 1449.0 + 16.0 * sin(4.2 * t) * sin(4.2 * t) - 102.0 * pow(t, 6.0)
		return Vector3(x + (187.0 - 26.0 * v) * t, lerpf(1255.0 + 28.0 * t * t, top, v), 25.0 - 10.0 * v)
	, 10)
	panel(Vector2(316, 36), 36, 4, IRON | TOOLED, func(u: float, v: float) -> Vector3:
		var t := 2.0 * u - 1.0
		return Vector3(x + t * 157.0, 1425.0 + 24.0 * t * t + 37.0 * v - 97.0 * pow(t, 6.0), 23.0)
	, 10)
	for s: int in [-1, 1]:
		var ring_at := Vector3(x + 103 * s, 1408, 29)
		patch(ring_at, Vector2(40, 107), IRON | TOOLED, 16, 11, 6, 9)
		ring(ring_at + Vector3(0, -29, 7), 23.0, 5.0, EDGE)
		stud(ring_at + Vector3(0, -6, 5), 7.0, EDGE, 12)
		for dx in [-1, 1]:
			var end := ring_at + Vector3(dx * 8, -77, -4)
			line(ring_at + Vector3(dx * 4, -48, 8), end, 6, LINEN, 4, 5)
			stud(end, 4, BRONZE)
	blossom(Vector3(x, 1345, 26), 66.0)


func _obi() -> void:
	band(1010, 101, 19, FOLD | SEWN, 60, 7, 13)
	band(1037, 67, 24, WOOL, 60, 6, 9)
	for j in 3:
		panel(Vector2(chart.width, 22), 64, 4, BRONZE if j == 1 else IRON,
				func(u: float, v: float) -> Vector3:
					var x := (u - 0.5) * chart.width
					var y := 1007.0 + j * 21.0 + v * 22.0 + 11.0 * sin(u * TAU + j * 0.9)
					return Vector3(x, y, 29.0 + 3.0 * sin(PI * v))
		, 9, true)
	for s: int in [-1, 1]:
		var tip := Vector3(s * 82, 993, 41)
		line(Vector3(0, 1046, 41), tip, 31, WOOL | ETCHED, 10, 9, 5)
		line(tip + Vector3(-6, 4, 0), tip + Vector3(5, -12, 0), 38, EDGE, 3, 7, 5)
		ring(Vector3(s * 41, 1048, 37), 31, 14, BRONZE)
		stud(Vector3(s * 41, 1048, 37), 14, IRON)
	blossom(Vector3(0, 1038, 48), 33.0)


func _sode(forms: Forms, s: int) -> void:
	pauldrons(forms, s)
	var mid := chart.width * 0.25
	patch(Vector3(mid, -141, 13), Vector2(330, 83), IRON | TOOLED, 19, 13, 28, 8)
	panel(Vector2(392, 122), 34, 12, IRON | ETCHED, func(u: float, v: float) -> Vector3:
		var t := 2.0 * u - 1.0
		return Vector3(mid + t * (197.0 - 66.0 * v), lerpf(-302.0 + 69.0 * t * t, -161.0 - 20.0 * t * t, v), 31.0 - 20.0 * v)
	, 13)
	for side: int in [-1, 1]:
		stud(Vector3(mid + side * 122.0, -200, 26), 9, EDGE)
	# Curved shoulder box. Turn the flat face around the outside of the arm.
	use(_arm)
	band(1308, 210, 8, MAIL, 36, 13, 11)
	band(1223, 28, 11, IRON | TOOLED, 32, 4, 9)
	use(_arm, _board)
	for i in 5:
		var style := IRON | ETCHED if i == 0 else PLATE | CORDED
		panel(Vector2(222, 61), 18, 7, style, func(u: float, v: float) -> Vector3:
			var t := u * 2.0 - 1.0
			var x := chart.width * 0.25 + t * (109.0 - i * 3.0)
			var y := 1198.0 + 45.0 * i + 61.0 * v + (11.0 + 3.0 * i) * t * t
			return Vector3(x, y, 31.0 - 12.0 * v)
		, 10)
		for end in [-1, 1]:
			stud(Vector3(chart.width * 0.25 + end * (95.0 - i * 3.0), 1222 + 47 * i, 30), 4.8, EDGE)
	panel(Vector2(190, 25), 18, 3, IRON | TOOLED, func(u: float, v: float) -> Vector3:
		var t := u * 2.0 - 1.0
		return Vector3(chart.width * 0.25 + t * 98.0, 1418.0 + v * 25.0 + 19.0 * t * t, 29.0)
	, 13)
	for sgn: int in [-1, 1]:
		var root := Vector3(chart.width * 0.25 + sgn * 61.0, 1425, 33)
		line(root, root + Vector3(-sgn * 6.0, 45.0, -63.0), 19, IRON | TOOLED, 7, 7, 4)
		ring(root, 12, 4, EDGE)
		stud(root + Vector3(0, 0, 1), 6, BRONZE)


func _board(p: Vector3) -> PackedVector3Array:
	var z := p.x - chart.width * 0.25
	var data := chart.at(Vector3(chart.width * 0.25 + z * 0.41, p.y, p.z))
	var t := smoothstep(1208, 1450, p.y)
	var x := 314.0 - t * 51.0 + p.z - 27.0 * pow(z / 117.0, 2.0)
	data[0] = Vector3(chart.side * x, p.y, z * (1.0 - 0.19 * t) - 6.0)
	return data
