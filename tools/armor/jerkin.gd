@tool
extends "res://tools/armor/pattern.gd"
## The ranger's hardened breast and back, three floating lames, belt,
## shoulder harness and overlapping spaulders.

const Forms := preload("res://tools/armor/forms.gd")


var _arm: Tailor


func cut(forms: Forms) -> void:
	use(forms.chest())
	_corselet()
	_belt()
	_badge()
	for s in [-1, 1]:
		_harness(s)
	for s in [-1, 1]:
		_arm = forms.sleeve(s, true)
		use(_arm)
		_lames()
		var cap := forms.shoulder(s)
		use(cap, _dome)
		_spaulder()
	use(Tailor.new(forms.shirt.skin, Forms.VEST, ["Torso", "Head"]), _collar)
	_gorget()


func _hem(x: float) -> float:
	var a := x / chart.radius
	return 1223.0 - 57.0 * pow(absf(cos(a)), 6.0)


func _neckline(x: float) -> float:
	var a := acos(clampf(absf(cos(x / chart.radius)), 0.0, 1.0))
	return 1438.0 + 34.0 * smoothstep(0.0, 0.72, a) - 183.0 * smoothstep(0.76, 1.55, a)


func _shell(x: float, y: float) -> float:
	var front := maxf(0, cos(x / chart.radius))
	var chest := smoothstep(1150, 1260, y) * (1.0 - smoothstep(1360, 1460, y))
	# Bridge the sternum instead of pulling the hide into every hollow.
	return 14.0 + chest * (6.0 + 10.0 * pow(front, 12.0))


func _corselet() -> void:
	var w := chart.width
	panel(Vector2(w, 120), 56, 9, OXBLOOD | SEWN, func(u: float, v: float) -> Vector3:
		var x := w * (u - 0.5)
		return Vector3(x, 980.0 + 125.0 * v - 13.0 * pow(cos(x / chart.radius), 2.0),
				12.0 + 6.0 * (1.0 - v))
	, 12, true)
	for i in 3:
		panel(Vector2(w, 94), 60, 6, (BARK if i == 0 else HIDE) | SEWN,
				func(u: float, v: float) -> Vector3:
					var x := w * (u - 0.5)
					var y := 1040.0 + 53.0 * i + v * 97.0 + (_hem(x) - 1194.0) * (i + 1) / 3.0
					return Vector3(x, y, 18.0 - v * 11.0 + 2.0 * i)
		, 9, true)
	panel(Vector2(w, 243), 72, 16, HIDE | TOOLED, func(u: float, v: float) -> Vector3:
		var x := w * (u - 0.5)
		var y := lerpf(_hem(x), _neckline(x), v)
		return Vector3(x, y, _shell(x, y) + 10.0 * (1.0 - v))
	, 14, true)
	# Doubled edge wraps and fine brass fillets follow the two cuts.
	for high in [false, true]:
		panel(Vector2(w, 21), 72, 4, OXBLOOD | TOOLED, func(u: float, v: float) -> Vector3:
			var x := w * (u - 0.5)
			var y := (_neckline(x) - 18 if high else _hem(x) - 3) + 21.0 * v
			return Vector3(x, y, _shell(x, y) + (5 if high else 15))
		, 8, true)
		for n in 14:
			var x := w * (n - 7) / 14.0
			var y := (_neckline(x) - 8 if high else _hem(x) + 7)
			stud(Vector3(x, y, _shell(x, y) + (5 if high else 15)), 3.8)
	for s in [-1, 1]:
		for i in 2:
			var x := 215.0 + i * 31.0
			line(Vector3(s * x, 1072, 20), Vector3(s * x, 1285, 28), 21, BARK | SEWN, 14, 8)
			for y in [1096, 1150, 1203, 1255]:
				stud(Vector3(s * x, y, 20 + (y - 1072) * 0.04))


