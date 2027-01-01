@tool
extends "res://tools/armor/pattern.gd"
## Match each guard to its own joint so any one slot works on its own.

const Forms := preload("res://tools/armor/forms.gd")


func bracers(forms: Forms) -> void:
	for s in [-1, 1]:
		use(forms.sleeve(s, false), cinched)
		band(975, 176, 5, BARK | SEWN, 32, 13, 9)
		var center := 62.0
		panel(Vector2(179, 192), 24, 16, HIDE | SEWN, func(u: float, v: float) -> Vector3:
			var t := 2.0 * u - 1.0
			var w := lerpf(67.0, 100.0, v) - 9 * pow(v * 2 - 1, 6)
			return Vector3(center + t * w, lerpf(895 + 14 * t * t, 1099 - 41 * t * t, v),
					9.0 + 5.0 * (1.0 - t * t))
		, 10)
		for y in [922, 1030]:
			_strap(y, 21, 18, 9, center)
			buckle(Vector3(122, y, 21), Vector2(28, 22), 3.9, false, BRONZE)
			for x in [9, 81]:
				stud(Vector3(x, y, 16), 3.9)
		for i in [-1, 1]:
			var a := Vector3(center + 19 * i, 918, 15)
			line(a, a + Vector3(8 * i, 148, 0), 15, BARK | SEWN, 13, 5, 4)
			stud(a + Vector3(7 * i, 137, 1), 3.5, BRONZE)
		use(forms.hand(s))
		band(882, 23, 8, OXBLOOD | SEWN, 26, 4, 9)
		panel(Vector2(84, 82), 13, 9, HIDE | SEWN, func(u: float, v: float) -> Vector3:
			var t := 2.0 * u - 1.0
			return Vector3(58 + t * (44 - 17 * v), lerpf(789 + 13 * t * t, 874, v), 6.5)
		, 7)
		for x in [36, 51, 66, 81]:
			stud(Vector3(x, 810, 6), 3.3, BRONZE)


func breeches(forms: Forms) -> void:
	use(forms.waist())
	band(999, 77, 7, BARK | SEWN, 60, 7, 9)
	band(984, 26, 11, OXBLOOD | SEWN, 60, 4)
	buckle(Vector3(0, 984, 14), Vector2(41, 28), 4.0)
	for s in [-1, 1]:
		use(forms.leg(s, true))
		_tassets()
		# Reinforced riding breeches with a strapped, floating knee cop.
		panel(Vector2(184, 197), 16, 12, BARK | SEWN, func(u: float, v: float) -> Vector3:
			var t := u * 2.0 - 1.0
			var x := 92.0 + t * 94.0 * (0.72 + 0.28 * v)
			return Vector3(x, 615.0 + 36 * t * t + (192.0 - 25.0 * t * t) * v, 6)
		, 6)
		for y in [473, 597, 689]:
			band(y, 26 if y == 689 else 20, 8.5 if y == 689 else 5.5, OXBLOOD | SEWN, 36, 3, 8)
			stud(Vector3(134, y, 8 if y == 689 else 5), 4.1)
		buckle(Vector3(77, 689, 13), Vector2(30, 28), 4.2)
		panel(Vector2(194, 169), 18, 12, HIDE | SEWN, func(u: float, v: float) -> Vector3:
			var t := u * 2.0 - 1.0
			var k := v * 2.0 - 1.0
			return Vector3(t * (105 - 50 * k * k), 533 + k * (86 - 29 * t * t),
					12 + 11.0 * (1.0 - t * t) * (1.0 - k * k))
		, 11)
		panel(Vector2(151, 110), 18, 12, BARK | SEWN, func(u: float, v: float) -> Vector3:
			var t := u * 2.0 - 1.0
			var k := v * 2.0 - 1.0
			return Vector3(t * (78 - 15 * k * k), 535 + k * (55 - 18 * t * t),
					17 + 12.0 * (1.0 - t * t) * (1.0 - 0.6 * k * k))
		, 10)
		for x in [-82, 82]:
			stud(Vector3(x, 535, 16), 4.3, BRONZE)


