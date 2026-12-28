extends SpringArm3D
## Keep the shoulder pivot on the player's side of nearby walls before the arm sweeps.

@onready var _shoulder_offset := position.x
var _clearance := SphereShape3D.new()


func _ready() -> void:
	_clearance.radius = 0.25


func _physics_process(_delta: float) -> void:
	var pivot := get_parent_node_3d()
	var offset := 0.49 if pivot.get_parent().seated else _shoulder_offset
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _clearance
	query.transform.origin = pivot.global_position
	query.motion = pivot.global_basis.x.normalized() * offset
	query.collision_mask = collision_mask
	query.exclude = [pivot.get_parent().get_rid()]
	var travel := get_world_3d().direct_space_state.cast_motion(query)
	position.x = offset * travel[0]
