@tool
extends RefCounted
## Cut rolled-edge panels, straps and hardware on a measured fitting chart.
## Geometry and blend shapes are baked once at import, never in the game.

const Tailor := preload("res://tools/armor/tailor.gd")
# The low nibble selects the substrate in saddlery and armory.
# The other bits describe the work on the surface of that material.
enum { HIDE, OXBLOOD, BARK, TAN, WELT, BRASS, BRONZE, WOOL, FOLD, LINEN, IRON, VELVET,
		PLATE, EDGE, MAIL, GEM }
const SEWN := 16
const TOOLED := 32
const CORDED := 64
const ETCHED := 128

var chart: Tailor
var project: Callable
var _keys: Array
var _vertices: Array[PackedVector3Array] = []
var _bones := PackedInt32Array()
var _weights := PackedFloat32Array()
var _uv := PackedVector2Array()
var _edges := PackedVector2Array()
var _color := PackedColorArray()
var _indices := PackedInt32Array()
var _joins: Array[Vector2i] = []


func use(form: Tailor, surface := Callable()) -> void:
	chart = form
	project = surface if surface.is_valid() else form.at
	if _vertices.is_empty():
		_keys = form.keys
		for i in _keys.size() + 1:
			_vertices.append(PackedVector3Array())
	assert(form.keys == _keys)


func _vertex(p: Vector3, style: int, uv: Vector2, edge: Vector2) -> void:
	var shape: PackedVector3Array = project.call(p)
	_vertices[0].append(shape[0] * 0.001)
	for i in range(1, shape.size()):
		_vertices[i].append((shape[0] + shape[i]) * 0.001)
	_bones.append_array(chart.binds)
	for j in 4:
		_weights.append(chart.weights[j])
	_color.append(Color(1.0, 1.0, 1.0, style / 255.0))
	_uv.append(uv)
	_edges.append(edge)


func _quad(a: int, b: int, c: int, d: int) -> void:
	if chart.side < 0:
		_indices.append_array(PackedInt32Array([a, c, b, b, c, d]))
	else:
		_indices.append_array(PackedInt32Array([a, b, c, b, d, c]))


## Make a curved patch. The cut maps [0,1]² onto a signed distance around
## the form, a height, and an offset above it. Size is the UV scale in mm.
func panel(size: Vector2, cols: int, rows: int, style: int, cut: Callable,
		thickness := 4.0, wrap := false) -> void:
	var start := _uv.size()
	var rim := int(thickness > 0.0)
	var ends := 0 if wrap else rim
	var stride := cols + 1 + 2 * ends
	for j in range(-rim, rows + 1 + rim):
		var v := clampf(float(j) / rows, 0.0, 1.0)
		var dy := minf(v, 1.0 - v) * size.y
		var row := _uv.size()
		for i in range(-ends, cols + 1 + ends):
			var u := clampf(float(i) / cols, 0.0, 1.0)
			var dx := 500.0 if wrap else minf(u, 1.0 - u) * size.x
			var edge := Vector2(dx, dy)
			var p: Vector3 = cut.call(u, v)
			if i < 0 or i > cols or j < 0 or j > rows:
				p.z -= thickness
				edge = Vector2(-thickness, -thickness)
			elif minf(dx, dy) < 0.01:
				p.z -= minf(1.5, 0.24 * thickness)
			var k := _uv.size()
			_vertex(p, style, Vector2(u, v) * size, edge)
			if i > -ends and j > -rim:
				_quad(k - stride - 1, k - stride, k - 1, k)
		if wrap:
			_joins.append(Vector2i(row, row + cols))
	assert(_uv.size() == start + stride * (rows + 1 + 2 * rim))


func patch(center: Vector3, size: Vector2, style: int, bevel := 0.0,
		thick := 4.0, cols := 6, rows := 4) -> void:
	panel(size, cols, rows, style, func(u: float, v: float) -> Vector3:
		var x := u - 0.5
		var y := v - 0.5
		var corner := bevel * maxf(0.0, 2.0 * (absf(x) + absf(y)) - 1.7) / 0.3
		return center + Vector3(x * (size.x - corner), y * (size.y - corner), 0.0)
	, thick)


