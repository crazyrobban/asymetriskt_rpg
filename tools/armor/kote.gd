@tool
extends "res://tools/armor/limbs.gd"
## Splints on dark linen, scalloped knee pads and a divided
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
		band(y, 21 if y == 1089 else 18, 12, BARK | SEWN, 36, 4, 8)
	panel(Vector2(102, 62), 12, 7, IRON | CORDED, func(u: float, v: float) -> Vector3:
		var t := u * 2.0 - 1
		return Vector3(76 + t * 51, 1059 + v * (52 - 21 * t * t), 14 + 3 * (1.0 - t * t))
	, 8)
	for s in [-1, 1]:
		stud(Vector3(76 + s * 34, 1074, 16), 3.8, BRONZE)


func _hand() -> void:
	band(883, 34, 9, IRON | CORDED, 24, 4, 9)
	panel(Vector2(86, 91), 10, 9, PLATE | TOOLED, func(u: float, v: float) -> Vector3:
		var x := u * 2.0 - 1.0
		return Vector3(58.0 + x * (44.0 - 12.0 * v), 793.0 + v * 78.0 + x * x * 10.0, 8.0)
	, 8)
	for s in [-1, 1]:
		stud(Vector3(58 + s * 24, 820, 9), 3.7, BRONZE)


func _thigh() -> void:
	# Sash ties emerge between the panels. Turn the front and rear
	# corners out slightly so the skirt parts when the player lunges.
	for x in [9.0, 108.0, 197.0]:
		patch(Vector3(x, 947, 11), Vector2(42, 95), IRON | CORDED, 10, 8, 5, 8)
	for j in 2:
		var x := 22.0 + 168.0 * j
		var h := 680.0 + 19.0 * j
		var pitch := 43.0 - j * 4.0
		for i in 6:
			var metal := PLATE | CORDED if i != 0 else IRON | TOOLED
			panel(Vector2(166, 68), 18, 7, metal, func(u: float, v: float) -> Vector3:
				var t := 2.0 * u - 1.0
				var a := x + t * (84.0 - 2.1 * i)
				var y := h + i * pitch + v * 67.0 + 26.0 * pow(t, 4.0) + 10 * t * t
				return Vector3(a, y, 29.0 - 1.65 * i - 11.0 * v - t * t * 5.0)
			, 11)
			for s: int in [-1, 1]:
				stud(Vector3(x + s * (68 - 2 * i), h + 29 + i * pitch, 24.0 - 1.7 * i), 4.4, EDGE)
		patch(Vector3(x, h + 5 * pitch + 52, 16), Vector2(154, 23), IRON | TOOLED, 8, 8, 16, 3)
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
	for s in [-1, 1]:
		stud(Vector3(82 * s, 537, 18), 4, BRONZE)


func _shin() -> void:
	band(284, 308, 6, WOOL, 36, 20, 11)
	for j in 7:
		var x := (j - 3) * 34.0
		patch(Vector3(x, 290, 12), Vector2(29, 294.0 - 21.0 * absf(j - 3)), PLATE | TOOLED, 14, 8, 4, 18)
		for s in [-1, 1]:
			stud(Vector3(x, 290 + s * (127.0 - 10.0 * absf(j - 3)), 13), 3.6, EDGE)
	for y in [191.0, 358.0]:
		band(y, 26, 15, FOLD | SEWN, 36, 5, 8)
		band(y, 6, 17, BARK, 36, 3, 5)
		buckle(Vector3(141, y, 20), Vector2(31, 26), 4.0, false, BRONZE)
	band(422, 36, 16, IRON | CORDED, 32, 4, 9)
	band(442, 10, 18, BARK, 32, 3, 6)


func _toe() -> void:
	panel(Vector2(214, 87), 20, 9, IRON | TOOLED, func(u: float, v: float) -> Vector3:
		var t := 2.0 * u - 1.0
		return Vector3(t * (112.0 - 56.0 * v), 32.0 + v * (70.0 - 40.0 * t * t), 8.0)
	, 9)
	for y in [83, 121]:
		band(y, 23, 12, PLATE | CORDED, 44, 3, 8)
	band(143, 13, 14, IRON, 36, 3, 6)
