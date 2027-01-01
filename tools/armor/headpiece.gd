@tool
extends "res://tools/armor/pattern.gd"
## Fitted skullcap and an alternative open-faced travel hood. Both share
## the avatar's tucked coiffure. Leave the brows, eyes and beard free.

var _brow: Array[Vector3] = []
var _ears: Array[Vector3] = []


func _measure(rig: Skeleton3D) -> Tailor:
	# Keep the full contour around the eyes and rolled rim in portraits.
	close_up = true
	var face: MeshInstance3D = rig.get_node("Face")
	var model: ArrayMesh = face.mesh
	var base: PackedVector3Array = model.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var targets := model.surface_get_blend_shape_arrays(0)
	var female: PackedVector3Array = targets[face.find_blend_shape_by_name("Female")][Mesh.ARRAY_VERTEX]
	for profile in [base, female]:
		var brow := Vector3.ZERO
		var ear := Vector3.ZERO
		for i in base.size():
			var p: Vector3 = profile[i] * 1000.0
			var extent := Vector3(absf(p.x), -p.z, p.z)
			if absf(base[i].y - 1.715) < 0.009:
				brow = brow.max(extent)
			if absf(base[i].y - 1.66) < 0.027:
				ear = ear.max(extent)
		_brow.append(brow)
		_ears.append(ear)
	var form := Tailor.new(face.skin, ["Female", "Ears"], ["Head", "Torso"])
	form.radius = 98.0
	form.width = TAU * form.radius
	return form


func _skull(p: Vector3, female: int) -> Vector3:
	var a := p.x / chart.radius
	var t := clampf((p.y - 1718.0) / 112.0, 0.0, PI * 0.5)
	var rim := 1.0 - smoothstep(1662, 1718, p.y)
	var jaw := 1.0 - smoothstep(1573, 1666, p.y)
	var front := pow(maxf(0, cos(a)), 4.0)
	var size := _brow[female]
	var f := size.y + 10.0 - rim * 14.0
	var b := size.z + 11.0 - rim * (11.0 + 14.0 * jaw)
	var r := lerpf(size.x + 12.0, _ears[female].x + 3.5, rim) - 25.0 * jaw
	var z := (b - f) * 0.5 - 13.0 * jaw
	var c := cos(t)
	var h := minf(p.y, 1718.0) + (110.0 + p.z) * sin(t)
	h += (12.0 * front - 6.0) * (1.0 - smoothstep(1710, 1810, p.y))
	return Vector3(sin(a) * (r + p.z) * c, h, z - cos(a) * (0.5 * (b + f) + p.z) * c)


func _helmet(p: Vector3) -> PackedVector3Array:
	var base := _skull(p, 0)
	var ears := 1.0 - smoothstep(8.0, 44.0, absf(p.y - 1665.0))
	chart.weights = Vector4(1, 0, 0, 0)
	return PackedVector3Array([base, _skull(p, 1) - base,
			Vector3(sin(p.x / chart.radius) * 7 * ears, 0, 0)])


func helm(rig: Skeleton3D) -> void:
	use(_measure(rig), _helmet)
	var w := chart.width
	panel(Vector2(w, 184), 64, 18, HIDE, func(u: float, v: float) -> Vector3:
		return Vector3((u - 0.5) * w, 1709.0 + 185.0 * v, 0.0)
	, 8, true)
	# Four raised seams and two broad reinforcing bands meet at the crown.
	for i in 8:
		var x := i * w / 8.0
		var broad := i % 2 == 0
		var width := 22 if broad else 7
		panel(Vector2(width, 152), 4 if broad else 2, 14,
				(OXBLOOD | SEWN) if broad else BARK, func(u: float, v: float) -> Vector3:
					return Vector3(x + width * (u - 0.5) * (1.0 + v * v), 1721 + v * 167, 4)
		, 5)
		if broad:
			stud(Vector3(x, 1756, 4), 3.7, BRONZE)
	band(1881, 25, 6, BARK, 32, 4, 8)
	band(1720, 35, 6, BARK | SEWN, 56, 6, 10)
	band(1702, 7, 9, OXBLOOD, 56, 2, 6)
	for i in 12:
		stud(Vector3((i + .5) * w / 12.0, 1719, 7), 3.5, BRONZE)
	# Roll the front edge over the brow to shed water.
	panel(Vector2(214, 27), 32, 6, HIDE | SEWN, func(u: float, v: float) -> Vector3:
		var t := u * 2.0 - 1
		var brow := (1.0 - t * t) * (1.0 - v)
		return Vector3(107 * t, 1696 + 23 * v + 6 * brow, 8.0 + 20 * brow)
	, 7)
	# Neck skirt, open from temple to temple.
	panel(Vector2(420, 104), 42, 9, BARK | SEWN, func(u: float, v: float) -> Vector3:
		var t := u * 2.0 - 1.0
		return Vector3(w * 0.5 + t * 199, 1600 + 25 * t * t + v * (117 - 25 * t * t), 0)
	, 9)
	for s: int in [-1, 1]:
		var x := s * 142
		panel(Vector2(106, 128), 14, 11, HIDE | SEWN, func(u: float, v: float) -> Vector3:
			var t := 2.0 * u - 1.0
			var arc := 38 * t * t + 19 * t * s
			var a := x + (v - 1.0) * 24.0 * s + t * lerpf(44.0, 59.0, v)
			return Vector3(a, 1575 + arc + (133 - arc) * v, 6.0)
		, 9)
		line(Vector3(108 * s, 1595, 10), Vector3(150 * s, 1705, 10), 21, BARK | SEWN, 12, 6, 4)
		stud(Vector3(114 * s, 1612, 12), 4.8)
		stud(Vector3(143 * s, 1684, 11), 7.7, BRONZE, 12)
		stud(Vector3(143 * s, 1684, 14), 3.7, IRON)

