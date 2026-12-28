extends "res://tools/combat_lab/grip_change.gd"
## Exchange hands after a cut. Sample the actual pose
## at the chain boundary and finish in the mirrored breathing guard.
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
enum Entry { LOW, HIGH, RECOIL, LIGHT_MISS, OVERHEAD }
var entry: Entry
var high: bool:
	get: return entry == Entry.HIGH
var pull_back := false
var _miss: bool
var _t: float
var _end_height: float
var _end_shift: Vector3
var _end_roll: Vector2
var _end_grip: Basis
var _end_mount: Vector3
var _end_chest: Quaternion
var _end_head: Quaternion
var _end_hips: Quaternion


func _init(model, missed: bool, source: Entry) -> void:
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
	entry = source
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
	_end_height = -(stance.z + idle.x) * scale.y
	_end_shift = MIRROR * human.position
	_end_roll = -Vector2(human.fixed_grip_roll.y, human.fixed_grip_roll.x)
	_end_grip = MIRROR * guard.basis * Basis.FLIP_Z
	_end_mount = _end_shift + Vector3.UP * _end_height + MIRROR * (guard.origin * scale)
	_end_mount += _end_grip.y * CENTRE
	_end_chest = (MIRROR * hips.basis * model.torso.basis * MIRROR).get_rotation_quaternion()
	_end_head = (MIRROR * model.head.basis * MIRROR).get_rotation_quaternion()
	_end_hips = (MIRROR * hips.basis * MIRROR).get_rotation_quaternion()

	_t = progress
	if entry == Entry.OVERHEAD:
		return _from_overhead(model)
	if entry == Entry.LIGHT_MISS:
		return _from_light_miss(model)
	if entry == Entry.RECOIL:
		return _from_light(model)
	if high:
		return _from_rise(model)
	return _from_low(model)


# The overhead ends with both fists near the butt. Draw the blade
# straight back first, then bring it off centre as the knees extend.
func _from_overhead(model) -> Vector3:
	var human = model.human
	var hips: Node3D = human.get_node("Hips")
	var pull := 1.0 - pow(1.0 - minf(_t / 0.77, 1.0), 2)
	var stand := 0.34 * pull + 0.66 * smoothstep(0.0, 0.86, _t)
	var turn := smoothstep(0.12, 0.97, _t)
	var height := lerpf(_height, _end_height, stand)
	human.position = _shift.lerp(_end_shift, stand)
	human.position.x += 0.045 * sin(PI * stand)
	if pull_back:
		# Finish loading the back foot before passing it through.
		human.position.z += 0.045 * sin(PI * minf(_t / 0.41, 1.0))
	hips.quaternion = _hips.slerp(_end_hips, stand)
	var chest := _chest.slerp(_end_chest, 0.39 * pull + 0.61 * turn)
	model.torso.quaternion = hips.quaternion.inverse() * chest
	model.head.quaternion = _head.slerp(_end_head, stand)

	# Steer the haft around the advancing knee. Take the new upper
	# grip while the head is still low, then slide to full guard width.
	var gather := 0.27 * pull + 0.73 * smoothstep(0.02, 0.70, _t)
	if pull_back:
		gather = 0.40 * (1.0 - pow(1.0 - minf(_t / 0.28, 1.0), 2)) + 0.60 * smoothstep(0.09, 0.72, _t)
	var lift := smoothstep(0.42, 1.0, _t)
	var mount := _weapon.origin.lerp(Vector3(-0.15, 0.81, -0.57), gather).lerp(_end_mount, lift)
	var axis := _weapon.basis.y.slerp(Vector3(-0.58, -0.12, -0.81).normalized(), smoothstep(0.02, 0.80, _t))
	axis = axis.slerp(_end_grip.y, lift)
	var shaft := _weapon.basis.slerp(_end_grip, smoothstep(0.08, 0.96, _t))
	shaft = Basis(Quaternion(shaft.y, axis)) * shaft
	var slide := smoothstep(0.15, 0.66, _t)
	var support := lerpf(_slide, Light.LOWER, slide)
	var free := lerpf(_lower, 0.055, smoothstep(0.22, 0.62, _t))
	free = lerpf(free, Light.LOWER - Light.SPACING, smoothstep(0.63, 0.97, _t))
	var clear := smoothstep(0.16 if pull_back else 0.09, 0.34 if pull_back else 0.31, _t) * (1.0 - smoothstep(0.40, 0.63, _t))
	_release = smoothstep(0.14 if pull_back else 0.06, 0.23 if pull_back else 0.19, _t) * (1.0 - smoothstep(0.52, 0.66, _t))
	var arc := Vector3(-0.21, 0.105, 0.0) * clear
	var roll := _roll.lerp(_end_roll, smoothstep(0.08, 0.94, _t))
	# Turn the forearms out as the tightly spaced hands separate.
	roll += Vector2(-0.80, 1.10) * smoothstep(0.04, 0.40, _t) * (1.0 - smoothstep(0.68, 0.98, _t))
	return _hands(human, height, shaft, mount, support, free, arc, roll)


