extends RefCounted
## Connected chambers below the surface, reached by an open descending cut.

const Geometry := preload("res://levels/world/geometry.gd")
const CELL := 4.0
const HEIGHT := 4.8
const DEPTH := 12.8
const ROCK := Color("605b52")
const FLOOR := Color("736c60")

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
	# The entry and each new chamber extend the same connected path.
	for x in 6:
		cells[Vector2i(x, 0)] = true
	var cursor := Vector2i(5, 0)
	for room in 3:
		for i in rng.randi_range(3, 5):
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
	bounds = Rect2(Vector2(low) * CELL - Vector2.ONE * 3.0,
			Vector2(high - low) * CELL + Vector2.ONE * 6.0)


func distance(x: float, z: float) -> float:
	var p := Vector2(x - entrance.x, z - entrance.z)
	return p.distance_to(p.clamp(bounds.position, bounds.end))


func contains(x: float, z: float) -> bool:
	var local := Vector2(x - entrance.x, z - entrance.z) / CELL
	return cells.has(Vector2i(roundi(local.x), roundi(local.y)))


func floor_height(x: float) -> float:
	return entrance.y - minf(maxf(x - entrance.x + 2.0, 0.0) * 0.4, DEPTH)


static func _facet(rock: Geometry, a: Vector3, b: Vector3, c: Vector3, normal: Vector3, color: Color) -> void:
	if (b - a).cross(c - a).dot(normal) < 0:
		rock.triangle(a, c, b, color)
	else:
		rock.triangle(a, b, c, color)


static func _fan(rock: Geometry, corners: Array[Vector3], middle: Vector3,
		normal: Vector3, rng: RandomNumberGenerator) -> void:
	for i in 4:
		_facet(rock, corners[i], corners[(i + 1) % 4], middle, normal,
				ROCK.darkened(rng.randf_range(0.01, 0.16)))


func _floor(x: float) -> float:
	return floor_height(entrance.x + x) - entrance.y


func build(parent: Node3D) -> void:
	var root := Node3D.new()
	root.name = "Cave"
	root.position = entrance
	parent.add_child(root)
	root.add_to_group("caves")
	var rock := Geometry.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for cell: Vector2i in cells:
		var x := cell.x * CELL
		var z := cell.y * CELL
		var a := Vector3(x - 2, _floor(x - 2), z - 2)
		var b := Vector3(x - 2, _floor(x - 2), z + 2)
		var c := Vector3(x + 2, _floor(x + 2), z + 2)
		var d := Vector3(x + 2, _floor(x + 2), z - 2)
		rock.quad(a, b, c, d, FLOOR.darkened(rng.randf_range(0.0, 0.08)))
		if cell.x >= 2:
			var ceiling: Array[Vector3] = [a + Vector3.UP * HEIGHT, b + Vector3.UP * HEIGHT,
					c + Vector3.UP * HEIGHT, d + Vector3.UP * HEIGHT]
			var middle := Vector3(x, _floor(x) + HEIGHT - rng.randf_range(0.2, 0.7), z)
			_fan(rock, ceiling, middle, Vector3.DOWN, rng)
		for direction: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if cells.has(cell + direction) or (cell == Vector2i.ZERO and direction == Vector2i.LEFT):
				continue
			var outward := Vector3(direction.x, 0, direction.y)
			var tangent := Vector3(-outward.z, 0, outward.x)
			var center := Vector3(x, 0, z) + outward * 2.0
			var first := center - tangent * 2.0
			var last := center + tangent * 2.0
			first.y = _floor(first.x)
			last.y = _floor(last.x)
			var first_top := first + Vector3.UP * HEIGHT
			var last_top := last + Vector3.UP * HEIGHT
			if cell.x < 2:
				first_top.y = minf(first_top.y, 0.0)
				last_top.y = minf(last_top.y, 0.0)
			var corners: Array[Vector3] = [first, last, last_top, first_top]
			var wall_middle := center - outward * rng.randf_range(0.25, 0.55)
			wall_middle.y = (first.y + last.y + first_top.y + last_top.y) * 0.25
			_fan(rock, corners, wall_middle, -outward, rng)
	# Fill both sides of the heightmap opening with banks joined to the ramp.
	for x in range(-2, 14, 4):
		for side in [-1, 1]:
			var inner_a := Vector3(x, _floor(x), side * 2.0)
			var inner_b := Vector3(x + 4, _floor(x + 4), side * 2.0)
			var outer_a := Vector3(x, 0, side * 4.0)
			var outer_b := Vector3(x + 4, 0, side * 4.0)
			_facet(rock, inner_a, inner_b, outer_b, Vector3.UP, ROCK)
			_facet(rock, inner_a, outer_b, outer_a, Vector3.UP, ROCK)
	# Partly buried boulders form a natural entrance and hide the cut's rim.
	for x in [6.0, 10.0, 14.0]:
		for side in [-1, 1]:
			rock.crown(Vector3(x, 0.2, side * 3.5), Vector3(2.4, 1.5, 1.3),
					ROCK.darkened(rng.randf_range(0.02, 0.12)))
		var top := maxf(0.6, _floor(x) + HEIGHT + 0.9)
		rock.crown(Vector3(x, top, 0), Vector3(2.4, 1.0, 2.8),
				ROCK.darkened(rng.randf_range(0.02, 0.12)))
	# An irregular stone mouth masks the cut edge without closing the opening.
	var mouth_x := 6.0
	var bottom := _floor(mouth_x)
	for side in [-1, 1]:
		var lower := Vector3(mouth_x, bottom, side * 2.0)
		var shoulder := Vector3(mouth_x, bottom + 3.2, side * 1.8)
		var crown := Vector3(mouth_x, bottom + 4.6, side * 0.9)
		var outside := Vector3(mouth_x, 0, side * 4.0)
		var base := Vector3(mouth_x, bottom, side * 4.0)
		var top := Vector3(mouth_x, bottom + 5.3, 0)
		_facet(rock, base, lower, shoulder, Vector3.LEFT, ROCK)
		_facet(rock, base, shoulder, outside, Vector3.LEFT, ROCK.darkened(0.08))
		_facet(rock, shoulder, crown, outside, Vector3.LEFT, ROCK)
		_facet(rock, crown, top, outside, Vector3.LEFT, ROCK.darkened(0.12))
	_facet(rock, Vector3(mouth_x, bottom + 4.6, -0.9),
			Vector3(mouth_x, bottom + 4.6, 0.9), Vector3(mouth_x, bottom + 5.3, 0), Vector3.LEFT, ROCK)
	var mesh := rock.place(root, "Rock")
	var body := StaticBody3D.new()
	body.name = "CaveRock"
	body.set_meta(&"footstep_surface", &"stone")
	body.set_meta(&"dry_underground", true)
	var shape := CollisionShape3D.new()
	var collision := mesh.mesh.create_trimesh_shape()
	collision.backface_collision = true
	shape.shape = collision
	body.add_child(shape)
	root.add_child(body)
