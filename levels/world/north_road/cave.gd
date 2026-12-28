extends RefCounted
## A small, connected cave above the heightmap, with a walk-in entrance.

const Geometry := preload("res://levels/world/geometry.gd")
const CELL := 4.0
const HEIGHT := 4.8
const WALL := 1.4
const ROCK := Color("625e56")
const FLOOR := Color("716b60")

var entrance: Vector3
var cells := {}
var chambers: Array[Vector2i] = []
var bounds: Rect2
var seed_value: int


func _init(origin: Vector3, value: int) -> void:
	entrance = origin
	seed_value = value
	var rng := RandomNumberGenerator.new()
	rng.seed = value
	# Each chamber grows from the previous one, so there are no isolated rooms.
	var cursor := Vector2i.ZERO
	cells[cursor] = true
	for room in 3:
		var distance := rng.randi_range(3, 5)
		for i in distance:
			cursor.x += 1
			cells[cursor] = true
		if room > 0:
			var direction := -1 if rng.randi() % 2 == 0 else 1
			for i in rng.randi_range(1, 2):
				cursor.y += direction
				cells[cursor] = true
		chambers.append(cursor)
		for x in range(-1, 2):
			for z in range(-1, 2):
				cells[cursor + Vector2i(x, z)] = true
	var low := Vector2i.ZERO
	var high := Vector2i.ZERO
	for cell: Vector2i in cells:
		low.x = mini(low.x, cell.x)
		low.y = mini(low.y, cell.y)
		high.x = maxi(high.x, cell.x)
		high.y = maxi(high.y, cell.y)
	bounds = Rect2(Vector2(low) * CELL - Vector2.ONE * (CELL * 0.5 + WALL),
			Vector2(high - low) * CELL + Vector2.ONE * (CELL + WALL * 2.0))


func distance(x: float, z: float) -> float:
	var p := Vector2(x - entrance.x, z - entrance.z)
	var q := p.clamp(bounds.position, bounds.end)
	return p.distance_to(q)


func contains(x: float, z: float) -> bool:
	var local := Vector2(x - entrance.x, z - entrance.z) / CELL
	return cells.has(Vector2i(roundi(local.x), roundi(local.y)))


static func _facet(rock: Geometry, a: Vector3, b: Vector3, c: Vector3, normal: Vector3, color: Color) -> void:
	if (b - a).cross(c - a).dot(normal) < 0:
		rock.triangle(a, c, b, color)
	else:
		rock.triangle(a, b, c, color)


static func _rough_face(rock: Geometry, corners: Array[Vector3], middle: Vector3,
		normal: Vector3, rng: RandomNumberGenerator) -> void:
	for i in 4:
		_facet(rock, corners[i], corners[(i + 1) % 4], middle, normal,
				ROCK.darkened(rng.randf_range(0.02, 0.19)))


func build(parent: Node3D) -> void:
	var root := Node3D.new()
	root.name = "Cave"
	root.position = entrance
	parent.add_child(root)
	root.add_to_group("caves")
	var rock := Geometry.new()
	var floor_mesh := Geometry.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for cell: Vector2i in cells:
		var p := Vector3(cell.x * CELL, 0, cell.y * CELL)
		# The shared square edges meet exactly; there are no walls between cells.
		rock.box(p + Vector3.UP * (HEIGHT + 1.0), Vector3(CELL, 2.0, CELL),
				ROCK.darkened(rng.randf_range(0.0, 0.13)))
		var ceiling := p + Vector3.UP * (HEIGHT - 0.02)
		var corners: Array[Vector3] = [ceiling + Vector3(-2, 0, -2), ceiling + Vector3(-2, 0, 2),
				ceiling + Vector3(2, 0, 2), ceiling + Vector3(2, 0, -2)]
		_rough_face(rock, corners, ceiling + Vector3.DOWN * rng.randf_range(0.2, 0.7),
				Vector3.DOWN, rng)
		rock.crown(p + Vector3.UP * 6.8, Vector3(3.0, rng.randf_range(1.3, 2.8), 3.0),
				ROCK.darkened(rng.randf_range(0.0, 0.12)))
		floor_mesh.quad(p + Vector3(-2, 0.025, -2), p + Vector3(-2, 0.025, 2),
				p + Vector3(2, 0.025, 2), p + Vector3(2, 0.025, -2), FLOOR)
		for direction: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if cells.has(cell + direction) or (cell == Vector2i.ZERO and direction == Vector2i.LEFT):
				continue
			var offset := Vector3(direction.x, 0, direction.y) * CELL * 0.5
			var size := Vector3(WALL, HEIGHT + 2.0, CELL + WALL) if direction.x != 0 \
					else Vector3(CELL + WALL, HEIGHT + 2.0, WALL)
			rock.box(p + offset + Vector3.UP * ((HEIGHT + 2.0) * 0.5), size, ROCK.darkened(0.08))
			var outward := Vector3(direction.x, 0, direction.y)
			var tangent := Vector3(-outward.z, 0, outward.x)
			var face := p + outward * (CELL * 0.5 - WALL * 0.5 - 0.02)
			var edge := tangent * CELL * 0.5
			var wall_corners: Array[Vector3] = [face - edge, face + edge,
					face + edge + Vector3.UP * HEIGHT, face - edge + Vector3.UP * HEIGHT]
			var middle := face - outward * rng.randf_range(0.22, 0.38) + Vector3.UP * rng.randf_range(1.9, 2.9)
			_rough_face(rock, wall_corners, middle, -outward, rng)
			rock.crown(p + offset * 1.35 + Vector3.UP * 2.8, Vector3(1.55, 2.8, 1.55),
					ROCK.darkened(rng.randf_range(0.02, 0.16)))
	for side in [-1, 1]:
		rock.crown(Vector3(-2.2, 2.0, side * 2.6), Vector3(1.4, 2.9, 1.4), ROCK.darkened(0.1))
	var mesh := rock.place(root, "Rock")
	var body := StaticBody3D.new()
	body.name = "CaveRock"
	body.set_meta(&"footstep_surface", &"stone")
	var shape := CollisionShape3D.new()
	var collision := mesh.mesh.create_trimesh_shape()
	collision.backface_collision = true
	shape.shape = collision
	body.add_child(shape)
	root.add_child(body)
	floor_mesh.place(root, "StoneFloor")
	for cell in chambers:
		var light := OmniLight3D.new()
		light.position = Vector3(cell.x * CELL, HEIGHT - 0.6, cell.y * CELL)
		light.light_color = Color("e4c59c")
		light.light_energy = 0.8
		light.omni_range = 11.0
		root.add_child(light)
