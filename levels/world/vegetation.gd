extends RefCounted
## Cluster trees and grasses into shared GPU instance batches.
const Layout := preload("res://levels/world/valley_layout.gd")
const Geo := preload("res://levels/world/geometry.gd")
const BARK := Color("63412f")

var _rng := RandomNumberGenerator.new()
var _batches := {}
var _meshes := {}
var _trunks := StaticBody3D.new()


func build(root: Node3D, plan: Layout) -> void:
	_rng.seed = plan.seed_value
	_trunks.name = "Trunks"
	root.add_child(_trunks)
	_meshes = {
		"Spruce": _pine(Color("236151")), "Fir": _pine(Color("3d7557")),
		"Oak": _oak(Color("82a03e")), "Birch": _oak(Color("ca9b36")),
		"Boulder": _stone(), "Shrub": _shrub(), "Wheat": _tuft(true),
		"Grass": _tuft(false), "Flowers": _flowers(), "Gravel": _gravel(),
	}
	for kind in _meshes:
		_batches[kind] = {}
	for field in plan.fields:
		for i in range(1, int(field.size.x / 0.7)):
			for j in range(1, int(field.size.y / 0.52)):
				var p := field.position + Vector2(0.7 * i, 0.52 * j)
				_add("Wheat", Vector3(p.x, 3.0, p.y), _rng.randf_range(0.85, 1.24))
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
			_add(kind, p, scale)
			var trunk := CollisionShape3D.new()
			var shape := CylinderShape3D.new()
			shape.radius = 0.24 * scale
			shape.height = 5.4 * scale
			trunk.shape = shape
			trunk.position = p + Vector3.UP * 1.85 * scale
			_trunks.add_child(trunk)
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
				_add("Gravel", point, _rng.randf_range(0.42, 1.28))
		elif bank < 5.6:
			if bank > 3.6 and roll < 0.54:
				_add("Boulder", point, _rng.randf_range(0.2, 0.82))
		elif point.y > 12:
			if roll < 0.12:
				_add("Boulder", point, _rng.randf_range(1.0, 3.8))
		elif distance > 4 and roll < 0.09 and not _settled(plan, x, z):
			_add("Shrub" if roll < 0.07 else "Boulder", point, _rng.randf_range(0.45, 1.08))
		elif roll < 0.20:
			_add("Flowers", point, _rng.randf_range(0.5, 1.25))
		else:
			_add("Grass", point, _rng.randf_range(0.48, 1.4))
	for kind in _meshes:
		var tiles: Dictionary = _batches[kind]
		for transforms in tiles.values():
			_flush(root, kind, transforms)


func _settled(plan: Layout, x: float, z: float) -> bool:
	return absf(x - plan.town.x) < 43 and absf(z - plan.town.y) < 27


func _add(kind: String, p: Vector3, size: float) -> void:
	var basis := Basis(Vector3.UP, _rng.randf_range(0, TAU)).scaled(Vector3.ONE * size)
	# Cull distant ground cover by tile without making one node per tuft.
	var cell := 32.0 if kind in ["Grass", "Flowers", "Gravel"] else 80.0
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
	if kind in ["Grass", "Flowers", "Gravel", "Wheat"]:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if kind in ["Grass", "Flowers", "Gravel"]:
		node.visibility_range_end = 80
	root.add_child(node, true)


func _pine(tint: Color) -> ArrayMesh:
	var tree := Geo.new()
	tree.box(Vector3.UP * 2.7, Vector3(0.39, 7.2, 0.39), BARK)
	for i in 5:
		var r := 2.13 - i * 0.30
		tree.crown(Vector3.UP * (3.46 + i * 1.14), Vector3(r, 2.0, r), tint.lightened(0.033 * i), true, 9)
	return tree.mesh()


func _oak(tint: Color) -> ArrayMesh:
	var tree := Geo.new()
	tree.box(Vector3.UP * 1.85, Vector3(0.48, 5, 0.48), BARK)
	for i in 6:
		var p := Vector3(1.48, 4.0 + i * 0.34, 0).rotated(Vector3.UP, i * 2.38)
		tree.beam(Vector3.UP * 2.03, p, 0.28, BARK)
		tree.crown(p, Vector3(1.95, 1.75, 1.87), tint.darkened(0.032 * (5 - i)))
	tree.crown(Vector3.UP * 6, Vector3(2.15, 1.9, 2.15), tint.lightened(0.06))
	return tree.mesh()


func _stone() -> ArrayMesh:
	var rock := Geo.new()
	rock.crown(Vector3.ZERO, Vector3(1.28, 0.79, 1.11), Color("92938a"))
	return rock.mesh(true)


func _shrub() -> ArrayMesh:
	var shrub := Geo.new()
	shrub.crown(Vector3(0, 0.29, 0), Vector3(0.92, 0.68, 0.79), Color("708e31"))
	shrub.crown(Vector3(0.68, 0.12, 0), Vector3(0.69, 0.52, 0.61), Color("96ac40"))
	return shrub.mesh()


func _tuft(wheat: bool) -> ArrayMesh:
	var tuft := Geo.new()
	for i in (11 if wheat else 7):
		var p := Vector3(_rng.randf_range(-0.31, 0.31), -0.07, _rng.randf_range(-0.28, 0.28))
		var w := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4) * 0.063
		var tip := p + Vector3(0.13, _rng.randf_range(0.7, 1.06) if wheat else _rng.randf_range(0.24, 0.53), 0.07)
		var tint := Color("e9b848") if wheat else Color("8ba032")
		tuft.triangle(p - w, p + w, tip, tint)
		tuft.triangle(p + w, p - w, tip, tint)
		if wheat:
			tuft.triangle(tip - w, tip + w, tip + Vector3.UP * 0.2, Color("ffe287"))
			tuft.triangle(tip + w, tip - w, tip + Vector3.UP * 0.2, Color("ffe287"))
	return tuft.mesh()


func _flowers() -> ArrayMesh:
	var flowers := Geo.new()
	for i in 4:
		var p := Vector3(0.24 * i, 0, 0.15 * sin(i * 3.8))
		var top := p + Vector3(0.04, _rng.randf_range(0.25, 0.50), 0)
		flowers.beam(p - Vector3.UP * 0.05, top, 0.026, Color("627c2b"))
		flowers.box(top, Vector3(0.104, 0.11, 0.1), Color("fff0b0") if i % 2 else Color("b497f1"))
	return flowers.mesh()


func _gravel() -> ArrayMesh:
	var stones := Geo.new()
	for i in 3:
		stones.crown(Vector3(0.21 * i, 0.0, 0.15 * sin(i * 4)), Vector3(0.088, 0.036, 0.067), Color("b09673"), false, 4)
	return stones.mesh()