func _tassets() -> void:
	# Two scales tied to each thigh. Leave a split below the belt for
	# long steps, with the top edge of each scale tucked under the next.
	for i in 2:
		var y := 722.0 + 92.0 * i
		var tone := HIDE if i == 1 else OXBLOOD
		panel(Vector2(234, 187), 22, 12, tone | SEWN, func(u: float, v: float) -> Vector3:
			var t := 2.0 * u - 1.0
			var x := 95 + t * (107.0 + 17 * v) - 16 * (1.0 - v)
			var bottom := y + 38.0 * t * t + 18.0 * pow(t, 6) + 11 * t
			return Vector3(x, lerpf(bottom, y + 187.0, v), 20 - 16 * v + i * 2)
		, 9)
		for t in [-0.74, 0.0, 0.74]:
			var p := Vector3(81 + 109 * t, y + 38 * t * t + 18 * pow(t, 6) + 11 * t + 16, 17 + i * 2)
			stud(p, 4.0)
	line(Vector3(104, 885, 18), Vector3(78, 993, 12), 28, BARK | SEWN, 9, 10)
	stud(Vector3(100, 905, 16), 4.8)


func gaiters(forms: Forms) -> void:
	for s in [-1, 1]:
		use(forms.leg(s, false))
		panel(Vector2(chart.width, 264), 32, 17, BARK | SEWN,
				func(u: float, v: float) -> Vector3:
					var z := 8.0 + 1.8 * cos(TAU * v) + 1.2 * sin(TAU * v * 3)
					return Vector3((u - 0.5) * chart.width, 132 + v * 285, z)
		, 11, true)
		panel(Vector2(152, 238), 22, 21, HIDE | SEWN, func(u: float, v: float) -> Vector3:
			var t := u * 2.0 - 1.0
			var x := t * (53.0 + 42.0 * v)
			var z := 12.0 + 4.0 * (1.0 - t * t)
			return Vector3(x, 158.0 + 25.0 * t * t + v * (281.0 - 49.0 * t * t), z)
		, 9)
		band(398, 42, 16, BARK | SEWN, 38, 6, 14)
		band(418, 13, 18, HIDE, 38, 3)
		for y in [193, 340]:
			var z := 18
			_strap(y, 26, z, 12, 0)
			buckle(Vector3(73, y, z + 3), Vector2(29, 27), 4.5)
			stud(Vector3(30, y, z), 4)
		for j in 4:
			for dir in [-1, 1]:
				var pos := Vector3(dir * 18, 217 + j * 32, 16)
				ring(pos, 5, 2.4, BRONZE, 10)
				if j < 3:
					line(pos + Vector3(0, 0, 1 + dir), pos + Vector3(-dir * 36, 32, 1),
							4.6, BARK, 7, 4)
		use(forms.foot(s))
		_vamp()


func _strap(y: float, height: float, z: float, back: float, center: float) -> void:
	panel(Vector2(chart.width, height), 36, 4, OXBLOOD | SEWN, func(u: float, v: float) -> Vector3:
		var x := chart.width * (u - 0.5)
		var t := smoothstep(-0.72, 0.48, cos((x - center) / chart.radius))
		return Vector3(x, y + height * (v - 0.5), lerpf(back, z, t))
	, 10, true)


func _vamp() -> void:
	# A sewn toe cap, instep strap and reinforced heel follow the toe roll.
	panel(Vector2(182, 59), 24, 9, HIDE | SEWN, func(u: float, v: float) -> Vector3:
		var t := 2.0 * u - 1.0
		return Vector3(t * (107.0 - 52 * v), 32 + v * (64.0 - 34.0 * t * t), 8)
	, 10)
	panel(Vector2(170, 78), 20, 8, HIDE | SEWN, func(u: float, v: float) -> Vector3:
		var t := 2.0 * u - 1.0
		return Vector3(chart.width * 0.5 + t * 88, 32 + v * (81.0 - 27.0 * t * t), 6)
	, 8)
	band(119, 26, 11, OXBLOOD | SEWN, 40, 5, 12)
	buckle(Vector3(81, 119, 15), Vector2(30, 25), 3.8)
	for s in [-1, 1]:
		stud(Vector3(s * 36, 120, 11), 4.0)
