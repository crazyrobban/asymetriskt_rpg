extends RefCounted
## Paths in skeleton space. Keep the cutting edge tangent to the swing.
const Blade := preload("res://player/one_handed_blade.gd")
const Grip := preload("res://player/grip_solver.gd")


static func weight(progress: float) -> float:
	return smoothstep(0.0, Blade.WINDUP, progress) * (1.0 - smoothstep(Blade.FOLLOW, Blade.READY, progress))


static func strike(ready: Transform3D, progress: float, move: int, two_handed := false, hand := 1.0) -> Transform3D:
	var power := weight(progress)
	if power <= 0.0:
		return ready
	var cut := smoothstep(Blade.WINDUP, Blade.FOLLOW, progress)
	var point: Vector3
	var shaft: Vector3
	var edge: Vector3
	if Blade.is_stab(move):
		var thrust := smoothstep(Blade.WINDUP, Blade.FOLLOW - 0.09, progress)
		var dip := 0.58 if move == Blade.Move.LOW_STAB else 0.0
		point = Vector3(0.34, 1.15, -0.22).lerp(Vector3(0.09, 1.20 - dip, -0.72), thrust)
		shaft = Vector3(-0.15, -0.06 - dip, -1.0)
		if two_handed:
			# Keep the rear hand and butt outside the rib cage while chambering.
			point = Vector3(0.35, 1.13, -0.37).lerp(Vector3(0.14, 1.19 - dip, -0.69), thrust)
			shaft.x = -0.26
		edge = Vector3.DOWN
	elif move == Blade.Move.OVERHEAD:
		var angle := lerpf(1.48, -0.39 if two_handed else -0.70, cut)
		point = Vector3(0.22 - 0.14 * cut, 1.78 - 0.88 * cut, -0.3 - 0.3 * sin(PI * cut))
		if two_handed:
			point.x = 0.03
			point.y += 0.10 * cut
			point.z -= 0.12
		shaft = Vector3(-0.08, sin(angle), -cos(angle))
		edge = Vector3.LEFT.cross(shaft)
	else:
		var side := -1.0 if move == Blade.Move.RIGHT else 1.0
		var across := cos(PI * cut) * side
		var through := sin(PI * cut)
		var low := move == Blade.Move.SWEEP
		point = Vector3(0.11 + 0.32 * across, 1.35 - 0.26 * cut - 0.14 * through, -0.35 - 0.32 * through)
		if two_handed:
			point.x = 0.19 * across
			point.z -= 0.11
		if low:
			point.y -= 0.42
		shaft = Vector3(across, -0.42 if low else 0.32 - 0.53 * cut - 0.16 * through, -0.16 - through)
		edge = Vector3.UP.cross(shaft) * side
	# Mirror the grip without reversing the direction requested by the player.
	if hand < 0:
		if Blade.is_stab(move) or move == Blade.Move.OVERHEAD:
			point.x = -point.x
			shaft.x = -shaft.x
		else:
			point.x -= 0.22
	return ready.interpolate_with(Grip.frame(point, shaft, edge), power)


static func staff_swing(ready: Transform3D, progress: float, move: int) -> Transform3D:
	var pose := strike(ready, progress, move, true)
	# Bring the lower hand past the left ribs when the long shaft points forward.
	var shaft := pose.basis.y
	var forward := smoothstep(0.35, 0.82, -shaft.z)
	if forward > 0.0:
		if move == Blade.Move.OVERHEAD or Blade.is_stab(move):
			shaft.x = lerpf(shaft.x, 0.24, forward)
			pose.origin.x = lerpf(pose.origin.x, -0.36 + shaft.x * 0.30, forward)
		pose.origin.z -= 0.14 * forward
		pose = Grip.frame(pose.origin, shaft, pose.basis.x)
	return pose


static func staff(progress: float, move: int, block: float, hand: float) -> Transform3D:
	# Keep the ferrule outside the hip even when the crystal crosses the centre line.
	var rest := Vector3(hand * 0.45, 1.14, -0.32)
	var point := rest.lerp(Vector3(0.1 * hand, 1.33, -0.51), block)
	var shaft := Vector3.UP.slerp(Vector3(-0.88 * hand, 0.47, 0).normalized(), block)
	var cut := smoothstep(Blade.WINDUP, Blade.FOLLOW, progress)
	var power := weight(progress)
	if power > 0.0:
		var drive: Vector3
		var aim: Vector3
		if Blade.is_stab(move):
			var thrust := smoothstep(Blade.WINDUP, Blade.FOLLOW - 0.09, progress)
			var dip := 0.46 if move == Blade.Move.LOW_STAB else 0.0
			drive = Vector3(hand * (0.46 - 0.2 * thrust), 1.13 - dip, -0.14 - 0.59 * thrust)
			aim = Vector3(-0.26 * hand, -0.08 - dip, -1.0)
		elif move == Blade.Move.OVERHEAD:
			var angle := lerpf(1.34, -0.70, cut)
			drive = Vector3(0.36 * hand, 1.77 - 0.79 * cut, -0.38 - 0.2 * sin(PI * cut))
			aim = Vector3(-0.31 * hand, sin(angle), -cos(angle))
		else:
			var across := cos(PI * cut) * (-1.0 if move == Blade.Move.RIGHT else 1.0)
			var low := move == Blade.Move.SWEEP
			drive = Vector3(0.43 * hand + 0.23 * across, 0.81 if low else 1.19, -0.55 - 0.05 * sin(PI * cut))
			aim = Vector3(0.94 * across - 0.38 * hand, -0.38 if low else 0.24 - 0.4 * cut, -1.0)
		point = point.lerp(drive, power)
		shaft = shaft.slerp(aim.normalized(), power)
	return Grip.frame(point, shaft)
