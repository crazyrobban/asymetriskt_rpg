extends RefCounted
## Solve in unscaled skeleton space. Target axes and the distance between hands
## are in metres, so a height slider never stretches a hilt or separates the hands.

static func frame(point: Vector3, shaft: Vector3, edge := Vector3.RIGHT) -> Transform3D:
	var y := shaft.normalized()
	var z := edge.cross(y).normalized()
	return Transform3D(Basis(y.cross(z), y, z), point)


static func fit(human, target: Transform3D, left: bool, spacing: float) -> void:
	var rig: Skeleton3D = human.skeleton
	var local_axis: Vector3 = target.basis.y / human.scale
	# A Rogue's knife exits the little-finger side of the fist.
	var palm_axis := local_axis.normalized()
	if human.reverse_grip:
		palm_axis = -palm_axis
	var hands := [rig.find_bone("LeftHand" if left else "RightHand")]
	if spacing > 0.0:
		hands.append(rig.find_bone("LeftHand"))
	var center := target.origin
	# Project the pair of wrist targets into the overlap of both reach spheres.
	# Move the rigid handle, never lengthen the arms.
	for iteration in 8:
		var settled := true
		for i in hands.size():
			var side := -1.0 if left or i == 1 else 1.0
			var offset := local_axis * spacing * (0.5 - i)
			var excess := _reach(rig, hands[i], side, center + offset, palm_axis,
					human.grip_offset(side), false)
			center -= excess
			if excess.length_squared() > 0.0000001:
				settled = false
		if settled:
			break
	for i in hands.size():
		var side := -1.0 if left or i == 1 else 1.0
		_reach(rig, hands[i], side, center + local_axis * spacing * (0.5 - i),
				palm_axis, human.grip_offset(side), true)


static func _reach(rig: Skeleton3D, hand: int, side: float, point: Vector3, axis: Vector3,
		grip: Vector3, apply: bool) -> Vector3:
	var lower := rig.get_bone_parent(hand)
	var upper := rig.get_bone_parent(lower)
	var parent := rig.get_bone_global_pose(rig.get_bone_parent(upper)).basis
	var shoulder := rig.get_bone_global_pose(upper).origin
	var a := rig.get_bone_rest(lower).origin
	var b := rig.get_bone_rest(hand).origin
	var pole := Vector3(0.78 * side, -1.0, 0.32)
	# The local -Z axis passes through the fist. Aim +Y back along the wrist.
	var across := (shoulder + pole * 0.24 - point).cross(-axis)
	if across.length_squared() < 0.00001:
		across = axis.cross(Vector3.UP if absf(axis.y) < 0.9 else Vector3.RIGHT)
	across = across.normalized()
	var palm := Basis(across, across.cross(axis), -axis)
	var reach := point - palm * grip - shoulder
	if not apply:
		return reach - reach.limit_length(a.length() + b.length() - 0.002)
	var distance := maxf(0.001, reach.length())
	var along := (distance * distance + a.length_squared() - b.length_squared()) / (2.0 * distance)
	var line := reach / distance
	var elbow := line * along + pole.slide(line).normalized() * sqrt(maxf(0, a.length_squared() - along * along))
	var arm := Basis(Quaternion((parent * a).normalized(), elbow.normalized())) * parent
	var forearm := Basis(Quaternion((arm * b).normalized(), (reach - elbow).normalized())) * arm
	rig.set_bone_pose_rotation(upper, (parent.inverse() * arm).get_rotation_quaternion())
	rig.set_bone_pose_rotation(lower, (arm.inverse() * forearm).get_rotation_quaternion())
	rig.set_bone_pose_rotation(hand, (forearm.inverse() * palm).get_rotation_quaternion())
	return Vector3.ZERO
