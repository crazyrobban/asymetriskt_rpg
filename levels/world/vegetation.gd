extends RefCounted
## Cluster trees, crops and small props into shared GPU instance batches.
const Budget := preload("res://levels/world/build_budget.gd")
const Layout := preload("res://levels/world/valley_layout.gd")
const Geo := preload("res://levels/world/geometry.gd")
const Trees := preload("res://levels/world/trees.gd")

const Reflection := preload("res://levels/world/river_reflection.gd")
const Scree := preload("res://levels/world/scree.gd")
const Herbs := preload("res://levels/world/herbs.gd")
const Fuel := preload("res://levels/world/fire/fuel.gd")
const CROPS := ["Wheat", "Barley", "Flax"]

# One library per landscape. Each released section returns its contact
# texture for reuse. Uploading new pixels avoids a GPU allocation stall.
class Library:
	var meshes := {}
	var wildfire: Node
	var available: Array[ImageTexture] = []
	var trails: Dictionary[int, Vector3] = {}
	var brush := PackedVector4Array()
	var _count := -1

	# Two points per walker, shared by every batch in the loaded world.
	# Avoid per-stem scripts and reset the segment on teleports.
	func bend(actors: Array, delta: float) -> void:
		if meshes.is_empty():
			return
		var count := mini(4, actors.size())
		if brush.is_empty():
			brush.resize(8)
		var changed := count != _count
		for i in count:
			var actor: Node3D = actors[i]
			var id := actor.get_instance_id()
			var feet := actor.global_position
			var last: Vector3 = trails.get(id, feet)
			if feet.distance_squared_to(last) > 9.0:
				last = feet
			var tail := last.lerp(feet, 1.0 - exp(-5.4 * delta))
			if feet.distance_squared_to(tail) < 0.00001:
				tail = feet
			trails[id] = tail
			var head := Vector4(feet.x, feet.y, feet.z, minf(1.0, feet.distance_to(tail)))
			var end := Vector4(tail.x, tail.y, tail.z, 0.0)
			changed = changed or brush[i*2] != head or brush[i*2+1] != end
			brush[i*2] = head
			brush[i*2+1] = end
		if not changed:
			return
		for kind in ["Wheat", "Barley", "Flax", "Flowers", "Shrub", "Fern", "Reeds"]:
			var material: ShaderMaterial = meshes[kind].surface_get_material(0)
			if count != _count:
				material.set_shader_parameter("walker_count", count)
			material.set_shader_parameter("brush", brush)
		_count = count


var _rng := RandomNumberGenerator.new()
var _detail := RandomNumberGenerator.new()
var _batches := {}
var _field := 0
var _meshes := {}
var _groves: Dictionary[Vector2i, PackedVector4Array] = {}


# Pure placement data. No physics or rendering calls on terrain workers.
func seed_plants(world_seed: int) -> void:
	_rng.seed = world_seed
	_detail.seed = hash([world_seed, "undergrowth"])


func _library(library: Dictionary) -> void:
	if library.is_empty():
		_build_meshes(library)
	if _batches.has("Apple") and not library.has("Apple"):
		library["Apple"] = Trees.new().apple()
	_meshes = library


func _build_meshes(library: Dictionary) -> void:
	var trees := Trees.new()
	library.merge({
		"Spruce": trees.conifer(true), "Fir": trees.conifer(false),
		"Oak": trees.broadleaf(false), "Birch": trees.broadleaf(true), "Blossom": trees.broadleaf(false, true),
		"Boulder": Scree.new().build(), "Shrub": trees.shrub(), "Reeds": Herbs.new().reeds(),
		"Flowers": Herbs.new().flowers(), "Gravel": _gravel(), "Fern": trees.fern(),
	})
	for crop in CROPS:
		library[crop] = Herbs.new().sheaf(crop)


func crops(fields: Array[Rect2], harvest: Array = []) -> void:
	for k in fields.size():
		var field := fields[k]
		_field += 1
		var crop: String = harvest[k] if not harvest.is_empty() else "Wheat"
		for i in range(1, int(field.size.x / Fuel.STEP_X)):
			for j in range(1, int(field.size.y / Fuel.STEP_Z)):
				var p := field.position + Vector2(Fuel.STEP_X * i, Fuel.STEP_Z * j)
				add_prop(crop, Vector3(p.x, 3.0, p.y), _rng.randf_range(0.85, 1.24))


func build(root: Node3D, plan: Layout, library := Library.new()) -> void:
	seed_plants(plan.seed_value)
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
		if i % 3 == 0 and distance > 3.6 and bank > 7.3 and point.y < 11.0 \
				and not _settled(plan, x, z) and plan.forest(x, z) > 0.62:
			add_prop("Fern", point, _detail.randf_range(0.64, 1.22))
	_river_plants(plan)
	var edge := Vector2(Layout.HALF_X, Layout.HALF_Z)
	await finish(root, Rect2(-edge, edge * 2), library)


func _river_plants(plan: Layout) -> void:
	# Plant in clumps along the true meander. The decorative stream is
	# independent of the trees, obstacles and crops used by older saves.
	for crossing in plan.crossings:
		for i in 63:
			var x := _detail.randf_range(-69, 69)
			var shore := -1.0 if i % 2 else 1.0
			for j in 3:
				x += _detail.randf_range(-0.88, 0.88)
				var z := plan.river_z(crossing, x) + shore * _detail.randf_range(4.76, 5.75)
				if absf(x - crossing.x) > 4.8 and plan.road_distance(x, z) > 3.8:
					var root := Vector3(x, plan.height(x, z), z)
					_instance("Reeds", root, _detail.randf_range(0.63, 1.15), _detail.randf() * TAU)


