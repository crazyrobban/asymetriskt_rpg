@tool
extends "res://tools/armor/coat.gd"
## Stitched leather jack with a laced closure. The bow arm carries an
## extra overlapping shoulder leaf. The other side has room to draw.


func cut(forms: Forms) -> void:
	use(forms.chest())
	_corselet()
	_belt()
	use(chart, _hide)
	_lacing()
	for s in [-1, 1]:
		_harness(s)
	for s in [-1, 1]:
		use(forms.sleeve(s, true))
		_lames(s)
		pauldrons(forms, s)
		_spaulder(s)
	collar(forms)
	_wrap()


func _hide(p: Vector3) -> PackedVector3Array:
	var v := clampf(inverse_lerp(_hem(p.x), _neckline(p.x), p.y), 0.0, 1.0)
	var ripple := 1.45 * sin(.062 * p.x + 1.1 * v) * sin(PI * v)
	p.z += _shell(p.x, p.y) + 10 * (1.0 - v) + ripple
	return chart.at(p)


func _corselet() -> void:
	var w := chart.width
	panel(Vector2(w, 120), 56, 9, OXBLOOD | SEWN, func(u: float, v: float) -> Vector3:
		var x := w * (u - .5)
		return Vector3(x, 980.0 + 125.0 * v - 13.0 * pow(cos(x / chart.radius), 2.0),
				12.0 + 6.0 * (1.0 - v))
	, 12, true)
	for i in 3:
		panel(Vector2(w, 94), 60, 9, (BARK if i == 0 else HIDE) | SEWN,
				func(u: float, v: float) -> Vector3:
			var x := w * (u - .5)
			var y := 1040.0 + 53.0 * i + v * 97.0 + (_hem(x) - 1194.0) * (i + 1) / 3.0
			return Vector3(x, y, 18.0 - v * 11.0 + 2.0 * i + 1.9 * sin(x * .046 + i * .72))
		, 9, true)
	use(chart, _hide)
	panel(Vector2(w, 243), 80, 21, HIDE | SEWN, func(u: float, v: float) -> Vector3:
		var x := w * (u - .5)
		var y := lerpf(_hem(x), _neckline(x), v)
		return Vector3(x, y, 0)
	, 12, true)
	use(chart)
	# Sew back the edge binding. Keep the studs at the stressed seams.
	for high in [false, true]:
		panel(Vector2(w, 21), 80, 4, BARK | SEWN, func(u: float, v: float) -> Vector3:
			var x := w * (u - .5)
			var y := (_neckline(x) - 18 if high else _hem(x) - 3) + 21.0 * v
			return Vector3(x, y, _shell(x, y) + (4 if high else 14))
		, 8, true)
		for n in 14:
			var x := w * (n - 7) / 14.0
			if absf(x) > 40:
				var y := _neckline(x) - 8 if high else _hem(x) + 7
				stud(Vector3(x, y, _shell(x, y) + (5 if high else 15)), 3.4, BRONZE)
	for s in [-1, 1]:
		for i in 2:
			var x := 215.0 + i * 31.0
			line(Vector3(s * x, 1072, 20), Vector3(s * x, 1285, 28), 21, BARK | SEWN, 14, 8)
			for y in [1096, 1150, 1203, 1255]:
				stud(Vector3(s * x, y, 20 + (y - 1072) * 0.04), 3.8, BRONZE)


func _belt() -> void:
	girdle(BARK | SEWN, 31.0, BRONZE, 40.0)
	purse(-248, 998, 37, 132, 124)
	purse(147, 1000, 37, 92, 83)


func _lacing() -> void:
	patch(Vector3(0, 1309, 3.0), Vector2(26, 256), WELT, 13, 6, 6, 29)
	for s in [-1, 1]:
		patch(Vector3(20 * s, 1312, 6), Vector2(31, 251), OXBLOOD | SEWN, 14, 7, 6, 30)
		for i in 9:
			var at := Vector3(17 * s, 1214 + i * 24, 6.4)
			ring(at, 5.3, 2.2, BRONZE, 9)
			if i != 8:
				var end := Vector3(-17 * s, at.y + 24, 7.0)
				line(at + Vector3(0, 0, 2.0 + s), end, 5.3, TAN if s > 0 else HIDE, 6, 4)


