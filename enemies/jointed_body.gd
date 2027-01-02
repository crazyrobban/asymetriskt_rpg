extends Node3D
## Short-lived rigid bodies drive a skinned character. The last solved
## skeleton pose stays on the mesh after the joints and bodies retire.

const SETTLE_TIME := 0.45


# Guard against the joint solver injecting energy into light, fast-spinning
# parts when several constraints hit their limits in the same physics tick.
class Part extends RigidBody3D:
	func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
		if state.angular_velocity.length_squared() > 400.0:
			state.angular_velocity = state.angular_velocity.limit_length(20.0)
		if state.linear_velocity.length_squared() > 196.0:
			state.linear_velocity = state.linear_velocity.limit_length(14.0)


var _floor_mask := 2
var _ground_level := 0.0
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


func _prepare(rig: Skeleton3D) -> void:
	_rig = rig
	_size = rig.global_basis.get_scale().x
	add_child(_physics)
	_floor_contact.friction = 0.7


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


func _part(bone: String, mass: float, center: Vector3, shape: Shape3D,
		swing := 0.0, offset := Vector3.ZERO) -> RigidBody3D:
	var index := _rig.find_bone(bone)
	var pose := bone_world(bone).orthonormalized()
	var body := Part.new()
	body.name = bone.replace(".", "")
	body.mass = mass * _size * _size
	body.collision_layer = 0
	body.collision_mask = _floor_mask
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
	if not _damped and _age >= 1.3 and resting_place().y < _ground_level + 0.32 * _size:
		_damped = true
		for part in _bodies.values():
			part.linear_damp = 3.0
			part.angular_damp = 9.0
	# Once grounded, tolerate small residual motion at the toes and tail.
	var slack := 1.0 + smoothstep(1.9, 3.6, _age) * 1.45 if _damped else 1.0
	# Parent first, then children. Independent dropped weapons go last.
	for index in _bodies:
		var body := _bodies[index]
		var pose := body.global_transform.translated_local(-_offsets[index])
		pose.basis *= _size
		_rig.set_bone_global_pose(index, world_to_rig * pose)
		if body.global_position.y < _ground_level - 8.0:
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
		_physics.queue_free()
		_joints.clear()
		_bodies.clear()
		_offsets.clear()
		_rest.clear()
		_settled()


func _settled() -> void:
	pass
