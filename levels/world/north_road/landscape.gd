extends RefCounted

const Budget := preload("res://levels/world/build_budget.gd")
const Route := preload("res://levels/world/north_road/route.gd")
const Byway := preload("res://levels/world/north_road/byway.gd")
const Layout := preload("res://levels/world/valley_layout.gd")
const Terrain := preload("res://levels/world/terrain.gd")
const Reflection := preload("res://levels/world/river_reflection.gd")
const Grass := preload("res://levels/world/grass.gd")
const Vegetation := preload("res://levels/world/vegetation.gd")
const Day := preload("res://levels/world/north_road/havens/day.gd")
const STEP := 2
const COLUMNS := Route.WIDTH / STEP + 1
const ROWS := Route.LENGTH / STEP + 1
const BAND := (ROWS - 1) / 4

# Read only a small counter from the scene thread. A job owns all of its
# geometry until wait_for_task_completion returns, including on cancellation.
class Sampling:
	var _lock := Mutex.new()
	var _work := 0
	var _cancelled := false
	var count := 1

	func cancel() -> void:
		_lock.lock()
		_cancelled = true
		_lock.unlock()

	func advance(units: int) -> bool:
		_lock.lock()
		_work += units
		var active := not _cancelled
		_lock.unlock()
		return active

	func cancelled() -> bool:
		return not advance(0)

	func fraction() -> float:
		_lock.lock()
		var work := _work
		_lock.unlock()
		return work / float((ROWS - 1 + 8 * Route.LENGTH / Grass.TILE) * count)

class Tile:
	var index: Vector2i
	var poses: Array[Transform3D] = []
	var variation := PackedColorArray()


static var _indices := _grid()
var plan: Route
var zone: int
var sampling: Sampling
var _rng := RandomNumberGenerator.new()
var _heights := PackedFloat32Array()
var _vertices := PackedVector3Array()
var _normals := PackedVector3Array()
var _lanes := PackedVector2Array()
var _cover := PackedVector2Array()
var _tints := PackedColorArray()
var _tiles: Array[Tile] = []
var _props := {}
var _plants := Vegetation.new()
var _north: int
var _opening := Rect2i()
var _cutouts: Dictionary[int, PackedInt32Array] = {}


func _init(route: Route, index: int) -> void:
	plan = route
	zone = index
	_north = -(zone + 1) * Route.LENGTH


# All zones have identical topology. Build the indices once on the main thread.
static func _grid(hole := Rect2i(), first_row := 0) -> PackedInt32Array:
	var indices := PackedInt32Array()
	for row in BAND:
		for col in COLUMNS - 1:
			if hole.has_point(Vector2i(col, first_row + row)):
				continue
			var i := row * COLUMNS + col
			indices.append_array(PackedInt32Array([i, i + 1, i + COLUMNS,
					i + COLUMNS, i + 1, i + COLUMNS + 1]))
	return indices


# Only the zone's own numeric buffers and random stream are written here.
func sample() -> void:
	_rng = plan.random_stream("verge", zone)
	if not _ground() or not _verges(Route.ZONES[zone].terrain.scree):
		return
	_normals = Terrain.grid_normals(_vertices, COLUMNS, _tints, plan.height)
	# Rebuild only the bands cut by the cave mouth. This is pure index
	# arithmetic, so keep it off the main thread along with the vertices.
	if Route.zone_at(plan.cave.entrance.z) == zone:
		var left := roundi((plan.cave.entrance.x - 2.0 + Route.WIDTH * 0.5) / STEP)
		var north := roundi((plan.cave.entrance.z - 4.0 - _north) / STEP)
		_opening = Rect2i(left, north, 8, 4)
		for row in range(0, ROWS - 1, BAND):
			if _opening.intersects(Rect2i(0, row, COLUMNS - 1, BAND)):
				_cutouts[row] = _grid(_opening, row)
	if sampling and sampling.cancelled():
		return
	if Route.ZONES[zone].fields:
		_outskirts()
		if sampling and sampling.cancelled():
			return
	_rng = plan.random_stream("wildflowers", zone)
	for trail in plan.byways:
		_trail_verges(trail, trail.road, 1)
		_trail_verges(trail, trail.spur, 2)
	if zone == 0 or zone == Route.ZONES.size() - 1:
		_end_cliff()

	if not sampling or not sampling.cancelled():
		_place_plants()


