extends "res://enemies/jointed_body.gd"
## Capture the actual stance, including a mid-air pounce or a prone wolf.
## Joint centres match the wolf armature in tools/road_enemies/beasts.py.

var _landed := false


func start(rig: Skeleton3D, impulse: Vector3, motion: Vector3) -> void:
	_prepare(rig)
	_floor_mask = 1
	_ground_level = rig.global_position.y
	_floor_contact.friction = 0.86
	# Torso + skull. Keep the snout attached to the head rather than
	# letting the nose dig through the ground on a forward tumble.
	_part("Hips", 7.4, Vector3.UP * 0.105, _capsule(0.235, 0.65))
	_part("Spine", 6.8, Vector3.UP * 0.16, _capsule(0.217, 0.52), 22)
	_part("Chest", 9.0, Vector3.UP * 0.06, _capsule(0.269, 0.59), 24)
	_part("Neck", 3.2, Vector3.UP * 0.15, _capsule(0.177, 0.42), 42)
	var skull := _part("Head", 3.4, Vector3.UP * 0.12, _capsule(0.169, 0.42), 46)
	_shape(skull, _capsule(0.091, 0.24), Vector3.UP * 0.21)
	for side in [".L", ".R"]:
		_part("Arm" + side, 1.65, Vector3.UP * 0.18, _capsule(0.108, 0.42), 62)
		_part("Forearm" + side, 0.85, Vector3.UP * 0.19, _capsule(0.07, 0.43), 55)
		_part("Wrist" + side, 0.44, Vector3.UP * 0.06, _capsule(0.058, 0.16), 39)
		_part("Paw" + side, 0.37, Vector3.UP * 0.06, _capsule(0.067, 0.21), 38)
		_part("Thigh" + side, 2.4, Vector3.UP * 0.17, _capsule(0.138, 0.5), 57)
		_part("Shin" + side, 1.3, Vector3.UP * 0.22, _capsule(0.087, 0.48), 48)
		_part("Hock" + side, 0.54, Vector3.UP * 0.09, _capsule(0.062, 0.23), 48)
		_part("Foot" + side, 0.41, Vector3.UP * 0.06, _capsule(0.069, 0.21), 38)
	for i in 7:
		var radius := lerpf(0.082, 0.044, i / 6.0)
		_part("Tail%d" % i, 0.24, Vector3.UP * 0.085, _capsule(radius, 0.21), 27)
	# Symmetric standing feet can otherwise balance all four legs. Transfer
	# the strike direction and a small sideways buckle into the entire body.
	var side_force := rig.global_basis.x
	if impulse.dot(side_force) < 0.0:
		side_force = -side_force
	_apply_impact(impulse.limit_length(205) + side_force * 19.0, motion.limit_length(9.0) * 2.8)
	for body in _bodies.values():
		body.add_collision_exception_with(get_parent())
		body.linear_damp = 0.65
		body.angular_damp = 3.5
	# Keep settling off camera even if encounter visibility changes.
	process_mode = Node.PROCESS_MODE_PAUSABLE


func _physics_process(delta: float) -> void:
	if not _landed and bone_world(&"Chest").origin.y < _ground_level + 0.41:
		_landed = true
		var point := bone_world(&"Chest").origin
		var wolf := get_parent()
		wolf._feet.plant(0, point, -_rig.global_basis.z, -6.0)
		wolf.landed.emit(point, 0.58)
	super(delta)


func _settled() -> void:
	queue_free()
