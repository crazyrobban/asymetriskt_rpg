@tool
extends "res://tools/armor/coat.gd"
## The iron harness has a squared breastplate with reinforcing ribs and
## a shallow overlap. Steel has a fluted, gilt shell with a high plackart.

var steel := false


func cut(forms: Forms) -> void:
	use(forms.chest())
	foundation(MAIL, 6.0)
	band(1002, 52, 16, WOOL | SEWN, 52, 4, 9)
	use(chart, _shell_surface)
	for x: float in [0.0, chart.width * 0.5]:
		_breast(x)
		_plackart(x)
		_fasteners(x)
	use(forms.chest())
	_faulds()
	girdle(WOOL | ETCHED if steel else BARK | SEWN, 37, EDGE, 50.0)
	for s: int in [-1, 1]:
		use(forms.sleeve(s, true))
		_rerebrace()
		pauldrons(forms, s)
		if steel:
			_wing()
		else:
			_spaulder()
	collar(forms)
	# A mail standard spans the moving gap under the helmet rim.
	band(105, 78, 4, MAIL, 52, 9, 8)
	band(48, 101, 9, WOOL | SEWN, 48, 9, 10)
	for j in 3:
		band(13 + j * 25, 49, 18 - 3 * j, PLATE | TOOLED, 56, 5, 11)
	band(88, 8, 15, EDGE, 48, 2, 7)


func _shell_surface(p: Vector3) -> PackedVector3Array:
	var a := p.x / chart.radius
	var vertical := smoothstep(1070, 1237, p.y) * (1.0 - smoothstep(1338, 1463, p.y))
	var peak := pow(absf(cos(a)), 6.0)
	var ridge := pow(maxf(0.0, 1.0 - absf(sin(a)) * 2.0), 3.0)
	# Soften the transition across the chest and raise a central ridge.
	p.z += (_shell(p.x, p.y) - 14.0) * 0.75
	p.z += vertical * (peak * 15.0 + ridge * (15.0 if steel else 8.0))
	return chart.at(p)


func _breast(center: float) -> void:
	var w := chart.width * 0.25
	panel(Vector2(w * 2.0, 320), 52, 23, PLATE | (ETCHED if steel else TOOLED),
			func(u: float, v: float) -> Vector3:
		var t := u * 2.0 - 1.0
		var x := center + t * w * (1.0 - 0.24 * smoothstep(0.37, 1.0, v))
		var y := lerpf(1120.0, _neckline(x) + 3.0, v)
		var rib := 0.0
		if steel:
			var a := absf(t) * lerpf(6.0, 3.0, v)
			rib = 6.0 * pow(absf(cos(PI * a)), 4.0) * (1.0 - absf(t))
		return Vector3(x, y, 23.0 + rib)
	, 14.0)
	if steel:
		for s: int in [-1, 1]:
			for j in 3:
				panel(Vector2(15, 172), 4, 14, EDGE if j == 0 else PLATE,
						func(u: float, v: float) -> Vector3:
					var x := lerpf(8.0 + j * 29.0, 80.0 + j * 46.0, v)
					var y := 1192.0 + j * 36.0 + (226.0 - 69.0 * j) * v
					return Vector3(center + s * x + (u - 0.5) * (14.0 - 10.0 * v),
							y, 29.0 + 5.0 * (1.0 - absf(2.0 * u - 1.0)))
				, 7.0)
		compass(Vector3(center, 1358, 31), 73.0, 12)
	else:
		for s: int in [-1, 1]:
			line(Vector3(center, 1289, 29), Vector3(center + s * 153.0, 1397, 29),
					21, IRON | TOOLED, 20, 10, 4)
			for j in 4:
				stud(Vector3(center + s * (47 + j * 31), 1322 + j * 22, 30), 4.4, BRONZE)
		patch(Vector3(center, 1352, 28), Vector2(26, 209), EDGE, 8, 8, 6, 18)
		diamond(Vector3(center, 1358, 34), Vector2(97, 123), IRON | TOOLED, 6, 9)
		diamond(Vector3(center, 1358, 41), Vector2(41, 58), GEM, 4, 7)


func _plackart(center: float) -> void:
	var w := chart.width * 0.25
	var top := 122.0 if steel else 61.0
	panel(Vector2(w * 2.0, 214), 44, 16, PLATE | TOOLED, func(u: float, v: float) -> Vector3:
		var t := u * 2.0 - 1.0
		var y := 1170.0 + top * pow(1.0 - absf(t), 1.33)
		return Vector3(center + w * t, lerpf(1065.0, y, v), 22.0 + 11.0 * v)
	, 13)
	for s: int in [-1, 1]:
		for i in 4:
			var t := 0.21 + i * 0.21
			var y := 1157.0 + top * pow(1.0 - t, 1.33)
			stud(Vector3(center + w * s * t, y, 33), 4.2, EDGE)
		if steel:
			for j in 3:
				var a := Vector3(center + s * (11 + j * 20), 1110, 30)
				var b := Vector3(center + s * (26 + j * 47), 1252 - j * 31, 35)
				line(a, b, 7.0, EDGE, 9, 6.0)
	if steel:
		diamond(Vector3(center, 1221, 36), Vector2(57, 98), EDGE, 3.0, 9.0)
		diamond(Vector3(center, 1221, 41), Vector2(31, 63), GEM)


