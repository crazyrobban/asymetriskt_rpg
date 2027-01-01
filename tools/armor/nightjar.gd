@tool
extends "res://tools/armor/cutthroat.gd"
## Nightjar. A close doublet carries three small sheathed knives on a
## cross-belt. Its thin leather scales overlap like folded flight feathers.

const HIP := Vector3(-183, 1055, 15)
const SHOULDER := Vector3(124, 1447, 16)


func _front() -> void:
	for s: int in [-1, 1]:
		panel(Vector2(210, 443), 27, 35, WOOL | SEWN, func(u: float, v: float) -> Vector3:
			var side := 224.0 - 67 * smoothstep(.49, .96, v)
			var x := lerpf(-side, 2, u) if s < 0 else lerpf(-2, side, u)
			return Vector3(x, lerpf(984, _neckline(x) + 3, v), 3.5)
		, 8)
		# Two inset side panels meet a curved yoke above the breast.
		panel(Vector2(114, 371), 14, 33, HIDE | SEWN, func(u: float, v: float) -> Vector3:
			var t := u if s > 0 else 1 - u
			var edge := 44 + 75 * sin(PI * v * .90)
			var x := s * lerpf(edge, 226 - 74 * smoothstep(.57, 1, v), t)
			return Vector3(x, lerpf(996, 1363 - t * 43, v), 8)
		, 8)
		for j in 3:
			panel(Vector2(152, 72), 18, 8, BARK | SEWN if j < 1 else HIDE | SEWN,
					func(u: float, v: float) -> Vector3:
				var t := u if s > 0 else 1 - u
				var x := s * lerpf(3 + 9 * j, 166 - 6 * j, t)
				var low := 1285.0 + 51 * pow(t, 2.0) + 38 * j
				return Vector3(x, lerpf(low, minf(_neckline(x), low + 69), v),
						10.0 + j * 2.3 - 3 * v + 1.8 * sin(PI * v))
			, 6)
	line(Vector3(0, 1002, 8), Vector3(0, 1436, 8), 27, BARK | SEWN, 34, 6, 4)
	for i in 7:
		stud(Vector3(0, 1094 + i * 27, 10), 3.2, BRONZE)
	line(HIP, SHOULDER, 86, BARK | SEWN, 43, 9, 10)
	line(HIP + Vector3(0, 0, 3), SHOULDER + Vector3(0, 0, 4), 63, OXBLOOD | SEWN, 42, 6, 9)
	for t in [.086, .247, .867, .925]:
		var at := HIP.lerp(SHOULDER, t)
		line(at + Vector3(-35, 27, 6), at + Vector3(35, -27, 6), 13, HIDE, 9, 8)
		for s in [-1, 1]:
			stud(at + Vector3(-24 * s, 19 * s, 7), 3.3, EDGE)
	for i in 3:
		_knife(HIP.lerp(SHOULDER, .402 + .141 * i))


func _knife(at: Vector3) -> void:
	# The carrying strap runs under the knives. Both ends are anchored
	# back to the doublet to keep the grips flush when aiming or sneaking.
	var along := Vector3(-.84, .54, 0)
	var across := Vector3(.54, .84, 0)
	var mouth := at + along * 26 + Vector3(0, 0, 10)
	var end := mouth + along * 67
	panel(Vector2(38, 129), 6, 15, BARK | SEWN, func(u: float, v: float) -> Vector3:
		var t := 2.0 * u - 1
		var point := mouth - along * (1 - v) * 124.0
		var taper := .12 + .88 * smoothstep(-.09, .39, v)
		return point + across * t * 21 * taper + Vector3(0, 0, 3.5 - 4.5 * t * t - 8 * (1 - v))
	, 11)
	line(mouth - along * 85, mouth - along * 123 + Vector3(0, 0, -6), 6, EDGE)
	line(mouth - across * 24 + Vector3(0, 0, 5), mouth + across * 24 + Vector3(0, 0, 5), 10, EDGE, 6, 11)
	line(mouth, end, 16, WELT, 8, 10, 4)
	for j in 4:
		var p := mouth + along * (12 + j * 13) + Vector3(0, 0, 3)
		line(p - across * 9, p + across * 9 + along * 6, 6.5, HIDE, 3, 5)
	ring(end, 11, 5, EDGE, 12)
	var loop := mouth - along * 52 + Vector3(0, 0, 3)
	line(loop - across * 29, loop + across * 29, 17, HIDE, 6, 10)
	stud(loop + across * 23, 3.6, BRONZE)


func _back() -> void:
	super()
	var mid := chart.width * .5
	line(Vector3(mid + 184, 1052, 8), Vector3(mid - 124, 1450, 11), 79, BARK | SEWN, 39, 8, 10)
	line(Vector3(mid + 184, 1052, 12), Vector3(mid - 124, 1450, 15), 51, HIDE | SEWN, 38, 7, 8)


func _belt(forms: Forms) -> void:
	use(forms.chest())
	band(1046, 115, 25, FOLD | SEWN, 72, 10, 9)
	for i in 2:
		panel(Vector2(chart.width, 51), 64, 6, WOOL, func(u: float, v: float) -> Vector3:
			var x := chart.width * (u - .5)
			return Vector3(x, 987.0 + 57 * i + 55 * v + 11 * sin(TAU * u + i),
					29.0 + 4 * sin(PI * v))
		, 9, true)
	girdle(HIDE | SEWN, 39, EDGE, 39)
	purse(-173, 993, 40, 97, 88)
	purse(147, 1005, 40, 81, 76)
	purse(229, 1024, 36, 76, 63)


func _armhole(forms: Forms, s: int) -> void:
	use(forms.sleeve(s, true))
	band(1308, 258, 8, FOLD, 38, 22, 8)
	for y in [1206, 1285]:
		band(y, 25, 13, HIDE | SEWN, 38, 4, 8)
		patch(Vector3(56, y, 16), Vector2(29, 17), OXBLOOD, 6, 6)
		stud(Vector3(52, y, 16), 3.5, BRONZE)
	pauldrons(forms, s)
	turn_sleeve(173, 41)
	var mid := chart.width * .25
	panel(Vector2(348, 182), 36, 18, WOOL | SEWN, func(u: float, v: float) -> Vector3:
		var t := u * 2.0 - 1
		return Vector3(mid + t * (173.0 - 17 * v), lerpf(-298 + 41 * t * t, -108 - 32 * t * t, v),
				14.5 - 5 * v + 1.5 * sin(t * PI * 5))
	, 9)
	# On the off side the longer wing extends down to the cuff.
	var count := 4 if s < 0 else 2
	for j in count:
		panel(Vector2(321, 110), 34, 13, (HIDE if j % 2 else BARK) | SEWN,
				func(u: float, v: float) -> Vector3:
			var t := u * 2 - 1.0
			var edge := -164 - count * 35 + j * 35 + t * t * 41 - 13 * t - 21 * (1 - absf(t))
			return Vector3(mid + t * (161 - 18 * v), lerpf(edge, minf(-94 - 22 * t * t, edge + 100), v),
					21 + j * 3.0 - 7 * v + 2.0 * sin(PI * v))
		, 8)
		stud(Vector3(mid, -172 - count * 35 + j * 35, 21 + j * 3), 3.6, EDGE)