# Fold the elbows on the struck side first. Pull the wide grip back
# with the torso, then let the free palm travel outside the other fist.
func _from_light(model) -> Vector3:
	var human = model.human
	var hips: Node3D = human.get_node("Hips")
	var pull := minf(1.0, _t / 0.50)
	var rebound := lerpf(smoothstep(0.0, 1.0, pull), 1.0 - pow(1.0 - pull, 2), 0.50)
	var transfer := smoothstep(0.13, 0.97, _t)
	var lift := sin(PI * smoothstep(0.0, 0.94, _t))
	var height := lerpf(_height, _end_height, smoothstep(0.0, 0.86, _t)) - 0.025 * lift
	human.position = _shift.lerp(_end_shift, smoothstep(0.0, 0.83, _t))
	human.position.x += 0.053 * lift
	hips.quaternion = _hips.slerp(_end_hips, smoothstep(0.0, 0.78, _t))
	var chest := _chest.slerp(_end_chest, smoothstep(0.02, 0.91, _t))
	model.torso.quaternion = hips.quaternion.inverse() * chest
	model.head.quaternion = _head.slerp(_end_head, transfer)

	# Rebound from the actual impact angle, even against yielding targets.
	var axis := Vector3(minf(0.0, _weapon.basis.y.x) * 0.60, 0.60, -0.90).normalized()
	var normal := Vector3.RIGHT.slide(axis).normalized()
	var front := Basis(axis.cross(normal), axis, normal)
	var shaft := _weapon.basis.slerp(front, smoothstep(0.0, 0.70, _t)).slerp(_end_grip, transfer)
	var mount := _weapon.origin.lerp(Vector3(0.04, 1.18, -0.56), rebound).lerp(_end_mount, transfer)
	# A yielding hit finishes across the body. Give the lower wrist room
	# to unwind before bringing the butt back through centre.
	var cross_body := smoothstep(0.0, 0.30, -_weapon.basis.y.x)
	var clearance := smoothstep(0.0, 0.25, _t) * (1.0 - smoothstep(0.29, 0.56, _t))
	mount.z -= 0.105 * clearance
	mount += Vector3(-0.05, 0.0, -0.05) * cross_body * clearance * (1.0 - smoothstep(0.20, 0.38, _t))
	var support := lerpf(_slide, Light.LOWER, smoothstep(0.20, 0.85, _t))
	var free := lerpf(_lower, Light.LOWER - Light.SPACING, smoothstep(0.20, 0.85, _t))
	var clear := smoothstep(0.19, 0.49, _t) * (1.0 - smoothstep(0.54, 0.85, _t))
	_release = smoothstep(0.18, 0.30, _t) * (1.0 - smoothstep(0.76, 0.88, _t))
	var arc := (-shaft.z * 0.370 + shaft.x * 0.055) * clear
	var roll := _roll.lerp(_end_roll, transfer)
	roll += Vector2(0.12, 1.77) * smoothstep(0.06, 0.38, _t) * (1.0 - smoothstep(0.56, 0.91, _t))
	return _hands(human, height, shaft, mount, support, free, arc, roll)


