@tool
extends "res://tools/armor/coat.gd"
## Short-sleeved mail over a padded coat. A diagonal carrying strap
## continues over the right shoulder and around to the other hip.


func cut(forms: Forms) -> void:
	use(forms.chest())
	foundation(MAIL, 11)
	var w := chart.width
	# Rolled border over the mouth of the leather-lined armholes.
	panel(Vector2(w, 31), 68, 4, BARK | SEWN, func(u: float, v: float) -> Vector3:
		var x := w * (u - 0.5)
		var y := _neckline(x) - 22.0 + 31.0 * v
		return Vector3(x, y, _shell(x, y) + 5)
	, 11, true)
	band(993, 32, 19, WOOL | TOOLED, 56, 3, 10)
	_tabard()
	for back in [false, true]:
		_baldric(back)
	girdle(HIDE | SEWN, 36.0, EDGE, 49.0)
	for s in [-1, 1]:
		use(forms.sleeve(s, true))
		band(1315, 214, 9, MAIL, 36, 15, 9)
		band(1215, 27, 14, WOOL | TOOLED, 36, 3, 9)
		band(1242, 22, 14, BARK | SEWN, 36, 3, 8)
		pauldrons(forms, s)
		turn_sleeve(191, 52)
		var mid := chart.width * 0.25
		panel(Vector2(400, 174), 32, 15, MAIL, func(u: float, v: float) -> Vector3:
			var t := u * 2.0 - 1
			var x := mid + t * (191.0 - 41.0 * v)
			var y := lerpf(-298 + 52 * t * t, -89 - 32 * t * t, v)
			return Vector3(x, y, 17 - 7 * v)
		, 9)
		panel(Vector2(382, 18), 32, 3, IRON | TOOLED, func(u: float, v: float) -> Vector3:
			var t := u * 2.0 - 1.0
			return Vector3(mid + t * 191.0, -298.0 + 52.0 * t * t + 18.0 * v, 22.0)
		, 10)
		# Soft shoulder bindings and a pair of steel brooches.
		patch(Vector3(mid, -126, 16), Vector2(344, 55), HIDE | SEWN, 23, 12, 30)
		for j in [-1, 1]:
			var p := Vector3(mid + 137 * j, -131, 18)
			stud(p, 18.0, IRON, 12)
			ring(p + Vector3(0, 0, 8), 18.0, 4.0, EDGE)
			stud(p + Vector3(0, 0, 12), 6.0, BRASS)
	collar(forms)
	band(49, 104, 7, MAIL, 48, 10, 9)
	band(91, 24, 10, WOOL | SEWN, 48, 4, 7)
	band(18, 30, 11, HIDE | SEWN, 48, 5, 8)


func _tabard() -> void:
	# Two madder-dyed panels with a pale stripe and the March cross.
	for x in [0.0, chart.width * 0.5]:
		panel(Vector2(194, 461), 16, 26, WOOL | TOOLED, func(u: float, v: float) -> Vector3:
			var t := 2.0 * u - 1.0
			var y := lerpf(983.0 + 17.0 * absf(t), 1452.0 + 16 * t * t, v)
			var width := 81.0 + 34.0 * smoothstep(1220, 1460, y)
			return Vector3(x + t * width, y, 17.0 + 0.57 * (_shell(x + t * width, y) - 14.0) + cos(t * 8.0))
		, 8)
		for s in [-1, 1]:
			line(Vector3(x + s * 68, 998, 20), Vector3(x + s * 68, 1207, 21), 5, LINEN, 13)
		var hub := Vector3(x, 1218, 27)
		for i in 4:
			var a := Vector2.from_angle(PI * 0.5 * i)
			panel(Vector2(39, 61), 4, 6, LINEN, func(u: float, v: float) -> Vector3:
				var pos := a * (59.0 * v - 7.0) + a.orthogonal() * ((12 + 29 * v * v) * (u - 0.5))
				return hub + Vector3(pos.x, pos.y, -3.0 * v * v)
			, 6)
		stud(hub + Vector3(0, 0, 2), 8.0, BRASS, 12)


func _baldric(back: bool) -> void:
	var s := -1 if back else 1
	var x := chart.width * 0.5 if back else 0.0
	var start := Vector3(x - s * 209, 1055, 25)
	var end := Vector3(x + s * 119, 1461, 27)
	var path := Vector2(end.x - start.x, end.y - start.y)
	var axis := path.orthogonal().normalized()
	var along := path.normalized()
	var route := func(t: float, offset: float, rise: float) -> Vector3:
		var p := start.lerp(end, t) + Vector3(axis.x, axis.y, 0) * offset
		p.z += (8 if back else 14) * sin(PI * t) + rise
		return p
	panel(Vector2(55, path.length()), 5, 31, HIDE | SEWN, func(u: float, v: float) -> Vector3:
		return route.call(v, (u - 0.5) * 55.0, 0.0)
	, 12)
	if back:
		return
	var buckle_at: Vector3 = route.call(0.73, 0.0, 8.0)
	for sgn in [-1, 1]:
		var a := Vector3(axis.x, axis.y, 0) * 30
		var b := Vector3(along.x, along.y, 0) * 21
		line(buckle_at - a + b * sgn, buckle_at + a + b * sgn, 6, EDGE, 4, 8)
		line(buckle_at - b + a * sgn, buckle_at + b + a * sgn, 6, EDGE, 4, 8)
	line(buckle_at - Vector3(along.x, along.y, 0) * 7,
			buckle_at + Vector3(along.x, along.y, 0.04) * 24, 4, EDGE, 4)
	for t in [0.14, 0.21, 0.29, 0.63, 0.82, 0.88]:
		stud(route.call(t, 0.0, 2.0), 4, EDGE)
