extends "res://tools/combat_lab/grip_change.gd"
## Catch the actual end of the diagonal in its original grip space. The
## right fist supports the load until the left has passed outside it.
const Feet := preload("res://player/footwork.gd")
const MIRROR := Basis.FLIP_X
var _weapon: Transform3D
var _hips: Quaternion
var _chest: Quaternion
var _head: Quaternion
var _shift: Vector3
var _roll: Vector2
var _slide: float
var _lower: float
var _height: float
var _feet: Array[Transform3D] = []
var _miss: bool
var _t: float


func _init(model, missed: bool) -> void:
	var human = model.human
	var rig: Skeleton3D = human.skeleton
	var space: Transform3D = model.get_parent().global_transform.affine_inverse()
	_weapon = space * human.weapon.global_transform
	_hips = human.get_node("Hips").quaternion
	_chest = _hips * model.torso.quaternion
	_head = model.head.quaternion
	_shift = human.position
	_roll = human.fixed_grip_roll
	_slide = human.grip_slide
	_lower = _slide + human.spacing
	_height = model.position.y
	_miss = missed
	for bone in ["LeftFoot", "RightFoot"]:
		var ankle := rig.get_bone_global_pose(rig.find_bone(bone))
		_feet.append((space * rig.global_transform * ankle).orthonormalized())


func prepare(model, idle: Vector3, progress: float) -> Vector3:
	var human = model.human
	var hips: Node3D = human.get_node("Hips")
	var stance := Feet.stance_for(human.equipment)
	var scale: Vector3 = human.scale
	# Mirror the breathing guard, including the wrist rolls. Only the
	# skeleton basis will change at the end, never the visible pose.
	var guard: Transform3D = human.main_target
	var end_height := -(stance.z + idle.x) * scale.y
	var end_shift: Vector3 = MIRROR * human.position
	var end_roll: Vector2 = -Vector2(human.fixed_grip_roll.y, human.fixed_grip_roll.x)
	var end_grip := MIRROR * guard.basis * Basis.FLIP_Z
	var end_mount := end_shift + Vector3.UP * end_height + MIRROR * (guard.origin * scale)
	end_mount += end_grip.y * CENTRE
	var end_chest: Quaternion = (MIRROR * hips.basis * model.torso.basis * MIRROR).get_rotation_quaternion()
	var end_head: Quaternion = (MIRROR * model.head.basis * MIRROR).get_rotation_quaternion()
	var end_hips := (MIRROR * hips.basis * MIRROR).get_rotation_quaternion()

	# A miss pulls the shoulders farther round before the legs brake.
	_t = progress
	var carry := 1.0 - pow(1.0 - minf(_t / 0.32, 1.0), 2)
	var brake := carry * (1.0 - smoothstep(0.20, 0.70, _t))
	var load := 1.0 if _miss else 0.52
	var gather := smoothstep(0.06, 0.74, _t)
	var settle := smoothstep(0.22, 1.0, _t)
	var height := lerpf(_height, end_height, gather) - 0.029 * load * brake
	human.position = _shift.lerp(end_shift, gather)
	human.position.x -= 0.038 * load * brake
	human.position.z += 0.060 * sin(PI * gather)
	hips.quaternion = Quaternion(Vector3.UP, 0.14 * load * brake) * _hips.slerp(end_hips, gather)
	var chest := Quaternion(Vector3.UP, 0.18 * load * brake) * _chest.slerp(end_chest, settle)
	model.torso.quaternion = hips.quaternion.inverse() * chest
	model.head.quaternion = _head.slerp(end_head, settle)

	# Steer the blade farther outside the knee, then draw the butt in.
	# Hold the head down until the new upper palm has taken the load.
	var draw := smoothstep(0.05, 0.68, _t)
	var lift := smoothstep(0.61, 1.0, _t)
	var low_axis := Vector3(-0.87, -0.17, -0.46).normalized()
	var normal := Vector3(-0.13, -1.0, -0.12).cross(low_axis).normalized()
	var low := Basis(low_axis.cross(normal), low_axis, normal)
	var shaft := _weapon.basis.slerp(low, draw).slerp(end_grip, lift)
	shaft = Basis(Vector3.UP, 0.14 * load * brake) * shaft
	var mount := _weapon.origin.lerp(Vector3(-0.34, 0.74, -0.555), draw)
	mount += Vector3(-0.045, -0.018, 0.125) * load * brake
	mount = mount.lerp(end_mount, lift)
	var slide := smoothstep(0.13, 0.70, _t)
	var pass_hand := smoothstep(0.29, 0.64, _t)
	var clear := smoothstep(0.21, 0.40, _t) * (1.0 - smoothstep(0.49, 0.63, _t))
	_release = smoothstep(0.16, 0.28, _t) * (1.0 - smoothstep(0.59, 0.68, _t))
	var support := lerpf(_slide, Light.LOWER, slide)
	# Catch near the balance point, then slide up as the haft comes in.
	var free := lerpf(_lower, 0.02, pass_hand)
	free = lerpf(free, Light.LOWER - Light.SPACING, smoothstep(0.69, 0.98, _t))
	var outside := shaft.y.cross(Vector3.UP).normalized()
	var arc := (-0.17 * outside + Vector3.UP * 0.10) * clear
	var centre: Vector3 = mount - human.position - Vector3.UP * height
	human.spacing = 0.0
	human.main_target = Transform3D(shaft, (centre - shaft.y * support) / scale)
	human.left_target = Transform3D(shaft, (centre - shaft.y * free + arc) / scale)
	human.grip_slide = support
	human.fixed_grip_roll = _roll.lerp(end_roll, smoothstep(0.15, 0.94, _t))
	human.fixed_grip_roll.x -= 1.10 * smoothstep(0.01, 0.28, _t) * (1.0 - smoothstep(0.40, 0.74, _t))
	human.fixed_grip_roll.y += 1.22 * smoothstep(0.08, 0.42, _t) * (1.0 - smoothstep(0.57, 0.99, _t))
	return Vector3(-height / scale.y - stance.z, 0, 0)


func settle(model) -> void:
	var human = model.human
	_relax(human, _release)
	var rig: Skeleton3D = human.skeleton
	var stance := Feet.stance_for(human.equipment)
	var hips: Quaternion = human.get_node("Hips").quaternion
	# Bring the rear foot through as the shoulders unwind. The old lead
	# stays planted until the new lead is down, then steps back to guard.
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var foot := rig.find_bone("LeftFoot" if i == 0 else "RightFoot")
		var shin := rig.get_bone_parent(foot)
		var step := smoothstep(0.49, 0.89, _t) if i == 0 else smoothstep(0.04, 0.46, _t)
		var rest := rig.get_bone_global_rest(foot).origin
		var goal: Vector3 = (rest + Vector3(side * stance.x, 0, -side * stance.y)) * human.scale
		var ankle := _feet[i].origin.lerp(goal, step)
		ankle.y += 0.054 * sin(PI * step)
		var offset: Vector3 = (ankle - model.position - human.position) / human.scale - rest
		var toe := Basis(Vector3.UP, -Feet.toe_angle(stance, -side, 0.0))
		var sole := _feet[i].basis.slerp(toe, step)
		Feet._leg(rig, foot, offset, sole.get_euler().y, 1.0, hips)
		var parent := rig.get_bone_global_pose(shin).basis
		rig.set_bone_pose_rotation(foot, (parent.inverse() * sole).get_rotation_quaternion())
	human.shape_knees()
