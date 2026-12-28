extends RefCounted
## Cluster trees, crops and small props into shared GPU instance batches.
const Layout := preload("res://levels/world/valley_layout.gd")
const Geo := preload("res://levels/world/geometry.gd")
const Trees := preload("res://levels/world/trees.gd")

const Reflection := preload("res://levels/world/river_reflection.gd")
const Herbs := preload("res://levels/world/herbs.gd")
const CROPS := ["Wheat", "Barley", "Flax"]

var _rng := RandomNumberGenerator.new()
var _batches := {}
var _meshes := {}
var _trunks := StaticBody3D.new()


func prepare(root: Node3D, world_seed: int, library := {}) -> void:
	_rng.seed = world_seed
	_trunks.name = "Trunks"
	root.add_child(_trunks)
	# All six strips have identical species. Share one set of immutable
	# meshes and wind materials for the lifetime of this landscape.
	if library.is_empty():
		_build_meshes(library)
	_meshes = library
	for kind in _meshes:
		_batches[kind] = {}


func _build_meshes(library: Dictionary) -> void:
	var trees := Trees.new()
	library.merge({
		"Spruce": trees.conifer(true), "Fir": trees.conifer(false),
		"Oak": trees.broadleaf(false), "Birch": trees.broadleaf(true), "Blossom": trees.broadleaf(false, true),
		"Boulder": _stone(), "Shrub": trees.shrub(), "Reeds": Herbs.new().reeds(),
		"Flowers": Herbs.new().flowers(), "Gravel": _gravel(),
	})
	for crop in CROPS:
		library[crop] = Herbs.new().sheaf(crop)


func crops(fields: Array[Rect2], harvest: Array = []) -> void:
	for k in fields.size():
		var field := fields[k]
		var crop: String = harvest[k] if not harvest.is_empty() else "Wheat"
		for i in range(1, int(field.size.x / 0.7)):
			for j in range(1, int(field.size.y / 0.52)):
				var p := field.position + Vector2(0.7 * i, 0.52 * j)
				add_prop(crop, Vector3(p.x, 3.0, p.y), _rng.randf_range(0.85, 1.24))


func build(root: Node3D, plan: Layout) -> void:
	prepare(root, plan.seed_value)
	crops(plan.fields)
	# Keep trees apart without a quadratic search. Jitter inside each planting cell.
	for i in range(-23, 24):
		for j in range(-44, 45):
			var x := 3.0 * i + _rng.randf_range(-1, 1)
			var z := 3.0 * j + _rng.randf_range(-1, 1)
			var d := plan.road_distance(x, z)
			if absf(z - plan.crossings[0].y - 16) < 11 and d < 14:
				continue
			if d < 5.2 or plan.bank_distance(x, z) < 6.7 or _settled(plan, x, z):
				continue
			var forest := plan.forest(x, z)
			var y := plan.height(x, z)
			if y > 16 or forest < 0.01 or _rng.randf() > 0.08 + forest * 0.72:
				continue
			var scale := _rng.randf_range(0.57, 1.40)
			var p := Vector3(x, y, z)
			var kind := "Spruce" if _rng.randf() < 0.53 else "Fir"
			if y < 9 and _rng.randf() < 0.33:
				kind = "Birch" if _rng.randf() < 0.35 else "Oak"
			add_tree(kind, p, scale)
	for i in 27000:
		var z := _rng.randf_range(-134, 134)
		var x := _rng.randf_range(-68, 68)
		if i < 6900:
			x = plan.road_x(z) + _rng.randf_range(-9, 9)
		var distance := plan.road_distance(x, z)
		var bank := plan.bank_distance(x, z)
		if plan.is_farm(x, z) or (distance < 3 and bank < 7.6):
			continue
		var point := Vector3(x, plan.height(x, z), z)
		var roll := _rng.randf()
		if distance < Layout.ROAD_HALF + 0.6 or plan.footpath(x, z) < 1.12:
			if roll < 0.26:
				add_prop("Gravel", point, _rng.randf_range(0.42, 1.28))
		elif bank < 5.6:
			if bank > 3.6 and roll < 0.54:
				add_prop("Boulder", point, _rng.randf_range(0.2, 0.82))
		elif point.y > 12:
			if roll < 0.12:
				add_prop("Boulder", point, _rng.randf_range(1.0, 3.8))
		elif distance > 4 and roll < 0.09 and not _settled(plan, x, z):
			add_prop("Shrub" if roll < 0.07 else "Boulder", point, _rng.randf_range(0.45, 1.08))
		elif roll < 0.20:
			add_prop("Flowers", point, _rng.randf_range(0.5, 1.25))
	finish(root)


