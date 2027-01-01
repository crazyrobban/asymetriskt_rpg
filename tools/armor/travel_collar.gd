@tool
extends "res://tools/armor/pattern.gd"
## With no cuirass to carry the cloak, a separate short cape lies over the
## shoulders. Keep its opening, pin and folds in the same moving chart.

# Height, half width, depth in front, depth behind, in millimetres.
const COURSE := [
	Vector4(1353, 294, 196, 205), Vector4(1382, 287, 188, 195),
	Vector4(1413, 277, 173, 180), Vector4(1440, 269, 154, 164),
	Vector4(1467, 255, 135, 148), Vector4(1490, 232, 118, 135),
	Vector4(1510, 197, 99, 123), Vector4(1525, 151, 87, 115),
	Vector4(1538, 112, 82, 110), Vector4(1556, 96, 75, 102),
	Vector4(1564, 76, 62, 86),
]


func cut(rig: Skeleton3D) -> void:
	var coat: MeshInstance3D = rig.get_node("Shirt")
	var form := Tailor.new(coat.skin, ["Fit", "Fat", "Female", "Soft", "Breast_Size",
			"Lift_Left", "Overhead_Left", "Lift_Right", "Overhead_Right"], ["Torso"])
	use(form, _drape)
	form.weights = Vector4(1, 0, 0, 0)
	close_up = true
	panel(Vector2(1190, 314), 96, 20, WOOL, func(u: float, v: float) -> Vector3:
		return Vector3(_angle(u, v), v, 0)
	, 7)
	# Doubled hem and two turned edges along the open front.
	panel(Vector2(1440, 21), 96, 3, FOLD | SEWN, func(u: float, v: float) -> Vector3:
		var t := v * 0.065
		return Vector3(_angle(u, t), t, 3 + 2 * sin(v * PI))
	, 5)
	for s in [-1, 1]:
		panel(Vector2(17, 253), 3, 16, BARK | SEWN, func(u: float, v: float) -> Vector3:
			var t := 0.8 * v
			var edge := (u if s > 0 else 1.0 - u) * 0.048
			return Vector3(s * (_angle(0, t) + edge), t, 6 + sin(u * PI))
		, 8)
	# Fold the neck back on itself, with deeper gathers at the nape.
	for i in 2:
		panel(Vector2(755, 49), 80, 5, WOOL | SEWN, func(u: float, v: float) -> Vector3:
			var a := u * TAU
			var t := 0.58 + 0.16 * i + 0.23 * v - 0.075 * cos(a) + 0.018 * sin(7 * a)
			return Vector3(a, minf(1, t), 6 + 4 * i + 7 * sin(v * PI))
		, 10, true)
	use(form, _fasten)
	for s in [-1, 1]:
		line(Vector3(18 * s, 0, 10), Vector3(80 * s, 18, 8), 29, HIDE | SEWN, 10)
		stud(Vector3(68 * s, 13, 11), 4, BRONZE)
		patch(Vector3(29 * s, 3, 14), Vector2(17, 35), BARK | SEWN, 7, 9, 4, 6)
	var pin := Vector3(0, 0, 16)
	ring(pin, 24, 5, BRONZE, 28)
	line(pin + Vector3(-16, 11, 5), pin + Vector3(26, -19, 3), 4.5, BRONZE, 6)
	stud(pin + Vector3(-16, 11, 4), 4.5, BRONZE)


func _angle(u: float, t: float) -> float:
	var gap := 0.094 * (1.0 - smoothstep(0.0, 0.35, t)) + 0.003
	return lerpf(gap, TAU - gap, u)


func _fasten(p: Vector3) -> PackedVector3Array:
	var t := 0.328 + p.y / 308.0
	var a := signf(p.x) * pow(absf(p.x) / (264.0 - p.y * 0.48), 1.27)
	return _drape(Vector3(a, t, p.z))


func _drape(p: Vector3) -> PackedVector3Array:
	var f := p.y * (COURSE.size() - 1)
	var i := mini(floori(f), COURSE.size() - 2)
	var row: Vector4 = COURSE[i].cubic_interpolate(COURSE[i + 1], COURSE[maxi(0, i - 1)],
			COURSE[mini(i + 2, COURSE.size() - 1)], f - i)
	var a := p.x
	var u := sin(a)
	var v := cos(a)
	var front := smoothstep(0.05, 0.87, v)
	var hem := smoothstep(0.24, 1.0, absf(u))
	var w := smoothstep(111, 260, row.y)
	var power := 1.0 - 0.212 * w
	var side := smoothstep(1370, 1486, row.x) * (1 - smoothstep(1487, 1545, row.x))
	var fall := 1.0 - smoothstep(0.03, 0.78, p.y)
	var folds := 4 * sin(15 * a + p.y * 2.8) + 2.6 * cos(24 * a - p.y * 3.2)
	var depth := (1.28 * folds * fall + 4 * cos(9 * a + p.y)) * smoothstep(0.04, 0.57, absf(u))
	var rise := smoothstep(0.28, 0.86, p.y) * 0.95
	depth += p.z * cos(rise)
	var pos := Vector3(
			row.y * signf(u) * pow(absf(u), power) + u * depth,
			row.x + (62.0 - 59.0 * p.y) * hem + 12 * (1.0 - front) * w + p.z * sin(rise),
			-(row.z if v > 0 else row.w) * signf(v) * pow(absf(v), power) - v * depth)
	pos.y += (4 * cos(5 * a) + 3 * sin(3 * a)) * fall
	var shapes := PackedVector3Array([pos,
			Vector3((34*w + 12*side)*u, 8*side, -(26*w + 5*side)*v),
			Vector3((40*w + 4*side)*u, 6*side, -17*w*v),
			Vector3((-19*w - 14*side)*u, -17*hem*w, 12*front*w*v),
			Vector3(-19*w*u, -5*side, 16*w*v),
			Vector3(0, 0, -19*front*w*v*(1 - smoothstep(1380, 1487, row.x)))])
	# Shapes are driven from the solved shoulder angles. Roll the arm
	# openings forwards with the humerus, leaving the pin and rear seam put.
	for s in [-1, 1]:
		# Distribute lift by angle along the arc. A linear falloff in
		# height folds the cloth back through itself at high guard.
		var arc := atan2(pos.y - 1433, 22 - pos.z)
		var move := clampf((1.46 - arc) / 1.97, 0, 1)
		move *= smoothstep(57, 212, pos.x * s) * smoothstep(-94, 40, -pos.z)
		var raised := _roll(pos, move * 1.01)
		shapes.append(raised)
		shapes.append(_roll(pos, move * 1.52) - raised)
	return shapes


func _roll(pos: Vector3, angle: float) -> Vector3:
	var d := Vector2(22 - pos.z, pos.y - 1433)
	var push := d.rotated(angle) - d
	return Vector3(-0.013 * pos.x * angle, push.y, -push.x)
