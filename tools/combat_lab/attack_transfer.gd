extends "res://tools/combat_lab/grip_change.gd"
## Work in the destination stance throughout. Local left is the old upper
## hand and local right is the new upper hand, even in a mirrored preview.
const Feet := preload("res://player/footwork.gd")
var quick: bool
var duration: int
var overlap: int
var distance: float
var t := 0.0
var travelled := 0.0
var _drop := 0.0
var _guard: Transform3D
var _ankles: Array[Vector3] = []
var _walk_height := 0.0


func _init(settings: Dictionary, light: bool) -> void:
	left = true
	quick = light
	if quick:
		duration = roundi(settings.light_transfer_ms * 0.06)
		# Round the additional time once on the 60 Hz combat clock.
		overlap = duration - roundi((settings.light_transfer_ms - settings.light_overlap_ms) * 0.06)
		distance = settings.light_advance
	else:
		duration = roundi(settings.transfer_ms * 0.06)
		overlap = roundi(settings.overlap_ms * 0.06)
		distance = settings.advance


func delay(draw_ms: float) -> int:
	# Leave both hands on the shaft before acceleration even with a
	# shortened preparation. The heavy needs its grip before the low pull.
	return duration - mini(floori(draw_ms * 0.06), overlap)


# A strafe can end on either foot. Sample the old rig before reflection,
# then ease from those ankles into the passing step without delaying input.
func from_walk(model, space: Node3D) -> void:
	if model.gait <= 0.0:
		return
	var rig: Skeleton3D = model.human.skeleton
	for name in ["RightFoot", "LeftFoot"]:
		var ankle := rig.get_bone_global_pose(rig.find_bone(name)).origin
		_ankles.append(Basis.FLIP_X * space.to_local(rig.to_global(ankle)))
	_walk_height = model.position.y
	model.gait = 0.0


func cancel(human) -> void:
	_relax(human, 0.0)


func advance_step(tick: int) -> float:
	t = clampf(float(tick) / duration, 0.0, 1.0)
	travelled = distance * smoothstep(0.10, 0.94, t)
	return travelled


func prepare(model, movement: Vector3) -> Vector3:
	if quick:
		# The torso can already be winding up when the shaft passes the
		# face. Keep the head of the axe forward until it clears the cheek.
		var human = model.human
		var grip: Transform3D = human.main_target
		if t == 0.0:
			_guard = grip
		var draw := smoothstep(0.52, 0.96, t)
		grip.basis = _guard.basis.slerp(grip.basis, draw)
		grip.origin.z = lerpf(_guard.origin.z, grip.origin.z, draw)
		grip.origin.y -= 0.15 * sin(PI * t) ** 2 / human.scale.y
		human.main_target = grip
	var step := pose(model, movement, TICKS * t)
	# Load the supporting leg, then move the hips over the new stance
	# while the free hand closes around the upper part of the handle.
	var load := smoothstep(0.0, 0.32, t) * (1.0 - smoothstep(0.35, 0.81, t))
	model.human.position.x += (0.055 if quick else 0.085) * load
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
	var plant := smoothstep(0.0, 0.42, t)
	if not _ankles.is_empty():
		drop = lerpf(-_walk_height / human.scale.y, drop, plant)
	model.position.y = -drop * human.scale.y
	# The back foot comes through first. Only adjust the support foot
	# after touchdown if the chosen distance differs from a stance length.
	var stride := smoothstep(0.08, 0.66, t) if quick else smoothstep(0.14, 0.72, t)
	var settle_foot := smoothstep(0.67 if quick else 0.73, 1.0, t)
	for side in [-1.0, 1.0]:
		var lead: bool = side < 0
		var foot := rig.find_bone("LeftFoot" if lead else "RightFoot")
		var shin := rig.get_bone_parent(foot)
		var progress := stride if lead else settle_foot
		var lift := (0.055 if quick else 0.080) if lead else minf(0.045, absf(distance - 2 * depth) * 0.28)
		var z := lerpf(-side * depth, side * depth - distance, progress) + travelled
		var offset := Vector3(side * stance.x, drop, 0.0)
		offset += (Vector3(0, lift * sin(PI * progress), z) - human.position) / human.scale
		if not _ankles.is_empty() and plant < 1.0:
			var start := _ankles[0 if lead else 1] + Vector3.BACK * travelled
			var initial: Vector3 = (start - model.position - human.position) / human.scale
			offset = (initial - rig.get_bone_global_rest(foot).origin).lerp(offset, plant)
		var yaw := lerpf(-Feet.toe_angle(stance, -side, 0), Feet.toe_angle(stance, side, 0),
				stride if lead else smoothstep(0.47, 0.98, t))
		Feet._leg(rig, foot, offset, yaw, 1.0, hips)
		var level := rig.get_bone_global_pose(shin).basis.get_rotation_quaternion().inverse()
		rig.set_bone_pose_rotation(foot, level * Quaternion(Vector3.UP, yaw))
	human.shape_knees()
