extends "res://tools/combat_lab/grip_change.gd"
## Work in the destination stance throughout. Local left is the old upper
## hand and local right is the new upper hand, even in a mirrored preview.
const Feet := preload("res://player/footwork.gd")
var duration: int
var distance: float
var t := 0.0
var travelled := 0.0
var _drop := 0.0


func _init(settings: Dictionary) -> void:
	left = true
	duration = roundi(settings.transfer_ms * 0.06)
	distance = settings.advance


func cancel(human) -> void:
	_relax(human, 0.0)


func advance_step(tick: int) -> float:
	t = clampf(float(tick) / duration, 0.0, 1.0)
	travelled = distance * smoothstep(0.10, 0.94, t)
	return travelled


func prepare(model, movement: Vector3) -> Vector3:
	var step := pose(model, movement, TICKS * t)
	# Load the supporting leg, then move the hips over the new stance
	# while the free hand closes around the upper part of the handle.
	var load := smoothstep(0.0, 0.32, t) * (1.0 - smoothstep(0.35, 0.81, t))
	model.human.position.x += 0.085 * load
	_drop = step.x
	return step


func settle(model) -> void:
	var human = model.human
	finish(human)
	var rig: Skeleton3D = human.skeleton
	var stance := Feet.stance_for(human.equipment)
	var hips: Quaternion = human.get_node("Hips").quaternion
	var depth: float = stance.y * human.scale.z
	var drop := stance.z + _drop
	model.position.y = -drop * human.scale.y
	# The back foot comes through first. Only adjust the support foot
	# after touchdown if the chosen distance differs from a stance length.
	var stride := smoothstep(0.14, 0.72, t)
	var settle_foot := smoothstep(0.73, 1.0, t)
	for side in [-1.0, 1.0]:
		var lead: bool = side < 0
		var foot := rig.find_bone("LeftFoot" if lead else "RightFoot")
		var shin := rig.get_bone_parent(foot)
		var progress := stride if lead else settle_foot
		var lift := 0.080 if lead else minf(0.045, absf(distance - 2 * depth) * 0.28)
		var z := lerpf(-side * depth, side * depth - distance, progress) + travelled
		var offset := Vector3(side * stance.x, drop, 0.0)
		offset += (Vector3(0, lift * sin(PI * progress), z) - human.position) / human.scale
		var yaw := lerpf(-Feet.toe_angle(stance, -side, 0), Feet.toe_angle(stance, side, 0),
				stride if lead else smoothstep(0.47, 0.98, t))
		Feet._leg(rig, foot, offset, yaw, 1.0, hips)
		var level := rig.get_bone_global_pose(shin).basis.get_rotation_quaternion().inverse()
		rig.set_bone_pose_rotation(foot, level * Quaternion(Vector3.UP, yaw))
	human.shape_knees()
