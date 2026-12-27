@tool
extends "res://tools/armor/coat.gd"
## A travel robe, open at both hems for riding. The split skirts hang
## from the same waist as the bodice, then follow each leg separately.

var _bodice: Tailor
var _forearm: Tailor


func cut(forms: Forms) -> void:
	_bodice = forms.chest()
	use(_bodice)
	foundation(WOOL, 11)
	use(chart, _pleats)
	_facing()
	_sash()
	for s: int in [-1, 1]:
		_sleeve(forms, s)
		pauldrons(forms, s)
		_mantlet()
		_skirt(forms, s)
	collar(forms)
	_cowl()


func _pleats(p: Vector3) -> PackedVector3Array:
	var fold := sin(13.0 * p.x / chart.radius + 0.008 * p.y)
	p.z += 0.67 * (_shell(p.x, p.y) - 14.0) + fold * 2.0
	return chart.at(p)


func _facing() -> void:
	# Sable lapels inset in the violet coat, meeting just above the belt.
	for back: float in [0.0, chart.width * 0.5]:
		for s: int in [-1, 1]:
			panel(Vector2(96, 446), 10, 32, FOLD | ETCHED, func(u: float, v: float) -> Vector3:
				var x := 36.0 + 38.0 * v + 22.0 * v * v
				return Vector3(back + s * x + (u - 0.5) * (69.0 + 45.0 * v), 1017.0 + 449.0 * v, 19.0 - 3.0 * v)
			, 7.0)
			# The two layers of the wrap are picked out in contrasting thread.
			panel(Vector2(24, 394), 4, 24, VELVET | TOOLED, func(u: float, v: float) -> Vector3:
				return Vector3(back + s * (16.0 + 31.0 * v * v) + (u - 0.5) * 24.0, 1050.0 + 397.0 * v, 23.0)
			, 6)
		var pin := Vector3(back, 1363, 31)
		ring(pin, 44.0, 5.0, EDGE, 32)
		compass(pin + Vector3(0, 0, 3), 59.0, 8)
		for j in 3:
			var y := 1281.0 - 55.0 * j
			line(Vector3(back - 34, y, 26), Vector3(back + 34, y, 26), 7.0, BRONZE, 6, 9)
			diamond(Vector3(back, y, 29), Vector2(26, 35), EDGE)
			stud(Vector3(back, y, 33), 6.0, GEM)


func _sash() -> void:
	use(_bodice)
	band(1046, 125, 29, FOLD | ETCHED, 60, 11, 12)
	for i in 3:
		panel(Vector2(chart.width, 36), 64, 4, WOOL, func(u: float, v: float) -> Vector3:
			var x := (u - 0.5) * chart.width
			var y := 1007.0 + 24.0 * i + 11.0 * sin(2.0 * x / chart.radius + i * 0.54)
			return Vector3(x, y + 34.0 * v, 36.0 - 6.0 * v + 2.0 * sin(PI * v))
		, 8, true)
	band(1041, 34, 39, BARK | TOOLED, 64, 5, 9)
	for i in 16:
		diamond(Vector3(i * chart.width / 16.0, 1041, 41), Vector2(16, 23), EDGE)
	for k in 2:
		for j in 13:
			var t := j / 12.0
			var x := lerpf(69.0, 237.0 - 24.0 * k, t)
			var y := 1036.0 - (81.0 - 29.0 * k) * sin(t * PI)
			stud(Vector3(x, y, 41.0 - 13.0 * sin(t * PI)), 7.0, EDGE, 7)
	var seal := Vector3(0, 1040, 43)
	ring(seal, 47.0, 34.0, FOLD)
	ring(seal + Vector3(0, 0, 3), 55.0, 6.0, EDGE)
	compass(seal + Vector3(0, 0, 6), 49.0, 12)


func _mantlet() -> void:
	var mid := chart.width * 0.25
	for j in 2:
		var color := WOOL | TOOLED if j == 0 else FOLD | ETCHED
		panel(Vector2(418, 195), 42, 16, color, func(u: float, v: float) -> Vector3:
			var t := u * 2.0 - 1.0
			var x := mid + t * (206.0 - 57.0 * v - 9.0 * j)
			var low := -298.0 + 53.0 * t * t + 48.0 * j
			var y := lerpf(low, -88.0 - 58.0 * t * t, v)
			var fold := 4.0 * cos(6.0 * PI * t) * (1.0 - v)
			return Vector3(x, y, 18.0 + fold - 10.0 * v + 7.0 * j)
		, 10)
	for s in [-1, 1]:
		var pin := Vector3(mid + s * 119, -164.0, 24.0)
		ring(pin, 25.0, 6.0, EDGE)
		stud(pin, 17.0, GEM, 14)


func _cowl() -> void:
	band(52, 103, 10, FOLD | ETCHED, 52, 9, 8)
	# Folds overlap like the rolled edge of a lowered hood.
	for i in 3:
		panel(Vector2(chart.width, 51), 64, 9, WOOL | (TOOLED if i == 2 else 0),
				func(u: float, v: float) -> Vector3:
			var x := (u - 0.5) * chart.width
			var a := x / 104.0
			var y := -19.0 + 24.0 * i + 52.0 * v + 11.0 * sin(3.0 * a + 0.9 * i) - 9.0 * cos(a)
			return Vector3(x, y, 18.0 + 8.0 * sin(v * PI) + 3.0 * i + 8.0 * (1.0 - cos(a)))
		, 12, true)


func _bell(p: Vector3) -> PackedVector3Array:
	var source := _forearm.at(p)
	var result := PackedVector3Array([source[0]])
	for key in chart.keys:
		var i := _forearm.keys.find(key)
		result.append(Vector3.ZERO if i < 0 else source[i + 1])
	chart.weights = _forearm.weights
	return result


