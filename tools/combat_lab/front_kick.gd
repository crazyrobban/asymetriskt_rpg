extends RefCounted
## Lab-only step-in front kick. Times are simulation frames after the sweep.
const Footwork := preload("res://player/footwork.gd")
const Grip := preload("res://player/grip_solver.gd")
const PUSH := 0.88
const GAP := 1.04
var frame := -1
var impact := -1
var advance := 0.0
var _plant: Vector3
var _support: Vector3
var _arms := {}


func reset(distance: float) -> void:
	frame = -1
	impact = -1
	advance = distance - GAP
	_arms.clear()


# Square the hips over the right foot. Turn the left hip through as
# the axe comes back over the right shoulder, clear of the rising knee.
func coil(model, step: Vector3) -> Vector3:
	var t := frame
	var brace := smoothstep(2, 20, t) * (1.0 - smoothstep(32, 54, t))
	var press := smoothstep(15, 24, t) * (1.0 - smoothstep(25, 39, t))
	var human = model.human
	var hips: Node3D = human.get_node("Hips")
	var body: Basis = hips.basis * model.torso.basis
	hips.rotation.y = lerpf(hips.rotation.y, -0.22 - 0.31 * press, brace)
	var lean := Basis.from_euler(Vector3(0.08 + 0.21 * press, -0.64, -0.12))
	body = body.slerp(lean, brace)
	model.torso.basis = hips.basis.inverse() * body
	model.head.quaternion = Quaternion.IDENTITY.slerp(body.get_rotation_quaternion().inverse(), 0.87)
	var rig: Skeleton3D = human.skeleton
	var centre := rig.get_bone_global_rest(rig.find_bone("Torso")).origin
	var palms := Vector3(0.26, 0.36, -0.27 + 0.10 * press)
	var shaft := Vector3(0.57, 0.79, 0.22).normalized()
	var load := Grip.frame(centre + palms / human.scale, shaft, shaft.cross(Vector3.FORWARD))
	human.main_target = human.main_target.interpolate_with(load, brace)
	step.x += 0.06 * sin(PI * smoothstep(3, 18, t)) - 0.105 * smoothstep(12, 21, t) * (1.0 - smoothstep(31, 41, t))
	step.x += 0.06 * sin(PI * smoothstep(32, 48, t))
	return step


static func joint(model, name: String) -> Vector3:
	var rig: Skeleton3D = model.human.skeleton
	return rig.to_global(rig.get_bone_global_pose(rig.find_bone(name)).origin)


# Solve to world-space ankle targets. Rotate the bend plane as the knee
# rises so that it keeps bending upwards when the shin passes horizontal.
static func _leg(rig: Skeleton3D, side: String, point: Vector3, basis: Basis, lift := 0.0) -> void:
	var foot := rig.find_bone(side + "Foot")
	var shin := rig.get_bone_parent(foot)
	var thigh := rig.get_bone_parent(shin)
	var hip := rig.get_bone_global_pose(thigh).origin
	var bend := Basis(Vector3.RIGHT, lift)
	var delta := bend.inverse() * (rig.to_local(point) - hip)
	var angles := Footwork.solve(delta, basis.get_euler().y,
			rig.get_bone_rest(shin).origin.length(), rig.get_bone_rest(foot).origin.length())
	var pelvis := rig.get_bone_global_pose(rig.get_bone_parent(thigh)).basis
	var upper: Quaternion = bend.get_rotation_quaternion() * angles[0]
	rig.set_bone_pose_rotation(thigh, pelvis.get_rotation_quaternion().inverse() * upper)
	rig.set_bone_pose_rotation(shin, angles[1])
	rig.set_bone_pose_rotation(foot, (upper * angles[1]).inverse() * basis.get_rotation_quaternion())


