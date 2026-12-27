extends RefCounted

const Route := preload("res://levels/world/north_road/route.gd")
const Layout := preload("res://levels/world/valley_layout.gd")
const Terrain := preload("res://levels/world/terrain.gd")
const Grass := preload("res://levels/world/grass.gd")
const Vegetation := preload("res://levels/world/vegetation.gd")
const STEP := 2
const COLUMNS := Route.WIDTH / STEP + 1
const ROWS := Route.LENGTH / STEP + 1

var plan: Route
var _rng := RandomNumberGenerator.new()
var _heights := PackedFloat32Array()
var _north: int


func build(root: Node3D, route: Route, zone: int, reflection: Texture2D) -> void:
	plan = route
	_north = -(zone + 1) * Route.LENGTH
	_rng.seed = hash([plan.seed_value, Route.ZONES[zone].id])
	_ground(root)
	var plants := Vegetation.new()
	plants.prepare(root, _rng.seed)
	for site in plan.sites:
		if Route.zone_at(site.point.y) == zone:
			plants.crops(site.fields)
	for crossing in plan.crossings:
		if Route.zone_at(crossing.y) != zone:
			continue
		var river := plan.river_z.bind(crossing)
		Terrain.water(root, river, 224, reflection)
		for i in 310:
			var x := _rng.randf_range(-158, 158)
			if absf(x - crossing.x) < 4:
				continue
			var z := plan.river_z(x, crossing) + _rng.randf_range(4.6, 6.4) * (-1 if i % 2 else 1)
			plants.add_prop("Boulder", Vector3(x, _ground_y(x, z), z), _rng.randf_range(0.28, 1.1))
	var profile: Dictionary = Route.ZONES[zone]
	_woodland(plants, profile.trees)
	_verges(root, plants, profile.terrain.scree)
	plants.finish(root)


func _ground(root: Node3D) -> void:
	var vertices := PackedVector3Array()
	var lanes := PackedVector2Array()
	var cover := PackedVector2Array()
	var indices := PackedInt32Array()
	for row in ROWS:
		var z := _north + row * STEP
		var center := plan.road_x(z)
		var stretch := plan.road_stretch(z)
		for col in COLUMNS:
			var x := col * STEP - Route.WIDTH / 2
			var y := plan.height(x, z)
			var i := vertices.size()
			vertices.append(Vector3(x, y, z))
			_heights.append(y / STEP)
			lanes.append(Vector2((x - center) / stretch, plan.bank_distance(x, z)))
			cover.append(Vector2(plan.forest(x, z), float(plan.is_field(x, z))))
			if row + 1 < ROWS and col + 1 < COLUMNS:
				indices.append_array(PackedInt32Array([i, i + 1, i + COLUMNS,
						i + COLUMNS, i + 1, i + COLUMNS + 1]))
	var ground := Terrain.surface(vertices, indices, lanes, cover, Terrain.Ground)
	ground.name = "Terrain"
	ground.material_override.set_shader_parameter("water_level", Layout.WATER_LEVEL)
	ground.material_override.set_shader_parameter("route_length", float(Route.TOTAL))
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ground)
	var map := HeightMapShape3D.new()
	map.map_width = COLUMNS
	map.map_depth = ROWS
	map.map_data = _heights
	var collision := CollisionShape3D.new()
	collision.shape = map
	# Uniform scale keeps the height field aligned with the two-metre render grid.
	collision.scale = Vector3.ONE * STEP
	var body := StaticBody3D.new()
	body.position.z = _north + Route.LENGTH / 2
	body.set_meta(&"footstep_surface", plan.footstep_surface)
	body.add_child(collision)
	ground.add_child(body)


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


func _woodland(plants: Vegetation, trees: Dictionary) -> void:
	for row in range(3, Route.LENGTH, 6):
		var z := _north + row + _rng.randf_range(-1.9, 1.9)
		for col in range(-174, 175, 6):
			var x := col + _rng.randf_range(-1.9, 1.9)
			var bank := plan.bank_distance(x, z)
			if absf(x - plan.road_x(z)) < trees.clearance * plan.road_stretch(z) or bank < 7:
				continue
			if plan.reserved(x, z, 2.0) or plan.is_clearing(x, z):
				continue
			var shade := plan.forest(x, z)
			if bank < 22:
				shade = 0.85
			if _rng.randf() > shade * trees.density:
				continue
			var point := Vector3(x, _ground_y(x, z), z)
			if point.y > 24:
				continue
			var species: String = "Fir" if point.y > 8 else trees.species[0]
			if trees.species.size() > 1 and _rng.randf() < 0.4:
				var last: int = trees.species.size() - 1
				species = trees.species[_rng.randi_range(1, last) if last > 1 else 1]
			plants.add_tree(species, point, _rng.randf_range(0.78, 1.45))


func _verges(root: Node3D, plants: Vegetation, scree: float) -> void:
	# Keep the dense animated blades near the road and cull in short sections.
	var grass := Grass.new()
	grass.name = "Verge"
	root.add_child(grass)
	grass.follow_settings()
	for row in range(0, Route.LENGTH, Grass.TILE):
		var transforms: Array[Transform3D] = []
		var variation := PackedColorArray()
		for i in 1536:
			var z := _north + row + _rng.randf_range(0.01, Grass.TILE - 0.01)
			var offset := _rng.randf_range(-13, 13) if i < 1152 else _rng.randf_range(-42, 42)
			var x := plan.road_x(z) + offset
			var bank := plan.bank_distance(x, z)
			if bank < 6.5 or plan.reserved(x, z, 0.32):
				continue
			var p := Vector3(x, _ground_y(x, z), z)
			if absf(offset) < 2.4:
				if _rng.randf() < 0.04 and bank > 7.5:
					plants.add_prop("Gravel", p, _rng.randf_range(0.45, 1.1))
				continue
			if absf(offset) < 2.7 * plan.road_stretch(z):
				continue
			# Scatter loose rock at the foot of the cliffs, away from the track.
			if scree > 0 and p.y > 7 and p.y < plan.road_height(z) + 6 \
					and absf(offset) > 5 and _rng.randf() < scree * 0.14:
				var radius := _rng.randf_range(0.33, minf(3.1, absf(offset) * 0.14))
				if absf(offset) > 3.2 * plan.road_stretch(z) + 1.6 * radius and not plan.reserved(x, z, radius * 1.6):
					plants.add_prop("Boulder", p, radius)
			if p.y > 19 or (p.y > 11 and _rng.randf() < smoothstep(11, 19, p.y)):
				continue
			if absf(offset) > 8 and _rng.randf() < 0.025 and not plan.reserved(x, z, 1.5):
				plants.add_prop("Shrub", p, _rng.randf_range(0.56, 1.27))
			if i < 1152 and _rng.randf() < smoothstep(9, 14, absf(offset)):
				continue
			if _rng.randf() < (0.12 if plan.is_clearing(x, z) else 0.018):
				plants.add_prop("Flowers", p, 0.92)
			var basis := Basis(Vector3.UP, _rng.randf() * TAU)
			transforms.append(Transform3D(basis.scaled(Vector3.ONE * _rng.randf_range(0.6, 1.2)), p))
			variation.append(Color(_rng.randf(), _rng.randf_range(0.19, 0.82), 0))
		if not transforms.is_empty():
			grass.upload(0, row, transforms, variation)