func _fasteners(center: float) -> void:
	for s: int in [-1, 1]:
		var a := Vector3(center + s * 155, 1400, 32)
		line(a, a + Vector3(-s * 29, 68, 0), 34, BARK | SEWN, 6, 16, 5)
		stud(a + Vector3(0, 4, 2), 8.0, EDGE)
	# Opposing hinges are shared by the front and back plates.
	var side := center + chart.width * 0.25
	for h in [1131, 1218, 1280]:
		patch(Vector3(side, h, 31), Vector2(91, 29), BARK | SEWN, 13, 15, 8)
		buckle(Vector3(side, h, 34), Vector2(37, 31), 5, false, EDGE)


func _faulds() -> void:
	for i in 3:
		panel(Vector2(chart.width, 61), 64, 5, PLATE | TOOLED, func(u: float, v: float) -> Vector3:
			var x := chart.width * (u - 0.5)
			var y := 983 + i * 55 + 12 * absf(sin(x / chart.radius)) + 68 * v
			return Vector3(x, y, 33.0 - 10.0 * v)
		, 12, true)
	for x in [-385, -131, 131, 385]:
		for j in [0, 2]:
			stud(Vector3(x, 1002 + j * 55, 33), 5.0, EDGE)


func _rerebrace() -> void:
	band(1224, 84, 9.0, PLATE | TOOLED, 32, 6, 11)
	band(1200, 24, 13.0, WOOL | SEWN, 32, 3, 8)
	var mid := chart.width * 0.25
	for i in 3:
		panel(Vector2(242, 116), 24, 9, PLATE | TOOLED, func(u: float, v: float) -> Vector3:
			var t := 2.0 * u - 1.0
			var y := 1199.0 + 55.0 * i + (46.0 * t * t if steel else 16.0 * absf(t))
			return Vector3(mid + t * (117.0 + 9.0 * i), y + (121.0 - 39.0 * absf(t)) * v,
					25.0 + 6.0 * i - 22.0 * v + (6.0 - 3.0 * i) * (1.0 - absf(t)))
		, 11)
		for s in [-1, 1]:
			stud(Vector3(mid + s * (93 + 8 * i), (1245 if steel else 1228) + 55 * i, 25 + 6 * i), 4.8, EDGE)


func _spaulder() -> void:
	var mid := chart.width * 0.25
	panel(Vector2(412, 192), 38, 17, PLATE | TOOLED, func(u: float, v: float) -> Vector3:
		var t := u * 2.0 - 1.0
		var x := mid + (216.0 - 46.0 * v) * t
		return Vector3(x, lerpf(-314.0 + 73.0 * absf(t), -98.0 - 52.0 * t * t, v),
				44.0 + 6.0 * cos(t * PI) - 19.0 * v)
	, 19)
	for s: int in [-1, 1]:
		var x := mid + 124 * s
		line(Vector3(x, -271, 44), Vector3(x, -128, 24), 22.0, IRON | TOOLED, 14, 11.0, 4)
		for j in 4:
			stud(Vector3(x, -255 + 39 * j, 45 - 5 * j), 5.0, BRONZE)
	for j in 5:
		var x := (j - 2) * 43
		stud(Vector3(mid + x, -301 + absf(x) * 0.37, 50 - absf(x) * 0.07), 5.7, EDGE)


func _wing() -> void:
	var mid := chart.width * 0.25
	panel(Vector2(427, 203), 44, 18, PLATE | ETCHED, func(u: float, v: float) -> Vector3:
		var t := u * 2.0 - 1.0
		var x := mid + t * (213.0 - 43.0 * v)
		var y := lerpf(-317.0 + 104.0 * t * t, -103.0 - 46.0 * t * t, v)
		var rib := pow(0.5 + 0.5 * cos(t * PI * 6.0), 2.0) * 10.0 * (1.0 - absf(t))
		return Vector3(x, y, 45.0 + rib - 23.0 * v)
	, 20)
	for s: int in [-1, 1]:
		# Swept, layered flukes with a gold ridge along the lower edge.
		for j in 3:
			var a := Vector3(mid + s * (126 - j * 30), -169, 34)
			var b := Vector3(mid + s * (177 - j * 52), -264 - j * 29, 51 + j * 5)
			panel(Vector2(48, 145), 6, 12, PLATE | TOOLED, func(u: float, v: float) -> Vector3:
				var t := (2.0 * u - 1.0)
				return a.lerp(b, v) + Vector3(-t * (27.0 - 26.0 * v),
						0, 7.0 * (1.0 - absf(t)) + 17.0 * v * v)
			, 11)
		compass(Vector3(mid + 144 * s, -173, 46), 40.0)