func step_in(model, start := Transform3D.IDENTITY, keep_width := false) -> void:
	var t := frame
	var rig: Skeleton3D = model.human.skeleton
	var step := smoothstep(0, 12, t)
	var chamber := smoothstep(11, 20, t) * (1.0 - smoothstep(30, 41, t))
	var thrust := smoothstep(16, 24, t) * (1.0 - smoothstep(25, 33, t))
	var plant := smoothstep(20, 33, t)
	var right := start.inverse() * joint(model, "RightFoot")
	var left := start.inverse() * joint(model, "LeftFoot")
	var back := rig.get_bone_global_pose(rig.find_bone("RightFoot")).basis
	var front := rig.get_bone_global_pose(rig.find_bone("LeftFoot")).basis
	var travel := advance * smoothstep(4, 23, t)
	model.position.z = -travel
	model.position.x = 0.20 * smoothstep(10, 20, t) * (1.0 - smoothstep(27, 44, t))
	# After a left step, mirroring the returning lead foot would drag
	# the planted support foot sideways during the kick.
	if t <= 1:
		_support = right - Vector3.BACK * advance
	var landing := _support if keep_width else Vector3(-left.x, left.y, -advance - left.z)
	right = right.lerp(landing, step)
	right.y += 0.15 * sin(PI * step)
	var stance := Footwork.stance_for(model.human.equipment)
	back = back.slerp(Basis(Vector3.UP, Footwork.toe_angle(stance, 1, 0)), step)
	var toes := rig.find_bone("RightToes")
	rig.set_bone_pose_rotation(toes, rig.get_bone_pose_rotation(toes).slerp(Quaternion.IDENTITY, step))
	left.z -= advance * plant
	var hip := start.inverse() * joint(model, "LeftThigh")
	if t == 11:
		_plant = left - hip
	if t > 11 and t < 20:
		left = hip + _plant.slerp(Vector3(-0.02, -0.21, -0.39), chamber)
	else:
		left = left.lerp(hip + Vector3(-0.02, -0.21, -0.39), chamber)
	left = left.lerp(Vector3(0.02, 1.02, -advance - 0.82), thrust)
	front = front.slerp(Basis(Vector3.RIGHT, -0.32 + 1.90 * thrust), chamber)
	_leg(rig, "Right", start * right, back)
	_leg(rig, "Left", start * left, front, 1.02 * chamber)
	model.human.shape_knees()


func touches(model, enemy) -> bool:
	if frame < 17 or frame > 25 or impact >= 0:
		return false
	var ankle := joint(model, "LeftFoot")
	var toes := joint(model, "LeftToes")
	var belt := joint(enemy, "Hips")
	var chest := joint(enemy, "Torso") + Vector3.UP * 0.42
	var pair := Geometry3D.get_closest_points_between_segments(ankle, toes, belt, chest)
	return pair[0].distance_to(pair[1]) <= 0.245


# Keep the deflected weapon outside the line of the kick.
func clear_weapon(model) -> void:
	var human = model.human
	var open := smoothstep(2, 15, frame) * (1.0 - smoothstep(28, 44, frame))
	human.main_target.origin += Vector3(0.44, 0.16, 0.06) * open
	Grip.fit(human, human.main_target, false, human.spacing)
	human.fit_weapon()


# The two-handed solver can flip the upper arm around its long axis
# as the axe is knocked away. Transport the previous roll with the
# elbow and compensate in the forearm, preserving both grip points.
func steady_arms(rig: Skeleton3D) -> void:
	for side in ["Left", "Right"]:
		var forearm := rig.find_bone(side + "Forearm")
		var arm := rig.get_bone_parent(forearm)
		var pose := rig.get_bone_pose_rotation(arm)
		var last: Quaternion = _arms.get(arm, pose)
		var axis := rig.get_bone_rest(forearm).origin.normalized()
		var swing := Quaternion(last * axis, pose * axis) * last
		var amount := deg_to_rad(10.0) / maxf(swing.angle_to(pose), 0.001)
		var steady := swing.slerp(pose, minf(amount, 1.0))
		rig.set_bone_pose_rotation(arm, steady)
		var local := steady.inverse() * pose * rig.get_bone_pose_rotation(forearm)
		rig.set_bone_pose_rotation(forearm, local)
		_arms[arm] = steady


func push_back(model, age: int) -> void:
	var human = model.human
	var rig: Skeleton3D = human.skeleton
	var load := smoothstep(0, 7, age) * (1.0 - smoothstep(9, 29, age))
	var fall := 0.43 * smoothstep(0, 12, age) + 0.57 * smoothstep(8, 28, age)
	var right := joint(model, "RightFoot")
	var left := joint(model, "LeftFoot")
	var back := rig.get_bone_global_pose(rig.find_bone("RightFoot")).basis
	var front := rig.get_bone_global_pose(rig.find_bone("LeftFoot")).basis
	# Rock back, catch the weight on the rear leg, then gather the lead foot.
	model.position.z -= PUSH * fall
	model.position.y -= 0.065 * load + 0.13 * sin(PI * smoothstep(2, 20, age))
	model.torso.rotate_x(0.38 * load)
	model.head.rotate_x(-0.15 * load)
	human.main_target.origin += Vector3(0, 0.13, 0.20) * load
	human.apply_pose()
	var rear_step := smoothstep(0, 10, age)
	var lead_step := smoothstep(10, 23, age)
	var settle := smoothstep(23, 33, age)
	right += Vector3(0, 0.09 * sin(PI * rear_step) + 0.05 * sin(PI * settle),
			-PUSH * (0.65 * rear_step + 0.35 * settle))
	left += Vector3(0, 0.10 * sin(PI * lead_step), -PUSH * lead_step)
	_leg(rig, "Right", right, back)
	_leg(rig, "Left", left, front)
	human.shape_knees()
	human.fit_weapon()
