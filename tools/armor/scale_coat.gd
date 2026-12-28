@tool
extends "res://tools/armor/coat.gd"
## Blued iron scales, riveted in staggered rows to a quilted coat.
## The two shallow fans at each shoulder overlap as the arm rises.


func cut(forms: Forms) -> void:
	use(forms.chest())
	foundation(FOLD, 9.0)
	band(1002, 55, 17, WOOL | ETCHED, 48, 4, 9)
	use(chart, _base)
	var pitch := Vector2(chart.width / 16.0, 79.0)
	for j in 6:
		scales(Vector3(pitch.x * 0.5 * (j % 2), 1045 + 44 * j, 13), 16, pitch)
	# Decrease towards the armholes. The backing is continuous through the gaps.
	for back in [0.0, chart.width * 0.5]:
		scales(Vector3(back, 1309, 15), 7, pitch)
		scales(Vector3(back, 1353, 14), 6, pitch)
		scales(Vector3(back, 1397, 13), 5, pitch)
		_plastron(back)
	for sign: int in [-1, 1]:
		var x := sign * chart.width * 0.25
		patch(Vector3(x, 1182, 25), Vector2(32, 262), BARK | SEWN, 14, 14, 4, 14)
		for height in [1120, 1206, 1266]:
			stud(Vector3(x, height, 26), 5, EDGE)
	use(forms.chest())
	girdle(WOOL | ETCHED, 32, EDGE, 57.0)
	for s: int in [-1, 1]:
		use(forms.sleeve(s, true))
		band(1264, 71, 6, FOLD | SEWN, 28, 4, 9)
		band(1226, 22, 8, BRONZE | TOOLED, 28, 3, 6)
		for i in 3:
			_fan(i)
		pauldrons(forms, s)
		_yoke()
	collar(forms)
	band(51, 105, 7, WOOL | ETCHED, 48, 9, 10)
	band(17, 43, 14, PLATE | TOOLED, 48, 6, 10)
	band(44, 37, 10, PLATE | TOOLED, 48, 4, 9)
	band(100, 8, 10, EDGE, 48, 2, 7)


func _base(p: Vector3) -> PackedVector3Array:
	p.z += (_shell(p.x, p.y) - 14) * 0.67
	return chart.at(p)


func _plastron(x: float) -> void:
	# Two gilt arcs sweep towards the keystone over the heart.
	for j in 2:
		panel(Vector2(343, 64), 38, 6, PLATE | TOOLED, func(u: float, v: float) -> Vector3:
			var t := u * 2.0 - 1.0
			var y := 1304.0 + absf(t) * 74 + 49.0 * j
			return Vector3(x + 169.0 * t, y + 79.0 * v, 32 + j * 2 - 12 * v)
		, 12)
	for s: int in [-1, 1]:
		var start := Vector3(x + 34 * s, 1328, 35)
		var end := Vector3(x + 162 * s, 1385, 33)
		line(start, end, 6, EDGE, 12, 8)
		for v in [0.22, 0.58, 0.89]:
			stud(start.lerp(end, v) + Vector3(0, 13, -2), 4, EDGE)
	diamond(Vector3(x, 1361, 35), Vector2(106, 147), BRONZE | TOOLED, 5, 14)
	diamond(Vector3(x, 1361, 42), Vector2(68, 109), PLATE, 3, 7)
	diamond(Vector3(x, 1361, 45), Vector2(32, 60), GEM, 7, 5)
	for dir in [-1, 1]:
		stud(Vector3(x, 1361 + 41 * dir, 44), 4.2, EDGE)


func _fan(i: int) -> void:
	panel(Vector2(228, 124), 24, 11, PLATE | TOOLED, func(u: float, v: float) -> Vector3:
		var t := 2.0 * u - 1.0
		var lobe := 13.0 * absf(sin(t * 1.5 * PI))
		var w := lerpf(102.0 + 10.0 * i, 132.0, v)
		var y := 1200.0 + 54.0 * i + 55.0 * t * t + lobe * (1.0 - v)
		var flute := 3.4 * cos(3.0 * PI * t)
		return Vector3(chart.width * 0.25 + w * t, y + v * (118.0 - 36.0 * t * t),
				24.0 + 4.0 * i - 19.0 * v + flute)
	, 10)
	for t in [-0.67, 0.0, 0.67]:
		stud(Vector3(chart.width * 0.25 + t * (106 + 8 * i), 1216 + i * 54 + 55 * t * t, 24 + 4 * i), 4.6, EDGE)


func _yoke() -> void:
	var mid := chart.width * 0.25
	patch(Vector3(mid, -123, 19), Vector2(296, 46), WOOL | ETCHED, 18, 12, 28)
	# Raise the outer fluke. Fold its edge back towards the arm.
	panel(Vector2(420, 190), 40, 16, PLATE | ETCHED, func(u: float, v: float) -> Vector3:
		var t := u * 2.0 - 1.0
		var x := mid + t * (221.0 - 62.0 * v)
		var y := lerpf(-313.0 + 108.0 * t * t, -106.0 - 40.0 * t * t, v)
		var rib := 5.0 * cos(PI * t * 5.0) * (1.0 - v)
		return Vector3(x, y, 42.0 + rib - 21.0 * v)
	, 17)
	for s: int in [-1, 1]:
		panel(Vector2(24, 164), 4, 13, BRONZE | TOOLED, func(u: float, v: float) -> Vector3:
			var x := mid + (34.0 + 108.0 * v) * s + 12.0 * (2.0 * u - 1.0)
			return Vector3(x, -299.0 + 152.0 * v, 45.0 - 15.0 * v)
		, 13.0)
		stud(Vector3(mid + 34 * s, -294.0, 45.0), 7.0, EDGE, 10)
		ring(Vector3(mid + 142 * s, -147, 32), 19.0, 6.0, EDGE)
		stud(Vector3(mid + 142 * s, -147, 28), 12.0, GEM)