func band(y: float, height: float, depth: float, style: int,
		cols := 28, rows := 3, thick := 5.0) -> void:
	panel(Vector2(chart.width, height), cols, rows, style, func(u: float, v: float) -> Vector3:
		return Vector3((u - 0.5) * chart.width, y + height * (v - 0.5), depth)
	, thick, true)


func line(a: Vector3, b: Vector3, breadth: float, style: int,
		steps := 6, thick := 3.0, cols := 2) -> void:
	var path := Vector2(b.x - a.x, b.y - a.y)
	var axis := path.orthogonal().normalized() * breadth
	panel(Vector2(breadth, path.length()), cols, steps, style, func(u: float, v: float) -> Vector3:
		return a.lerp(b, v) + Vector3(axis.x, axis.y, 0) * (u - 0.5)
	, thick)


## Low domed rivet with a dark counterbore and a raised brass head.
func stud(at: Vector3, r := 4.5, metal := BRASS, count := 8) -> void:
	var start := _uv.size()
	for j in 3:
		var ring := [1.14, 0.88, 0.54][j] * r as float
		var h := [-0.40, 0.30, 0.67][j] * r as float
		for i in count:
			var a := TAU * float(i) / count
			var uv := Vector2(cos(a), sin(a)) * ring
			_vertex(at + Vector3(uv.x, uv.y, h), metal, uv,
					Vector2(-3 if j == 0 else 10, 10))
			if j > 0:
				var k := start + (j - 1) * count
				var next := (i + 1) % count
				_quad(k + i, k + next, k + i + count, k + next + count)
	var tip := _uv.size()
	_vertex(at + Vector3(0, 0, 0.75 * r), metal, Vector2.ZERO, Vector2(10, 10))
	for i in count:
		var a := tip - count + i
		var b := tip - count + (i + 1) % count
		_indices.append_array(PackedInt32Array([a, b, tip] if chart.side > 0 else [b, a, tip]))


func buckle(at: Vector3, size: Vector2, gauge: float, vertical := false, metal := BRASS) -> void:
	var w := size.x * 0.5
	var h := size.y * 0.5
	for s in [-1, 1]:
		line(at + Vector3(-w, s * h, 0), at + Vector3(w, s * h, 0), gauge, metal, 5, gauge)
		line(at + Vector3(s * w, -h, 0), at + Vector3(s * w, h, 0), gauge, metal, 5, gauge)
		for t in [-1, 1]:
			stud(at + Vector3(s * w, t * h, 0), gauge * 0.56, metal, 6)
	var pin := Vector3(0.0, h, 0.0) if vertical else Vector3(w, 0.0, 0.0)
	line(at + Vector3(0, 0, -2), at + pin * 1.18 + Vector3(0, 0, 2), gauge * 0.65, metal, 3)


func _surface(points: PackedVector3Array) -> Array:
	var normals := PackedVector3Array()
	normals.resize(points.size())
	for i in range(0, _indices.size(), 3):
		var a := _indices[i]
		var b := _indices[i + 1]
		var c := _indices[i + 2]
		var n := (points[c] - points[a]).cross(points[b] - points[a])
		normals[a] += n
		normals[b] += n
		normals[c] += n
	for join in _joins:
		normals[join.x] += normals[join.y]
		normals[join.y] = normals[join.x]
	for i in normals.size():
		normals[i] = normals[i].normalized() if normals[i] != Vector3.ZERO else Vector3.UP
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	return arrays


func bake(rig: Skeleton3D, slot: String) -> void:
	var mesh := ArrayMesh.new()
	mesh.resource_name = slot
	mesh.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	var arrays := _surface(_vertices[0])
	arrays[Mesh.ARRAY_COLOR] = _color
	arrays[Mesh.ARRAY_BONES] = _bones
	arrays[Mesh.ARRAY_WEIGHTS] = _weights
	arrays[Mesh.ARRAY_TEX_UV] = _uv
	arrays[Mesh.ARRAY_TEX_UV2] = _edges
	arrays[Mesh.ARRAY_INDEX] = _indices
	var shapes: Array[Array] = []
	for i in _keys.size():
		mesh.add_blend_shape(_keys[i])
		shapes.append(_surface(_vertices[i + 1]))
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, shapes)
	var material := StandardMaterial3D.new()
	material.resource_name = "Saddlery"
	mesh.surface_set_material(0, material)
	var source: MeshInstance3D = rig.get_node("Shirt")
	var part := rig.get_node_or_null(slot) as MeshInstance3D
	if part == null:
		part = MeshInstance3D.new()
		part.name = slot
		rig.add_child(part)
		part.owner = source.owner
	part.mesh = mesh
	part.skin = source.skin
	part.skeleton = source.skeleton
	part.visible = false


