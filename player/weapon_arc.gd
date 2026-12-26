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
		var angle := lerpf(1.48, -0.91, cut)
		point = Vector3(0.22 - 0.14 * cut, 1.78 - 0.88 * cut, -0.3 - 0.3 * sin(PI * cut))
		if two_handed:
			point.x = 0.03
			point.z -= 0.12
		shaft = Vector3(-0.08, sin(angle), -cos(angle))
		edge = Vector3.LEFT.cross(shaft)
	else:
		var side := -1.0 if move == Blade.Move.RIGHT else 1.0
		var across := cos(PI * cut) * side
		var through := sin(PI * cut)
		var low := move == Blade.Move.SWEEP
		point = Vector3(0.11 + 0.32 * across, 1.35 - 0.26 * cut, -0.35 - 0.32 * through)
		if two_handed:
			point.x = 0.19 * across
			point.z -= 0.11
		if low:
			point.y -= 0.42
		shaft = Vector3(across, -0.42 if low else 0.32 - 0.53 * cut, -0.16 - through)
		edge = Vector3.UP.cross(shaft) * side
	# Mirror the grip without reversing the direction requested by the player.
	if hand < 0:
		if Blade.is_stab(move) or move == Blade.Move.OVERHEAD:
			point.x = -point.x
			shaft.x = -shaft.x
		else:
			point.x -= 0.22
	return ready.interpolate_with(Grip.frame(point, shaft, edge), power)