func _belt() -> void:
	band(1046, 84, 23, BARK | SEWN, 64, 6, 13)
	band(1046, 51, 29, OXBLOOD | TOOLED, 64, 5, 8)
	patch(Vector3(29, 1046, 34), Vector2(189, 43), HIDE | SEWN, 13, 6, 14)
	for x in [-63, 81, -200, 200, -390, 390]:
		patch(Vector3(x, 1046, 39), Vector2(21, 76), BARK | SEWN, 7, 16)
		for s in [-1, 1]:
			stud(Vector3(x, 1046 + s * 27, 39), 3.6)
	buckle(Vector3(0, 1046, 43), Vector2(75, 55), 8)
	for x in [9, 54, 105, -106, -143]:
		stud(Vector3(x, 1046, 35 if x > 0 else 30), 3, WELT)
	# Flap and box gusset of the belt purse on the unarmed hip.
	patch(Vector3(-300, 1019, 61), Vector2(115, 111), BARK | SEWN, 21, 43, 10, 8)
	patch(Vector3(-300, 1033, 67), Vector2(120, 80), OXBLOOD | SEWN, 25, 16, 10, 6)
	patch(Vector3(-300, 1000, 73), Vector2(25, 65), TAN | SEWN, 12, 12)
	stud(Vector3(-300, 992, 74), 6.5)


func _badge() -> void:
	# A split feather on a lozenge echoes the title screen's device.
	for back in [false, true]:
		var x := chart.width * 0.5 if back else 0.0
		var h := 1330.0 if back else 1352.0
		var z := 30.0 if back else 39.0
		panel(Vector2(96, 123), 10, 10, OXBLOOD | TOOLED,
				func(u: float, v: float) -> Vector3:
					var w := 95.0 - 81.0 * absf(2.0 * v - 1.0)
					return Vector3(x + w * (u - 0.5), h + 123.0 * (v - 0.5), z)
		, 10)
		line(Vector3(x, h - 40, z + 6), Vector3(x, h + 35, z + 6), 5, BRASS)
		stud(Vector3(x, h + 39, z + 5), 5.2)
		for s in [-1, 1]:
			for i in 3:
				var p := Vector3(x + 4 * s, h - 21 + i * 13, z + 5)
				var q := p + Vector3((21 - abs(i - 1) * 5) * s, 18, 0)
				line(p, q, 5.5, BRASS, 2)


func _harness(s: int) -> void:
	# Short straps over the collarbones and a Y-shaped yoke on the back.
	for back in [false, true]:
		var x := chart.width * 0.5 if back else 0.0
		var a := Vector3(x + s * (31 if back else 92), 1322 if back else 1291, 31)
		var b := Vector3(x + s * 119, 1466, 22)
		line(a, b, 48, BARK | SEWN, 14, 12, 5)
		if back:
			stud(a.lerp(b, 0.19), 5)
		else:
			var t := a.lerp(b, 0.42)
			var p := a.lerp(b, 0.06)
			line(p, t + Vector3(0, 30, 3), 34, OXBLOOD | SEWN, 7, 5, 4)
			stud(p + Vector3(2 * s, 12, 3), 5)
			buckle(t + Vector3(0, 0, 10), Vector2(44, 32), 5, true)
			for i in [0.76, 0.86]:
				stud(a.lerp(b, i), 3, WELT, 6)


func _lames() -> void:
	band(1264, 33, 6, BARK | SEWN, 28, 4)
	for i in 2:
		var w := 238.0 + i * 16
		panel(Vector2(w, 108), 24, 7, (OXBLOOD if i == 0 else HIDE) | SEWN,
				func(u: float, v: float) -> Vector3:
					var t := u * 2.0 - 1.0
					var x := chart.width * 0.25 + 0.5 * w * t * (1.0 - 0.28 * pow(1.0 - v, 4))
					var h := 1230.0 + 61.0 * i + 37.0 * t * t + v * 113.0
					return Vector3(x, h, 20.0 - 16.0 * v + 5.0 * i)
		, 10)
		for t in [-0.71, 0.0, 0.71]:
			stud(Vector3(chart.width * 0.25 + 0.44 * w * t, 1246 + 61 * i + 37 * t * t,
					18 + 5 * i), 4.3)


