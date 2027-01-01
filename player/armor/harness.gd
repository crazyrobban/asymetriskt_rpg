extends "res://player/armor/finish.gd"
## Stiff saddlery. Cut in millimetres like the fitted clothes. Each complete
## fitting, including its fasteners, uses one shared mesh and one material.

const Gear := preload("res://inventory/gear.gd")
const MM := Vector3(.001, .001, .001)
const LENGTH := 245.0
const WIDTH := 47.0
var _tool := SurfaceTool.new()
var _units := MM
var _phase := 0.0
var _count := 0


func _init() -> void:
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)


func _finish() -> ArrayMesh:
	_tool.set_material(for_family(Dyes.PLAIN))
	_tool.generate_normals()
	return _tool.commit()


# A grid of vertices, with distance to the nearest sewn border in UV2.
func _panel(cols: int, rows: int, size: Vector2, style: int, shape: Callable, round_band := false) -> void:
	_phase = fposmod(_phase + .618034, 1.0)
	_tool.set_color(Color(1.0, .55, _phase, style / 255.0))
	for j in rows + 1:
		var v := float(j) / rows
		for i in cols + 1:
			var u := float(i) / cols
			var edge := minf(u, 1.0 - u)
			if round_band:
				# Carry the seam down the two narrow sides of the scabbard.
				edge = absf(edge - .25) if style & SEWN else 1.0
			_tool.set_uv(Vector2(u, v) * size)
			_tool.set_uv2(Vector2(edge, minf(v, 1.0 - v)) * size)
			var point: Vector3 = shape.call(u, v)
			_tool.add_vertex(point * _units)
			if i and j:
				var n := _count
				var first := n - cols - 2
				for index in [first, n - 1, first + 1, first + 1, n - 1, n]:
					_tool.add_index(index)
			_count += 1


# Each station gives the width radius, axial position and depth radius.
func _tube(stations: Array, style: int, transform := Transform3D.IDENTITY, sides := 24) -> void:
	var last := stations.size() - 1
	var start: Vector3 = stations[0]
	var size := Vector2(PI * (start.x + start.z), maxf(5, absf(stations[last].y - start.y)))
	_panel(sides, last, size, style, func(u: float, v: float) -> Vector3:
		var r: Vector3 = stations[roundi(last * v)]
		return transform * Vector3(r.x * sin(TAU * u), r.y, r.z * cos(TAU * u))
	, true)


func _rim(y: float, half: float, x: float, z: float, style: int) -> void:
	var lo := y - half
	var hi := y + half
	_tube([Vector3(x - 4, lo, z - 4), Vector3(x - .8, lo, z - .8), Vector3(x, lo + 1.5, z),
			Vector3(x, hi - 1.5, z), Vector3(x - .8, hi, z - .8), Vector3(x - 4, hi, z - 4)], style)


func _rivet(p: Vector3, radius := 3.8, style := BRONZE) -> void:
	var ring := Transform3D(Basis(Vector3.RIGHT, PI / 2.0), p)
	_tube([Vector3(radius, -1.5, radius), Vector3(radius, .8, radius),
			Vector3(radius * .77, 2.1, radius * .77), Vector3(.1, 2.6, .1)], style, ring, 10)


# Form the belt hanger from a folded strip. Its upper loop passes inboard
# of the hip. The outer end curves down over the leather retaining band.
func _hanger(radius: float) -> void:
	var start := Vector3(-104, 131, -137)
	var first := Vector3(-99, 127, -24)
	var second := Vector3(-86, 148, 14)
	var end := Vector3(-radius * .55, 220, 0)
	_panel(24, 20, Vector2(110, 178), HIDE | SEWN, func(u: float, v: float) -> Vector3:
		var p := start.bezier_interpolate(first, second, end, v)
		var axis := start.bezier_derivative(first, second, end, v).normalized()
		var across := Vector3(-.77, .64, .0)
		var out := across.cross(axis).normalized()
		var w := 23 - 3.5 * sin(PI * v)
		return p + across * w * _flat(sin(u * TAU)) + out * 5.2 * _flat(cos(u * TAU))
	, true)


static func _flat(n: float) -> float:
	return signf(n) * pow(absf(n), .48)


func carrier(id: int) -> ArrayMesh:
	if id & (Gear.HEAVY | Gear.ITEMS.Staff):
		# Hand wrap under the stowed grip.
		_tube([Vector3(31, -82, 31), Vector3(36, -79, 36), Vector3(37, -67, 37),
				Vector3(34, 65, 34), Vector3(34, 78, 34), Vector3(31, 82, 31)], BARK | SEWN)
		_rim(-74, 5, 38, 38, BRONZE)
		_rim(74, 5, 36, 36, OXBLOOD)
	elif id in [Gear.ITEMS.Mace, Gear.ITEMS.Axe]:
		# A short leather frog leaves the head of the weapon exposed.
		_hanger(43)
		_tube([Vector3(39, 183, 39), Vector3(45, 181, 45), Vector3(46, 186, 46),
				Vector3(41, 254, 41), Vector3(40, 260, 40), Vector3(34, 260, 34)], BARK | SEWN)
		_rim(185, 5, 47, 47, BRONZE)
		_rim(256, 5, 43, 43, HIDE)
		for y in [203, 238]:
			_rivet(Vector3(0, y, 46 - (y - 186) * .075))
	else:
		_scabbard(id == Gear.ITEMS.Dagger)
	return _finish()