## A raised bezel. An open centre leaves the lower metal or cloth visible.
func ring(at: Vector3, radius: float, gauge: float, metal: int, count := 20, lift := 2.0) -> void:
	panel(Vector2(TAU * radius, gauge), count, 3, metal, func(u: float, v: float) -> Vector3:
		var r := radius - v * gauge
		return at + Vector3(r * cos(TAU * u), r * sin(TAU * u), lift * sin(PI * v))
	, 4, true)


func diamond(at: Vector3, size: Vector2, style: int, peak := 3.0, thickness := 5.0) -> void:
	panel(size, 6, 8, style, func(u: float, v: float) -> Vector3:
		var t := 2 * u - 1
		var k := 2 * v - 1
		return at + Vector3(t * (0.50 - 0.483 * absf(k)) * size.x, k * size.y * 0.5,
				peak * (1.0 - absf(t)) * (1.0 - absf(k)))
	, thickness)


## A stamped eight-pointed compass or sun. Triangular spokes with a
## light-catching central arris, sitting under a raised jewel setting.
func compass(at: Vector3, radius: float, rays := 8, style := EDGE) -> void:
	for i in rays:
		var axis := Vector2.from_angle(i * TAU / rays)
		var across := axis.orthogonal()
		var span := 1.0 if i % 2 == 0 else 0.73
		panel(Vector2(15, radius), 2, 4, style, func(u: float, v: float) -> Vector3:
			var width := lerpf(0.98 * PI / rays, 0.009, v) * (2 * u - 1)
			var p := (axis * lerpf(0.24, span, v) + across * width) * radius
			return at + Vector3(p.x, p.y, 3.5 * (1.0 - absf(2 * u - 1)) + (1.0 - v))
		, 3)
	ring(at + Vector3(0, 0, 5), radius * 0.345, radius * 0.187, style)
	stud(at + Vector3(0, 0, 5), radius * 0.19, GEM, 12)


## A row of pressed scales with a pointed lip and a raised central rib.
## Neighbouring rows overlap with a half-pitch offset.
func scales(at: Vector3, count: int, pitch: Vector2, style := PLATE) -> void:
	for i in count:
		var center := at + Vector3((i - 0.5 * (count - 1)) * pitch.x, 0, 0)
		panel(pitch, 6, 4, style | CORDED, func(u: float, v: float) -> Vector3:
			var t := 2.0 * u - 1.0
			var edge := absf(t) * (0.13 + 0.24 * t * t)
			var y := lerpf(edge, 1, v)
			var x := t * (0.515 - 0.054 * pow(1 - v, 4))
			var rib := 1.0 - absf(t)
			var crown := (1.0 - v) * 0.142 + 0.064 * rib + 0.044 * pow(rib, 6)
			return center + Vector3(pitch.x * x, y * pitch.y, crown * pitch.x)
		, 4.5)


## A five-petal family crest cut against a black lacquer roundel.
func blossom(at: Vector3, radius: float) -> void:
	ring(at, radius, radius, IRON, 24)
	ring(at + Vector3(0, 0, 3), radius, radius * 0.081, EDGE, 24)
	for i in 5:
		var axis := Vector2.from_angle(PI * 0.5 + i * TAU / 5.0)
		panel(Vector2(radius * 0.54, radius * 0.52), 4, 6, EDGE, func(u: float, v: float) -> Vector3:
			var width := 0.49 * sin(PI * pow(v, 1.27)) + 0.035
			var x := 2.0 * u - 1.0
			var tip := 0.79 - 0.081 * pow(1.0 - absf(x), 4.0)
			var pos := axis * lerpf(0.12, tip, v) + axis.orthogonal() * (width * x * 0.58)
			return at + Vector3(pos.x * radius, pos.y * radius, 5.0 + 1.6 * (1.0 - absf(x)))
		, 4)
	stud(at + Vector3(0, 0, 5), radius * 0.116, EDGE, 10)