func _harness(s: int) -> void:
	# Two short buckle straps in front, a single forked yoke behind.
	var mid := chart.width * .5
	var anchor := Vector3(mid + s * 12, 1293, 5)
	line(anchor, Vector3(mid + s * 123, 1463, 4), 35, BARK | SEWN, 20, 9, 6)
	stud(anchor + Vector3(4 * s, 9, 1), 4, BRONZE)
	var mount := Vector3(119 * s, 1308, 6)
	line(mount, mount + Vector3(-11 * s, 159, -1), 34, BARK | SEWN, 19, 9, 6)
	var slot := mount + Vector3(-3 * s, 47, 5)
	patch(slot, Vector2(30, 66), HIDE | SEWN, 13, 7, 6, 7)
	buckle(slot + Vector3(0, 10, 4), Vector2(39, 29), 4.3, true, BRONZE)
	stud(slot + Vector3(0, -22, 1), 3.8, BRONZE)


func _lames(s: int) -> void:
	band(1264, 29, 6, BARK | SEWN, 32, 4, 7)
	for i in (2 if s < 0 else 1):
		var mid := chart.width * .25
		var h := 1238 + 56 * i if s < 0 else 1291
		var w := 108.0 + i * 9.0
		panel(Vector2(w * 2, 106), 24, 11, (OXBLOOD if i == 0 else HIDE) | SEWN,
				func(u: float, v: float) -> Vector3:
			var t := u * 2.0 - 1
			var x := mid + w * t * (1.0 - .145 * pow(1.0 - v, 4))
			var y := h + 26 * t * t + 11 * pow(t, 6) + v * 101.0
			return Vector3(x, y, 16.0 - 10.0 * v + 3.0 * i)
		, 8)
		for t in [-.61, .61]:
			stud(Vector3(mid + w * t, h + 26, 15 + 3 * i), 4, BRONZE)


func _spaulder(s: int) -> void:
	var mid := chart.width * .25
	var width := 190.0 if s < 0 else 176.0
	turn_sleeve(width, 52)
	var style := HIDE if s < 0 else BARK
	panel(Vector2(366, 173), 42, 18, style | SEWN, func(u: float, v: float) -> Vector3:
		var t := u * 2.0 - 1
		var x := mid + (width - 36 * v + 9 * sin(PI * v)) * t
		var y := lerpf(-298 + 52 * t * t, -112 - 31 * t * t, v)
		var depth := 15.0 + (3 if s < 0 else 0) + 3 * sin(PI * v) - 7 * v
		return Vector3(x, y, depth)
	, 9)
	panel(Vector2(361, 24), 40, 4, OXBLOOD | SEWN, func(u: float, v: float) -> Vector3:
		var t := u * 2.0 - 1
		return Vector3(mid + t * width, -299 + 52 * t * t + 24 * v, 19 + (3 if s < 0 else 0))
	, 8)
	for t in [-.84, -.42, 0.0, .42, .84]:
		stud(Vector3(mid + t * width, -287 + 52 * t * t, 19 + (3 if s < 0 else 0)), 4.2, BRONZE)


func _wrap() -> void:
	band(50, 102, 3, FOLD, 48, 9, 9)
	for i in 3:
		panel(Vector2(chart.width, 51), 58, 8, WOOL if i != 1 else FOLD,
				func(u: float, v: float) -> Vector3:
			var x := chart.width * (u - .5)
			var y := 4 + 24 * i + 48 * v + 8.0 * sin(TAU * u + 2.3 * i)
			return Vector3(x, y, 10 + 3.0 * sin(9.0 * TAU * u + v) + 6.0 * sin(PI * v))
		, 7, true)