func _place_plants() -> void:
	_rng.seed = hash([plan.seed_value, Route.ZONES[zone].id])
	_plants.seed_plants(_rng.seed)
	for site in plan.sites:
		if Route.zone_at(site.point.y) == zone:
			_plants.crops(site.fields, site.crops)
	for crossing in plan.crossings:
		if Route.zone_at(crossing.y) != zone:
			continue
		for i in 310:
			var x := _rng.randf_range(-158, 158)
			if absf(x - crossing.x) < 4:
				continue
			var z := plan.river_z(x, crossing) + _rng.randf_range(4.6, 6.4) * (-1 if i % 2 else 1)
			_plants.add_prop("Boulder", Vector3(x, _ground_y(x, z), z), _rng.randf_range(0.28, 1.1))
		for i in 168:
			var x := _rng.randf_range(-122, 122)
			if absf(x - crossing.x) < 4.6:
				continue
			var z := plan.river_z(x, crossing) + _rng.randf_range(4.7, 5.8) * (-1 if i % 2 else 1)
			_plants.add_prop("Reeds", Vector3(x, _ground_y(x, z), z), _rng.randf_range(0.77, 1.23))
	var profile: Dictionary = Route.ZONES[zone]
	_woodland(_plants, profile.trees)
	for kind in _props:
		for v: Vector4 in _props[kind]:
			_plants.add_prop(kind, Vector3(v.x, v.y, v.z), v.w)
	for site in plan.sites:
		if site.kind == "orchard" and Route.zone_at(site.point.y) == zone:
			_orchard(_plants, site)


func build(root: Node3D, reflection: Reflection, library: Vegetation.Library,
		wind: ShaderMaterial, budget := Budget.new()) -> void:
	await _install_ground(root, budget)
	for crossing in plan.crossings:
		if Route.zone_at(crossing.y) == zone:
			await budget.pause()
			Terrain.water(root, plan.river_z.bind(crossing), 224, reflection)
	var grass := Grass.new(wind)
	grass.name = "Verge"
	root.add_child(grass)
	grass.follow_settings()
	for tile in _tiles:
		await budget.pause()
		grass.upload(tile.index.x, tile.index.y, tile.poses, tile.variation)
	var boulders: Array = _props.get("Boulder", [])
	if not boulders.is_empty():
		var rocks := StaticBody3D.new()
		rocks.name = "Scree"
		rocks.set_meta(&"footstep_surface", &"stone")
		root.add_child(rocks)
		for v: Vector4 in boulders:
			if v.w <= 1.24:
				continue
			await budget.pause()
			var shape := SphereShape3D.new()
			shape.radius = 0.79 * v.w
			var collider := CollisionShape3D.new()
			collider.position = Vector3(v.x, v.y, v.z)
			collider.shape = shape
			rocks.add_child(collider)
	var bounds := Rect2(-Route.WIDTH * 0.5, _north, Route.WIDTH, Route.LENGTH)
	await _plants.finish(root, bounds, library, budget)


func _orchard(plants: Vegetation, site: Dictionary) -> void:
	var rng := plan.random_stream("fruit", zone)
	var p: Vector2 = site.point
	# Two rows either side of the cottages. Keep a lane directly behind the press.
	for j in range(1, 5):
		for i in range(0 if j >= 3 else 3, 6):
			for side: int in [-1, 1]:
				var x := p.x + int(site.side) * (8.0 + i * 6.0) + rng.randf_range(-0.3, 0.3)
				var z := p.y + side * (1.6 + j * 6.0) + rng.randf_range(-0.27, 0.27)
				plants.add_tree("Apple", Vector3(x, _ground_y(x, z), z), rng.randf_range(0.86, 1.12))


