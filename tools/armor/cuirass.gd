@tool
extends "res://tools/armor/coat.gd"
## Blackened field harness with a shoulder belt, or a fluted steel harness.
## The curves are pressed into each sheet, including the back and arm plates.

var steel := false
var _rear := false


func cut(forms: Forms) -> void:
	use(forms.chest())
	foundation(MAIL, 6.0)
	band(995, 41, 12, WOOL | SEWN, 52, 4, 9)
	for rear in [false, true]:
		_rear = rear
		use(forms.chest(), _shell_surface)
		_breast()
		_plackart()
		_fasteners()
		_trim()
	use(forms.chest())
	_faulds()
	_belt()
	for s: int in [-1, 1]:
		use(forms.sleeve(s, true))
		_rerebrace()
		pauldrons(forms, s)
		_spaulder()
	collar(forms)
	# A mail standard spans the moving gap under the helmet rim.
	band(101, 83, 4, MAIL, 52, 9, 8)
	band(44, 94, 6, WOOL | SEWN, 48, 9, 10)
	for j in 3:
		band(15 + j * 25, 45, 15 - 3 * j, PLATE | TOOLED, 56, 6, 8)
	band(87, 7, 11, IRON, 48, 2, 6)


func _trim() -> void:
	if not steel:
		use(chart, _strap)
		_baldric()


func _belt() -> void:
	girdle(BARK | SEWN, 31.0, BRONZE if steel else EDGE, 41.0)
	purse(145 if steel else -165, 996, 37, 104 if steel else 134, 101)


func _shell_surface(p: Vector3) -> PackedVector3Array:
	var a := p.x / chart.radius
	var t := absf(sin(a))
	var height := smoothstep(1070, 1237, p.y) * (1.0 - smoothstep(1338, 1463, p.y))
	var ridge := pow(maxf(0.0, 1.0 - 1.86 * t), 2.4)
	var arch := 1.0 - smoothstep(0.0, 0.96, t)
	if _rear:
		p.z += height * (12.0 * arch + 4.0 * ridge)
		p.z += 4.0 * sin(t * PI) * smoothstep(1260, 1420, p.y)
		if steel:
			var flute := absf(p.x) / lerpf(23, 54, smoothstep(1160, 1480, p.y))
			p.z += 7.7 * pow(0.5 + 0.5 * cos(flute * TAU), 2) * height * arch
	else:
		p.z += (_shell(p.x, p.y) - 14.0) * 0.69
		p.z += height * (18.0 * arch + (12.0 if steel else 5.0) * ridge)
		if steel:
			# Draw the flutes outwards from the waist. They fade at both
			# ends, so the top roll and the faulds have a continuous seat.
			var rise := smoothstep(1110, 1450, p.y)
			var spread := lerpf(23, 50, rise)
			var cut := absf(p.x) / spread
			var flute := pow(0.5 + 0.5 * cos(cut * TAU), 3.0)
			p.z += 9.0 * flute * sin(PI * rise) * (1.0 - smoothstep(2.8, 3.8, cut))
	p.z -= 3.0 * smoothstep(0.89, 1.0, t)
	p.x += chart.width * 0.5 if _rear else 0.0
	return chart.at(p)


func _breast() -> void:
	var w := chart.width * 0.25
	panel(Vector2(w * 2.0, 323), 80 if steel else 56, 28, PLATE | TOOLED,
			func(u: float, v: float) -> Vector3:
		var t := u * 2.0 - 1.0
		var x := t * w * (1.0 - 0.27 * smoothstep(0.34, 0.87, v))
		var y := lerpf(1113.0, _neckline(x) + 2.0, v)
		var roll := 2.4 * smoothstep(0.94, 1.0, v)
		return Vector3(x, y, 18.5 + roll + 3.0 * sin(PI * v))
	, 10.0)
	for s: int in [-1, 1]:
		for j in 3:
			var x := s * (97 + j * 20)
			stud(Vector3(x, _neckline(x) - 16, 20.5), 4, BRONZE if steel else EDGE)
		if _rear:
			# Flush rivets follow the edge of the arm opening.
			for i in 4:
				stud(Vector3(s * (170 + i * 12), 1358 - i * 36, 21), 4, IRON)


func _crest(t: float) -> float:
	var peak := 49.0 if _rear else (125.0 if steel else 69.0)
	var center := pow(1.0 - absf(t), 1.44) if steel else 0.5 + 0.5 * cos(t * PI)
	return 1169.0 + peak * center


func _plackart() -> void:
	var w := chart.width * 0.25
	panel(Vector2(w * 2.0, 193), 68, 16, PLATE | TOOLED, func(u: float, v: float) -> Vector3:
		var t := u * 2.0 - 1.0
		var y := lerpf(1061.0, _crest(t), v)
		return Vector3(w * t, y, 18.0 + 11.0 * v + 3.1 * sin(PI * v))
	, 9)
	for s: int in [-1, 1]:
		for i in 4:
			var t := 0.18 + i * 0.209
			stud(Vector3(w * s * t, _crest(t) - 14, 29), 4, BRONZE if steel else EDGE)


func _fasteners() -> void:
	for s: int in [-1, 1]:
		var a := Vector3(s * 144, 1393, 25)
		line(a, a + Vector3(-s * 24, 76, -6), 31, BARK | SEWN, 9, 12, 6)
		for y in [7, 27]:
			stud(a + Vector3(-s * y * 0.32, y, 1.0 - y * .065), 4.9, BRONZE)
	# Each side closes at the meeting of the breastplate and backplate.
	var side := chart.width * 0.25
	for h in [1135, 1218, 1280]:
		var depth := 31 if h == 1135 else 25
		patch(Vector3(side, h, depth), Vector2(102, 27), BARK | SEWN, 11, 12, 8)
		buckle(Vector3(side, h, depth + 3), Vector2(32, 29), 4, false, EDGE)


