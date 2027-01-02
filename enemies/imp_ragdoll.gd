extends "res://enemies/jointed_body.gd"
## The imp and its variants carry an independently simulated weapon.

enum Weapon { HATCHET, CROSSBOW, STAFF, GREAT_AXE }

const FLOOR_MASK := 2
var actor_scene: String
var claimed_by: Node


func start(rig: Skeleton3D, impulse: Vector3, motion: Vector3, weapon_type: Weapon,
		was_held := true) -> void:
	_prepare(rig)
	_floor_mask = FLOOR_MASK
	# Body centres and shapes are in bone space, with +Y along each bone.
	_part("Hips", 3.2, Vector3(0, 0.05, 0), _box(0.28, 0.19, 0.21))
	_part("Spine", 4.0, Vector3(0, 0.13, 0), _box(0.32, 0.29, 0.23), 25)
	var head := _part("Head", 2.1, Vector3(0, 0.16, -0.05), _capsule(0.17, 0.36), 38)
	for side in [-1, 1]:
		_shape(head, _capsule(0.055, 0.29), Vector3(0.22 * side, 0.265, 0.17))
	for side in [".L", ".R"]:
		_part("Arm" + side, 0.7, Vector3(0, 0.11, 0), _capsule(0.079, 0.34), 83)
		_part("Elbow" + side, 0.65, Vector3(0, 0.15, 0), _capsule(0.072, 0.39), 50)
		_part("Thigh" + side, 1.1, Vector3(0, 0.11, 0), _capsule(0.081, 0.34), 52)
		# Keep the boot with its shin. A second ankle constraint can fight
		# the knee when the toes catch on the floor during a running fall.
		var shin := _part("Shin" + side, 1.15, Vector3(0, 0.145, 0), _capsule(0.058, 0.30),
				33, Vector3.DOWN * 0.035)
		var foot := CollisionShape3D.new()
		foot.shape = _box(0.16, 0.23, 0.084)
		shin.add_child(foot)
		foot.global_transform = bone_world("Foot" + side).translated_local(Vector3(0, 0.095, -0.025)).orthonormalized()
	_part("Tail", 0.36, Vector3(0, 0.17, 0), _capsule(0.04, 0.37), 65)
	_part("TailTip", 0.25, Vector3(0, 0.2, 0), _capsule(0.038, 0.45), 66)

	_apply_impact(impulse, motion)
	_drop_weapon(motion, weapon_type, was_held)


func _drop_weapon(motion: Vector3, weapon_type: Weapon, was_held: bool) -> void:
	# All four weapons are rigidly weighted to the original Hatchet bone.
	# Each gets its own balance point, with a second collider for the handle.
	match weapon_type:
		Weapon.CROSSBOW:
			_weapon = _part("Hatchet", 1.3, Vector3(0, 0.13, 0.07), _box(0.105, 0.79, 0.13))
			_shape(_weapon, _box(0.88, 0.13, 0.065), Vector3(0, 0.07, 0.05))
			_shape(_weapon, _box(0.062, 0.06, 0.17), Vector3(0, -0.13, -0.07))
		Weapon.STAFF:
			_weapon = _part("Hatchet", 1.1, Vector3.UP * 0.34, _capsule(0.045, 1.64),
					0.0, Vector3.DOWN * 0.11)
			_shape(_weapon, _capsule(0.122, 0.41), Vector3.UP * 0.5)
		Weapon.GREAT_AXE:
			_weapon = _part("Hatchet", 2.4, Vector3.UP * 0.54, _box(0.15, 0.4, 0.58),
					0.0, Vector3.UP * 0.17)
			_shape(_weapon, _capsule(0.043, 1.18), Vector3.DOWN * 0.18)
		Weapon.HATCHET:
			_weapon = _part("Hatchet", 0.85, Vector3(0, 0.235, -0.04), _box(0.06, 0.18, 0.23),
					0.0, Vector3(0, 0.086, -0.04))
			_shape(_weapon, _capsule(0.029, 0.56), Vector3(0, -0.13, 0.04))
	if not was_held:
		# Killed again during the rise or approach. Keep the abandoned
		# weapon exactly where it landed, independent of the falling hand.
		_weapon.freeze = true
		return
	if weapon_type != Weapon.HATCHET:
		# Long props need their actual inertia tensor. A tail-sized inertia
		# lets the end of the haft torque the whole weapon across the floor.
		_weapon.inertia = Vector3.ZERO
		_weapon.angular_damp = 5.5
	_clear_floor()
	_weapon.linear_velocity = motion + _rig.global_basis.x * 0.92
	_weapon.angular_velocity = _rig.global_basis.orthonormalized() * Vector3(2.5, 1.0, -3.2)


func _clear_floor() -> void:
	# A prone finisher can start the blade below the thin practice floor.
	# Lift only the loose prop by the penetration depth before its first tick.
	var center := _weapon.global_position
	var down := PhysicsRayQueryParameters3D.create(center + Vector3.UP * 1.5,
			center + Vector3.DOWN * 1.5, FLOOR_MASK)
	var ground := get_world_3d().direct_space_state.intersect_ray(down)
	if ground.is_empty():
		return
	var lift := 0.0
	for collider: CollisionShape3D in _weapon.get_children():
		var basis := collider.global_basis
		var vertical := Vector3(basis.x.y, basis.y.y, basis.z.y).abs()
		var shape := collider.shape
		var depth: float
		if shape is BoxShape3D:
			depth = vertical.dot(shape.size) * 0.5
		else:
			depth = shape.radius + vertical.y * (0.5 * shape.height - shape.radius)
		lift = maxf(lift, ground.position.y + depth - collider.global_position.y)
	_weapon.global_position.y += lift


func _settled() -> void:
	var wounds := _rig.get_node_or_null("Cinder/Wounds")
	if wounds:
		wounds.settle()
	if bone_world(&"Hatchet").origin.y > -0.5 and resting_place().y > -0.5:
		add_to_group("fallen_imps")


func neck_source() -> RigidBody3D:
	return _bodies[_rig.find_bone("Head")]


func sever(bone: int, travel: Vector3) -> void:
	var joint := _joints[bone]
	var body := _bodies[bone]
	var point := joint.global_position
	joint.free()
	_joints.erase(bone)
	preload("res://enemies/gore/sever.gd").split_skin(_rig, bone)
	body.linear_velocity += travel.limit_length(3.0) + Vector3.UP * 1.8
	preload("res://enemies/gore/blood.gd").ooze(self, body, point)
	get_node("/root/Preferences").applied.connect(_gore_changed)


func _gore_changed() -> void:
	if not get_node("/root/Preferences").values.gore:
		queue_free()
