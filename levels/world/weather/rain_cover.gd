extends RefCounted
## A small, world-aligned height field clips rain against actual roofs.
## Only sample the newly exposed strips when the eye moves. Refresh one
## row at a time as the road streams in or a gate opens.

const SIDE := 50
const CELL := 0.5
const SPAN := SIDE * CELL
var corner := Vector2i.ZERO
var heights := Image.create_empty(SIDE, SIDE, false, Image.FORMAT_RF)
var _buffer := Image.create_empty(SIDE, SIDE, false, Image.FORMAT_RF)
var _map := ImageTexture.create_from_image(heights)
var _ray := PhysicsRayQueryParameters3D.new()
var _altitude := INF
var _row := 0
var _last_frame := -1


func _init(material: ShaderMaterial, owner: CollisionObject3D) -> void:
	_ray.collision_mask = 1
	_ray.exclude = [owner.get_rid()]
	material.set_shader_parameter("roof_map", _map)
	material.set_shader_parameter("roof_span", SPAN)


func reset() -> void:
	_altitude = INF


func apply_ground(material: ShaderMaterial) -> void:
	# Roads stream in independently of the storm. Reuse the same image as
	# the streaks, with linear sampling to soften the drip line on stone.
	if not is_finite(_altitude):
		return
	if material.get_shader_parameter("roof_map") != _map:
		material.set_shader_parameter("roof_map", _map)
		material.set_shader_parameter("roof_span", SPAN)
	var offset := Vector2(corner) * CELL
	if material.get_shader_parameter("roof_corner") != offset:
		material.set_shader_parameter("roof_corner", offset)


func update(camera: Camera3D, material: ShaderMaterial) -> void:
	var eye := camera.get_camera_transform().origin
	var origin := Vector2i((Vector2(eye.x, eye.z) / CELL).floor()) - Vector2i.ONE * (SIDE / 2)
	var move := origin - corner
	var tick := Engine.get_physics_frames()
	if move == Vector2i.ZERO and _last_frame == tick and is_finite(_altitude):
		return
	_last_frame = tick
	corner = origin
	var space := camera.get_world_3d().direct_space_state
	if absf(eye.y - _altitude) > 5.0 or maxi(absi(move.x), absi(move.y)) >= SIDE:
		_altitude = eye.y
		_cast(space, 0, SIDE, 0, SIDE)
	elif move != Vector2i.ZERO:
		var low := (-move).max(Vector2i.ZERO)
		var high := Vector2i.ONE * SIDE - move.max(Vector2i.ZERO)
		_buffer.blit_rect(heights, Rect2i(low + move, high - low), low)
		var previous := heights
		heights = _buffer
		_buffer = previous
		_cast(space, 0, SIDE, 0, low.y)
		_cast(space, 0, SIDE, high.y, SIDE)
		_cast(space, 0, low.x, low.y, high.y)
		_cast(space, high.x, SIDE, low.y, high.y)
	else:
		_cast(space, 0, SIDE, _row, _row + 1)
		_row = (_row + 1) % SIDE
	_map.update(heights)
	material.set_shader_parameter("roof_corner", Vector2(corner) * CELL)


func _cast(space: PhysicsDirectSpaceState3D, x0: int, x1: int, z0: int, z1: int) -> void:
	if x0 == x1:
		return
	for z in range(z0, z1):
		for x in range(x0, x1):
			var start := Vector3((corner.x + x + 0.5) * CELL, _altitude + 38.0, (corner.y + z + 0.5) * CELL)
			_ray.from = start
			_ray.to = start - Vector3.UP * 52.0
			var hit := space.intersect_ray(_ray)
			var roof: Vector3 = hit.get("position", _ray.to)
			heights.set_pixel(x, z, Color(roof.y, 0.0, 0.0))
