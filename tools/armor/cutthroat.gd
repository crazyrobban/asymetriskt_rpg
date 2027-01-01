@tool
extends "res://tools/armor/coat.gd"
## A soft, side-fastened leather jack over a linen shirt. The throwing
## shoulder has a cloth cap. Only the leading arm gets a leather guard.


func cut(forms: Forms) -> void:
	use(forms.chest())
	foundation(FOLD, 7.5)
	use(chart, _jerkin)
	_front()
	_back()
	_belt(forms)
	for s: int in [-1, 1]:
		_armhole(forms, s)
	collar(forms)
	band(55, 93, 7, FOLD, 54, 7, 9)
	for i in 3:
		panel(Vector2(chart.width, 51), 54, 6, WOOL if i else FOLD | SEWN,
				func(u: float, v: float) -> Vector3:
			var x := chart.width * (u - .5)
			var a := x / 104.0
			var y := 21.0 * i - 21.0 + 51 * v + 9 * sin(2 * a + .51 * i)
			y += 15 * (1.0 - cos(a))
			return Vector3(x, y, 13.0 + 2.0 * i + 6.0 * sin(PI * v))
		, 8, true)


func _jerkin(p: Vector3) -> PackedVector3Array:
	var wrinkle := sin(p.y * .071 + sin(.039 * p.x) + .4 * cos(.031 * p.y))
	var waist := 1.0 - smoothstep(1070, 1220, p.y)
	p.z += _shell(p.x, p.y) + (2.1 * waist + .57) * wrinkle
	return chart.at(p)


func _edge(v: float) -> float:
	return 104.0 - 157.0 * smoothstep(.08, 1.14, v) + 10 * sin(PI * v)


func _front() -> void:
	# Two pieces turn in under the arm. Keep a little overlap as the
	# shoulders rotate forward to bring both knives up to guard.
	for s: int in [-1, 1]:
		panel(Vector2(257, 425), 30, 34, HIDE | SEWN if s < 0 else BARK | SEWN,
				func(u: float, v: float) -> Vector3:
			var side := 231.0 - 76.0 * smoothstep(.46, .95, v)
			var x := lerpf(-side, _edge(v), u) if s < 0 else lerpf(_edge(v) - 25, side, u)
			var y := lerpf(983.0, _neckline(x) + 6, v)
			return Vector3(x, y, 5 if s < 0 else .5)
		, 8)
	# Bound edge with short lacing runs. The cord goes over and under
	# the adjacent tab, then finishes in a short tied-off end.
	panel(Vector2(27, 370), 4, 33, BARK | SEWN, func(u: float, v: float) -> Vector3:
		var y := 1065.0 + 379.0 * v
		return Vector3(_edge((y - 983) / 461) + 27 * (u - .5), y, 9)
	, 8)
	for i in 8:
		var y := 1110.0 + i * 36.0
		var point := Vector3(_edge((y - 983) / 461), y, 9)
		var lower := point + Vector3(-26, -8, -3)
		var upper := point + Vector3(19, 10, -5)
		for p in [lower, upper]:
			ring(p, 5, 2.5, BRONZE, 8)
			stud(p, 2.8, WELT, 6)
		line(lower + Vector3(0, 0, 3), upper + Vector3(0, 0, 3), 4, THREAD, 5, 3)
		if i > 0:
			var prev := Vector3(_edge((y - 1019) / 461) + 19, y - 26, 7)
			line(lower + Vector3(0, 0, 4), prev, 4, THREAD, 6, 3)
	# Curved side seams follow the waist.
	for s: int in [-1, 1]:
		panel(Vector2(19, 308), 4, 24, BARK | SEWN, func(u: float, v: float) -> Vector3:
			var x := s * (144.0 - 32.0 * sin(v * PI) + 6 * v)
			return Vector3(x + 19 * (u - .5), 1048.0 + v * 315, 9.0)
		, 8)


func _back() -> void:
	var mid := chart.width * .5
	for s: int in [-1, 1]:
		panel(Vector2(212, 432), 23, 31, HIDE | SEWN, func(u: float, v: float) -> Vector3:
			var t := u if s > 0 else u - 1
			var x := t * (233.0 - 72.0 * smoothstep(.46, .95, v))
			return Vector3(mid + x, lerpf(989, _neckline(x) + 6, v), 3)
		, 9)
	# A dark leather yoke with a shallow scalloped lower edge.
	panel(Vector2(340, 140), 37, 15, BARK | SEWN, func(u: float, v: float) -> Vector3:
		var t := u * 2.0 - 1
		var x := t * (169 - 17 * v)
		var y := lerpf(1302.0 + 46 * absf(t) + 11 * sin(PI * t * t), _neckline(x) + 3, v)
		return Vector3(mid + x, y, 8)
	, 7)


