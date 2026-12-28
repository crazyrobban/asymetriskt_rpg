extends RefCounted
## Solve in unscaled skeleton space. Target axes and the distance between hands
## are in metres, so a height slider never stretches a hilt or separates the hands.

const Gear := preload("res://inventory/gear.gd")

static func frame(point: Vector3, shaft: Vector3, edge := Vector3.RIGHT) -> Transform3D:
	var y := shaft.normalized()
	var z := edge.cross(y).normalized()
	return Transform3D(Basis(y.cross(z), y, z), point)


static func fit(human, target: Transform3D, left: bool, spacing: float) -> void:
	var rig: Skeleton3D = human.skeleton
	var local_axis: Vector3 = target.basis.y / human.scale
	# A Rogue's knife exits the little-finger side of the fist.
	var palm_axis := local_axis.normalized()
	if human.reverse_grip and (not left or human.off_id != Gear.ITEMS.Torch):
		palm_axis = -palm_axis
	# Keep the wrist behind the edge even when the arm and haft line up.
	# The elbow can bias the twist without reversing the hand on the grip.
	var edge: Vector3 = (target.basis.x / human.scale).slide(palm_axis).normalized()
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
			var excess := _reach(rig, hands[i], side, center + offset, palm_axis, edge,
					human.grip_offset(side), false, human.fixed_grip_roll)
			center -= excess
			if excess.length_squared() > 0.0000001:
				settled = false
		if settled:
			break
	for i in hands.size():
		var side := -1.0 if left or i == 1 else 1.0
		_reach(rig, hands[i], side, center + local_axis * spacing * (0.5 - i),
				palm_axis, edge, human.grip_offset(side), true, human.fixed_grip_roll)


static func _reach(rig: Skeleton3D, hand: int, side: float, point: Vector3, axis: Vector3,
		edge: Vector3, grip: Vector3, apply: bool, roll: Vector2) -> Vector3:
	var lower := rig.get_bone_parent(hand)
	var upper := rig.get_bone_parent(lower)
	var parent := rig.get_bone_global_pose(rig.get_bone_parent(upper)).basis
	var shoulder := rig.get_bone_global_pose(upper).origin
	var a := rig.get_bone_rest(lower).origin
	var b := rig.get_bone_rest(hand).origin
	var firm := roll != Vector2.ZERO
	# The local -Z axis passes through the fist. Aim +Y back along the wrist.
	var across: Vector3
	if firm:
		across = edge.cross(axis).rotated(axis, roll.x if side < 0 else roll.y)
	else:
		var pole := Vector3(0.78 * side, -1.0, 0.32)
		var guide := (shoulder + pole * 0.24 - point).slide(axis)
		across = axis.cross(guide.limit_length(0.20) - edge * 0.33).normalized()
	var palm := Basis(across, across.cross(axis), -axis)
	var reach := point - palm * grip - shoulder
	if not apply:
		return reach - reach.limit_length(a.length() + b.length() - 0.002)
	var distance := maxf(0.001, reach.length())
	var along := (distance * distance + a.length_squared() - b.length_squared()) / (2.0 * distance)
	var line := reach / distance
	# Transport the bend direction with the reach. Projecting a fixed pole
	# onto a tucked shield arm can flip the elbow across the shoulder.
	var frame_basis := parent if firm else Basis.IDENTITY
	var swing := Quaternion(-frame_basis.z, line)
	var bend := swing * (frame_basis * Vector3(side * 0.78, -1.0, 0.0).normalized())
	if firm:
		# Aim the elbow back along the wrist, biased out from the ribs.
		bend = (palm.y.slide(line) + bend * 0.26).normalized()
	var elbow := line * along + bend * sqrt(maxf(0, a.length_squared() - along * along))
	var arm := Basis(Quaternion((parent * a).normalized(), elbow.normalized())) * parent
	# With a fixed grip, carry pronation in the forearm instead of twisting the wrist.
	var reference := palm if firm else arm
	var forearm := Basis(Quaternion((reference * b).normalized(), (reach - elbow).normalized())) * reference
	rig.set_bone_pose_rotation(upper, (parent.inverse() * arm).get_rotation_quaternion())
	rig.set_bone_pose_rotation(lower, (arm.inverse() * forearm).get_rotation_quaternion())
	rig.set_bone_pose_rotation(hand, (forearm.inverse() * palm).get_rotation_quaternion())
	return Vector3.ZERO