func add_tree(kind: String, p: Vector3, scale: float) -> void:
	add_prop(kind, p, scale)
	var tile := Vector2i(floori(p.x / 48.0), floori(p.z / 48.0))
	if not _groves.has(tile):
		_groves[tile] = PackedVector4Array()
	_groves[tile].append(Vector4(p.x, p.y, p.z, scale))


func finish(root: Node3D, bounds: Rect2, library := Library.new(), budget := Budget.new()) -> void:
	_library(library.meshes)
	# Adding or removing shapes on a live body rebuilds the compound.
	# Install one complete patch at a time, with a shared unit cylinder
	# and the same per-tree scaling as the visual instances.
	var trunks := Node3D.new()
	trunks.name = "Trunks"
	root.add_child(trunks)
	var shape := CylinderShape3D.new()
	shape.radius = 0.24
	shape.height = 5.4
	for trees in _groves.values():
		await budget.pause()
		var grove := StaticBody3D.new()
		for p: Vector4 in trees:
			var center := Vector3(p.x, p.y + 1.85 * p.w, p.z)
			var pose := Transform3D(Basis.from_scale(Vector3.ONE * p.w), center)
			var id := grove.create_shape_owner(grove)
			grove.shape_owner_set_transform(id, pose)
			grove.shape_owner_add_shape(id, shape)
		trunks.add_child(grove)
	var shade := preload("res://levels/world/ground_shade.gd").new()
	await shade.bake(root, bounds, _batches, budget, library.available)
	for kind in _meshes:
		if _batches.has(kind):
			for transforms in _batches[kind].values():
				await budget.pause()
				await _flush(root, kind, transforms, library.wildfire, budget)


func _settled(plan: Layout, x: float, z: float) -> bool:
	return absf(x - plan.town.x) < 43 and absf(z - plan.town.y) < 27


func add_prop(kind: String, p: Vector3, size: float) -> void:
	var rng := _detail if kind == "Fern" else _rng
	_instance(kind, p, size, rng.randf_range(0, TAU))


func _instance(kind: String, p: Vector3, size: float, angle: float) -> void:
	var basis := Basis(Vector3.UP, angle).scaled(Vector3.ONE * size)
	# Cull distant ground cover by tile without making one node per tuft.
	var cell := 32.0 if kind in ["Flowers", "Gravel", "Fern"] else 80.0
	var tile := Vector2i(floori(p.x / cell), floori(p.z / cell))
	# Keep one connected plot together. A fire can resume from its first
	# sheaf without waiting for another tile to finish installing.
	if kind == "Wheat":
		tile = Vector2i(_field, 0)
	if not _batches.has(kind):
		_batches[kind] = {}
	var tiles: Dictionary = _batches[kind]
	if not tiles.has(tile):
		tiles[tile] = []
	tiles[tile].append(Transform3D(basis, p))


func _flush(root: Node3D, kind: String, transforms: Array, wildfire: Node, budget: Budget) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = _meshes[kind]
	batch.use_custom_data = wildfire != null and Fuel.SPECIES.has(kind)
	# Compatibility multiplies the mesh vertex tint by the first
	# instance channel. Keep the leaf and stalk tags separate from heat.
	batch.use_colors = batch.use_custom_data
	batch.instance_count = transforms.size()
	for i in transforms.size():
		if i % 512 == 0:
			await budget.pause()
		batch.set_instance_transform(i, transforms[i])
		if batch.use_custom_data:
			batch.set_instance_color(i, Color.WHITE)
			batch.set_instance_custom_data(i, Color(0, 0, 0, 0))
	var node := MultiMeshInstance3D.new()
	node.name = kind
	node.multimesh = batch
	if kind in ["Spruce", "Fir", "Oak", "Birch", "Blossom", "Apple"]:
		node.extra_cull_margin = 5.0 if kind in ["Blossom", "Birch"] else 1.0
	if kind in ["Flowers", "Gravel", "Fern"] or kind in CROPS:
		node.layers = Reflection.DETAIL_MASK
	if node.layers == Reflection.DETAIL_MASK or kind == "Reeds":
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if kind in ["Gravel", "Fern"]:
		node.visibility_range_end = 48
	elif kind == "Flowers":
		node.extra_cull_margin = 1.8
		node.visibility_range_end = 76
	elif kind in CROPS or kind in ["Reeds", "Shrub"]:
		node.extra_cull_margin = 1.0
		node.visibility_range_end = 187
	else:
		node.visibility_range_end = 385
	node.visibility_range_end_margin = 8.0
	root.add_child(node, true)
	if batch.use_custom_data:
		await wildfire.register_batch(node, kind, transforms, budget)


func _gravel() -> ArrayMesh:
	var stones := Geo.new()
	for i in 3:
		stones.crown(Vector3(0.21 * i, 0.0, 0.15 * sin(i * 4)), Vector3(0.088, 0.036, 0.067), Color("b09673"), false, 4)
	return stones.mesh()