func _belt(forms: Forms) -> void:
	use(forms.chest())
	# Faded madder sash under a narrow, offset leather belt.
	for j in 3:
		panel(Vector2(chart.width, 53), 64, 6, OXBLOOD | SEWN if j == 0 else OXBLOOD,
				func(u: float, v: float) -> Vector3:
			var x := chart.width * (u - .5)
			var fall := 15.0 * sin(x / chart.radius + .46 * j)
			return Vector3(x, 987.0 + j * 24 + v * 49 + fall, 23 + 4 * sin(PI * v) + 3 * j)
		, 8, true)
	band(1039, 37, 34, BARK | SEWN, 64, 5, 9)
	buckle(Vector3(29, 1039, 39), Vector2(59, 38), 4.7, false, BRONZE)
	for i in 4:
		stud(Vector3(-37 - i * 12, 1039, 34), 2.8, WELT, 6)
	for x in [-358, -176, -16, 86, 189, 329]:
		patch(Vector3(x, 1039, 38), Vector2(16, 54), HIDE, 6, 9, 3)
		stud(Vector3(x, 1054, 39), 3.2, IRON)
	purse(-153, 996, 40, 125, 102)
	# A pick roll. Each tool has its own channel and a small turned head.
	var roll := Vector3(131, 987, 43)
	patch(roll, Vector2(90, 119), HIDE | SEWN, 16, 17, 10, 11)
	for j in 4:
		var base := roll + Vector3(-26 + j * 17, 0, 5)
		var height := 55.0 + sin(3.9 * j) * 7.0
		line(base, base + Vector3(-3, height, 0), 6, IRON, 6, 5)
		stud(base + Vector3(-3, height, 0), 5, BRONZE if j == 1 else IRON)
		patch(base + Vector3(0, -11, 6), Vector2(17, 68), BARK | SEWN, 7, 10, 4, 7)
	patch(roll + Vector3(0, -12, 14), Vector2(89, 15), HIDE, 7, 6, 9, 3)
	stud(roll + Vector3(23, -12, 16), 3.4, BRONZE)


func _armhole(forms: Forms, s: int) -> void:
	use(forms.sleeve(s, true))
	panel(Vector2(chart.width, 243), 36, 24, WOOL, func(u: float, v: float) -> Vector3:
		var x := chart.width * (u - .5)
		var folds := sin(v * 37 + 3.3 * cos(TAU * u)) + .61 * cos(57 * v - 4.6 * sin(2 * TAU * u))
		return Vector3(x, 1183 + 238 * v, 7.7 + 2.4 * folds)
	, 8, true)
	for y in [1208, 1319]:
		band(y, 22, 12, BARK | SEWN, 35, 4, 8)
	var guard := s < 0
	if guard:
		band(1236, 14, 11, HIDE, 32, 4, 7)
		buckle(Vector3(64, 1319, 16), Vector2(24, 21), 3.7, false, IRON)
	pauldrons(forms, s)
	turn_sleeve(173, 41)
	var mid := chart.width * .25
	panel(Vector2(350, 177), 38, 17, WOOL | SEWN, func(u: float, v: float) -> Vector3:
		var t := u * 2.0 - 1
		var x := mid + t * (173.0 - 18.0 * v)
		var y := lerpf(-298 + 41 * t * t, -104 - 33 * t * t, v)
		return Vector3(x, y, 16.9 - 5.5 * v + 1.6 * sin(t * PI * 7.0))
	, 10)
	if guard:
		for j in 2:
			panel(Vector2(343, 128), 35, 14, HIDE | SEWN if j else BARK | SEWN,
					func(u: float, v: float) -> Vector3:
				var t := u * 2.0 - 1
				var x := mid + t * (168.0 - 24 * v)
				var y := lerpf(-299.0 + 47.0 * t * t + 47 * j, -137 - 23 * t * t, v)
				return Vector3(x, y, 22.0 + j * 6.5 - 6.0 * v + 2.0 * sin(PI * v))
			, 8)
		for t in [-.63, -.32, 0, .32, .63]:
			stud(Vector3(mid + t * 168, -242 + 47 * t * t, 28.5), 3.1, IRON)
	else:
		# Single leather point over the seam of the unarmored shoulder.
		patch(Vector3(mid, -141, 19), Vector2(327, 56), HIDE | SEWN, 31, 10, 30, 7)
		for t in [-114, 114]:
			stud(Vector3(mid + t, -141, 20), 4.2, BRONZE)
