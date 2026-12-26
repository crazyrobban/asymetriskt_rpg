extends RefCounted
## Set both ankles relative to the hips, with knees tracking the toes.
## All lengths are in the unscaled rig so the stance follows character height.

const Gear := preload("res://inventory/gear.gd")


static func plant(human, feet: Array[int], weight: float, block: float) -> Vector2:
	# Spread beyond the hip, half-stride and hip drop in metres.
	var spread := 0.145
	var stride := 0.19
	var drop := 0.105
	var lead_left := true
	match human.weapon_id:
		Gear.ITEMS.Dagger:
			spread = 0.16
			stride = 0.23
			drop = 0.147
		Gear.ITEMS.Greatsword, Gear.ITEMS.Greataxe:
			spread = 0.195
			stride = 0.21
			drop = 0.135
		Gear.ITEMS.Staff:
			spread = 0.16
			stride = 0.20
			drop = 0.11
			lead_left = false
		Gear.ITEMS.Sword:
			lead_left = human.off_id == Gear.ITEMS.Shield
	if human.off_id == Gear.ITEMS.Shield:
		stride = 0.235
		spread = 0.17
		drop = 0.125
	# Keep the rear heel anchored as the body drives into a strike.
	drop += 0.04 * block - 0.28 * human.position.z
	var toes := Vector2.ZERO
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var leading := (i == 0) == lead_left
		toes[i] = -side * (0.13 if leading else 0.68)
		var depth: float = (-stride if leading else stride) - human.position.z / human.scale.z
		var offset := Vector3(side * spread, drop, depth)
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