# Carry the wide cut around the lead knee. The hands pass while the
# head is still low and moving across, before it rises into guard.
func _from_light_miss(model) -> Vector3:
	var human = model.human
	var hips: Node3D = human.get_node("Hips")
	var across := _t * (2.0 - _t)
	var settle := smoothstep(0.27, 1.0, _t)
	var brake := sin(PI * smoothstep(0.0, 0.82, _t))
	var height := lerpf(_height, _end_height, settle) - 0.027 * brake
	human.position = _shift.lerp(_end_shift, smoothstep(0.12, 0.88, _t))
	human.position += Vector3(-0.025, 0, 0.050) * brake
	hips.quaternion = Quaternion(Vector3.UP, 0.105 * brake) * _hips.slerp(_end_hips, across)
	var chest := Quaternion(Vector3.UP, 0.15 * brake) * _chest.slerp(_end_chest, settle)
	model.torso.quaternion = hips.quaternion.inverse() * chest
	model.head.quaternion = _head.slerp(_end_head, settle)

	var draw := 0.45 * across + 0.55 * smoothstep(0.0, 0.88, _t)
	var lift := smoothstep(0.55, 1.0, _t)
	var side := Vector3(-0.88, -0.28, -0.39).normalized()
	var axis := _weapon.basis.y.slerp(side, draw).slerp(_end_grip.y, lift)
	# Roll the edge independently so the shaft never scoops upwards
	# while the lower hand is reaching past the supporting hand.
	var shaft := _weapon.basis.slerp(_end_grip, smoothstep(0.14, 0.98, _t))
	shaft = Basis(Quaternion(shaft.y, axis)) * shaft
	var mount := _weapon.origin.lerp(Vector3(-0.225, 0.78, -0.475), draw)
	mount = mount.lerp(_end_mount, lift)
	var slide := smoothstep(0.11, 0.65, _t)
	var support := lerpf(_slide, Light.LOWER, slide)
	var free := lerpf(_lower, Light.LOWER - Light.SPACING, slide)
	var clear := smoothstep(0.10, 0.37, _t) * (1.0 - smoothstep(0.43, 0.65, _t))
	_release = smoothstep(0.06, 0.21, _t) * (1.0 - smoothstep(0.54, 0.65, _t))
	var arc := Vector3(-0.25, 0.205, -0.07) * clear
	var roll := _roll.lerp(_end_roll, smoothstep(0.10, 0.95, _t))
	roll.y += 1.52 * smoothstep(0.035, 0.45, _t) * (1.0 - smoothstep(0.76, 1.0, _t))
	roll.x -= 0.5 * clear
	return _hands(human, height, shaft, mount, support, free, arc, roll)


func _from_low(model) -> Vector3:
	var human = model.human
	var hips: Node3D = human.get_node("Hips")
	# A miss pulls the shoulders farther round before the legs brake.
	var carry := 1.0 - pow(1.0 - minf(_t / 0.32, 1.0), 2)
	var brake := carry * (1.0 - smoothstep(0.20, 0.70, _t))
	var load := 1.0 if _miss else 0.52
	var gather := smoothstep(0.06, 0.74, _t)
	var settle := smoothstep(0.22, 1.0, _t)
	var height := lerpf(_height, _end_height, gather) - 0.029 * load * brake
	human.position = _shift.lerp(_end_shift, gather)
	human.position.x -= 0.038 * load * brake
	human.position.z += 0.060 * sin(PI * gather)
	hips.quaternion = Quaternion(Vector3.UP, 0.14 * load * brake) * _hips.slerp(_end_hips, gather)
	var chest := Quaternion(Vector3.UP, 0.18 * load * brake) * _chest.slerp(_end_chest, settle)
	model.torso.quaternion = hips.quaternion.inverse() * chest
	model.head.quaternion = _head.slerp(_end_head, settle)

	# Steer the blade farther outside the knee, then draw the butt in.
	# Hold the head down until the new upper palm has taken the load.
	var draw := smoothstep(0.05, 0.68, _t)
	var lift := smoothstep(0.61, 1.0, _t)
	var low_axis := Vector3(-0.87, -0.17, -0.46).normalized()
	var normal := Vector3(-0.13, -1.0, -0.12).cross(low_axis).normalized()
	var low := Basis(low_axis.cross(normal), low_axis, normal)
	var shaft := _weapon.basis.slerp(low, draw).slerp(_end_grip, lift)
	shaft = Basis(Vector3.UP, 0.14 * load * brake) * shaft
	var mount := _weapon.origin.lerp(Vector3(-0.34, 0.74, -0.555), draw)
	mount += Vector3(-0.045, -0.018, 0.125) * load * brake
	mount = mount.lerp(_end_mount, lift)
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
	var roll := _roll.lerp(_end_roll, smoothstep(0.15, 0.94, _t))
	roll.x -= 1.10 * smoothstep(0.01, 0.28, _t) * (1.0 - smoothstep(0.40, 0.74, _t))
	roll.y += 1.22 * smoothstep(0.08, 0.42, _t) * (1.0 - smoothstep(0.57, 0.99, _t))
	return _hands(human, height, shaft, mount, support, free, arc, roll)


