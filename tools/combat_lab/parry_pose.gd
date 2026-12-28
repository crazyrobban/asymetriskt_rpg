extends "res://player/greataxe_overhead.gd"
## One rightward step for threats entering from the defender's left.
## The two hands turn together around a grip fitted to the predicted cut.
const Light := preload("res://tools/combat_lab/light_attack.gd")
const Grip := preload("res://player/grip_solver.gd")
const Footwork := preload("res://player/footwork.gd")
const CENTRE := Light.SPACING * 0.5 - Light.LOWER
const ACTIVE := 11
const END := 22
var light := Light.new()
var clock := 0
var age := -1
var recoil := -1
var angle := 0.0
var intercept := Vector3.ZERO
var _stride := Vector2.ZERO


func aim(before: Vector3, point: Vector3, after: Vector3) -> void:
	# In the defender's frontal plane, the shaft crosses the velocity
	# of the incoming edge. Commit now, with no tracking during contact.
	var velocity := after - before
	angle = clampf(atan2(-velocity.y, velocity.x), 0.0, deg_to_rad(58))
	intercept = point
	intercept.x = clampf(intercept.x, -0.29, -0.09)
	intercept.y = clampf(intercept.y, 0.98, 1.44)
	intercept.z = clampf(intercept.z, -0.57, -0.38)


func apply(model, _pose: float) -> Vector3:
	light.low_guard = true
	var step := light.cut(model, 0.0, clock)
	_stride = Vector2.ZERO
	if age < 0:
		return step
	var human = model.human
	var hips: Node3D = human.get_node("Hips")
	var release := smoothstep(25, 45, age) if recoil < 0 else smoothstep(12, 34, recoil)
	var brace := smoothstep(0, 13, age) * (1.0 - release)
	var load_leg := smoothstep(0, 7, age) * (1.0 - smoothstep(7, 17, age))
	var impact := smoothstep(0, 4, recoil) * (1.0 - smoothstep(4, 14, recoil))
	var beat := smoothstep(2, 12, recoil) * (1.0 - release)
	var step_out := smoothstep(1, 13, age)
	var step_in := smoothstep(0.08, 0.93, release)
	_stride = Vector2(0.19 * (step_out - step_in), 0.055 * (sin(PI * step_out) + sin(PI * step_in)))
	step.x += 0.055 * load_leg + 0.026 * brace + 0.036 * impact
	human.position += Vector3(0.108 * step_out * (1.0 - release), 0, 0.028 * load_leg + 0.045 * impact)
	var body: Basis = hips.basis * model.torso.basis
	hips.rotation.y = lerpf(hips.rotation.y, 0.23 + 0.18 * beat, brace)
	var turn := Basis.from_euler(Vector3(-0.15 + 0.1 * impact, 0.55 + 0.25 * beat, -0.08))
	body = body.slerp(turn, brace)
	model.torso.basis = hips.basis.inverse() * body
	model.head.quaternion = Quaternion.IDENTITY.slerp(body.get_rotation_quaternion().inverse(), 0.84)

	var sweep := smoothstep(8, 19, age)
	var mid := intercept + Vector3(0.108, -0.05, 0.09) * (0.65 - sweep)
	mid += Vector3(0.06, -0.04, 0.085) * impact + Vector3(-0.095, 0.13, -0.06) * beat
	var tilt := angle + 0.08 * impact - 0.18 * beat
	var shaft_axis := Vector3(sin(tilt), cos(tilt), -0.10)
	# The combat foot solver lowers the rig by this stance depth.
	var drop: float = Footwork.stance_for(human.equipment).z + step.x
	var local: Vector3 = (mid - human.position) / human.scale + Vector3.UP * drop
	var grip := Grip.frame(local, shaft_axis, shaft_axis.cross(Vector3.FORWARD))
	human.main_target = human.main_target.interpolate_with(grip, brace)
	return step


func plant_right(rig: Skeleton3D) -> void:
	if _stride.is_zero_approx():
		return
	var foot := rig.find_bone("RightFoot")
	var shin := rig.get_bone_parent(foot)
	var thigh := rig.get_bone_parent(shin)
	var hip := rig.get_bone_global_pose(thigh).origin
	var flat := rig.get_bone_global_pose(foot)
	var ankle := flat.origin + Vector3(_stride.x, _stride.y, 0)
	var leg := Footwork.solve(ankle - hip, flat.basis.get_euler().y,
			rig.get_bone_rest(shin).origin.length(), rig.get_bone_rest(foot).origin.length())
	var pelvis := rig.get_bone_global_pose(rig.get_bone_parent(thigh)).basis
	rig.set_bone_pose_rotation(thigh, pelvis.get_rotation_quaternion().inverse() * leg[0])
	rig.set_bone_pose_rotation(shin, leg[1])
	rig.set_bone_pose_rotation(foot, (leg[0] * leg[1]).inverse() * flat.basis.get_rotation_quaternion())
