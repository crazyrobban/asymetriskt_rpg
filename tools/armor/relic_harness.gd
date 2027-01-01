@tool
extends "res://tools/armor/cuirass.gd"
## Three late plate harnesses over a common fitted breastplate and hinges.
## Back fittings stay shallow under the cloak. The chest has room for relief.

const Livery := preload("res://player/armor/livery.gd")
var family: int


# The field harness has a pronounced medial ridge. Press it flatter
# before mounting the raised inlays so the chest keeps the same profile.
func _shell_surface(p: Vector3) -> PackedVector3Array:
	if not _rear:
		var width := 1.0 - smoothstep(44, 161, absf(p.x))
		var rise := smoothstep(1080, 1220, p.y) * (1.0 - smoothstep(1371, 1459, p.y))
		p.z -= 10.5 * rise * width
	return super(p)


func _crest(t: float) -> float:
	var middle := 1.0 - absf(t)
	if _rear:
		return 1150 + 74 * middle
	match family:
		Livery.CELESTIAL:
			return 1135 + 77 * middle + 18 * sin(2 * PI * t * t)
		Livery.INFERNAL:
			return 1144 + 97 * pow(middle, 3) + 32 * sin(PI * middle * 2)
		_:
			return 1130 + 80 * pow(sin(middle * PI * .7), 2)


func _trim() -> void:
	if _rear:
		# Two sloping panels over the kidneys, leaving room for the yoke.
		for s: int in [-1, 1]:
			lancet(Vector3(s * 14, 1226, 24), Vector3(s * 143, 1439, 21), 81, 5, PLATE | TOOLED, -17 * s, 19)
			lancet(Vector3(s * 12, 1253, 29), Vector3(s * 118, 1422, 26), 12, 2, EDGE, -17 * s, 17)
		return
	match family:
		Livery.CELESTIAL: _pinions()
		Livery.INFERNAL: _forge()
		Livery.DEATH: _ribs()


func _pinions() -> void:
	# Two gilt wings frame a blue inset. The stone is only 24 mm across.
	for s: int in [-1, 1]:
		for i in 4:
			var start := Vector3(s * (12 + 6 * i), 1200 + i * 31, 31)
			var end := Vector3(s * (179 - 10 * i), 1258 + i * 55, 24)
			lancet(start, end, 56, 10, PLATE | TOOLED, 25 * s, 18)
			lancet(start + Vector3(0, 0, 3), end + Vector3(0, 0, 1), 9, 11, EDGE, 25 * s, 18)
		lancet(Vector3(s * 7, 1114, 33), Vector3(s * 153, 1172, 30), 18, 5, EDGE, 7 * s)
	lancet(Vector3(0, 1185, 31), Vector3(0, 1446, 24), 103, 13, EDGE, 0, 24)
	lancet(Vector3(0, 1202, 36), Vector3(0, 1435, 29), 81, 13, WOOL | SEWN, 0, 24)
	var sun := Vector3(0, 1320, 47)
	for j in 8:
		var ray := Vector3(sin(j * PI / 4), cos(j * PI / 4), 0)
		var length := 56 if j % 4 == 0 else (39 if j % 2 == 0 else 31)
		lancet(sun + ray * 11, sun + ray * length + Vector3(0, 0, -2), 9, 4, EDGE)
	ring(sun, 22, 3.4, EDGE, 28)
	cabochon(sun + Vector3(0, 0, 3), 12)


func _forge() -> void:
	# A scale-black breast with a bellows-shaped opening. Recessed red
	# fabric in the slots picks up the color of the padding at the hip.
	panel(Vector2(162, 256), 22, 26, WOOL | SEWN, func(u: float, v: float) -> Vector3:
		return Vector3((2 * u - 1) * (27 + 55 * v), 1180 + v * 256, 32 - 6 * v)
	, 8)
	for s: int in [-1, 1]:
		for j in 3:
			panel(Vector2(165, 135), 19, 16, PLATE | TOOLED, func(u: float, v: float) -> Vector3:
				var t := u if s > 0 else 1 - u
				var x := lerpf(9 + j * 9 + 25 * v, 193 - 15 * j, t)
				var low := 1162 + j * 62 + 63 * t + 38 * sin(t * PI)
				return Vector3(s * x, lerpf(low, minf(low + 105, _neckline(x)), v),
						37.0 + j * 2 - 11 * v - 5 * t + 6 * sin(t * PI))
			, 12)
			var foot := Vector3(s * (12 + j * 9), 1164 + j * 62, 40 + j * 2)
			lancet(foot, foot + Vector3(s * (158 - 16 * j), 76, -6), 13, 9, EDGE, -34 * s, 17)
			stud(foot + Vector3(s * 13, 41, 1), 4, EDGE)
		lancet(Vector3(8 * s, 1241, 44), Vector3(91 * s, 1455, 29), 38, 9, IRON | TOOLED, 14 * s, 19)
		for j in 3:
			lancet(Vector3(s * (21 + j * 41), 1087, 28), Vector3(s * (62 + j * 49), 1163, 31),
					32, 7, IRON | TOOLED, 7 * s)
	lancet(Vector3(0, 1146, 36), Vector3(0, 1330, 41), 31, 9, EDGE, 0, 17)
	cabochon(Vector3(0, 1267, 49), 8)