func _from_rise(model) -> Vector3:
	var human = model.human
	var hips: Node3D = human.get_node("Hips")
	# Let the edge keep travelling over the shoulder. The lead knee absorbs
	# the weight while the hips unwind ahead of the descending axe.
	var crest := 0.19 if _miss else 0.14
	var carry := 1.0 - pow(1.0 - minf(_t / crest, 1.0), 2)
	var load := carry * (1.0 - smoothstep(crest, 0.56, _t))
	var weight := 1.0 if _miss else 0.65
	var gather := smoothstep(0.05, 0.79, _t)
	var turn := smoothstep(crest, 0.86, _t)
	var catch := smoothstep(0.25, 0.62, _t) * (1.0 - smoothstep(0.62, 1.0, _t))
	var height := lerpf(_height, _end_height, gather) - 0.054 * catch
	human.position = _shift.lerp(_end_shift, gather)
	human.position += Vector3(-0.027, 0, -0.035) * weight * load
	human.position.x += 0.073 * catch
	hips.quaternion = Quaternion(Vector3.UP, -0.12 * weight * load) * _hips.slerp(_end_hips, gather)
	var chest := Quaternion(Vector3.RIGHT, -0.12 * catch) * _chest.slerp(_end_chest, turn)
	chest = Quaternion(Vector3.UP, -0.16 * weight * load) * chest
	model.torso.quaternion = hips.quaternion.inverse() * chest
	model.head.quaternion = _head.slerp(_end_head, turn)

	# Steer the shaft upright in front of the chest before tipping it into
	# the other guard. Keep two hands on through the crest.
	var draw := smoothstep(crest * 0.64, 0.72, _t)
	var fall := smoothstep(0.38, 1.0, _t)
	var raised := Basis(Vector3.RIGHT, 0.35 * weight * carry) * _weapon.basis
	var axis := Vector3(-0.13, 0.95, -0.29).normalized()
	var normal := Vector3.FORWARD.cross(axis).normalized()
	var upright := Basis(axis.cross(normal), axis, normal)
	var shaft := raised.slerp(upright, draw).slerp(_end_grip, fall)
	var mount := _weapon.origin + Vector3(0.075, 0.162, 0.086) * weight * carry
	mount = mount.lerp(Vector3(0.02, 1.24, -0.475), draw).lerp(_end_mount, fall)
	var support := lerpf(_slide, Light.LOWER, smoothstep(0.24, 0.76, _t))
	var free := lerpf(_lower, Light.LOWER - Light.SPACING, smoothstep(0.39, 0.82, _t))
	var clear := smoothstep(0.33, 0.49, _t) * (1.0 - smoothstep(0.59, 0.77, _t))
	_release = smoothstep(0.28, 0.36, _t) * (1.0 - smoothstep(0.72, 0.81, _t))
	var arc := (-shaft.z * 0.19 + shaft.x * 0.055) * clear
	var roll := _roll.lerp(_end_roll, smoothstep(0.19, 0.91, _t))
	# Keep the elbows outboard as the shaft crosses the centre line.
	roll.y += 1.50 * smoothstep(0.04, 0.31, _t) * (1.0 - smoothstep(0.46, 0.79, _t))
	roll.x -= 1.55 * smoothstep(0.19, 0.51, _t) * (1.0 - smoothstep(0.73, 0.99, _t))
	return _hands(human, height, shaft, mount, support, free, arc, roll)