func _scabbard(short: bool) -> void:
	var length := 520.0 if short else 990.0
	var lip := 176 if short else 144
	var shoulder := length - (108 if short else 169)
	_hanger(25)
	# Recess the open mouth so the leather doesn't read as a solid plug
	# when the weapon is drawn. A rolled chape protects the tip.
	_tube([Vector3(.1, lip + 45, .1), Vector3(42, lip + 35, 18),
			Vector3(47, lip, 22)], WELT)
	_tube([Vector3(53, lip, 26), Vector3(52, lip + 12, 25), Vector3(48, 225, 22),
			Vector3(46, 263, 21), Vector3(32, shoulder, 15), Vector3(23, length - 56, 13),
			Vector3(12, length - 7, 9)], HIDE | SEWN)
	_rim(lip + 6, 8, 55, 28, BRONZE)
	_rim(lip + 18, 3, 53, 26, IRON)
	_rim(220, 18, 51, 25, BARK | TOOLED)
	_rim(250, 6, 49, 23, BARK)
	for x in [-16, 16]:
		_rivet(Vector3(x, 220, 23.6))
	_tube([Vector3(23, length - 59, 12), Vector3(26, length - 58, 15.5),
			Vector3(23, length - 42, 14), Vector3(14, length - 7, 11),
			Vector3(9, length, 8), Vector3(.1, length + 3, .1)], BRONZE)
	_rim(length - 50, 2.8, 26, 16, IRON)
	_rivet(Vector3(0, length - 36, 13), 3.1)


# The mounts scale the back straps along Y and the keeper across X/Z.
# Work in their nominal sizes to keep the stitches and wear to scale.
func shoulder_strap() -> ArrayMesh:
	_units.y = 1.0 / LENGTH
	_panel(24, 24, Vector2(77, LENGTH), HIDE | SEWN, func(u: float, v: float) -> Vector3:
		var x := _flat(sin(TAU * u)) * (16.5 - 1.8 * cos(TAU * v))
		return Vector3(x, v * LENGTH, 4.4 * _flat(cos(TAU * u)) + _arch(v * LENGTH))
	, true)
	# Thicken the shoulder end under a broad retaining stud.
	_tube([Vector3(1, -6, 1), Vector3(15, -2, 10), Vector3(18, 8, 11),
			Vector3(18, 17, 8), Vector3(17, 27, 5), Vector3(13, 30, 4)],
			BARK, Transform3D(Basis(Vector3.RIGHT, .31), Vector3(0, 0, -4)))
	_rivet(Vector3(0, 12, 10), 6.0)
	for y in [31, 215, 231]:
		_rivet(Vector3(0, y, _arch(y) + 4))
	# A rounded frame, tongue and three extra holes for adjusting the length.
	_panel(36, 8, Vector2(135, 18), BRONZE, func(u: float, v: float) -> Vector3:
		var radius := 2.7 * sin(v * TAU)
		var x := _flat(cos(u * TAU)) * (20.6 + radius)
		var y := (14.2 + radius) * _flat(sin(u * TAU)) + 79
		return Vector3(x, y, _arch(y) + 6 + 2.7 * cos(v * TAU))
	, true)
	_tube([Vector3(2, 63, 2), Vector3(2, 70, 2), Vector3(1.7, 85, 1.7)],
			BRONZE, Transform3D(Basis(Vector3.RIGHT, .19), Vector3(0, 1, 16)), 8)
	for y in [112, 132, 152]:
		_rivet(Vector3(0, y, _arch(y) + 2.5), 2.25, WELT)
	return _finish()


static func _arch(y: float) -> float:
	return 28.0 * sin(PI * y / LENGTH)


func keeper() -> ArrayMesh:
	_units.x = 1.0 / WIDTH
	_units.z = 1.0 / WIDTH
	_tube([Vector3(40, -48, 40), Vector3(45, -49, 45), Vector3(46, -47, 46),
			Vector3(47, -38, 47), Vector3(46, 38, 46), Vector3(46, 47, 46),
			Vector3(45, 49, 45), Vector3(40, 48, 40)], BARK | SEWN)
	for side in [-1, 1]:
		_rim(side * 40, 4, 48, 48, BRONZE)
	_panel(9, 8, Vector2(38, 75), HIDE | SEWN, func(u: float, v: float) -> Vector3:
		var angle := .78 * (u - .5)
		var r := 46.0 + 2.6 * sin(PI * u)
		return Vector3(r * sin(angle), 75 * (v - .5), r * cos(angle))
	)
	for y in [-22, 22]:
		_rivet(Vector3(0, y, 48), 4.25)
	return _finish()
