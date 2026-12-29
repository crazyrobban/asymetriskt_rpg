extends RefCounted
## A short, interruptible return from the saved ragdoll pose. The grip stays in
## world space through the rise and approach, then follows the reaching hand.

const Pose := preload("res://enemies/imp_pose.gd")
const Ragdoll := preload("res://enemies/imp_ragdoll.gd")
const RISE := 1.05
const REACH := 0.52
const LIFT := 0.68
const STRIDE := 1.4
const STEP_LIMIT := 3.0
const STANDOFF := 0.37
const MAX_REACH := 0.62
const PICKUP := preload("res://assets/audio/combat/brandish_dagger.ogg")

var grip: Transform3D
var holding := false
var _intact: Mesh
var _start: Array[Transform3D] = []
var _footing: Vector3
var _time := 0.0
var _walked := 0.0
var _blocked := 0.0
var _detour := 0.0
var _reach := 0.0
var _bone: int


func _init(fallen: Ragdoll, intact: Mesh) -> void:
	_intact = intact
	var rig: Skeleton3D = fallen.get_node("Model/ImpRig/Skeleton3D")
	for i in rig.get_bone_count():
		_start.append(rig.global_transform * rig.get_bone_global_pose(i))
	_bone = rig.find_bone(&"Hatchet")
	grip = _start[_bone]
	var body: MeshInstance3D = rig.get_node("Cinder")
	var wounds := body.get_node_or_null("Wounds")
	if wounds:
		wounds.free()
		body.material_overlay = null
	# Old cut caps cannot follow a newly healed joint.
	for part in rig.get_children():
		if part is BoneAttachment3D:
			part.free()


func begin(imp) -> void:
	var rig: Skeleton3D = imp.rig
	var forward: Vector3 = grip.origin - imp.global_position
	forward.y = 0.0
	forward = forward.normalized() if forward.length_squared() > 0.001 else -imp.global_basis.z
	_footing = grip.origin - forward * STANDOFF * imp.stature
	_footing.y = imp.global_position.y
	# Reach with the right hand, slightly off the centreline.
	imp.global_rotation.y = atan2(-forward.x, -forward.z) + 0.33
	var inverse := rig.global_transform.affine_inverse()
	for i in rig.get_bone_count():
		rig.set_bone_global_pose(i, inverse * _start[i])
		_start[i] = rig.get_bone_pose(i)
	imp.animation.pause()


func advance(imp, delta: float) -> bool:
	var rig: Skeleton3D = imp.rig
	_time += delta
	if _time < RISE:
		_sample(imp, &"Idle", 0.0)
		# Fold the legs beneath the torso before straightening up.
		_crouch(rig, sin(PI * pow(_time / RISE, 1.8)) * 0.77)
		var weight := smoothstep(0.0, RISE * 0.74, _time)
		for i in rig.get_bone_count():
			rig.set_bone_pose(i, _start[i].interpolate_with(rig.get_bone_pose(i), weight))
		if weight >= 1.0 and _intact:
			rig.get_node("Cinder").mesh = _intact
			_intact = null
	elif _reach == 0.0 and _time < RISE + STEP_LIMIT and imp.global_position.distance_to(_footing) > 0.028:
		_approach(imp, delta)
	else:
		imp.velocity = Vector3.ZERO
		if _reach == 0.0:
			var forward: Vector3 = grip.origin - imp.global_position
			imp.global_rotation.y = atan2(-forward.x, -forward.z) + 0.33
		_reach += delta
		_sample(imp, &"Idle", 0.0)
		var lift := smoothstep(REACH, REACH + LIFT, _reach)
		var amount := smoothstep(0.0, REACH, _reach) * (1.0 - lift)
		var held := rig.get_bone_global_pose(_bone)
		var palm := rig.get_bone_global_pose(rig.find_bone(&"Hand.R"))
		var elbow := rig.get_bone_global_pose(rig.find_bone(&"Elbow.R"))
		var local := rig.global_transform.affine_inverse() * grip
		var extension := clampf(Vector2(local.origin.x, local.origin.z).length() - STANDOFF, 0.0, MAX_REACH - STANDOFF)
		_crouch(rig, amount, extension)
		var carried := local.interpolate_with(held, lift)
		carried.origin.y += sin(lift * PI) * 0.12
		var grip_offset := palm.affine_inverse() * held.origin
		_reach_for(rig, carried.origin, palm, grip_offset, elbow.origin, amount, lift)
		if _reach >= REACH:
			if not holding:
				holding = true
				imp.hit_sound.stream = PICKUP
				imp.hit_sound.pitch_scale = 1.0 / imp.stature
				imp.hit_sound.play()
			rig.set_bone_global_pose(_bone, carried)
		if lift >= 1.0:
			imp.hit_sound.pitch_scale = 1.0
			return true
	if not holding:
		rig.set_bone_global_pose(_bone, rig.global_transform.affine_inverse() * grip)
	return false


