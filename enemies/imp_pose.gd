extends RefCounted
## Model-space poses for a sweep and the subsequent return to idle.
## The reusable two-bone solver also plants the feet during a pickup.

const Weapon := preload("res://enemies/imp_ragdoll.gd").Weapon

var _from: Array[Transform3D] = []
var _idle: Array[Transform3D] = []
var _down: Array[Transform3D] = []
var _flat := false


func _init(rig: Skeleton3D, animation: AnimationPlayer, kind: Weapon) -> void:
	for i in rig.get_bone_count():
		_from.append(rig.get_bone_pose(i))
	animation.play(&"Idle", 0.0)
	animation.seek(0.0, true)
	animation.pause()
	for i in rig.get_bone_count():
		_idle.append(rig.get_bone_pose(i))
	_prone(rig, kind)
	for i in rig.get_bone_count():
		_down.append(rig.get_bone_pose(i))


func blend(rig: Skeleton3D, amount: float, rising: bool) -> void:
	if _flat and amount == 1.0:
		return
	_flat = amount == 1.0
	var standing := _idle if rising else _from
	for i in rig.get_bone_count():
		rig.set_bone_pose(i, standing[i].interpolate_with(_down[i], amount))


static func _turn(rig: Skeleton3D, bone: StringName, axis: Vector3, angle: float) -> void:
	var i := rig.find_bone(bone)
	var pose := rig.get_bone_global_pose(i)
	pose.basis = pose.basis.rotated(axis, angle)
	rig.set_bone_global_pose(i, pose)


static func _prone(rig: Skeleton3D, kind: Weapon) -> void:
	# The controller rolls the model forward 90 degrees. Model +Z now points
	# up from the floor. Set an open palm and the handle down on either side.
	_turn(rig, &"Spine", Vector3.RIGHT, 0.35)
	_turn(rig, &"Head", Vector3.UP, -0.76)
	_turn(rig, &"Tail", Vector3.UP, -1.02)
	_turn(rig, &"TailTip", Vector3.UP, -0.82)
	var hand := rig.get_bone_global_pose(rig.find_bone(&"Hand.L"))
	hand.origin = Vector3(-0.355, 0.948, -0.158)
	chain(rig, "Arm.L", "Elbow.L", "Hand.L", hand, Vector3(-1, -0.55, 0), 1.0)

	var weapon := rig.find_bone(&"Hatchet")
	hand = rig.get_bone_global_pose(rig.find_bone(&"Hand.R"))
	var offset := hand.affine_inverse() * rig.get_bone_global_pose(weapon).origin
	var grip := Vector3(0.484, 0.731, -0.16)
	var reach := Vector3(0.69, 0.68, -0.23).normalized()
	hand.basis = Basis(Quaternion(hand.basis.y, reach)) * hand.basis
	hand.origin = grip - hand.basis * offset
	chain(rig, "Arm.R", "Elbow.R", "Hand.R", hand, Vector3(0.72, -0.77, 0), 1.0)

	var along := Vector3(0.56, 0.83, 0.0).normalized()
	if kind == Weapon.STAFF:
		along = Vector3(0.186, 0.983, 0.057).normalized()
	var across := Vector3.BACK.slide(along).normalized()
	if kind == Weapon.CROSSBOW:
		across = along.cross(Vector3.BACK)
	var orientation := Basis(across, along, across.cross(along))
	rig.set_bone_global_pose(weapon, Transform3D(orientation, grip))


# Two-bone reach with a preferred bend direction. Retain the imported bone
# lengths even if another combatant stands between the imp and its weapon.
static func chain(rig: Skeleton3D, a: String, b: String, end: String, goal: Transform3D,
		pole: Vector3, weight: float) -> void:
	var root := rig.find_bone(a)
	var middle := rig.find_bone(b)
	var tip := rig.find_bone(end)
	var first := rig.get_bone_pose(middle).origin.length()
	var second := rig.get_bone_pose(tip).origin.length()
	var start := rig.get_bone_global_pose(root).origin
	var direction := start.direction_to(goal.origin)
	var distance := clampf(start.distance_to(goal.origin), absf(first - second) + 0.001, first + second - 0.001)
	var along := (distance * distance + first * first - second * second) / (2.0 * distance)
	var bend := pole.slide(direction).normalized() * sqrt(maxf(0.0, first * first - along * along))
	var joint := start + direction * along + bend
	var reach := start + direction * distance
	for i in [root, middle, tip]:
		var pose := rig.get_bone_global_pose(i)
		var desired := goal.basis
		if i != tip:
			var toward := start.direction_to(joint) if i == root else joint.direction_to(reach)
			desired = Basis(Quaternion(pose.basis.y, toward)) * pose.basis
		pose.basis = pose.basis.slerp(desired, weight)
		rig.set_bone_global_pose(i, pose)