func _hands(human, height: float, shaft: Basis, mount: Vector3, support: float, free: float,
		arc: Vector3, roll: Vector2) -> Vector3:
	var stance := Feet.stance_for(human.equipment)
	var scale: Vector3 = human.scale
	var centre: Vector3 = mount - human.position - Vector3.UP * height
	human.spacing = 0.0
	human.main_target = Transform3D(shaft, (centre - shaft.y * support) / scale)
	human.left_target = Transform3D(shaft, (centre - shaft.y * free + arc) / scale)
	human.grip_slide = support
	human.fixed_grip_roll = roll
	return Vector3(-height / scale.y - stance.z, 0, 0)


# As the lower hand opens, swing its elbow out around the shoulder-to-
# wrist line. Let the open palm follow the forearm until the catch.
func _clear_ribs(rig: Skeleton3D) -> void:
	var hand := rig.find_bone("LeftHand")
	var elbow := rig.get_bone_parent(hand)
	var arm := rig.get_bone_parent(elbow)
	var parent := rig.get_bone_global_pose(rig.get_bone_parent(arm)).basis
	var upper := rig.get_bone_global_pose(arm)
	var forearm := rig.get_bone_global_pose(elbow).basis
	var wrist := rig.get_bone_global_pose(hand)
	var axis := upper.origin.direction_to(wrist.origin)
	var clear := smoothstep(0.13, 0.38, _t) * (1.0 - smoothstep(0.40, 0.75, _t))
	var turn := Basis(axis, 1.94 * clear)
	rig.set_bone_pose_rotation(arm, (parent.inverse() * turn * upper.basis).get_rotation_quaternion())
	var held := ((turn * forearm).inverse() * wrist.basis).get_rotation_quaternion()
	rig.set_bone_pose_rotation(hand, held.slerp(Quaternion.IDENTITY, 0.90 * _release))


func settle(model, feet := true) -> void:
	var human = model.human
	_relax(human, _release)
	var rig: Skeleton3D = human.skeleton
	if entry in [Entry.LIGHT_MISS, Entry.OVERHEAD]:
		var hand := rig.find_bone("LeftHand")
		var wrist := rig.get_bone_pose_rotation(hand)
		rig.set_bone_pose_rotation(hand, wrist.slerp(Quaternion.IDENTITY, 0.85 * _release))
	elif entry == Entry.RECOIL:
		_clear_ribs(rig)
	if not feet:
		return
	var stance := Feet.stance_for(human.equipment)
	var hips: Quaternion = human.get_node("Hips").quaternion
	# Bring the rear foot through as the shoulders unwind. The old lead
	# stays planted until the new lead is down, then steps back to guard.
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var foot := rig.find_bone("LeftFoot" if i == 0 else "RightFoot")
		var shin := rig.get_bone_parent(foot)
		var step := smoothstep(0.49, 0.89, _t) if i == 0 else smoothstep(0.04, 0.46, _t)
		if pull_back:
			step = smoothstep(0.56, 0.94, _t) if i == 0 else smoothstep(0.14, 0.54, _t)
		var advancing := entry == Entry.OVERHEAD and i == 1 and not pull_back
		if advancing:
			# The rear foot is already airborne during the follow-through.
			step = 0.4 * minf(_t / 0.43, 1.0) + 0.6 * smoothstep(0.0, 0.43, _t)
		var rest := rig.get_bone_global_rest(foot).origin
		var goal: Vector3 = (rest + Vector3(side * stance.x, 0, -side * stance.y)) * human.scale
		var ankle := _feet[i].origin.lerp(goal, step)
		if not advancing:
			ankle.y += (0.036 if entry in [Entry.RECOIL, Entry.LIGHT_MISS] else 0.054) * sin(PI * step)
		var offset: Vector3 = (ankle - model.position - human.position) / human.scale - rest
		var toe := Basis(Vector3.UP, -Feet.toe_angle(stance, -side, 0.0))
		var sole := _feet[i].basis.slerp(toe, step)
		Feet._leg(rig, foot, offset, sole.get_euler().y, 1.0, hips)
		var parent := rig.get_bone_global_pose(shin).basis
		rig.set_bone_pose_rotation(foot, (parent.inverse() * sole).get_rotation_quaternion())
	human.shape_knees()