func add_tree(kind: String, p: Vector3, scale: float) -> void:
	if kind == "Apple" and not _meshes.has(kind):
		_meshes[kind] = Trees.new().apple()
		_batches[kind] = {}
	add_prop(kind, p, scale)
	var trunk := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.24 * scale
	shape.height = 5.4 * scale
	trunk.shape = shape
	trunk.position = p + Vector3.UP * 1.85 * scale
	_trunks.add_child(trunk)


func finish(root: Node3D) -> void:
	for kind in _meshes:
		var tiles: Dictionary = _batches[kind]
		for transforms in tiles.values():
			_flush(root, kind, transforms)


func _settled(plan: Layout, x: float, z: float) -> bool:
	return absf(x - plan.town.x) < 43 and absf(z - plan.town.y) < 27


func add_prop(kind: String, p: Vector3, size: float) -> void:
	var basis := Basis(Vector3.UP, _rng.randf_range(0, TAU)).scaled(Vector3.ONE * size)
	# Cull distant ground cover by tile without making one node per tuft.
	var cell := 32.0 if kind in ["Flowers", "Gravel"] else 80.0
	var tile := Vector2i(floori(p.x / cell), floori(p.z / cell))
	var tiles: Dictionary = _batches[kind]
	if not tiles.has(tile):
		tiles[tile] = []
	tiles[tile].append(Transform3D(basis, p))


func _flush(root: Node3D, kind: String, transforms: Array) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = _meshes[kind]
	batch.instance_count = transforms.size()
	for i in transforms.size():
		batch.set_instance_transform(i, transforms[i])
	var node := MultiMeshInstance3D.new()
	node.name = kind
	node.multimesh = batch
	if kind in ["Spruce", "Fir", "Oak", "Birch", "Blossom", "Apple"]:
		node.extra_cull_margin = 5.0 if kind == "Blossom" else 1.0
	if kind in ["Flowers", "Gravel"] or kind in CROPS:
		node.layers = Reflection.DETAIL_MASK
	if kind in CROPS or kind in ["Flowers", "Gravel", "Reeds"]:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if kind == "Gravel":
		node.visibility_range_end = 48
	elif kind == "Flowers":
		node.visibility_range_end = 76
	elif kind in CROPS or kind in ["Reeds", "Shrub"]:
		node.visibility_range_end = 187
	else:
		node.visibility_range_end = 385
	node.visibility_range_end_margin = 8.0
	root.add_child(node, true)


func _stone() -> ArrayMesh:
	var rock := Geo.new()
	rock.keep_at_distance = true
	rock.crown(Vector3.ZERO, Vector3(1.06, 0.81, 0.97), Color("777776"), false, 10)
	rock.keep_at_distance = false
	rock.crown(Vector3(0.72, -0.16, 0.15), Vector3(0.57, 0.58, 0.73), Color("767065"), false, 6)
	rock.crown(Vector3(-0.51, 0.06, -0.39), Vector3(0.68, 0.67, 0.75), Color("6c6965"), false, 7)
	var mesh := rock.mesh(true)
	mesh.surface_get_material(0).set_shader_parameter("rock", true)
	return mesh


func _gravel() -> ArrayMesh:
	var stones := Geo.new()
	for i in 3:
		stones.crown(Vector3(0.21 * i, 0.0, 0.15 * sin(i * 4)), Vector3(0.088, 0.036, 0.067), Color("b09673"), false, 4)
	return stones.mesh()
