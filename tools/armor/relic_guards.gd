@tool
extends "res://tools/armor/plate_guards.gd"
## Keep the articulated elbow, knee and toe clearances of a field harness.
## Each family has a different raised seam and a dyed strip behind it.


func _ribs(t: float, v: float) -> float:
	var middle := maxf(0.0, 1.0 - absf(t))
	match family:
		Livery.CELESTIAL:
			return 5.2 * pow(middle, 4) * sin(PI * v)
		Livery.INFERNAL:
			return 4.7 * middle * smoothstep(.5, .99, sin(19 * v + 3 * absf(t)))
		_:
			return 4.0 * middle * pow(.5 + .5 * cos(PI * t * 7), 2) * sin(PI * v)


# Raised strips meet at the wrist and the instep. The fabric between
# them stays visible even when the gloves or boots are worn alone.
func _facing(start: Vector3, end: Vector3, width: float) -> void:
	lancet(start, end, width, 6, WOOL | SEWN, 0, 18)
	var mid := start.lerp(end, .5) + Vector3(0, 0, 7)
	match family:
		Livery.CELESTIAL:
			for s: int in [-1, 1]:
				lancet(mid + Vector3(0, -21, 0), end + Vector3(s * width * .59, -9, -5),
						17, 4, EDGE, 10 * s)
			lancet(mid, start + Vector3(0, 7, 0), 9, 3.2, EDGE)
			cabochon(mid, 7)
		Livery.INFERNAL:
			for i in 3:
				var p := start.lerp(end, .11 + i * .256) + Vector3(0, 0, 5)
				var h := width * (.33 + i * .064)
				for s in [-1, 1]:
					lancet(p, p + Vector3(s * h, 37, -4), 22, 5, IRON | TOOLED)
				stud(p, 4.0, EDGE)
		Livery.DEATH:
			for i in 3:
				var p := start.lerp(end, .14 + .074 * absf(i - 1)) + Vector3((i - 1) * 7, 0, 5)
				lancet(p, end + Vector3((i - 1) * 24, -23, 1), 11, 3, EDGE, 0, 15)


func _vambrace() -> void:
	super()
	_facing(Vector3(68, 907, 20), Vector3(68, 1114, 22), 84)
	band(901, 22, 12, WOOL | SEWN, 40, 4, 9)


func _hand() -> void:
	super()
	band(877, 23, 11, WOOL | SEWN, 30, 4, 7)
	for j in 4:
		var x := 25 + j * 20
		lancet(Vector3(x, 794, 12), Vector3(56 + (x - 56) * .79, 873, 12), 13, 2.8,
				EDGE if family == Livery.DEATH else PLATE, 0, 7)


func _tasset(j: int) -> void:
	var start := 741 + j * 69
	var width := 138 + j * 5
	var mid := 82.0
	for edge in [false, true]:
		var style := WOOL | SEWN if edge else PLATE | TOOLED
		panel(Vector2(276, 30 if edge else 125), 34, 6 if edge else 14, style,
				func(u: float, v: float) -> Vector3:
			var t := u * 2 - 1
			var h := 46 * pow(t, 4) - 12 * t
			if family == Livery.CELESTIAL:
				h += 17 * pow(t + .2, 2)
			elif family == Livery.INFERNAL:
				h += 28 * absf(t) - 19
			else:
				h -= 21 * (1.0 - absf(sin(PI * t * 1.5)))
			var height := .034 + .21 * v if edge else v
			var y := start + h * (1.0 - .82 * height) + 129 * height
			var z := 26 - 12 * height + 3 * sin(PI * height) + _ribs(t + .33, height) * .52
			return Vector3(mid + t * (width - 7 * height), y, z + (3 if edge else 0))
		, 6 if edge else 10)
	for s: int in [-1, 1]:
		stud(Vector3(mid + s * (width - 31), start + 63 - s * 12, 24), 4.8, EDGE)
	if j == 2:
		for s in [-1, 1]:
			var center := Vector3(mid + s * 78, 945, 27)
			patch(center, Vector2(32, 90), BARK | SEWN, 12, 9, 6, 8)
			stud(center + Vector3(0, -24, 2), 5, EDGE)


func _knee() -> void:
	super()
	var center := Vector3(0, 533, 30)
	if family == Livery.CELESTIAL:
		ring(center, 23, 4, EDGE)
		cabochon(center, 9)
	elif family == Livery.INFERNAL:
		lancet(center + Vector3(0, -47, -8), center + Vector3(0, 54, -6), 62, 10, IRON | TOOLED)
	else:
		for i in 3:
			var offset := 19 * (i - 1)
			lancet(center + Vector3(offset, 51, -8), center + Vector3(offset * 1.6, -42, -7), 12, 8, EDGE)


func _shin() -> void:
	super()
	_facing(Vector3(0, 177, 19), Vector3(0, 433, 22), 111)
	band(157, 27, 14, WOOL | SEWN, 43, 4, 10)
	band(141, 9, 15, EDGE, 43, 3, 7)


func _toe() -> void:
	super()
	band(122, 18, 13, WOOL | SEWN, 40, 4, 8)
	for s: int in [-1, 1]:
		lancet(Vector3(s * 47, 42, 8), Vector3(s * 23, 113, 15), 14, 3.2, EDGE)
