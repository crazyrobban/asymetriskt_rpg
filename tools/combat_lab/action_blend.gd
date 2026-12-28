extends RefCounted
## Sample once in grip space, before replacing the action. Blend a single
## shaft and its two hand offsets before the arm and foot solvers run.
const Feet := preload("res://player/footwork.gd")
var _shift: Vector3
var _drop: float
var _hips: Quaternion
var _chest: Quaternion
var _head: Quaternion
var _palms: Transform3D
var _roll: Vector2
var _spacing: float
var _slide: float
var _ankles: Array[Vector3] = []
var duration: int
var tick := 0


func _init(model, ticks: int) -> void:
	duration = ticks
	sample(model)


func sample(model) -> void:
	var human = model.human
	_shift = human.position
	_drop = -model.position.y / human.scale.y - Feet.stance_for(human.equipment).z
	_hips = human.get_node("Hips").quaternion
	_chest = _hips * model.torso.quaternion
	_head = model.head.quaternion
	_palms = human.main_target
	_roll = human.fixed_grip_roll
	_spacing = human.spacing
	_slide = human.grip_slide


# A parry or a half-loaded step can have one foot outside the idle
# stance. Carry both ankles through the redirect before the new plant.
func capture_feet(model) -> void:
	var rig: Skeleton3D = model.human.skeleton
	for bone in ["LeftFoot", "RightFoot"]:
		var ankle := rig.get_bone_global_pose(rig.find_bone(bone)).origin
		_ankles.append(rig.to_global(ankle))


func settle(model) -> void:
	if _ankles.is_empty():
		return
	var human = model.human
	var rig: Skeleton3D = human.skeleton
	var hips: Quaternion = human.get_node("Hips").quaternion
	var stance := Feet.stance_for(human.equipment)
	var weight := smoothstep(0, duration, tick)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var foot := rig.find_bone("LeftFoot" if i == 0 else "RightFoot")
		var target := rig.get_bone_global_pose(foot).origin
		var start := rig.to_local(_ankles[i])
		var ankle := start.lerp(target, weight)
		ankle.y += sin(PI * weight) * minf(0.048, start.distance_to(target) * 0.22)
		var offset := ankle - rig.get_bone_global_rest(foot).origin
		Feet._leg(rig, foot, offset, Feet.toe_angle(stance, side, 0), 1.0, hips)
	human.shape_knees()


func apply(model, step: Vector3) -> Vector3:
	var t := smoothstep(0, duration, tick)
	var human = model.human
	var hips: Node3D = human.get_node("Hips")
	var chest := _chest.slerp(hips.quaternion * model.torso.quaternion, t)
	hips.quaternion = _hips.slerp(hips.quaternion, t)
	model.torso.quaternion = hips.quaternion.inverse() * chest
	model.head.quaternion = _head.slerp(model.head.quaternion, t)
	human.position = _shift.lerp(human.position, t)
	human.main_target = _palms.interpolate_with(human.main_target, t)
	human.fixed_grip_roll = _roll.lerp(human.fixed_grip_roll, t)
	human.spacing = lerpf(_spacing, human.spacing, t)
	human.grip_slide = lerpf(_slide, human.grip_slide, t)
	step.x = lerpf(_drop, step.x, t)
	return step