# Project an entire strap, including its keeper, onto the same curved shell.
func _strap(p: Vector3) -> PackedVector3Array:
	var side := -1.0 if _rear else 1.0
	var x := side * lerpf(-201.0, 112.0, p.y / 522.0) + p.x * .77
	var y := lerpf(1052.0, 1467.0, p.y / 522.0) - side * p.x * .63
	var relief := smoothstep(-27.0, 4.0, _crest(clampf(x / (chart.width * .25), -1, 1)) - y)
	return _shell_surface(Vector3(x, y, p.z + 26.0 + relief * 9.0))


func _baldric() -> void:
	patch(Vector3(0, 260, 0), Vector2(47, 524), HIDE | SEWN, 5, 9, 8, 54)
	if _rear:
		return
	patch(Vector3(0, 286, 4), Vector2(42, 155), BARK | SEWN, 14, 7, 8, 16)
	buckle(Vector3(0, 349, 10), Vector2(52, 43), 5, true, BRONZE)
	patch(Vector3(0, 279, 9), Vector2(54, 15), HIDE, 6, 9, 7, 3)
	for j in 4:
		stud(Vector3(0, 234 + j * 21, 4.5), 2.8, WELT, 6)


func _faulds() -> void:
	for i in 3:
		panel(Vector2(chart.width, 68), 64, 6, PLATE | TOOLED, func(u: float, v: float) -> Vector3:
			var x := chart.width * (u - 0.5)
			var side := sin(x / chart.radius)
			var y := 978 + i * 48 + 13 * side * side + 71 * v
			return Vector3(x, y, 28.0 - 10.0 * v - i * 1.6)
		, 9, true)
	for x in [-385, -131, 131, 385]:
		for j in [0, 2]:
			stud(Vector3(x, 1000 + j * 48, 27 - j), 4.7, EDGE)


func _rerebrace() -> void:
	band(1244, 112, 7, PLATE, 36, 9, 9)
	band(1199, 20, 10, BARK | SEWN, 36, 3, 7)
	var mid := chart.width * 0.25
	for i in 3:
		panel(Vector2(230, 82), 26, 8, PLATE | TOOLED, func(u: float, v: float) -> Vector3:
			var t := u * 2.0 - 1.0
			var rise := 22.0 * t * t + 7.0 * pow(t, 6)
			var y := 1215.0 + 43.0 * i + rise * (1 - 0.72 * v)
			var z := 17.0 + 2.4 * i - 11.0 * v + 2.4 * cos(PI * t * 0.65)
			return Vector3(mid + t * (106.0 + 6.0 * i), y + 85.0 * v, z)
		, 8)
		for s in [-1, 1]:
			stud(Vector3(mid + s * (85 + 6 * i), 1245 + 43 * i, 16 + 2.4 * i), 4.3, EDGE)


func _spaulder() -> void:
	turn_sleeve(198, 55)
	var mid := chart.width * 0.25
	if steel:
		panel(Vector2(396, 183), 56, 23, PLATE | TOOLED, _shoulder, 12)
		# Fluted spaulders have a rolled hem where the sheet turns
		# down to meet the arm lames.
		panel(Vector2(390, 14), 56, 4, IRON, func(u: float, v: float) -> Vector3:
			var p := _shoulder(u, .046 + .058 * v)
			p.z += 2.4 + 1.5 * sin(v * PI)
			return p
		, 5)
	else:
		# Articulated iron caps. The three broad courses overlap by
		# 15 mm, with the upper plate laid over the one below.
		for j in 3:
			panel(Vector2(391 - 25 * j, 78), 42, 9, PLATE | TOOLED,
					func(u: float, v: float) -> Vector3:
				var t := u * 2.0 - 1
				var fraction := lerpf(j * .31, .38 + j * .31, v)
				fraction += .048 * sin(fraction * PI) * (1.0 - t * t)
				var p := _shoulder(u, fraction)
				p.z += lerpf(3.9, -1.7, v)
				return p
			, 10)
		for j: int in [1, 2]:
			for t: float in [-.76, -.43, .43, .76]:
				var v: float = j * .31 + .071 + .04 * (1.0 - t * t)
				var p := _shoulder(t * .5 + .5, v)
				stud(p + Vector3(0, 0, 3.2), 4.0, BRONZE)
	for i in 7:
		var t := (i - 3) * .271
		stud(Vector3(mid + 196 * t, -282 + 55 * t * t, (25.0 if steel else 24.0) - 3 * t * t), 4, BRONZE if steel else EDGE)


func _shoulder(u: float, v: float) -> Vector3:
	var t := u * 2.0 - 1.0
	var blend := sin(PI * v)
	var x := chart.width * .25 + (198.0 - 51.0 * v + 14 * blend) * t
	var y := lerpf(-298.0 + 55.0 * t * t, -108.0 - 38 * pow(t, 4), v)
	var flute := 0.0
	if steel:
		flute = 7.8 * pow(0.5 + 0.5 * cos(t * PI * 7.0), 2.0) * (1.0 - t * t)
	var z := 19.0 + 6.5 * blend + flute * blend - 4.0 * v - 3.0 * t * t
	z += 2.8 * smoothstep(.83, 1.0, absf(t)) + 2.1 * (1.0 - smoothstep(.01,.095,v))
	return Vector3(x, y, z)
