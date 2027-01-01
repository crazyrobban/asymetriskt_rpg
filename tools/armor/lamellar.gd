@tool
extends "res://tools/armor/coat.gd"
## Lacquered do and laced sode. Narrow overlapping laths leave the
## waist flexible. Cloth cords secure the breastplate to the shoulder straps.


func cut(forms: Forms) -> void:
	use(forms.chest())
	foundation(FOLD, 8.0)
	use(chart, _lacquer)
	for i in 7:
		var metal := PLATE if i > 0 else IRON
		panel(Vector2(chart.width, 51), 64, 5, metal | CORDED, func(u: float, v: float) -> Vector3:
			var x := chart.width * (u - .5)
			var y := 1024 + i * 39 + 51 * v + 8.5 * pow(sin(x / chart.radius), 2)
			return Vector3(x, y, 18.0 - 5 * v + 1.8 * sin(PI * v))
		, 7, true)
	var w := chart.width
	for x: float in [0.0, w * 0.5]:
		_breast(x)
	for s: int in [-1, 1]:
		var flank := Vector3(s * w * 0.25, 1172, 24)
		patch(flank, Vector2(34, 254), IRON, 12, 10, 6, 18)
		for j in 5:
			stud(flank + Vector3(0, (j - 2) * 42, 0), 5, BRONZE)
	use(forms.chest())
	_obi()
	collar(forms)
	band(51, 105, 6, FOLD, 48, 9, 10)
	for i in 3:
		band(17 + 29 * i, 37, 13.0 - i * 3, PLATE | TOOLED if i == 0 else IRON | CORDED, 48, 5, 11)
		band(2 + 29 * i, 9, 16.0 - i * 3, IRON, 48, 2, 6)
	band(98, 9, 10, BARK, 48, 3, 5)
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
		var anchor := Vector3(x + 105 * s, 1405, 23)
		patch(anchor, Vector2(38, 104), IRON | TOOLED, 16, 11, 6, 9)
		ring(anchor + Vector3(0, -30, 5), 14, 3.8, BRONZE)
		stud(anchor + Vector3(0, -14, 4), 5, EDGE)
		for dx in [-1, 1]:
			var end := anchor + Vector3(dx * 7, -66, 0)
			line(anchor + Vector3(dx * 5, -42, 5), end, 5, BARK, 4, 5)
			stud(end, 3.7, BRONZE)
	# Two laced courses follow the lower part of the breastplate.
	for j in 2:
		panel(Vector2(343, 38), 34, 5, IRON | CORDED, func(u: float, v: float) -> Vector3:
			var t := 2.0 * u - 1
			return Vector3(x + t * (176.0 - j * 7), 1259 + j * 31 + 38 * v + 31 * t * t, 28 - 4 * v - j)
		, 7)
	for i in 7:
		stud(Vector3(x + (i - 3) * 29, 1345.0 + 1.6 * pow(i - 3, 2), 20.8), 3.6, BRONZE)


func _obi() -> void:
	band(1011, 99, 18, FOLD | SEWN, 60, 7, 11)
	band(1037, 65, 22, WOOL, 60, 6, 8)
	for j in 3:
		panel(Vector2(chart.width, 28), 68, 6, VELVET if j == 1 else WOOL,
				func(u: float, v: float) -> Vector3:
			var x := (u - .5) * chart.width
			var y := 998 + j * 21 + v * 31 + 9 * sin(u * TAU + j * .9)
			return Vector3(x, y, 26.0 + 4.0 * sin(PI * v) + 2.0 * cos(TAU * u * 9))
		, 7, true)
	var knot := Vector3(-92, 1033, 36)
	for s: int in [-1, 1]:
		var tip := knot + Vector3(41 * s, -98 - 18 * s, -8)
		line(knot + Vector3(-s * 9, 18, 0), tip, 34, WOOL | SEWN, 13, 9, 6)
		panel(Vector2(43, 82), 8, 12, VELVET, func(u: float, v: float) -> Vector3:
			var t := 2.0 * u - 1.0
			var base := Vector3(-s * 32, 24, -4).lerp(Vector3(s * 29, -23, -4), v)
			var bulge := sin(PI * v) * (12.0 + s * 6.0) - 5.0 * t * t
			return knot + base + Vector3(-14 * t, -s * 16 * t, bulge)
		, 8)


func _sode(forms: Forms, s: int) -> void:
	pauldrons(forms, s)
	turn_sleeve(182, 53)
	var mid := chart.width * .25
	panel(Vector2(364, 181), 36, 16, IRON | TOOLED, func(u: float, v: float) -> Vector3:
		var t := u * 2.0 - 1
		var span := 182 - 48 * v + 11 * sin(PI * v)
		var lower := -298 + 53 * t * t
		return Vector3(mid + t * span, lerpf(lower, -98 - 28 * t * t, v), 16 + 4 * sin(PI * v) - 6 * v)
	, 10)
	patch(Vector3(mid, -141, 18), Vector2(317, 57), BARK | SEWN, 21, 10, 32, 7)
	for j in [-1, 1]:
		for t in [-8, 8]:
			line(Vector3(mid + j * 89 + t, -123, 19), Vector3(mid + j * 85 + t, -251, 21),
					8, WOOL, 11, 6)
		ring(Vector3(mid + j * 85, -244, 22), 12, 4, BRONZE, 12)
	# Curve each lath partway around the deltoid. The lower plates
	# taper towards the elbow and overlap high on the raised arm.
	use(_arm)
	band(1308, 210, 8, MAIL, 36, 13, 10)
	band(1223, 28, 11, BARK | SEWN, 34, 4, 9)
	mid = chart.width * .25
	for i in 5:
		var style := IRON | TOOLED if i == 0 else PLATE | CORDED
		panel(Vector2(200, 57), 20, 7, style, func(u: float, v: float) -> Vector3:
			var t := u * 2.0 - 1.0
			var x := mid + t * (90.0 + i * 2.8 - 7.0 * pow(2 * v - 1, 6))
			var y := 1187.0 + 36.0 * i + 55.0 * v + 24.0 * t * t
			return Vector3(x, y, 20.0 - 11.0 * v + 4 * (1.0 - t * t))
		, 8)
		for end in [-1, 1]:
			stud(Vector3(mid + end * (76 + i * 2.8), 1216 + 36 * i, 19.3), 3.9, BRONZE)
