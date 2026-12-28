extends RefCounted
## Flat-shaded, vertex-coloured geometry. Build a mesh per prop type or landmark.
const Layout := preload("res://levels/world/valley_layout.gd")
const RiverProps := preload("res://levels/world/river_props.gdshader")

var _indices := PackedInt32Array()
var _vertices := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _uv := PackedVector2Array()
var _rng := RandomNumberGenerator.new()
var _silhouette := PackedInt32Array()
var keep_at_distance := false
var detail_size := 0.095
var _proxy_start := -1
var _proxy_size: float


func _init() -> void:
	_rng.seed = 681


# Quads share all four corner attributes. Keep hard edges between faces,
# and select distant detail by index so it needs no second vertex buffer.
func triangle(a: Vector3, b: Vector3, c: Vector3, tint: Color) -> void:
	var start := _vertices.size()
	var normal := (b - a).cross(c - a).normalized()
	for v in [a, b, c]:
		_vertices.append(v)
		_normals.append(normal)
		_colors.append(tint)
	_face(PackedInt32Array([start, start + 2, start + 1]))


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color) -> void:
	var start := _vertices.size()
	var normal := (b - d).cross(c - a).normalized()
	for v in [a, b, c, d]:
		_vertices.append(v)
		_normals.append(normal)
		_colors.append(tint)
	_face(PackedInt32Array([start, start + 2, start + 1, start, start + 3, start + 2]))


func _face(indices: PackedInt32Array) -> void:
	_indices.append_array(indices)
	if keep_at_distance:
		_silhouette.append_array(indices)


# Round a cluster such as hanging fruit while preserving the sharp edge
# of the neighbouring branch. All faces here own their corner vertices.
func vertex_count() -> int:
	return _vertices.size()


func round_since(first: int, center: Vector3, weight := 1.0) -> void:
	for i in range(first, _vertices.size()):
		var radial := (_vertices[i] - center).normalized()
		_normals[i] = _normals[i].lerp(radial, weight).normalized()


# Most props only need vertex colours. Leave their UV channel empty.
func map_quad(start: Vector2, end: Vector2) -> void:
	_uv.resize(_vertices.size() - 4)
	_uv.append_array(PackedVector2Array([start, Vector2(end.x, start.y), end, Vector2(start.x, end.y)]))


func box(p: Vector3, size: Vector3, tint: Color, basis := Basis.IDENTITY) -> void:
	var half := size * 0.5
	for axis in 3:
		var u := (axis + 1) % 3
		var v := (axis + 2) % 3
		var a := basis[u] * half[u]
		var b := basis[v] * half[v]
		var h := basis[axis] * half[axis]
		quad(p + h - a - b, p + h + a - b, p + h + a + b, p + h - a + b, tint)
		quad(p - h - a - b, p - h - a + b, p - h + a + b, p - h + a - b, tint)


func beam(a: Vector3, b: Vector3, width: float, tint: Color) -> void:
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.95 else Vector3.UP).normalized()
	box((a + b) * 0.5, Vector3(width, a.distance_to(b), width), tint, Basis(x, y, x.cross(y)))


func crown(p: Vector3, radius: Vector3, tint: Color, pointed := false, sides := 7) -> void:
	# Irregular rings keep foliage, rock and hay silhouettes from repeating.
	var low: Array[Vector3] = []
	var high: Array[Vector3] = []
	var phase := _rng.randf_range(0.0, TAU)
	for i in sides:
		var angle := phase + TAU * i / sides
		var edge := Vector3(cos(angle), 0, sin(angle)) * _rng.randf_range(0.83, 1.13)
		low.append(p + radius * (edge + Vector3.UP * _rng.randf_range(-0.85, -0.45)))
		high.append(p + radius * (edge * (0.4 if pointed else 0.8) + Vector3.UP * _rng.randf_range(0.15, 0.61)))
	var tip := p + Vector3.UP * radius.y
	for i in sides:
		var j := (i + 1) % sides
		var color := tint.darkened(_rng.randf_range(0, 0.13))
		triangle(low[i], low[j], p - Vector3.UP * radius.y, color.darkened(0.24))
		quad(low[j], low[i], high[i], high[j], color)
		triangle(high[j], high[i], tip, color.lightened(0.08))


# Subsequent triangles are a separate outline seen only on the skyline.
func begin_proxy(size := 0.145) -> void:
	_proxy_size = size
	keep_at_distance = false
	_proxy_start = _indices.size()


func mesh(at_waterline := false) -> ArrayMesh:
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = _vertices
	data[Mesh.ARRAY_NORMAL] = _normals
	data[Mesh.ARRAY_COLOR] = _colors
	if not _uv.is_empty():
		_uv.resize(_vertices.size())
		data[Mesh.ARRAY_TEX_UV] = _uv
	var result := ArrayMesh.new()
	var lods := {}
	if not _silhouette.is_empty():
		lods[detail_size] = _silhouette
	if _proxy_start >= 0:
		data[Mesh.ARRAY_INDEX] = _indices.slice(0, _proxy_start)
		lods[_proxy_size] = _indices.slice(_proxy_start)
	else:
		data[Mesh.ARRAY_INDEX] = _indices
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data, [], lods)
	if at_waterline:
		var clipped := ShaderMaterial.new()
		clipped.shader = RiverProps
		clipped.set_shader_parameter("timber", preload("res://assets/world/oak.png"))
		clipped.set_shader_parameter("water_level", Layout.WATER_LEVEL)
		clipped.set_shader_parameter("grain", preload("res://levels/world/weathering.tres"))
		result.surface_set_material(0, clipped)
		return result
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.93
	result.surface_set_material(0, mat)
	return result


func place(parent: Node3D, label: String, origin := Vector3.ZERO, at_waterline := false) -> MeshInstance3D:
	var prop := MeshInstance3D.new()
	prop.name = label
	prop.mesh = mesh(at_waterline)
	parent.add_child(prop)
	prop.position = origin
	return prop


static func solid(parent: Node3D, p: Vector3, size: Vector3, label: String) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = label
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	body.position = p
	parent.add_child(body, true)
	return body
