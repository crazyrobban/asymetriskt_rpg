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


static func stance_for(equipment: int) -> Vector3:
	var kit := equipment & Gear.WEAPONS & ~G.Torch
	if kit == G.FireboltStaff:
		return STANCES[G.Staff]
	if kit & Gear.SHIELDS:
		kit = (kit & ~Gear.SHIELDS) | G.Shield
	return STANCES[kit]


static func toe_angle(stance: Vector3, side: float, block: float) -> float:
	var leading := side * stance.y < 0.0
	return -side * (0.11 + 0.09 * block if leading else 0.40 + 1.65 * stance.x)


static func plant(human, feet: Array[int], weight: float, block: float, step := Vector3.ZERO) -> Vector2:
	var stance: Vector3 = stance_for(human.equipment)
	var drop := stance.z
	var hips := Quaternion.IDENTITY
	# Authored offsets give hip drop, lead ankle lift and lead ankle travel.
	if step != Vector3.ZERO:
		drop += step.x
		hips = human.get_node("Hips").quaternion
	else:
		drop += 0.04 * block - 0.28 * minf(human.position.z, 0.0) + 0.32 * absf(human.position.x)
	var toes := Vector2.ZERO
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		toes[i] = toe_angle(stance, side, block)
		var depth: float = side * stance.y - human.position.z / human.scale.z
		var offset := Vector3(side * stance.x - human.position.x / human.scale.x, drop, depth)
		if side * stance.y < 0.0:
			offset += Vector3(0, step.y, step.z)
		_leg(human.skeleton, feet[i], offset, toes[i], weight, hips)
	return toes


static func _leg(rig: Skeleton3D, foot: int, offset: Vector3, yaw: float, weight: float, hips: Quaternion) -> void:
	var shin := rig.get_bone_parent(foot)
	var thigh := rig.get_bone_parent(shin)
	var upper := rig.get_bone_rest(shin).origin
	var lower := rig.get_bone_rest(foot).origin
	# A turning pelvis moves the hip socket. Keep the ankle target fixed
	# in skeleton space, then express the solved thigh in pelvis space.
	var socket := rig.get_bone_rest(thigh).origin
	var pose := solve(upper + lower + offset + (socket - hips * socket), yaw, upper.length(), lower.length())
	pose[0] = hips.inverse() * pose[0]
	rig.set_bone_pose_rotation(thigh, rig.get_bone_pose_rotation(thigh).slerp(pose[0], weight))
	rig.set_bone_pose_rotation(shin, rig.get_bone_pose_rotation(shin).slerp(pose[1], weight))


static func solve(target: Vector3, yaw: float, a: float, b: float, lift := 0.0) -> Array[Quaternion]:
	# Solve the triangle in the plane through the ankle and toe direction.
	var length := maxf(target.length(), 0.0001)
	var hip_angle := acos(clampf((a * a + length * length - b * b) / (2.0 * a * length), -1.0, 1.0))
	var knee_angle := acos(clampf((length * length - a * a - b * b) / (2.0 * a * b), -1.0, 1.0))
	var up := -target.normalized()
	# When a boot rises level with the hip, tilt the knee guide upward.
	# A purely horizontal guide can pass through the ankle and flip the shin.
	var guide := Vector3.BACK.rotated(Vector3.UP, yaw) + Vector3.DOWN * lift
	var right := up.cross(guide).normalized()
	var line := Basis(right, up, right.cross(up))
	var pose := line * Basis(Vector3.RIGHT, hip_angle)
	return [pose.get_rotation_quaternion(), Quaternion(Vector3.RIGHT, -knee_angle)]