# cross-section: height, half-width, front, back and half the face opening.
# Arc length is eased separately from height so the peak projects forward.
const LOFT := [
	[1440, 161, 133, 134, 0], [1470, 155, 128, 132, 0],
	[1500, 143, 119, 131, 0], [1532, 126, 112, 121, 0],
	[1550, 117, 121, 119, 8], [1575, 116, 121, 119, 53],
	[1610, 117, 111, 117, 78], [1650, 116, 117, 119, 86],
	[1690, 111, 136, 124, 81], [1721, 105, 154, 127, 67],
	[1737, 102, 162, 128, 41], [1750, 99, 167, 128, 0],
	[1761, 97, 149, 128, 0], [1780, 93, 121, 128, 0],
	[1802, 85, 94, 123, 0], [1824, 69, 61, 112, 0],
	[1840, 51, 23, 95, 0], [1849, 33, -7, 84, 0],
	[1855, 18, -31, 74, 0], [1858, 0, -53, 53, 0],
]


func _hood(p: Vector3) -> PackedVector3Array:
	return hood_panel(p, LOFT)


func hood_panel(p: Vector3, sections: Array) -> PackedVector3Array:
	var i := 1
	while i < sections.size() - 1 and p.y > sections[i][0]:
		i += 1
	var a: Array = sections[i - 1]
	var b: Array = sections[i]
	var t := inverse_lerp(a[0], b[0], p.y)
	var x := lerpf(a[1], b[1], t)
	var f := lerpf(a[2], b[2], t)
	var back := lerpf(a[3], b[3], t)
	var opening := lerpf(a[4], b[4], t)
	var gap := asin(opening / maxf(1, x))
	var angle := PI + p.x / 340.0 * (PI - gap)
	var through := (cos(gap) - cos(angle)) / (1.0 + cos(gap))
	var side := sin(angle)
	var nape := smoothstep(0.1, 0.9, through)
	var shoulder := 1.0 - smoothstep(1410, 1585, p.y)
	var sweep := 0.009 * (p.y - 1640)
	var drape := 0.85 + 0.24 * sin(3.0 * angle)
	var flare := 1.0 - smoothstep(1680, 1840, p.y)
	var folds := 5.7 * sin(8 * angle + 1.9 * sweep) + 3.5 * cos(13 * angle - sweep)
	folds += 3.8 * cos(5 * angle + 1.7 * sweep)
	var inset := p.z + folds * flare * drape
	var scale := minf(1.0, x / 42.0)
	var y := p.y + shoulder * (94 * absf(side) - 17 * (1.0 - nape))
	y += 4.0 * sin(4 * angle + sweep) * flare
	var z := lerpf(-f, back, through) - cos(angle) * inset * scale
	var pos := Vector3(side * (x + inset * scale), y, z)
	var head := smoothstep(1490, 1650, p.y)
	chart.weights = Vector4(head, 1 - head, 0, 0)
	var crown := Vector3((_brow[1].x - _brow[0].x) * side, 0,
			lerpf(_brow[0].y - _brow[1].y, _brow[1].z - _brow[0].z, through))
	var lower := Vector3(-12 * side, -6.0 * absf(side), 11 * (1.0 - nape))
	return PackedVector3Array([pos, lower.lerp(crown, head), Vector3.ZERO])


func hood(rig: Skeleton3D) -> void:
	use(_measure(rig), _hood)
	panel(Vector2(680, 418), 52, 62, WOOL, func(u: float, v: float) -> Vector3:
		return Vector3(680 * (u - 0.5), 1440 + 418 * v, 0.0)
	, 7)
	for s: int in [-1, 1]:
		# The contrasting facing turns back into the opening.
		panel(Vector2(27, 212), 5, 25, BARK | TOOLED, func(u: float, v: float) -> Vector3:
			var x := 330 * s + 25 * (u - 0.5)
			return Vector3(x, 1547 + 203 * v, 5)
		, 9)
		line(Vector3(329 * s, 1750, 5), Vector3(330 * s, 1848, 2), 21, BARK | SEWN, 19, 6, 4)
		stud(Vector3(s * 329, 1578, 6), 5)
	line(Vector3(0, 1505, 4), Vector3(0, 1848, 2), 22, FOLD | SEWN, 40, 6, 4)
	for j in 3:
		# Cascading folds across the shoulders. Each one has a small roll
		# at its lower edge and bends into the fold above.
		panel(Vector2(680, 57), 52, 7, (FOLD if j == 0 else WOOL) | SEWN,
				func(u: float, v: float) -> Vector3:
					var x := 680.0 * (u - 0.5)
					var a := TAU * u
					var h := 1444.0 + 28.0 * j + v * 49.0
					h += 10 * sin(2 * a + 1.7 * j) - 5 * cos(4 * a + 0.5 * j)
					return Vector3(x, h, 8.0 + 3.0 * j + 14.0 * sin(PI * v))
		, 8, true)