func _ground() -> bool:
	_vertices.resize(ROWS * COLUMNS)
	_heights.resize(ROWS * COLUMNS)
	_lanes.resize(ROWS * COLUMNS)
	_cover.resize(ROWS * COLUMNS)
	_tints.resize(ROWS * COLUMNS)
	for row in ROWS:
		if sampling and row % 10 == 0 and not sampling.advance(10 if row else 0):
			return false
		var z := _north + row * STEP
		var section := plan.section(z)
		var trail := section.trail
		var alpine := smoothstep(0, 34, section.crags)
		var climate := Color(0, 0, 0)
		if trail:
			var end := maxf(z - trail.exits[0].y, trail.exits[2].y - z)
			var weight := 1.0 - smoothstep(Byway.REACH, Byway.BLEND, end)
			climate = Color(weight, 0, 0, 0) if trail.side > 0 else Color(0, weight, 0, 0)
		for col in COLUMNS:
			var x := col * STEP - Route.WIDTH / 2
			var spur := trail.distance_to_road(x, z) if trail else INF
			var bank := plan.bank_distance(x, z) if section.water else 32.0
			var y := plan.terrain_height(section, x, bank, spur)
			var i := row * COLUMNS + col
			_vertices[i] = Vector3(x, y, z)
			_heights[i] = y / STEP
			var lane := (x - section.center) / section.stretch
			if trail:
				var path := minf(spur + 0.32, trail.footpath_distance(x, z) + 0.79)
				if absf(lane) > path:
					lane = signf(lane) * path
			_lanes[i] = Vector2(lane, bank)
			var plot := float(section.planted and plan.is_field(x, z))
			if section.paved:
				plot -= plan.paving(x, z)
			_cover[i] = Vector2(plan.forest(x, z, section.canopy), plot)
			if trail:
				_tints[i] = climate * smoothstep(83, 123, x * trail.side)
			else:
				_tints[i] = Color(0, 0, alpine)
	return true


# Reuse the collision heights and ground cover exactly. Two packed copies
# avoid a second terrain pass or keeping the worker's geometry on the map.
func chart() -> Array[Image]:
	return [Image.create_from_data(COLUMNS, ROWS, false, Image.FORMAT_RF, _heights.to_byte_array()),
			Image.create_from_data(COLUMNS, ROWS, false, Image.FORMAT_RGF, _cover.to_byte_array())]


func _terrain_band(row: int) -> MeshInstance3D:
	# A band fits 16-bit indices. Only its last row is duplicated in the
	# next mesh. Normals and colours are computed across the whole strip.
	var first := row * COLUMNS
	var last := first + (BAND + 1) * COLUMNS
	var indices: PackedInt32Array = _cutouts.get(row, _indices)
	var part := Terrain.surface(_vertices.slice(first, last), indices, _lanes.slice(first, last),
			_cover.slice(first, last), Terrain.Ground, _tints.slice(first, last), _normals.slice(first, last))
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return part


func _install_ground(root: Node3D, budget: Budget) -> void:
	var ground := _terrain_band(0)
	ground.name = "Terrain"
	ground.material_override.set_shader_parameter("water_level", Layout.WATER_LEVEL)
	ground.material_override.set_shader_parameter("route_length", float(Route.TOTAL))
	ground.material_override.set_shader_parameter("northern_borders",
			Vector2(Route.BYWAY_START, Route.BYWAY_START + 1) * Route.LENGTH)
	root.add_child(ground)
	await budget.pause()
	var map := HeightMapShape3D.new()
	map.map_width = COLUMNS
	map.map_depth = ROWS
	map.map_data = _heights
	var collision := CollisionShape3D.new()
	collision.shape = map
	# Uniform scale keeps the height field aligned with the two-metre render grid.
	collision.scale = Vector3.ONE * STEP
	var body := StaticBody3D.new()
	body.name = "Hills"
	body.position.z = _north + Route.LENGTH / 2
	body.set_meta(&"footstep_surface", plan.footstep_surface)
	body.add_child(collision)
	if _opening.has_area():
		var left := _opening.position.x
		var right := _opening.end.x
		var north := _opening.position.y
		var south := _opening.end.y
		collision.disabled = true
		for region in [Rect2i(0, 0, COLUMNS - 1, north),
				Rect2i(0, south, COLUMNS - 1, ROWS - 1 - south),
				Rect2i(0, north, left, south - north),
				Rect2i(right, north, COLUMNS - 1 - right, south - north)]:
			await budget.pause()
			_add_collision_region(body, region)
	ground.add_child(body)
	for row in range(BAND, ROWS - 1, BAND):
		await budget.pause()
		var part := _terrain_band(row)
		part.material_override = ground.material_override
		part.name = "Band%d" % row
		ground.add_child(part)