func _dome(p: Vector3) -> PackedVector3Array:
	# Turn the top shell down over the two arm lames past the deltoid.
	var data := chart.at(p)
	var q := data[0]
	var t := smoothstep(224, 317, -p.y)
	q.y -= t * (q.y - 1322) * 0.81
	# As the edge turns down its outward normal turns towards the arm.
	q.x += chart.side * (p.z - 25.0) * t * 0.85
	q.z *= 1.0 - t * 0.59
	data[0] = q
	# At the turned edge, transition to the arm's binding. A simple
	# projection of the shoulder alone pulls the lip inwards on a high guard.
	var outer := smoothstep(224, 291, -p.y) * (1.0 - smoothstep(1425, 1510, q.y))
	if outer > 0:
		var a := atan2(q.x * chart.side - 212.0, -q.z)
		var lower := _arm.at(Vector3(a * _arm.radius, q.y, 0))
		var w := _arm.weights
		chart.weights = chart.weights.lerp(Vector4(w.w, 1.0 - w.w, 0.0, 0.0), outer)
		for k in range(1, data.size()):
			data[k] = data[k].lerp(lower[k], outer)
	return data


func _spaulder() -> void:
	var mid := chart.width * 0.25
	# The suspension strap runs over the shoulder and under the cap.
	patch(Vector3(mid, -115, 17), Vector2(304, 49), BARK | SEWN, 8, 12, 24)
	panel(Vector2(424, 168), 32, 13, HIDE | TOOLED, func(u: float, v: float) -> Vector3:
		var t := 2.0 * u - 1.0
		var x := mid + (215.0 - 45.0 * pow(v, 3)) * t
		var y := lerpf(-302.0 + 83.0 * t * t, -105.0 - 40.0 * t * t, v)
		return Vector3(x, y, 23.0 + 8.0 * (1.0 - v))
	, 16)
	panel(Vector2(422, 25), 32, 4, OXBLOOD | TOOLED, func(u: float, v: float) -> Vector3:
		var t := 2.0 * u - 1.0
		return Vector3(mid + t * 215, -304.0 + 83.0 * t * t + 23.0 * v, 35.0)
	, 10)
	for t in [-0.9, -0.62, -0.32, 0.0, 0.32, 0.62, 0.9]:
		stud(Vector3(mid + t * 215, -292.0 + 83.0 * t * t, 35.0), 4.8)
	for s in [-1, 1]:
		stud(Vector3(mid + s * 152, -151, 24), 6.5)


func _collar(p: Vector3) -> PackedVector3Array:
	var a := p.x / 104.0
	var s := sin(a)
	var c := cos(a)
	var t := p.y / 100.0
	var slope := pow(absf(s), 1.48)
	var neck := smoothstep(0.33, 1.0, t)
	var y := lerpf(1444 + 66 * slope + 11 * maxf(0, -c), 1550 + 13 * slope, t)
	var x := lerpf(131, 75, neck) + p.z
	var z := lerpf(117, 71, t) + p.z
	var pos := Vector3(s * x, y, 4 - c * z)
	chart.weights = Vector4(1.0 - neck * 0.22, neck * 0.22, 0.0, 0.0)
	var data := PackedVector3Array([pos])
	var female := Vector3(-s * lerpf(19, 21, neck), -7 * slope, maxf(0, c) * 17 + 3 * c)
	var fit := Vector3(s * lerpf(14, 4, neck), 2 * slope, -c * lerpf(23, 3, neck))
	for shape: String in chart.keys:
		var shift := Vector3.ZERO
		if shape.begins_with("Female"):
			shift = female
		if shape.ends_with("Fit") or shape.ends_with("Soft"):
			shift += fit * (0.62 if shape.begins_with("Female") else 1.0)
		if shape.ends_with("Fat") or shape.ends_with("Soft"):
			shift += Vector3(3 * s, 0, -3 * c)
		data.append(shift)
	return data


func _gorget() -> void:
	chart.width = 104.0 * TAU
	band(49, 102, 3, FOLD | SEWN, 48, 9, 10)
	band(85, 30, 8, BARK | SEWN, 48, 5, 8)
	band(98, 7, 9, OXBLOOD, 48, 2, 12)
	patch(Vector3(0, 81, 11), Vector2(63, 24), OXBLOOD | SEWN, 12, 6)
	for s in [-1, 1]:
		stud(Vector3(s * 19, 81, 12), 4.7)
