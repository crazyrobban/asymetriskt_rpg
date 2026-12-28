extends Node3D
## Static transforms in small, independently culled batches. All animation runs on the GPU.
const Layout := preload("res://levels/world/valley_layout.gd")
const Geo := preload("res://levels/world/geometry.gd")
const Reflection := preload("res://levels/world/river_reflection.gd")
const Wind := preload("res://levels/world/grass.gdshader")
const TILE := 16
const DENSITY := 4

var _plan: Layout
var _map: HeightMapShape3D
var _rng := RandomNumberGenerator.new()
var _mesh: ArrayMesh
var _fields: Array[Rect2] = []


func plant(parent: Node3D, plan: Layout, terrain: HeightMapShape3D) -> void:
	name = "Meadow"
	parent.add_child(self)
	_plan = plan
	_map = terrain
	for field in plan.fields:
		_fields.append(field.grow(0.45))
	follow_settings()


func follow_settings() -> void:
	get_node("/root/Preferences").applied.connect(_apply)
	_apply()


func _apply() -> void:
	visible = get_node("/root/Preferences").values.grass
	if not visible or _mesh or not _plan:
		return
	_rng.seed = _plan.seed_value
	_mesh = _blades()
	var heights := _map.map_data
	for z in range(-144, 144, TILE):
		for x in range(-80, 80, TILE):
			_tile(x, z, heights)


func _clear(x: float, z: float, distance: float) -> bool:
	if distance < Layout.ROAD_HALF - 0.4 or _plan.bank_distance(x, z) < 6.55:
		return false
	var p := Vector2(x, z)
	if _fields[0].has_point(p) or _fields[1].has_point(p) or _plan.footpath(x, z) < 2.2:
		return false
	var local := p - _plan.town
	# Cottage foundations and the windmill.
	if absf(absf(local.x) - 8.0) < 4 and absf(local.y) < 15:
		return false
	return (local - Vector2(_plan.forest_side * 18, 20)).length() > 4.2


func _tile(left: int, top: int, heights: PackedFloat32Array) -> void:
	var width := _map.map_width
	var transforms: Array[Transform3D] = []
	var variation := PackedColorArray()
	for z in range(top, top + TILE):
		for x in range(left, left + TILE):
			var i := (z + Layout.HALF_Z) * width + x + Layout.HALF_X
			var a := heights[i]
			var distance := _plan.road_distance(x + 0.5, z + 0.5)
			if a > 11.0 or a < Layout.WATER_LEVEL or not _clear(x + 0.5, z + 0.5, distance):
				continue
			var b := heights[i + 1]
			var c := heights[i + width]
			var d := heights[i + width + 1]
			if maxf(maxf(a, b), maxf(c, d)) - minf(minf(a, b), minf(c, d)) > 0.85:
				continue
			var shade := _plan.forest(x, z)
			var patch := sin(x * 0.62 + z * 0.37) * sin(z * 0.58)
			for row in DENSITY:
				for col in DENSITY:
					if _rng.randf() > 0.79 - shade * 0.53 + patch * 0.21:
						continue
					var u := (col + _rng.randf()) / DENSITY
					var v := (row + _rng.randf()) / DENSITY
					# Short, feathered verges instead of a hard edge on metre boundaries.
					var verge := 1.0
					if distance < 5.5:
						var edge := _plan.road_distance(x + u, z + v) - Layout.ROAD_HALF
						if edge < 0.32:
							continue
						verge = lerpf(0.35, 1.0, smoothstep(0.32, 2.45, edge))
					# Interpolate the exact two terrain triangles instead of resampling noise.
					var y := a + (b - a) * u + (c - a) * v
					if u + v > 1.0:
						y = d + (c - d) * (1.0 - u) + (b - d) * (1.0 - v)
					if y <= Layout.WATER_LEVEL:
						continue
					var size := verge * _rng.randf_range(0.63, 1.21) * (1.0 + 0.17 * patch - 0.21 * shade)
					var basis := Basis(Vector3.UP, _rng.randf_range(0, TAU)).scaled(Vector3.ONE * size)
					transforms.append(Transform3D(basis, Vector3(x + u, y, z + v)))
					var hue := clampf(0.52 + patch * 0.23 - shade * 0.41 + _rng.randf_range(-0.18, 0.18), 0, 1)
					variation.append(Color(_rng.randf(), hue, 0))
	if not transforms.is_empty():
		upload(left, top, transforms, variation)


func upload(left: int, top: int, transforms: Array[Transform3D], variation: PackedColorArray) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = true
	if not _mesh:
		# Standalone verge batches share the same blade geometry across replays.
		_rng.seed = 73
		_mesh = _blades()
	batch.mesh = _mesh
	batch.instance_count = transforms.size()
	for i in transforms.size():
		batch.set_instance_transform(i, transforms[i])
		batch.set_instance_custom_data(i, variation[i])
	var tile := MultiMeshInstance3D.new()
	tile.name = "Grass_%d_%d" % [left, top]
	tile.multimesh = batch
	tile.layers = Reflection.DETAIL_MASK
	tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tile.extra_cull_margin = 0.5
	tile.visibility_range_end = 58
	add_child(tile)


func _blades() -> ArrayMesh:
	var tuft := Geo.new()
	for i in 8:
		var out := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
		var base := out * _rng.randf_range(0.025, 0.19) - Vector3.UP * 0.09
		var side := out.cross(Vector3.UP) * _rng.randf_range(0.017, 0.031)
		var length := _rng.randf_range(0.34, 0.58)
		var middle := base + Vector3.UP * length * 0.61 + out * 0.035
		var tip := base + Vector3.UP * length + out * _rng.randf_range(0.07, 0.18)
		tuft.quad(base - side, base + side, middle + side * 0.7, middle - side * 0.7, Color.WHITE)
		tuft.triangle(middle - side * 0.7, middle + side * 0.7, tip, Color.WHITE)
	var mesh := tuft.mesh()
	var mat := ShaderMaterial.new()
	mat.shader = Wind
	mesh.surface_set_material(0, mat)
	return mesh