func _add_collision_region(body: StaticBody3D, region: Rect2i) -> void:
	var heights := PackedFloat32Array()
	var width := region.size.x + 1
	var depth := region.size.y + 1
	for row in range(region.position.y, region.end.y + 1):
		var start := row * COLUMNS + region.position.x
		heights.append_array(_heights.slice(start, start + width))
	var map := HeightMapShape3D.new()
	map.map_width = width
	map.map_depth = depth
	map.map_data = heights
	var collision := CollisionShape3D.new()
	collision.shape = map
	collision.scale = Vector3.ONE * STEP
	collision.position = Vector3((region.position.x + region.size.x * 0.5) * STEP - Route.WIDTH * 0.5,
			0, _north + (region.position.y + region.size.y * 0.5) * STEP - body.position.z)
	body.add_child(collision)


func _ground_y(x: float, z: float) -> float:
	var u := (x + Route.WIDTH * 0.5) / STEP
	var v := (z - _north) / STEP
	var i := floori(v) * COLUMNS + floori(u)
	u -= floorf(u)
	v -= floorf(v)
	var a := _heights[i]
	var b := _heights[i + 1]
	var c := _heights[i + COLUMNS]
	var d := _heights[i + COLUMNS + 1]
	if u + v > 1:
		return STEP * (d + (c - d) * (1 - u) + (b - d) * (1 - v))
	return STEP * (a + (b - a) * u + (c - a) * v)


func _steep(x: float, z: float) -> bool:
	var i := floori((z - _north) / STEP) * COLUMNS + floori((x + Route.WIDTH * 0.5) / STEP)
	var low := minf(minf(_heights[i], _heights[i + 1]), minf(_heights[i + COLUMNS], _heights[i + COLUMNS + 1]))
	var high := maxf(maxf(_heights[i], _heights[i + 1]), maxf(_heights[i + COLUMNS], _heights[i + COLUMNS + 1]))
	return high - low > 0.88


func _woodland(plants: Vegetation, local_trees: Dictionary) -> void:
	for row in range(3, Route.LENGTH, 6):
		if sampling and sampling.cancelled():
			return
		var z := _north + row + _rng.randf_range(-1.9, 1.9)
		var trail := plan.byway_at(z)
		for col in range(-198, 199, 6):
			var x := col + _rng.randf_range(-1.9, 1.9)
			var on_trail := trail != null and Byway.contains(trail.profile, x, z)
			var trees: Dictionary = trail.profile.trees if on_trail else local_trees
			var bank := plan.bank_distance(x, z)
			if absf(x - plan.road_x(z)) < trees.clearance * plan.road_stretch(z) or bank < 7:
				continue
			if plan.reserved(x, z, 2.0) or plan.is_clearing(x, z) or plan.is_orchard(x, z, 3.0):
				continue
			var shade := plan.forest(x, z)
			if bank < 22:
				shade = 0.85
			if _rng.randf() > shade * trees.density:
				continue
			var point := Vector3(x, _ground_y(x, z), z)
			if point.y > 24 or _steep(x, z):
				continue
			var species: String = "Fir" if point.y > 8 and not on_trail else trees.species[0]
			if trees.species.size() > 1 and _rng.randf() < 0.4:
				var last: int = trees.species.size() - 1
				species = trees.species[_rng.randi_range(1, last) if last > 1 else 1]
			plants.add_tree(species, point, _rng.randf_range(0.78, 1.45))


func _scatter(kind: String, p: Vector3, size: float) -> void:
	if not _props.has(kind):
		_props[kind] = []
	_props[kind].append(Vector4(p.x, p.y, p.z, size))


func _end_cliff() -> void:
	_rng = plan.random_stream("talus", zone)
	for i in 64:
		var z := _rng.randf_range(11, 16)
		z = -z if zone == 0 else -Route.TOTAL + z
		var x := plan.road_x(z) + _rng.randf_range(-48, 48)
		var size := _rng.randf_range(1.35, 3.75)
		for fragment in 4:
			_scatter("Boulder", Vector3(x, _ground_y(x, z) - size * 0.14, z), size)
			x += _rng.randf_range(-size, size)
			z += (1 if zone else -1) * size * 0.57
			size *= 0.55