func _ribs() -> void:
	# Curved, individually rolled ribs converge on the sternum keel.
	for s: int in [-1, 1]:
		for i in 5:
			var near := Vector3(s * (13 + 5 * i), 1145 + 56 * i, 34)
			var far := Vector3(s * (193 - 11 * i), 1160 + 48 * i, 26)
			var bend := -s * (43.0 - 4.0 * i)
			lancet(near, far, 51, 10, IRON, bend, 18)
			lancet(near + Vector3(0, 4, 4), far + Vector3(0, 3, 2), 26, 11, EDGE, bend, 18)
		lancet(Vector3(s * 6, 1358, 39), Vector3(145 * s, 1451, 24), 67, 8, VELVET | SEWN, -16 * s)
		lancet(Vector3(s * 10, 1361, 42), Vector3(137 * s, 1450, 26), 18, 9, EDGE, -16 * s)
	lancet(Vector3(0, 1075, 26), Vector3(0, 1448, 26), 71, 20, PLATE | TOOLED, 0, 35)
	for j in 5:
		var y := 1158.0 + j * 49
		var point := Vector3(0, y, 44 - absf(1252 - y) * .044)
		patch(point, Vector2(26 + j * 2, 35), IRON | TOOLED, 12, 11, 6, 5)
		stud(point + Vector3(0, -6, 2), 4.8, STONE)


func _belt() -> void:
	band(1046, 81, 31, WOOL | SEWN, 64, 8, 9)
	band(1046, 36, 36, BARK | SEWN, 60, 6, 8)
	for i in 12:
		var x := chart.width * i / 12
		var center := Vector3(x, 1046, 40)
		if i == 0:
			patch(center, Vector2(83, 59), PLATE | TOOLED, 24, 10, 12, 7)
			ring(center + Vector3(0, 0, 4), 22, 7, EDGE, 24)
			cabochon(center + Vector3(0, 0, 6), 10)
		else:
			patch(center, Vector2(25, 48), PLATE | TOOLED, 10, 8, 4, 6)
			stud(center + Vector3(0, 0, 1), 4, EDGE)


func _rerebrace() -> void:
	super()
	band(1185, 30, 12, WOOL | SEWN, 41, 5, 8)
	band(1199, 6, 15, EDGE, 41, 2, 5)


func _spaulder() -> void:
	turn_sleeve(198, 55)
	var mid := chart.width * .25
	panel(Vector2(390, 181), 47, 21, PLATE | TOOLED, _shoulder, 12)
	# Cushioned lip. Each plate rides the moving upper arm at the hem.
	panel(Vector2(394, 34), 45, 6, WOOL | SEWN, func(u: float, v: float) -> Vector3:
		var p := _shoulder(u, .018 + .156 * v)
		p.z += 4.5
		return p
	, 7)
	match family:
		Livery.CELESTIAL:
			for i in 5:
				var t := (i - 2) * .42
				var root := Vector3(mid + t * 88, -131 - 19 * t * t, 19)
				var tip := Vector3(mid + t * 208, -292 + 62 * t * t, 26)
				lancet(tip, root, 83 - 22 * absf(t), 11, PLATE | TOOLED, t * 8, 17)
				lancet(tip + Vector3(0, 0, 3), root, 10, 14, EDGE, t * 8, 17)
			cabochon(Vector3(mid, -167, 35), 9)
		Livery.INFERNAL:
			for j in 3:
				panel(Vector2(395, 106), 47, 13, PLATE | TOOLED, func(u: float, v: float) -> Vector3:
					var t := 2 * u - 1
					var p := _shoulder(u, .23 * j + .47 * v)
					p.y -= (27 - 6 * j) * (1.0 - absf(t))
					p.z += 12 + j * 3.8 - 13 * v + 3 * sin(PI * v)
					return p
				, 14)
				for s in [-1, 1]:
					var anchor := _shoulder(.5 + .31 * s, .23 * j + .091)
					anchor.y -= (27 - 6 * j) * .38
					anchor.z += 13 + 3.8 * j
					stud(anchor, 4.3, EDGE)
			lancet(Vector3(mid, -259, 39), Vector3(mid, -123, 32), 68, 12, IRON | TOOLED)
		Livery.DEATH:
			# A narrow raised fan echoes the flutes in the mask.
			for i in 5:
				var t := (i - 2) * .41
				lancet(Vector3(mid + t * 178, -282 + 45 * t * t, 27),
						Vector3(mid + t * 63, -118 - 12 * t * t, 19), 37, 10, IRON, 12 * t)
				lancet(Vector3(mid + t * 178, -273 + 45 * t * t, 31),
						Vector3(mid + t * 63, -118 - 12 * t * t, 22), 14, 10, EDGE, 12 * t)
