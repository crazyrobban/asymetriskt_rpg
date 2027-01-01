extends "res://player/armor/finish.gd"
## Build one rigid fitting at a time in millimetres. Generated vertices
## have the same edges, grain and material flags as the imported clothes.

const MM := Vector3(.001, .001, .001)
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


static func _flat(n: float) -> float:
	return signf(n) * pow(absf(n), .48)