func _tuft(tile: Tile, p: Vector3, size: float, hue: float, dry := 0.0) -> void:
	var basis := Basis(Vector3.UP, _rng.randf() * TAU)
	tile.poses.append(Transform3D(basis.scaled(Vector3.ONE * size), p))
	tile.variation.append(Color(_rng.randf(), hue, dry))


func _trail_verges(trail: Byway, path: Curve2D, id: int) -> void:
	# Distribute on the arc, even where an entrance runs east-west. Clip
	# individual instances to their terrain strip at the two shared seams.
	var dry := trail.side > 0
	for start in range(0, ceili(path.get_baked_length()), Grass.TILE):
		if sampling and sampling.cancelled():
			return
		var center := path.sample_baked(start + Grass.TILE * 0.5)
		if center.y < _north - 24 or center.y > _north + Route.LENGTH + 24:
			continue
		var tile := Tile.new()
		tile.index = Vector2i(id * trail.side, start)
		for i in (476 if dry else 864):
			var d := start + _rng.randf() * Grass.TILE
			if d >= path.get_baked_length():
				continue
			var track := path.sample_baked(d)
			var normal := (path.sample_baked(d + 1) - path.sample_baked(d - 1)).orthogonal().normalized()
			var offset := _rng.randf_range(2.42, 13)
			var p := track + normal * offset * (-1 if i % 2 else 1)
			if p.y < _north or p.y >= _north + Route.LENGTH or absf(p.x - plan.road_x(p.y)) < 11.5:
				continue
			# Along each bend the perpendicular distance is already known.
			# Only at the T junction can another stretch be closer.
			var near_fork := p.distance_squared_to(trail.fork) < 24 * 24
			var dist := trail.distance_to_road(p.x, p.y) if near_fork else offset
			if trail.reserved(p.x, p.y, 0.3, dist) or plan.paving(p.x, p.y) > 0.08:
				continue
			var point := Vector3(p.x, _ground_y(p.x, p.y), p.y)
			if point.y > trail.elevation(track.x, track.y) + 6 or _steep(p.x, p.y):
				continue
			var roll := _rng.randf()
			if dry and dist > 5.3 and roll < 0.032:
				_scatter("Boulder", point, _rng.randf_range(0.34, 1.64))
			elif not dry and roll < 0.069:
				_scatter("Flowers", point, _rng.randf_range(0.83, 1.46))
			elif dist > 7 and roll > 0.98:
				_scatter("Shrub", point, _rng.randf_range(0.47, 1.14))
			var vigor := 0.81 if dry else 1.13
			_tuft(tile, point, vigor * _rng.randf_range(0.5, 1.14), _rng.randf(), float(dry))
		if not tile.poses.is_empty():
			_tiles.append(tile)


