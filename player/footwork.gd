extends RefCounted
## Set both ankles relative to the hips, with knees tracking the toes.
## All lengths are in the unscaled rig so the stance follows character height.

const Gear := preload("res://inventory/gear.gd")
const G := Gear.ITEMS
# Lateral step from the hip, signed half stride (+ leads left), and hip drop.
# A fencer stands long and narrow. A chopping weapon needs a wider base.
const STANCES := {
	G.Sword: Vector3(0.135, -0.245, 0.116),
	G.Mace: Vector3(0.175, 0.190, 0.115),
	G.Axe: Vector3(0.195, 0.225, 0.146),
	G.Sword | G.Shield: Vector3(0.155, 0.260, 0.137),
	G.Mace | G.Shield: Vector3(0.190, 0.215, 0.150),
	G.Axe | G.Shield: Vector3(0.210, 0.240, 0.166),
	G.Greatsword: Vector3(0.205, 0.220, 0.145),
	G.Greataxe: Vector3(0.245, 0.192, 0.175),
	G.Dagger: Vector3(0.145, -0.270, 0.165),
	G.Dagger | G.SecondDagger: Vector3(0.216, 0.206, 0.182),
	G.Staff: Vector3(0.155, -0.235, 0.122),
	G.Sword | G.Staff: Vector3(0.190, -0.185, 0.106),
}


static func plant(human, feet: Array[int], weight: float, block: float, step := Vector3.ZERO) -> Vector2:
	var stance: Vector3 = STANCES[human.equipment & Gear.WEAPONS]
	var stride := absf(stance.y)
	var lead_left := stance.y > 0.0
	var drop := stance.z
	# Authored offsets give hip drop, lead ankle lift and lead ankle travel.
	if step != Vector3.ZERO:
		drop += step.x
	else:
		drop += 0.04 * block - 0.28 * minf(human.position.z, 0.0) + 0.32 * absf(human.position.x)
	var toes := Vector2.ZERO
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var leading := (i == 0) == lead_left
		toes[i] = -side * (0.11 + 0.09 * block if leading else 0.40 + 1.65 * stance.x)
		var depth: float = (-stride if leading else stride) - human.position.z / human.scale.z
		var offset := Vector3(side * stance.x - human.position.x / human.scale.x, drop, depth)
		if leading:
			offset += Vector3(0, step.y, step.z)
		_leg(human.skeleton, feet[i], offset, toes[i], weight)
	return toes


static func _leg(rig: Skeleton3D, foot: int, offset: Vector3, yaw: float, weight: float) -> void:
	var shin := rig.get_bone_parent(foot)
	var thigh := rig.get_bone_parent(shin)
	var upper := rig.get_bone_rest(shin).origin
	var lower := rig.get_bone_rest(foot).origin
	var target := upper + lower + offset
	var length := target.length()
	var a := upper.length()
	var b := lower.length()
	# Solve the triangle in the plane through the ankle and toe direction.
	var hip_angle := acos(clampf((a * a + length * length - b * b) / (2.0 * a * length), -1.0, 1.0))
	var knee_angle := acos(clampf((length * length - a * a - b * b) / (2.0 * a * b), -1.0, 1.0))
	var up := -target.normalized()
	var right := up.cross(Vector3.BACK.rotated(Vector3.UP, yaw)).normalized()
	var line := Basis(right, up, right.cross(up))
	var pose := line * Basis(Vector3.RIGHT, hip_angle)
	var hip := rig.get_bone_pose_rotation(thigh).slerp(pose.get_rotation_quaternion(), weight)
	var knee := rig.get_bone_pose_rotation(shin).slerp(Quaternion(Vector3.RIGHT, -knee_angle), weight)
	rig.set_bone_pose_rotation(thigh, hip)
	rig.set_bone_pose_rotation(shin, knee)
