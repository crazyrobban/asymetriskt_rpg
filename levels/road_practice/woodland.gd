extends Node3D
## A small, fixed stretch of the North Road. Keep the centre level for foot
## contact and leave the shoulder camera room to swing behind the player.

const Terrain := preload("res://levels/world/terrain.gd")
const Vegetation := preload("res://levels/world/vegetation.gd")
const Grass := preload("res://levels/world/grass.gd")
const Masonry := preload("res://levels/world/architecture.gd")
const Fire := preload("res://levels/world/north_road/havens/embers.gd")
const HALF := 40
const WORLD_SEED := 714
const STONE := Color("7b7880", 0.2)

var tracks := preload("res://levels/world/tracks.gd").new()
var _dust := QuadMesh.new()
var _rng := RandomNumberGenerator.new()
var _wind := Grass.material()
var _wake := Vector3.ZERO


func _ready() -> void:
	add_child(tracks)
	_prepare_dust()
	_rng.seed = WORLD_SEED
	_ground()
	_scenery()
	var woods := Vegetation.new()
	woods.seed_plants(WORLD_SEED)
	# Behind the arch, the road bends out of sight between two hills.
	for i in 310:
		var p := _point(HALF)
		if _clearing(p) < 3.2 or absf(_lane(p.x, p.z)) < 3.4:
			continue
		var kind := "Spruce" if i % 3 else "Fir"
		if i % 7 == 0:
			kind = "Birch"
		woods.add_prop(kind, p, _rng.randf_range(0.75, 1.65))
	for i in 770:
		var p := _point(24)
		var d := _clearing(p)
		if d > 0.8 and absf(_lane(p.x, p.z)) > 2.4:
			if d < 4.0 and i % 2:
				woods.add_prop("Boulder", p, _rng.randf_range(0.51, 1.21))
			else:
				woods.add_prop("Shrub" if i % 2 else "Fern", p, _rng.randf_range(0.64, 1.23))
		elif absf(p.x) > 4.5 and i % 4 == 0:
			woods.add_prop("Flowers", p, _rng.randf_range(0.42, 0.71))
		else:
			woods.add_prop("Gravel", p, _rng.randf_range(0.26, 0.92))
	await woods.finish(self, Rect2(-HALF, -HALF, HALF * 2, HALF * 2))
	_grass()


func disturb(point: Vector3, delta: float) -> void:
	_wake = _wake.lerp(point, 1.0 - exp(-6.0 * delta))
	_wind.set_shader_parameter("walker", point)
	_wind.set_shader_parameter("trail", _wake)


func _clearing(p: Vector3) -> float:
	return maxf(absf(p.x) - 8.5, absf(p.z) - 12.0)


func _point(radius: float) -> Vector3:
	var x := _rng.randf_range(-radius, radius)
	var z := _rng.randf_range(-radius, radius)
	return Vector3(x, _height(x, z), z)


func _lane(x: float, z: float) -> float:
	return x + 0.27 * sin(z * 0.33) + 10.0 * smoothstep(13.0, 38.0, absf(z)) * signf(z)


func _height(x: float, z: float) -> float:
	var slope := maxf(_clearing(Vector3(x, 0, z)) - 1.3, 0.0)
	var ridge := smoothstep(2.0, 10.0, absf(_lane(x, z)))
	return slope * (0.12 + ridge * (0.31 + 0.16 * sin(x * 0.28 + z * 0.36)))


func _surface(point: Vector3, _normal: Vector3) -> StringName:
	return &"dirt" if absf(_lane(point.x, point.z)) < 2.2 else &"grass"


func _ground() -> void:
	var vertices := PackedVector3Array()
	var road := PackedVector2Array()
	var trees := PackedVector2Array()
	var indices := PackedInt32Array()
	var heights := PackedFloat32Array()
	var row := HALF * 2 + 1
	for z in range(-HALF, HALF + 1):
		for x in range(-HALF, HALF + 1):
			var i := vertices.size()
			var y := _height(x, z)
			heights.append(y)
			vertices.append(Vector3(x, y, z))
			road.append(Vector2(_lane(x, z), 20.0))
			trees.append(Vector2(0.57, 0.0))
			if x < HALF and z < HALF:
				indices.append_array(PackedInt32Array([i, i + 1, i + row, i + row, i + 1, i + row + 1]))
	var tints := PackedColorArray()
	var normals := Terrain.grid_normals(vertices, row, tints)
	var ground := Terrain.surface(vertices, indices, road, trees, Terrain.Ground, tints, normals)
	ground.name = "Terrain"
	ground.material_override.set_shader_parameter("water_level", -2.0)
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)
	var map := HeightMapShape3D.new()
	map.map_width = row
	map.map_depth = row
	map.map_data = heights
	var collision := CollisionShape3D.new()
	collision.shape = map
	var body := StaticBody3D.new()
	body.name = "Hills"
	body.collision_layer = 3
	body.set_meta(&"footstep_surface", _surface)
	body.add_child(collision)
	ground.add_child(body)


