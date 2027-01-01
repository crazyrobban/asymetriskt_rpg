@tool
extends "res://tools/armor/coat.gd"
## Staggered rows of smoked iron on a quilted coat. The shoulder leathers
## overlap the last row and bind the scales to the flexible foundation.


func cut(forms: Forms) -> void:
	use(forms.chest())
	foundation(FOLD, 9.0)
	band(1002, 55, 16, WOOL | SEWN, 48, 4, 9)
	use(chart, _base)
	var pitch := Vector2(chart.width / 28.0, 51.0)
	for j in 8:
		scales(Vector3(pitch.x * 0.5 * (j % 2), 1045 + 30 * j, 13), 28, pitch)
	for x in [0.0, chart.width * 0.5]:
		# Shorten each successive row to follow the armhole.
		for j in 4:
			scales(Vector3(x, 1285 + 30 * j, 13 - maxf(j - 2, 0) * 1.5), 12 - j, pitch)
		_yoke(x)
	for s: int in [-1, 1]:
		var x := s * chart.width * 0.25
		patch(Vector3(x, 1172, 22), Vector2(26, 244), BARK | SEWN, 12, 12, 5, 16)
		for height in [1120, 1206, 1266]:
			stud(Vector3(x, height, 23), 4, BRONZE)
	use(forms.chest())
	girdle(BARK | SEWN, 29, BRONZE, 45.0)
	purse(157, 994, 34, 120, 87)
	for s in [-1, 1]:
		_sleeve(forms, s)
	collar(forms)
	band(54, 95, 6, FOLD, 52, 9, 8)
	band(21, 54, 12, BARK | SEWN, 52, 7, 9)
	band(57, 48, 9, WOOL | SEWN, 52, 6, 9)
	band(88, 21, 10, BARK | SEWN, 52, 4, 6)


func _base(p: Vector3) -> PackedVector3Array:
	p.z += (_shell(p.x, p.y) - 14) * 1.06
	p.z += 2.4 * pow(absf(cos(p.x / chart.radius)), 6)
	return chart.at(p)


func _yoke(x: float) -> void:
	panel(Vector2(343, 93), 36, 10, BARK | SEWN, func(u: float, v: float) -> Vector3:
		var t := u * 2.0 - 1.0
		var bottom := 1346 + 49.0 * t * t
		var top := _neckline(x + t * 141.0) + 10.0
		return Vector3(x + (169 - 26 * v) * t, lerpf(bottom, top, v), 26 - 8 * v)
	, 10)
	for i in 11:
		var t := (i - 5) * 0.174
		stud(Vector3(x + 165 * t, 1361 + 49 * t * t, 24.7), 3.8, BRONZE)


func _sleeve(forms: Forms, s: int) -> void:
	use(forms.sleeve(s, true))
	band(1300, 186, 6, FOLD | SEWN, 36, 14, 8)
	band(1221, 24, 9, BARK | SEWN, 36, 3, 7)
	for j in 5:
		scales(Vector3(chart.width * .25, 1229 + 29 * j, 9), 8 if j % 2 else 7, Vector2(30, 48))
	pauldrons(forms, s)
	turn_sleeve(192, 52)
	var mid := chart.width * .25
	panel(Vector2(376, 181), 39, 19, HIDE | SEWN, func(u: float, v: float) -> Vector3:
		var t := u * 2.0 - 1.0
		var w := lerpf(192, 141, v) + 15.0 * sin(PI * v)
		var lower := -298.0 + 52.0 * t * t
		var y := lerpf(lower, -106.0 - 37.0 * t * t, v)
		return Vector3(mid + t * w, y, 15.0 + 2.0 * sin(PI * v) - 4.0 * v)
	, 9)
	for i in 6:
		var t := (i - 2.5) * .32
		stud(Vector3(mid + t * 190.0, -280.0 + 52.0 * t * t, 15.6), 4, BRONZE)
	# Flush iron splints over the shoulder, held by pairs of rivets.
	for i in 3:
		var x := mid + (i - 1) * 49.0
		panel(Vector2(38, 135), 6, 12, PLATE | TOOLED, func(u: float, v: float) -> Vector3:
			var t := u * 2.0 - 1.0
			return Vector3(x + t * (19 + 2 * sin(PI * v)),
					lerpf(-261 + 9 * t * t, -128 - 10 * t * t, v), 22 - 6 * v + 1.8 * (1.0 - t * t))
		, 8)
		for y in [-242, -145]:
			stud(Vector3(x, y, 23 if y < -200 else 18), 4, EDGE)
