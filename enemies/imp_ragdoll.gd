extends Node3D
## Temporary physics rig. The skinned model keeps the final bone transforms
## when the simulation is discarded, including the independent weapon.

enum Weapon { HATCHET, CROSSBOW, STAFF, GREAT_AXE }

const FLOOR_MASK := 2
const SETTLE_TIME := 0.45


# Guard against the joint solver injecting energy into light, fast-spinning
# parts when several constraints hit their limits in the same physics tick.
class Part extends RigidBody3D:
	func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
		if state.angular_velocity.length_squared() > 400.0:
			state.angular_velocity = state.angular_velocity.limit_length(20.0)
		if state.linear_velocity.length_squared() > 196.0:
			state.linear_velocity = state.linear_velocity.limit_length(14.0)


var actor_scene: String
var claimed_by: Node
var _rig: Skeleton3D
var _size := 1.0
var _bodies: Dictionary[int, RigidBody3D] = {}
var _offsets: Dictionary[int, Vector3] = {}
var _rest: Dictionary[int, Transform3D] = {}
var _still := 0.0
var _age := 0.0
var _damped := false
var _physics := Node3D.new()
var _floor_contact := PhysicsMaterial.new()
var _weapon: RigidBody3D
var _joints: Dictionary[int, ConeTwistJoint3D] = {}


func start(rig: Skeleton3D, impulse: Vector3, motion: Vector3, weapon_type: Weapon,
		was_held := true) -> void:
	_rig = rig
	_size = rig.global_basis.get_scale().x
	add_child(_physics)
	_floor_contact.friction = 0.7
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


func bone_world(bone: StringName) -> Transform3D:
	return _rig.global_transform * _rig.get_bone_global_pose(_rig.find_bone(bone))


func resting_place() -> Vector3:
	return bone_world(&"Hips").origin


func _apply_impact(impulse: Vector3, motion: Vector3) -> void:
	# Start the connected parts with one consistent velocity field. A blow
	# above the centre of mass pitches the body in the direction of impact.
	var mass := 0.0
	var center := Vector3.ZERO
	for body in _bodies.values():
		mass += body.mass
		center += body.global_position * body.mass
	center /= mass
	var speed := (impulse / mass).limit_length(9.0)
	var spin := Vector3.UP.cross(speed * 3.25).limit_length(4.0)
	for body in _bodies.values():
		body.linear_velocity = motion * 0.1 + speed + spin.cross(body.global_position - center)
		body.angular_velocity = spin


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


func _part(bone: String, mass: float, center: Vector3, shape: Shape3D,
		swing := 0.0, offset := Vector3.ZERO) -> RigidBody3D:
	var index := _rig.find_bone(bone)
	var pose := bone_world(bone).orthonormalized()
	var body := Part.new()
	body.name = bone.replace(".", "")
	body.mass = mass * _size * _size
	body.collision_layer = 0
	body.collision_mask = FLOOR_MASK
	body.angular_damp = 6.0
	# Isotropic inertia avoids extreme axial spin on the thin tail sections.
	body.inertia = Vector3.ONE * (body.mass * 0.026 + 0.003) * _size * _size
	body.continuous_cd = true
	body.physics_material_override = _floor_contact
	_shape(body, shape, offset)
	_physics.add_child(body)
	body.global_transform = pose.translated_local(center * _size)
	_bodies[index] = body
	_offsets[index] = center * _size
	if swing > 0.0:
		var parent := _bodies[_rig.get_bone_parent(index)]
		var joint := ConeTwistJoint3D.new()
		_joints[index] = joint
		# Ease into joint limits when both feet and the torso hit together.
		# Full correction can overdrive the knee on the next physics step.
		joint.bias = 0.18
		joint.relaxation = 0.72
		joint.swing_span = deg_to_rad(swing)
		joint.twist_span = deg_to_rad(minf(swing, 32.0))
		_physics.add_child(joint)
		# ConeTwist uses X as its twist axis.
		joint.global_transform = pose.rotated_local(Vector3.BACK, PI / 2.0)
		joint.node_a = joint.get_path_to(parent)
		joint.node_b = joint.get_path_to(body)
	return body


func _shape(body: RigidBody3D, shape: Shape3D, offset: Vector3) -> void:
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position = offset * _size
	body.add_child(collider)


func _capsule(radius: float, height: float) -> CapsuleShape3D:
	var shape := CapsuleShape3D.new()
	shape.radius = radius * _size
	shape.height = height * _size
	return shape


func _box(x: float, y: float, z: float) -> BoxShape3D:
	var shape := BoxShape3D.new()
	shape.size = Vector3(x, y, z) * _size
	return shape


func _physics_process(delta: float) -> void:
	var world_to_rig := _rig.global_transform.affine_inverse()
	var moving := false
	_age += delta
	if not _damped and _age >= 1.3 and resting_place().y < 0.32 * _size:
		_damped = true
		for part in _bodies.values():
			part.linear_damp = 3.0
			part.angular_damp = 9.0
	# Once grounded, tolerate small residual motion at the toes and tail.
	var slack := 1.0 + smoothstep(1.9, 3.6, _age) * 1.45 if _damped else 1.0
	# Parts were inserted parent first. Write the hatchet last so the hand
	# no longer controls it, even while the arm is still falling.
	for index in _bodies:
		var body := _bodies[index]
		var pose := body.global_transform.translated_local(-_offsets[index])
		pose.basis *= _size
		_rig.set_bone_global_pose(index, world_to_rig * pose)
		if body.global_position.y < -8.0:
			# The loose weapon can leave the test plane on its own.
			if body == _weapon:
				body.freeze = true
				continue
			queue_free()
			return
		if not _rest.has(index) or _rest[index].origin.distance_to(body.global_position) > 0.018 * _size * slack \
				or _rest[index].basis.get_rotation_quaternion().angle_to(body.global_basis.get_rotation_quaternion()) > 0.15 * slack:
			moving = true
	# Test displacement over a quiet interval. Small solver vibrations
	# can keep jointed bodies awake even when the pose is stationary.
	if moving:
		_still = 0.0
		for index in _bodies:
			_rest[index] = _bodies[index].global_transform
	else:
		_still += delta
	if _still >= SETTLE_TIME:
		set_physics_process(false)
		var wounds := _rig.get_node_or_null("Cinder/Wounds")
		if wounds:
			wounds.settle()
		_physics.queue_free()
		_joints.clear()
		_bodies.clear()
		_offsets.clear()
		_rest.clear()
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