func _verges(scree: float) -> bool:
	# Keep the dense animated blades near the road and cull in short sections.
	for row in range(0, Route.LENGTH, Grass.TILE):
		if sampling and not sampling.advance(8):
			return false
		var tile := Tile.new()
		tile.index = Vector2i(0, row)
		for i in 1536:
			var z := _north + row + _rng.randf_range(0.01, Grass.TILE - 0.01)
			var offset := _rng.randf_range(-13, 13) if i < 1152 else _rng.randf_range(-42, 42)
			var x := plan.road_x(z) + offset
			var bank := plan.bank_distance(x, z)
			if bank < 6.5 or plan.reserved(x, z, 0.32) or plan.paving(x, z) > 0.08:
				continue
			var p := Vector3(x, _ground_y(x, z), z)
			if minf(-z, Route.TOTAL + z) < 19:
				continue
			if absf(offset) < 2.4:
				if _rng.randf() < 0.04 and bank > 7.5:
					_scatter("Gravel", p, _rng.randf_range(0.45, 1.1))
				continue
			if absf(offset) < 2.7 * plan.road_stretch(z):
				continue
			# Scatter loose rock at the foot of the cliffs, away from the track.
			if scree > 0 and p.y > 7 and p.y < plan.road_height(z) + 6 \
					and absf(offset) > 5 and _rng.randf() < scree * 0.14:
				var radius := _rng.randf_range(0.33, minf(3.1, absf(offset) * 0.14))
				# Keep loose stones off vertical faces and seat their bases in the scree.
				if absf(offset) > 3.2 * plan.road_stretch(z) + 1.6 * radius \
						and not _steep(x, z) and not plan.reserved(x, z, radius * 1.6):
					_scatter("Boulder", p - Vector3.UP * 0.082 * radius, radius)
			if p.y > 19 or (p.y > 11 and _rng.randf() < smoothstep(11, 19, p.y)):
				continue
			if absf(offset) > 8 and _rng.randf() < 0.025 and not plan.reserved(x, z, 1.5) \
					and not plan.is_orchard(x, z, 1.5) and not _steep(x, z):
				_scatter("Shrub", p, _rng.randf_range(0.56, 1.27))
			if i < 1152 and _rng.randf() < smoothstep(9, 14, absf(offset)):
				continue
			if i % 18 == 0 and absf(offset) > 3.7 * plan.road_stretch(z) and p.y < 12.0 \
					and plan.forest(x, z) > 0.56 and not _steep(x, z):
				_scatter("Fern", p, 0.93 + 0.33 * sin(x * 1.89 + z * 0.616))
			if _rng.randf() < (0.12 if plan.is_clearing(x, z) else 0.018):
				_scatter("Flowers", p, 0.92)
			var hue := _rng.randf_range(0.19, 0.82)
			_tuft(tile, p, _rng.randf_range(0.6, 1.2), hue, 0.68 if scree else Day.weather(z) * 0.45)
		if not tile.poses.is_empty():
			_tiles.append(tile)
	return true


# Outside the road verge, sow clusters in two-dimensional batches. Testing a
# generous footprint once per patch keeps all blades clear of cultivated land
# without repeating the road and plot queries for every instance.
func _outskirts() -> void:
	_rng = plan.random_stream("pasture", zone)
	for row in range(0, Route.LENGTH, 32):
		if sampling and sampling.cancelled():
			return
		for col in range(-224, 224, 32):
			var tile := Tile.new()
			tile.index = Vector2i(col + 512, row)
			for patch in 72:
				var z := clampf(_north + row + _rng.randf() * 32, _north + 2.15, _north + Route.LENGTH - 2.15)
				var x := col + _rng.randf() * 32
				var distance := absf(x - plan.road_x(z))
				if distance < 25 or _steep(x, z):
					continue
				var height := _ground_y(x, z)
				if height > 19 or minf(-z, Route.TOTAL + z) < 20.0:
					continue
				var density := smoothstep(25.0, 42.0, distance) * (1.0 - smoothstep(12, 19, height))
				var bank := plan.bank_distance(x, z)
				if _rng.randf() > density or bank < 9.0 \
						or plan.reserved(x, z, 2.6) or plan.trail_distance(x, z) < 6.0:
					continue
				var p := Vector3(x, height, z)
				var shade := plan.forest(x, z)
				var hue := _rng.randf_range(0.18, 0.8)
				var roll := _rng.randf()
				if roll < 0.084 and not plan.is_orchard(x, z, 2.0) and not plan.is_clearing(x, z):
					_scatter("Shrub", p, _rng.randf_range(0.55, 1.28))
				elif roll < 0.24:
					_scatter("Fern" if shade > 0.54 else "Flowers", p, _rng.randf_range(0.66, 1.14))
				for blade in _rng.randi_range(7, 14):
					var spot := Vector2.from_angle(_rng.randf() * TAU) * sqrt(_rng.randf()) * 2.1
					var px := x + spot.x
					var pz := z + spot.y
					# The river bends across a patch. Its edge need not be
					# parallel to the row used for the centre sample.
					if _steep(px, pz) or (bank < 13.0 and plan.bank_distance(px, pz) < 6.55):
						continue
					var point := Vector3(px, _ground_y(px, pz), pz)
					_tuft(tile, point, _rng.randf_range(0.71, 1.36), hue + _rng.randf() * 0.12,
							(1.0 - shade) * 0.45)
			if not tile.poses.is_empty():
				_tiles.append(tile)
