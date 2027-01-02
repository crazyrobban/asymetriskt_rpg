extends SpringArm3D
## Keep the shoulder pivot on the player's side of nearby walls before the arm sweeps.

const Motion := preload("res://player/climbing/motion.gd")

@onready var _shoulder_offset := position.x
var _turn_speed := 0.0
var _climb_focus := 0.0
var wall_preview := false
var _ledge_turn := 0.0
var _clearance := SphereShape3D.new()


func _ready() -> void:
	_clearance.radius = 0.25


# A head-on kick would put the camera inside the destination wall. Arc to
# the nearest side view during the flight or while lowering over the edge.
# Keep the approach angle intact until the player has pressed away.
func _frame_wall(pivot: Node3D, climb, delta: float) -> void:
	var move: int = climb.pose.move
	var preview: bool = move == Motion.BRACE or climb.approaching
	if (climb.active or wall_preview) and not preview and not is_zero_approx(rotation.y):
		# Keep the world angle on both a kick and a cancelled approach.
		# Resetting the arm alone would sweep the camera back into the wall.
		pivot.rotate_y(rotation.y)
		rotation.y = 0.0
	if not preview and move in [Motion.FREE, Motion.DROP]:
		_turn_speed = 0.0
		return
	var face: Vector3 = -climb.normal if move == Motion.KICK else climb.normal
	var axis := pivot.global_basis * Basis(Vector3.UP, rotation.y)
	var toward := axis.z.dot(face)
	if toward >= -0.001:
		_turn_speed = 0.0
		return
	var side := axis.x.dot(face)
	var turn := signf(side) if absf(side) > 0.01 else -1.0
	var excess := asin(clampf(-toward, 0.0, 1.0))
	_turn_speed = move_toward(_turn_speed, minf(4.6, sqrt(40.0 * excess)), delta * 28.0)
	var angle := turn * minf(excess, _turn_speed * delta)
	if preview:
		# A backward approach must not turn a held S into sideways movement.
		rotation.y += angle
	else:
		pivot.rotate_y(angle)


# When looking along a rim, a second climber can fill the entire view.
# Swing the camera out over the gap without steering either Rogue.
func _shared_angle(pivot: Node3D, climb) -> float:
	if not climb.ledge or (climb.pose.move == Motion.PULL and climb.pose.phase > 0.6):
		return 0.0
	var axis := pivot.global_basis
	var facing: float = axis.z.dot(climb.normal)
	if facing < -0.01 or facing >= 0.56:
		return 0.0
	for other in get_tree().get_nodes_in_group(&"party_companions"):
		var pose: Motion = other.model.climb
		if pose.move < Motion.CATCH or pose.move > Motion.LOWER:
			continue
		var offset: Vector3 = other.global_position - climb.ledge.lip
		if absf(offset.y + pose.height) > 0.3 or absf(offset.dot(climb.normal) - pose.distance) > 0.3:
			continue
		var behind := offset.dot(axis.z)
		if behind > 0.1 and behind < spring_length + 0.65:
			return signf(axis.x.dot(climb.normal)) * (0.59 - asin(facing))
	return 0.0


func _physics_process(delta: float) -> void:
	var pivot := get_parent_node_3d()
	var player := pivot.get_parent()
	if _ledge_turn != 0.0:
		rotation.y = 0.0
	# The Rogue reaches the wall sooner on a jump. Give the preview
	# the same part of the arc, without speeding up a pull-up or drop.
	var approach_rate: float = minf(player.JUMP_RATE, 1.25) if player.climb.approaching else 1.0
	_frame_wall(pivot, player.climb, delta * approach_rate)
	wall_preview = (player.climb.approaching or player.climb.pose.move == Motion.BRACE) and not is_zero_approx(rotation.y)
	if player.climb.active and not wall_preview:
		_ledge_turn = move_toward(_ledge_turn, _shared_angle(pivot, player.climb), 2.45 * delta)
		rotation.y = _ledge_turn
	else:
		_ledge_turn = 0.0
	_climb_focus = move_toward(_climb_focus, 1.0 if player.climb.active else 0.0, 4.0 * delta)
	var offset := 0.49 if player.seated else lerpf(_shoulder_offset, 0.22, smoothstep(0.0, 1.0, _climb_focus))
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _clearance
	query.transform.origin = pivot.global_position
	var side := Basis(Vector3.UP, rotation.y).x if wall_preview or player.climb.active else Vector3.RIGHT
	query.motion = pivot.global_basis * side * offset
	query.collision_mask = collision_mask
	query.exclude = [pivot.get_parent().get_rid()]
	var travel := get_world_3d().direct_space_state.cast_motion(query)
	position = side * offset * travel[0]
