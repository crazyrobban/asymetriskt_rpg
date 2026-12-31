extends Camera3D

var _clearance := SphereShape3D.new()
var _reach := 0.0
var _extending := false


func _ready() -> void:
	_clearance.radius = 0.16


func _physics_process(delta: float) -> void:
	var arm := get_parent() as SpringArm3D
	var pivot := arm.get_parent_node_3d()
	var start := pivot.global_position
	var motion := global_position - start
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _clearance
	query.transform.origin = start
	query.motion = motion
	query.collision_mask = arm.collision_mask
	query.exclude = [pivot.get_parent().get_rid()]
	var travel := get_world_3d().direct_space_state.cast_motion(query)
	var length := motion.length()
	var limit: float = length * travel[0]
	# Passing the corner during a backward jump can free the whole arm
	# in one frame. Ease only the extension. Obstacles shorten it instantly.
	if _extending or (arm.wall_preview and _reach > 0.0):
		_reach = minf(limit, _reach + 10.0 * delta)
		_extending = _reach < limit
	else:
		_reach = limit
	if _reach < length:
		global_position = start + motion.limit_length(_reach)
