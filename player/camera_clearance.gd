extends Camera3D

var _clearance := SphereShape3D.new()


func _ready() -> void:
	_clearance.radius = 0.16


func _physics_process(_delta: float) -> void:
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
	if travel[0] < 1.0:
		global_position = start + motion * travel[0]