func _approach(imp, delta: float) -> void:
	var distance: Vector3 = grip.origin - imp.global_position
	distance.y = 0.0
	var forward := distance.normalized()
	if _blocked > 0.06:
		if distance.length() < MAX_REACH * imp.stature:
			# Someone is standing on the grip. Plant here and lean farther.
			_footing = imp.global_position
			return
		_detour = 0.44
		_blocked = 0.0
	if distance.length() > STANDOFF * imp.stature:
		_footing = imp.global_position + distance - forward * STANDOFF * imp.stature
	var step: Vector3 = (_footing - imp.global_position).limit_length(2.35 * delta)
	step.y = 0.0
	if _detour > 0.0:
		# Back out of a crowd, then circle the obstruction. Approach from
		# the new side of the weapon instead of steering back into the crowd.
		_detour -= delta
		step = forward.rotated(Vector3.UP, PI * (0.68 if _detour > 0.29 else 0.5)) * (2.35 * delta)
	if not forward.is_zero_approx():
		imp.global_rotation.y = atan2(-forward.x, -forward.z) + 0.33
	imp.velocity = step / delta
	imp.move_and_slide()
	var moved: float = imp.get_position_delta().length()
	_blocked = _blocked + delta if _detour <= 0.0 and moved < step.length() * 0.35 else 0.0
	_walked += moved
	_sample(imp, &"Walk", fmod(_walked / (STRIDE * imp.stature), 1.0))


func _sample(imp, clip: StringName, phase: float) -> void:
	var anim: AnimationPlayer = imp.animation
	if anim.assigned_animation != clip:
		anim.play(clip, 0.0)
		anim.pause()
	# Ragdoll joints change translations which the rotation-only animation
	# tracks would otherwise leave behind.
	imp.rig.reset_bone_poses()
	anim.seek(phase * anim.current_animation_length, true)


func _crouch(rig: Skeleton3D, amount: float, extension := 0.0) -> void:
	var hips := rig.find_bone(&"Hips")
	var spine := rig.find_bone(&"Spine")
	var head := rig.find_bone(&"Head")
	var feet: Array[Transform3D] = []
	for side in [".R", ".L"]:
		feet.append(rig.get_bone_global_pose(rig.find_bone("Foot" + side)))
	var pelvis := rig.get_bone_global_pose(hips)
	pelvis.origin += Vector3(0, -0.253, 0.068 - extension * 0.65) * amount
	rig.set_bone_global_pose(hips, pelvis)
	var torso := rig.get_bone_global_pose(spine)
	torso.basis = torso.basis.rotated(Vector3.RIGHT, -(0.94 + extension) * amount)
	rig.set_bone_global_pose(spine, torso)
	var look := rig.get_bone_global_pose(head)
	look.basis = look.basis.rotated(Vector3.RIGHT, 0.49 * amount)
	rig.set_bone_global_pose(head, look)
	for i in 2:
		var side := ".R" if i == 0 else ".L"
		var thigh := rig.get_bone_global_pose(rig.find_bone("Thigh" + side)).origin
		var knee := rig.get_bone_global_pose(rig.find_bone("Shin" + side)).origin
		var pole := (knee - thigh).normalized().lerp(Vector3(0.54 if i == 0 else -0.54, 0, -1), amount)
		Pose.chain(rig, "Thigh" + side, "Shin" + side, "Foot" + side,
				feet[i], pole, 1.0)


func _reach_for(rig: Skeleton3D, point: Vector3, hand: Transform3D, grip_offset: Vector3,
		elbow: Vector3, amount: float, lift: float) -> void:
	# Keep the original palm-to-handle offset throughout the lift. The hand
	# turns to the floor first, then rolls back to its particular weapon grip.
	var grasp := Vector3(-0.02, -0.95, -0.3).normalized()
	var down := Basis(Quaternion(hand.basis.y, grasp)) * hand.basis
	hand.basis = down.slerp(hand.basis, lift)
	hand.origin = point - hand.basis * grip_offset
	var shoulder := rig.get_bone_global_pose(rig.find_bone(&"Arm.R")).origin
	var pole := Vector3(1, 0.25, 0.4).lerp(shoulder.direction_to(elbow), lift)
	Pose.chain(rig, "Arm.R", "Elbow.R", "Hand.R", hand, pole, 1.0 if _reach >= REACH else amount)
	var brace := rig.get_bone_global_pose(rig.find_bone(&"Hand.L"))
	brace.origin = Vector3(-0.31, 0.23, -0.21)
	Pose.chain(rig, "Arm.L", "Elbow.L", "Hand.L", brace, Vector3(-1, 0.3, 0.4), amount)
