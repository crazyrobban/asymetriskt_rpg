extends Node3D
## A buckled pair of straps between the cloak yoke and a stowed grip.
## Only the transforms change through a stride. The swept leather and
## brass meshes are shared by all characters.

const Gear := preload("res://inventory/gear.gd")
const HIDE := Color("66351d")
const WELT := Color("291711")
const BRASS := Color("dfab54")
static var _strap: ArrayMesh
static var _loop: ArrayMesh
var _left := MeshInstance3D.new()
var _right := MeshInstance3D.new()
var _band := MeshInstance3D.new()


func _init() -> void:
	name = "BackSling"
	if not _strap:
		_strap = _leather()
		_loop = _clasp()
	for piece in [_left, _right, _band]:
		piece.mesh = _loop if piece == _band else _strap
		add_child(piece)


func fit(mount: Transform3D, id: int, left: Vector3, right: Vector3, paired: bool) -> void:
	var shield := bool(id & Gear.SHIELDS)
	var staff := id == Gear.ITEMS.Staff
	var reach := 0.49 if id == Gear.ITEMS.Greatsword else 0.23
	if shield or paired:
		reach = 0.0
	var grip := mount * (Vector3.UP * reach)
	var outward := -mount.basis.z if shield else mount.basis.z
	var width := 0.037 if staff or shield else 0.060
	var depth := 0.035 if staff or shield else 0.029
	var across := mount.basis.y.cross(outward)
	_band.global_transform = Transform3D(
			Basis(across * width, mount.basis.y, outward * depth), grip)
	var hook := grip - outward * depth * 0.81
	_attach(_left, left, hook - across * width * 0.51, outward)
	_attach(_right, right, hook + across * width * 0.51, outward)


func _attach(piece: MeshInstance3D, anchor: Vector3, hook: Vector3, outward: Vector3) -> void:
	var length := hook - anchor
	var across := length.cross(outward).normalized()
	var normal := across.cross(length).normalized()
	piece.global_transform = Transform3D(Basis(across, length, normal), anchor)


static func _finish(surface: SurfaceTool) -> ArrayMesh:
	surface.index()
	surface.generate_normals()
	var hide := StandardMaterial3D.new()
	hide.cull_mode = BaseMaterial3D.CULL_DISABLED
	hide.vertex_color_use_as_albedo = true
	hide.vertex_color_is_srgb = true
	hide.roughness = 0.52
	surface.set_material(hide)
	return surface.commit()


static func _quad(surface: SurfaceTool, color: Color, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	surface.set_color(color)
	for point in [a, c, b, b, c, d]:
		surface.add_vertex(point)


static func _leather() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var profile := [Vector2(-0.017, -0.006), Vector2(-0.017, 0.001), Vector2(-0.015, 0.003),
			Vector2(-0.013, 0.004), Vector2(0.013, 0.004), Vector2(0.015, 0.003),
			Vector2(0.017, 0.001), Vector2(0.017, -0.006), Vector2(-0.017, -0.006)]
	for row in 16:
		var a := row / 16.0
		var b := (row + 1.0) / 16.0
		for i in range(1, profile.size()):
			var c := HIDE
			if i in [1, 7, 8]:
				c = WELT
			elif i in [3, 5] or row in [1, 14]:
				c = BRASS
			var p: Vector2 = profile[i - 1]
			var q: Vector2 = profile[i]
			_quad(surface, c, Vector3(p.x, a, p.y + 0.032 * sin(PI * a)), Vector3(q.x, a, q.y + 0.032 * sin(PI * a)),
					Vector3(p.x, b, p.y + 0.032 * sin(PI * b)), Vector3(q.x, b, q.y + 0.032 * sin(PI * b)))
	return _finish(surface)


static func _clasp() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bands: Array[float] = [-0.049, -0.043, -0.037, 0.037, 0.043, 0.049]
	for j in 18:
		var a := Vector3.BACK.rotated(Vector3.UP, j * TAU / 18.0)
		var b := Vector3.BACK.rotated(Vector3.UP, (j + 1) * TAU / 18.0)
		for i in range(1, bands.size()):
			var low := Vector3.UP * bands[i - 1]
			var high := Vector3.UP * bands[i]
			_quad(surface, BRASS if i in [2, 4] else HIDE, a + low, b + low, a + high, b + high)
	return _finish(surface)