func _grass() -> void:
	var grass := Grass.new(_wind)
	add_child(grass)
	grass.follow_settings()
	var stems: Array[Transform3D] = []
	var colors := PackedColorArray()
	for i in 7200:
		var p := _point(16)
		var verge := smoothstep(1.9, 6.7, absf(_lane(p.x, p.z)))
		if verge < 0.1:
			continue
		var height := (0.36 + 0.61 * verge) * _rng.randf_range(0.51, 0.96)
		var rot := Basis(Vector3.UP, _rng.randf_range(0.0, TAU))
		stems.append(Transform3D(rot.scaled(Vector3.ONE * height), p))
		colors.append(Color(_rng.randf(), _rng.randf_range(0.05, 0.72), 0.28))
	grass.upload(-16, -16, stems, colors)


func _scenery() -> void:
	var wall := Masonry.new()
	for side in [-1, 1]:
		var across := float(side)
		for i in range(-4, 5):
			var p := Vector3(8.8 * across, 0, 2.8 * i)
			_post(wall, p, i % 3 == 0)
			if i < 4:
				for y in [0.34, 0.79]:
					wall.box(p + Vector3(0, y, 1.4), Vector3(0.11, 0.14, 2.8), Masonry.OAK)
		for end: int in [-1, 1]:
			var z := 12.65 * end
			_pier(wall, Vector3(3.35 * across, 0, z), -end)
			for i in 4:
				var p := Vector3((4.3 + i * 1.4) * across, 0, z)
				for course in 4 - i:
					wall.box(p + Vector3(0, 0.24 + 0.5 * course, 0), Vector3(1.37, 0.482, 1.0),
							STONE.darkened(_rng.randf_range(0, 0.17)))
		wall.arch(Vector3(0, 3.3, 12.65 * across), 2.8, 0.79, 1.21, STONE, 21)
		# A fallen gate bars the road at either end of the training ground.
		for height in [0.29, 0.74]:
			var p := Vector3(0, height, 12.15 * across)
			wall.box(p, Vector3(6.53, 0.23, 0.2), Masonry.OAK)
			for x in [-2.23, 2.23]:
				wall.box(p + Vector3.RIGHT * x, Vector3(0.22, 0.25, 0.23), Masonry.IRON)
		for x in [-2.4, -0.81, 0.81, 2.4]:
			_post(wall, Vector3(x, 0, 12.05 * across), false)
	wall.place(self, "Tollgate")


func _post(wall: Masonry, p: Vector3, lit: bool) -> void:
	wall.box(p + Vector3.UP * 0.53, Vector3(0.24, 1.14, 0.24), Masonry.PINE)
	wall.box(p + Vector3.UP, Vector3(0.27, 0.12, 0.27), Masonry.IRON)
	if lit:
		wall.taper(p + Vector3.UP * 1.1, 0.25, 0.18, 0.12, Masonry.IRON)
		wall.lantern(p + Vector3.UP * 1.45, 0.83)
		Fire.lamp(self, p + Vector3.UP * 1.45, 4.7, 2.5)


func _pier(wall: Masonry, p: Vector3, side: int) -> void:
	for i in 6:
		var size := 1.17 if i in [0, 5] else 1.04
		wall.box(p + Vector3.UP * (0.275 + 0.55 * i), Vector3(size, 0.54, size * 1.2),
				STONE.darkened(_rng.randf_range(0, 0.2)))
	for y in [0.62, 3.24]:
		wall.box(p + Vector3.UP * y, Vector3(1.41, 0.19, 1.54), Masonry.TRIM)
	var ledge := p + Vector3(0, 1.48, side * 0.81)
	wall.box(ledge, Vector3(0.37, 0.21, 0.57), Masonry.IRON)
	wall.taper(ledge, 0.22, 0.4, 0.31, Masonry.IRON, 8)
	wall.taper(ledge + Vector3.UP * 0.26, 0.39, 0.41, 0.07, Masonry.BRASS, 8)
	Fire.flame(self, ledge + Vector3.UP * 0.28, 0.48, 5.3)


func _prepare_dust() -> void:
	var soft := GradientTexture2D.new()
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	soft.gradient = Gradient.new()
	soft.gradient.colors = [Color.WHITE, Color(1, 1, 1, 0)]
	var material := StandardMaterial3D.new()
	material.albedo_texture = soft
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_dust.material = material


func scatter(point: Vector3, weight: float) -> void:
	var cloud := CPUParticles3D.new()
	cloud.emitting = false
	cloud.one_shot = true
	cloud.mesh = _dust
	cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cloud.explosiveness = 0.92
	cloud.amount = 18
	cloud.lifetime = lerpf(0.43, 0.74, weight)
	cloud.color_ramp = Gradient.new()
	cloud.color_ramp.colors = [Color(0.72, 0.50, 0.28, 0.16), Color(0.72, 0.64, 0.52, 0.0)]
	cloud.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	cloud.emission_sphere_radius = lerpf(0.08, 0.26, weight)
	cloud.direction = Vector3.UP
	cloud.spread = 79
	cloud.gravity = Vector3(0, -0.55, 0)
	cloud.initial_velocity_min = 0.14
	cloud.initial_velocity_max = lerpf(0.51, 1.21, weight)
	cloud.scale_amount_min = 0.19
	cloud.scale_amount_max = lerpf(0.32, 0.63, weight)
	add_child(cloud)
	cloud.global_position = point + Vector3.UP * 0.062
	cloud.finished.connect(cloud.queue_free)
	cloud.emitting = true
