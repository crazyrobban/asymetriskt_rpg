extends Node3D
## A small, fixed hillside for fast retries without generating the North Road.

const Terrain := preload("res://levels/world/terrain.gd")
const Vegetation := preload("res://levels/world/vegetation.gd")
const Village := preload("res://levels/world/settlement.gd")
const Craft := preload("res://levels/world/architecture.gd")
const WORLD_SEED := 164
const HALF := 68
const YARD := Vector2(16.0, 12.0)

var _sails: Node3D


func _ready() -> void:
	_hills()
	_walls()
	var village := Village.new()
	village.prepare(self, WORLD_SEED)
	for side: int in [-1, 1]:
		village.house(Vector3(side * 20.25, 0, 4), -side, true)
		village.house(Vector3(side * 20.25, 0, -6.23), -side, false)
		village.house(Vector3(side * 8.91, 0, 17.45), -side, false)
	_sails = village.mill_at(Vector3(-12.15, 0, -18.60))
	var garden := Vegetation.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = WORLD_SEED
	garden.seed_plants(WORLD_SEED)
	for i in 550:
		var x := rng.randf_range(-63, 63)
		var z := rng.randf_range(-63, 63)
		if maxf(absf(x), absf(z)) < 24:
			continue
		var point := Vector3(x, _height(x, z), z)
		garden.add_prop(["Fir", "Spruce", "Birch"][i % 3], point, rng.randf_range(0.73, 1.65))
	for side: int in [-1, 1]:
		garden.add_prop("Oak", Vector3(side * 13.55, 0, 15.4), 1.26)
		garden.add_prop("Blossom", Vector3(side * 14.68, 0, -9.93), 1.07)
		Craft.column(self, Vector3(side * 14.68, 0, -9.93), 0.39, 3.2, "CherryTree")
		garden.add_prop("Oak", Vector3(side * 6.32, 0, -16.9), 1.27)
		for i in 88:
			var p := Vector3(side * rng.randf_range(14.08, 15.78), 0, rng.randf_range(-11.5, 11.5))
			garden.add_prop("Flowers" if i % 2 else "Fern", p, rng.randf_range(0.63, 1.10))
	await garden.finish(self, Rect2(-HALF, -HALF, HALF * 2, HALF * 2))


func _process(delta: float) -> void:
	_sails.rotate_z(delta * 0.31)


func _height(x: float, z: float) -> float:
	var distance := maxf(absf(x), absf(z))
	var valley := smoothstep(0, 28, absf(x - 0.08 * z))
	var relief := 0.61 + 0.16 * sin(x * 0.25 + 0.06 * z) + 0.14 * cos(z * 0.29 - x * 0.073)
	return smoothstep(24, 69, distance) * (8.0 + valley * 26.0) * relief


func _hills() -> void:
	var heights := PackedFloat32Array()
	var vertices := PackedVector3Array()
	var road := PackedVector2Array()
	var vegetation := PackedVector2Array()
	var indices := PackedInt32Array()
	var row := HALF * 2 + 1
	for z in range(-HALF, HALF + 1):
		for x in range(-HALF, HALF + 1):
			var i := vertices.size()
			heights.append(_height(x, z))
			vertices.append(Vector3(x, heights[i], z))
			road.append(Vector2(x, 20.0))
			var distance := maxf(absf(x) - YARD.x + 2.4, absf(z) - YARD.y + 0.62)
			vegetation.append(Vector2(0.44, smoothstep(-1.0, 1.0, distance) - 1.0))
			if x < HALF and z < HALF:
				indices.append_array(PackedInt32Array([i, i + 1, i + row, i + row, i + 1, i + row + 1]))
	var colors := PackedColorArray()
	var normals := Terrain.grid_normals(vertices, row, colors)
	var ground := Terrain.surface(vertices, indices, road, vegetation, Terrain.Ground, colors, normals)
	ground.name = "Terrain"
	ground.material_override.set_shader_parameter("water_level", -2.0)
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)
	var map := HeightMapShape3D.new()
	map.map_width = row
	map.map_depth = row
	map.map_data = heights
	var base := StaticBody3D.new()
	base.name = "Hills"
	base.set_meta(&"footstep_surface", &"stone")
	var collision := CollisionShape3D.new()
	collision.shape = map
	base.add_child(collision)
	ground.add_child(base)


func _walls() -> void:
	var wall := Craft.new()
	for i in 4:
		var facing := Basis(Vector3.UP, i * PI / 2.0)
		var center := facing.z * (YARD.y if i % 2 == 0 else YARD.x)
		var span := 2.0 * (YARD.x if i % 2 == 0 else YARD.y)
		wall.box(center + Vector3.UP * 0.61, Vector3(span, 1.28, 0.47), Craft.ASHLAR, facing)
		wall.box(center + Vector3.UP * 1.27, Vector3(span, 0.14, 0.55), Craft.TRIM, facing)
		var posts := int(span / 4.0)
		for j in posts:
			var p := center + facing.x * (4 * j - span * 0.5)
			wall.box(p + Vector3.UP * 0.82, Vector3(0.72, 1.73, 0.72), Craft.ASHLAR)
			wall.box(p + Vector3.UP * 1.69, Vector3(0.79, 0.16, 0.79), Craft.TRIM)
			wall.lantern(p + Vector3.UP * 2.12, 1.30)
		var size := (facing * Vector3(span + 0.58, 24.0, 0.55)).abs()
		var rail := Craft.solid(self, center + Vector3.UP * 11.8, size, "Boundary")
		rail.collision_layer = 8
	wall.place(self, "GardenWall")
