@tool
extends "res://tools/armor/coat.gd"
## Short coat of small overlapping plates riveted inside a canvas cover.
## Exposed hardware follows the cut, including on the back of the coat.


func cut(forms: Forms) -> void:
	use(forms.chest(), _cover)
	var w := chart.width
	panel(Vector2(w, 460), 72, 32, WOOL, func(u: float, v: float) -> Vector3:
		var x := w * (u - 0.5)
		return Vector3(x, lerpf(979, _neckline(x) + 6, v), 0)
	, 12, true)
	panel(Vector2(w, 28), 72, 4, BARK | SEWN, func(u: float, v: float) -> Vector3:
		var x := w * (u - 0.5)
		return Vector3(x, _neckline(x) - 17.0 + 28 * v, 4.5)
	, 7, true)
	band(994, 26, 4, BARK | SEWN, 64, 3, 7)
	# Rivets sit in threes, the heads showing where the hidden plates lap.
	for row in 6:
		for i in 14:
			var x := (i - 7 + 0.5 * (row % 2)) * w / 14.0
			var y := _course(x, row)
			if absf(x) > 61 and y < _neckline(x) - 35:
				_clinch(Vector3(x, y, 0.6))
	_front()
	use(forms.chest())
	girdle(BARK | SEWN, 31.0, BRONZE, 40.0)
	purse(-143, 995, 37, 117, 98)
	for s in [-1, 1]:
		_sleeve(forms, s)
	collar(forms)
	band(52, 98, 7.0, FOLD | SEWN, 52, 9, 8)
	band(80, 31, 11.0, BARK | SEWN, 52, 5, 6)
	band(24, 48, 12.0, WOOL | SEWN, 52, 6, 8)


func _course(x: float, row: int) -> float:
	return 1092.0 + row * 59.0 - 11.0 * cos(x * 2.0 / chart.radius)


func _clinch(at: Vector3) -> void:
	for s in [-1, 1]:
		stud(at + Vector3(s * 8, 4, 0), 3.2, EDGE, 6)
	stud(at + Vector3(0, -8, 0), 3.2, EDGE, 6)


func _cover(p: Vector3) -> PackedVector3Array:
	var arc := p.x / chart.radius
	var lap := (p.y - _course(p.x, 0)) * TAU / 59.0
	var side := smoothstep(0.55, 1.0, absf(sin(arc)))
	p.z += _shell(p.x, p.y) + 3.5 + 1.24 * sin(lap) - 5.0 * side
	return chart.at(p)


func _front() -> void:
	patch(Vector3(0, 1253, 4), Vector2(44, 378), BARK | SEWN, 9, 9, 7, 37)
	# The leather fastening strips tuck underneath the vertical keepers.
	for i in 4:
		var y := 1105.0 + 89.0 * i
		patch(Vector3(0, y, 10), Vector2(167, 24), HIDE | SEWN, 15, 11, 20, 4)
		patch(Vector3(54, y, 13), Vector2(13, 30), BARK, 4, 7, 3, 3)
		buckle(Vector3(17, y, 15), Vector2(32, 24), 3.8, false, EDGE)
		for x in [-67, -48]:
			stud(Vector3(x, y, 11), 3.5, BRONZE)
		stud(Vector3(40, y, 9), 2.3, WELT, 6)


func _sleeve(forms: Forms, s: int) -> void:
	use(forms.sleeve(s, true))
	band(1315, 206, 7, FOLD | SEWN, 36, 16, 8)
	band(1224, 23, 11, BARK | SEWN, 36, 3, 7)
	pauldrons(forms, s)
	turn_sleeve(186, 57)
	var mid := chart.width * 0.25
	panel(Vector2(368, 167), 36, 16, FOLD | SEWN, func(u: float, v: float) -> Vector3:
		var t := u * 2.0 - 1.0
		var x := mid + t * (186.0 - 51.0 * v)
		var y := lerpf(-298 + 57 * t * t, -96 - 35 * t * t, v)
		return Vector3(x, y, 14 - 5 * v + 1.4 * cos(10.0 * PI * t))
	, 9)
	# A short leather shoulder strap, not a rigid pauldron.
	panel(Vector2(354, 81), 40, 8, WOOL | SEWN, func(u: float, v: float) -> Vector3:
		var t := u * 2.0 - 1.0
		return Vector3(mid + t * 179, -175.0 + 73 * v - 21 * t * t, 19.0 - 4.0 * v)
	, 10)
	for t in [-1, 1]:
		_clinch(Vector3(mid + 134.0 * t, -157, 20))
