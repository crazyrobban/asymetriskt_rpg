@tool
extends "res://tools/armor/limbs.gd"
## Splints on indigo fabric, scalloped knee pads and a divided
## lacquered skirt. Each laced skirt section sits on its own thigh.


func _vambrace() -> void:
	band(994, 207, 7, MAIL, 30, 15, 11)
	for j in 6:
		var x := 64.0 + (j - 2.5) * 39.0
		var h := 179.0 - 19 * absf(j - 2.5)
		patch(Vector3(x, 991, 10), Vector2(32.0, h), PLATE | TOOLED, 18, 8, 5, 12)
		for s in [-1, 1]:
			stud(Vector3(x, 991 + s * (h * 0.5 - 17.0), 11), 3.4, BRONZE)
	for y in [924, 1032, 1089]:
		band(y, 29 if y == 1089 else 21, 14, IRON | TOOLED, 33, 3, 10)
	patch(Vector3(81, 1083, 18), Vector2(89, 83), PLATE | TOOLED, 42, 12, 10, 7)
	blossom(Vector3(81, 1081, 21), 29.0)


func _hand() -> void:
	band(883, 34, 9, IRON | CORDED, 24, 4, 9)
	panel(Vector2(86, 91), 10, 9, PLATE | TOOLED, func(u: float, v: float) -> Vector3:
		var x := u * 2.0 - 1.0
		return Vector3(58.0 + x * (44.0 - 12.0 * v), 793.0 + v * 78.0 + x * x * 10.0, 8.0)
	, 8)
	blossom(Vector3(58, 838, 10), 22.0)


func _thigh() -> void:
	# Sash ties emerge between the panels. Turn the front and rear
	# corners out slightly so the skirt parts when the player lunges.
	for x in [9.0, 108.0, 197.0]:
		patch(Vector3(x, 947, 11), Vector2(42, 95), IRON | CORDED, 10, 8, 5, 8)
	for j in 2:
		var x := 15.0 + 182.0 * j
		var h := 658.0 + 32.0 * j
		var pitch := 54.0 - j * 6.0
		for i in 5:
			var metal := PLATE | CORDED if i != 0 else IRON | ETCHED
			panel(Vector2(176, 79), 16, 7, metal, func(u: float, v: float) -> Vector3:
				var t := 2.0 * u - 1.0
				var a := x + t * (88.0 - 2.7 * i)
				var y := h + i * pitch + v * 76.0 + 16.0 * pow(t, 4.0)
				return Vector3(a, y, 35.0 - 2.0 * i - 12.0 * v - t * t * 7.0)
			, 11)
			for s: int in [-1, 1]:
				stud(Vector3(x + s * (73 - 2 * i), h + 18 + i * pitch, 29.0 - 2.0 * i), 4.4, EDGE)
		patch(Vector3(x, h + 4 * pitch + 57, 21), Vector2(167, 27), IRON | TOOLED, 8, 8, 16, 3)
	band(638, 33, 9, PLATE | CORDED, 32, 4, 9)


func _knee() -> void:
	band(532, 120, 6, FOLD, 32, 10, 9)
	for i in 3:
		panel(Vector2(203, 77), 20, 7, IRON if i == 1 else PLATE | TOOLED,
				func(u: float, v: float) -> Vector3:
					var t := 2.0 * u - 1.0
					var y := 468.0 + i * 41.0 + v * 68.0 + (1 - i) * t * t * 22.0
					return Vector3(t * (111.0 - 13.0 * absf(i - 1)), y, 18.0 - v * 7.0 + i * 2.0)
		, 9)
	ring(Vector3(0, 539, 23), 26, 5, EDGE)
	stud(Vector3(0, 539, 25), 11, BRONZE)


func _shin() -> void:
	band(284, 308, 6, WOOL, 36, 20, 11)
	for j in 7:
		var x := (j - 3) * 34.0
		patch(Vector3(x, 290, 12), Vector2(29, 294.0 - 21.0 * absf(j - 3)), PLATE | TOOLED, 14, 8, 4, 18)
		for s in [-1, 1]:
			stud(Vector3(x, 290 + s * (127.0 - 10.0 * absf(j - 3)), 13), 3.6, EDGE)
	for y in [191.0, 358.0]:
		band(y, 35, 18, IRON | TOOLED, 36, 5, 10)
		band(y, 9, 20, BRONZE, 36, 3, 6)
		blossom(Vector3(36, y, 24), 17.0)
	band(422, 36, 16, IRON | CORDED, 32, 4, 9)
	band(442, 10, 18, EDGE, 32, 3, 6)


func _toe() -> void:
	panel(Vector2(214, 87), 20, 9, IRON | TOOLED, func(u: float, v: float) -> Vector3:
		var t := 2.0 * u - 1.0
		return Vector3(t * (112.0 - 56.0 * v), 32.0 + v * (70.0 - 40.0 * t * t), 8.0)
	, 9)
	for y in [83, 121]:
		band(y, 23, 12, PLATE | CORDED, 44, 3, 8)
	band(143, 13, 14, IRON, 36, 3, 6)