func _sleeve(forms: Forms, s: int) -> void:
	use(forms.sleeve(s, true))
	band(1286, 211, 10, WOOL, 36, 16, 9)
	band(1253, 68, 13, FOLD | ETCHED, 36, 6, 9)
	band(1199, 28, 14, VELVET | TOOLED, 36, 3, 7)
	_forearm = forms.sleeve(s, false)
	var prefix := "Right" if s > 0 else "Left"
	use(Tailor.new(forms.shirt.skin, Forms.VEST, [prefix+"Arm", prefix+"Forearm",
			prefix+"Hand", "Torso"], s), _bell)
	chart.width = _forearm.width
	# A gathered inner cuff where the undersleeve meets the hand.
	band(913, 52, 4, FOLD | ETCHED, 36, 5, 6)
	# Wider over the back of the hand. Clear an equipped bracer inside.
	panel(Vector2(chart.width, 228), 44, 21, WOOL, func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * chart.width
		var t := 0.5 - 0.5 * cos(x / _forearm.radius)
		var depth := 29.0 + (1.0 - v) * (8.0 + 15.0 * t) + 4.0 * sin(u * TAU * 7.0 + v)
		return Vector3(x, lerpf(961.0 - 72.0 * t, 1143.0, v), depth)
	, 8, true)
	panel(Vector2(chart.width, 73), 44, 8, FOLD | ETCHED, func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * chart.width
		var t := 0.5 - 0.5 * cos(x / _forearm.radius)
		return Vector3(x, 950.0 - 72.0 * t + 74.0 * v, 48.0 + 15.0 * t - 6.0 * v + 4.0 * sin(u * TAU * 7.0))
	, 14, true)
	band(1131, 30, 35, FOLD | TOOLED, 40, 4, 15)


func _drape(p: Vector3) -> PackedVector3Array:
	var a := p.x / chart.radius
	var t := clampf((935.0 - p.y) / 727.0, 0.0, 1.0)
	var s := chart.side * sin(a)
	var c := cos(a)
	var ripple := (sin(17.0 * a + t * 0.94) + 0.36 * cos(29.0 * a - 3.0 * t)) * (6.0 + 9.0 * t)
	var edge := p.z + ripple
	var x := s * (200.0 + 74.0 * t + edge)
	var z := -5.0 + 40.0 * t - c * (145.0 + 46.0 * t + edge)
	var base := Vector3(x, p.y, z)
	var rise := smoothstep(875.0, 1003.0, p.y)
	var knees := 1.0 - smoothstep(334.0, 680.0, p.y)
	var waist := smoothstep(803.0, 993.0, p.y)
	chart.weights = Vector4(waist, (1.0 - knees) * (1.0 - waist), knees, 0.0)
	var body := _bodice.at(Vector3(p.x * chart.side, maxf(975.0, p.y), 13.0 + p.z))
	var shift := 1.0 - t * 0.62
	var result := PackedVector3Array([base.lerp(Vector3(body[0].x, p.y, body[0].z), rise)])
	for i in chart.keys.size():
		var key: String = chart.keys[i]
		var delta := Vector3.ZERO
		if key.begins_with("Female"):
			delta += Vector3(1.0 * s, 0, 13.0 - 2.0 * c)
		if key.ends_with("Fit") or key.ends_with("Soft"):
			delta += Vector3(11.0 * s, 0, -c * 9.0)
		if key.ends_with("Fat") or key.ends_with("Soft"):
			delta += Vector3(25.0 * s, 0, -c * 32.0)
		result.append((shift * delta).lerp(body[i + 1], rise))
	return result


func _skirt(forms: Forms, s: int) -> void:
	var prefix := "Right" if s > 0 else "Left"
	use(Tailor.new(forms.shirt.skin, Forms.VEST, ["Hips", prefix+"Thigh", prefix+"Shin","Torso"], s), _drape)
	chart.radius = _bodice.radius
	var w := _bodice.width * 0.5
	var seam := func(u: float, v: float) -> Vector3:
		var t := 1.0 - smoothstep(0.0, 0.84, v)
		var x := lerpf(-2.0 + 27.0 * t, w + 1.0 - 7.0 * t, u)
		var y := 205.0 + 77.0 * pow(1.0 - u, 5.0) + 12.0 * sin(u * PI * 5.0)
		return Vector3(x, lerpf(y, 1037.0, v), 0.0)
	panel(Vector2(739, 816), 58, 38, WOOL | TOOLED, seam, 6)
	# Paired lengths of woven braid run from the sash to the hem.
	for edge in [0.0, 0.9]:
		panel(Vector2(75, 809), 9, 42, FOLD | ETCHED, func(u: float, v: float) -> Vector3:
			return seam.call(edge + 0.1 * u, v) + Vector3(0, 0, 6)
		, 7)
	panel(Vector2(739, 79), 58, 8, FOLD | ETCHED, func(u: float, v: float) -> Vector3:
		return seam.call(u, 0.1 * v) + Vector3(0, 0, 10)
	, 8)
	panel(Vector2(80, 741), 10, 36, FOLD | TOOLED, func(u: float, v: float) -> Vector3:
		return seam.call(0.235 + 0.1 * u, 0.126 + 0.874 * v) + Vector3(0, 0, 6.0)
	, 7)
	for j in 4:
		var pos: Vector3 = seam.call(0.285, 0.18 + j * 0.166)
		diamond(pos + Vector3(0, 0, 9), Vector2(36, 65), EDGE)
		diamond(pos + Vector3(0, 0, 13), Vector2(19, 41), GEM)
