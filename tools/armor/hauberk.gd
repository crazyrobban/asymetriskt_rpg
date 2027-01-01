@tool
extends "res://tools/armor/coat.gd"
## Short-sleeved mail under a worn, madder-dyed surcoat. Both the cloth
## and its stitched badge use the same folds and move with the chest.


func cut(forms: Forms) -> void:
	use(forms.chest())
	foundation(MAIL, 11)
	var w := chart.width
	panel(Vector2(w, 27), 68, 4, BARK | SEWN, func(u: float, v: float) -> Vector3:
		var x := w * (u - .5)
		var y := _neckline(x) - 19.0 + 26.0 * v
		return Vector3(x, y, _shell(x, y) + 1)
	, 9, true)
	band(993, 32, 16, WOOL | SEWN, 56, 4, 8)
	use(chart, _cloth)
	_tabard()
	_badge()
	use(forms.chest())
	girdle(HIDE | SEWN, 33.0, BRONZE, 43.0)
	purse(-152, 994, 39, 129, 114)
	for s in [-1, 1]:
		_sleeve(forms, s)
	collar(forms)
	band(49, 104, 7, MAIL, 48, 10, 9)
	band(91, 24, 10, BARK | SEWN, 48, 4, 7)
	band(21, 33, 11, BARK | SEWN, 48, 5, 8)


func _cloth(p: Vector3) -> PackedVector3Array:
	var x := fposmod(p.x + chart.width * .25, chart.width * .5) - chart.width * .25
	var drape := 1.0 - smoothstep(1070.0, 1230.0, p.y)
	var folds := cos(.087 * x + .008 * p.y) + .43 * sin(.132 * x - .012 * p.y)
	p.z += 21.0 + (_shell(p.x, p.y) - 14.0) * .83 + (1.7 + 2.4 * drape) * folds
	return chart.at(p)


func _tabard() -> void:
	for x in [0.0, chart.width * .5]:
		panel(Vector2(257, 466), 32, 33, WOOL | SEWN, func(u: float, v: float) -> Vector3:
			var t := 2.0 * u - 1.0
			var y := lerpf(979 + 7 * t * t, 1455 + 13 * t * t, v)
			var width := 112.0 + 34.0 * smoothstep(1145, 1410, y) + 12.0 * cos(v * TAU)
			return Vector3(x + t * width, y, 0)
		, 8)
		for s in [-1, 1]:
			var tab := Vector3(x + s * 137, 1393, 5)
			line(tab, tab + Vector3(-s * 21, 74, -1), 32, BARK | SEWN, 9, 8, 6)
			stud(tab + Vector3(0, 8, 1), 5, EDGE)
			stud(tab + Vector3(-s * 6, 27, 1), 5, EDGE)
	# Leather ties through small eyelets close the neck slit.
	patch(Vector3(0, 1400, 3), Vector2(17, 91), BARK, 8, 6, 4, 10)
	for i in 3:
		var y := 1367.0 + i * 22.0
		for s in [-1, 1]:
			var start := Vector3(s * 14, y, 5)
			ring(start, 5.3, 2.4, BRONZE, 10)
			line(start, Vector3(-s * 14, y + 22, 7), 4, HIDE, 6, 3)


func _badge() -> void:
	var hub := Vector3(-76, 1309, 2.5)
	for i in 4:
		var a := Vector2.from_angle(PI * 0.5 * i)
		panel(Vector2(24, 46), 5, 8, LINEN, func(u: float, v: float) -> Vector3:
			var pos := a * (43.0 * v - 4.0) + a.orthogonal() * ((10 + 16 * v * v) * (u - 0.5))
			return hub + Vector3(pos.x, pos.y, 0)
		, 2)


func _sleeve(forms: Forms, s: int) -> void:
	use(forms.sleeve(s, true))
	band(1315, 214, 8, MAIL, 36, 15, 9)
	band(1215, 27, 11, WOOL | SEWN, 36, 4, 7)
	band(1236, 17, 12, BARK, 36, 3, 6)
	pauldrons(forms, s)
	turn_sleeve(186, 52)
	var mid := chart.width * .25
	panel(Vector2(377, 168), 36, 16, MAIL, func(u: float, v: float) -> Vector3:
		var t := u * 2.0 - 1
		var x := mid + t * (186.0 - 40.0 * v)
		var y := lerpf(-298 + 52 * t * t, -89 - 32 * t * t, v)
		return Vector3(x, y, 8 + 4 * sin(PI * v) - 2 * v + cos(t * 9.0))
	, 8)
	# The cloth bridges front and back over the mail at the shoulder.
	panel(Vector2(333, 83), 36, 8, WOOL | SEWN, func(u: float, v: float) -> Vector3:
		var t := u * 2.0 - 1
		return Vector3(mid + t * 170, -176 + 78 * v - 17 * t * t, 16 - 4 * v - 6 * pow(t, 6))
	, 9)
	for t in [-1, 1]:
		patch(Vector3(mid + 119 * t, -146, 17), Vector2(53, 26), BARK | SEWN, 9, 9, 8, 4)
		stud(Vector3(mid + 119 * t, -146, 19), 4.8, BRONZE)
