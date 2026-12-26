extends RefCounted
## Paths in skeleton space. Keep the cutting edge tangent to the swing.
const Blade := preload("res://player/one_handed_blade.gd")
const Grip := preload("res://player/grip_solver.gd")

# The same cutting profile scales from a belt weapon to a two-handed grip.
enum Style { AXE, BLADE, KNIFE }


static func weight(progress: float) -> float:
	return smoothstep(0.0, Blade.WINDUP, progress) * (1.0 - smoothstep(Blade.FOLLOW, Blade.READY, progress))


static func strike(ready: Transform3D, progress: float, move: int, heavy := false,
		style := Style.AXE, hand := 1.0) -> Transform3D:
	var power := weight(progress)
	if power <= 0.0:
		return ready
	var axe := style == Style.AXE
	var knife := style == Style.KNIFE
	# Wrist and cutting edge do not arrive simultaneously. The axe head trails
	# the hands and the knife snaps through a shorter arc, inside the hit window.
	var cut := smoothstep(Blade.WINDUP, Blade.FOLLOW, progress)
	var lead := smoothstep(Blade.WINDUP - (0.045 if axe else 0.02), Blade.FOLLOW - 0.025, progress)
	var through := sin(PI * lead)
	var point: Vector3
	var shaft: Vector3
	var edge: Vector3
	if Blade.is_stab(move):
		var thrust := smoothstep(Blade.WINDUP, 0.45 if knife else 0.52, progress)
		var dip := 0.58 if move == Blade.Move.LOW_STAB else 0.0
		var chamber := Vector3(0.34, 1.15, -0.22)
		if heavy:
			chamber = Vector3(0.36, 1.05 if axe else 1.24, -0.37)
		elif knife:
			chamber = Vector3(0.32, 1.32, -0.27)
		point = chamber.lerp(Vector3(0.11, 1.18 - dip, -0.72), thrust)
		shaft = Vector3(-0.24 if heavy else -0.13, -0.06 - dip, -1.0)
		edge = Vector3.DOWN
	elif move == Blade.Move.OVERHEAD:
		var lift := 1.38 if axe else 1.45
		var finish := -0.34 if heavy else -0.70
		var angle := lerpf(lift, finish, cut)
		point = Vector3(0.22 - 0.14 * lead, 1.78 - 0.85 * lead, -0.30 - 0.30 * through)
		if heavy:
			# Finish beside the leading hip. The rear grip needs room to pass the waist.
			point.x = 0.035 + 0.17 * lead
			point.y += 0.13 * lead
			point.z -= 0.12
		if knife:
			point.x = 0.25 - 0.13 * lead
			point.y += 0.20 * lead
			point.z -= 0.16 * lead
		shaft = Vector3(-0.08 - (0.13 * lead if heavy else 0.0), sin(angle), -cos(angle))
		edge = Vector3.LEFT.cross(shaft)
	else:
		var side := -1.0 if move == Blade.Move.RIGHT else 1.0
		var across := cos(PI * cut) * side
		var wrist := cos(PI * lead) * side
		var low := move == Blade.Move.SWEEP
		var incline := 0.32 - 0.53 * cut
		point = Vector3(0.11 + 0.32 * wrist, 1.35 - 0.26 * lead, -0.35 - 0.32 * through)
		if heavy:
			point.x = 0.19 * wrist + 0.13 * through
			point.z -= 0.11
		if axe:
			# Cut down from above the shoulder. The backhand rises out of the low guard.
			var slope := (0.5 - cut) * side
			incline = 0.10 + 0.90 * slope
			point.y = 1.24 + 0.45 * slope
		elif knife:
			point.x = 0.11 + 0.25 * wrist
			point.y = 1.23 + 0.23 * (0.5 - cut) * side
			point.z -= 0.07 * through
		elif heavy:
			# Keep the long cutting edge level through the centre of the swing.
			incline = 0.12 - 0.26 * cut
		point.y -= 0.42 if low else 0.14 * through
		shaft = Vector3(across, -0.42 if low else incline - 0.16 * sin(PI * cut), -0.16 - sin(PI * cut))
		edge = Vector3.UP.cross(shaft) * side
	# Mirror the grip without reversing the direction requested by the player.
	if hand < 0:
		if Blade.is_stab(move) or move == Blade.Move.OVERHEAD:
			point.x = -point.x
			shaft.x = -shaft.x
		else:
			point.x -= 0.22
	var target := Grip.frame(point, shaft, edge)
	if progress > Blade.FOLLOW and move == Blade.Move.LEFT and (axe or heavy):
		# A direct shortest rotation can pull the axe backwards through the chest.
		# Roll the edge up in front of the fighter before returning to the shoulder.
		var high := Grip.frame(Vector3(0.13, 1.38, -0.74), Vector3(0.04, 0.55, -1), Vector3.LEFT)
		return _curve(ready, high, target, power)
	if progress > Blade.FOLLOW and move == Blade.Move.LEFT and hand > 0.0:
		# Lift the point out of a low finish before opening the paired guard.
		var outside := Grip.frame(Vector3(0.29, 1.24, -0.65), Vector3(0.03, -0.15, -1), Vector3.LEFT)
		return _curve(ready, outside, target, power)
	if heavy and progress > Blade.FOLLOW and move == Blade.Move.OVERHEAD:
		var low := Grip.frame(Vector3(0.40, 1.17, -0.69), Vector3(0.76, 0.22, -0.70), Vector3.DOWN)
		return _curve(ready, low, target, power)
	return ready.interpolate_with(target, power)


static func _curve(a: Transform3D, via: Transform3D, b: Transform3D, t: float) -> Transform3D:
	# Spherical de Casteljau interpolation keeps the weapon rigid at the turn.
	return a.interpolate_with(via, t).interpolate_with(via.interpolate_with(b, t), t)


static func staff_swing(ready: Transform3D, progress: float, move: int) -> Transform3D:
	var power := weight(progress)
	if power <= 0.0:
		return ready
	var cut := smoothstep(Blade.WINDUP, Blade.FOLLOW, progress)
	var point: Vector3
	var shaft: Vector3
	var edge: Vector3
	if Blade.is_stab(move):
		# Draw the butt alongside the left hip before driving both hands forward.
		var thrust := smoothstep(Blade.WINDUP, 0.50, progress)
		var dip := 0.46 if move == Blade.Move.LOW_STAB else 0.0
		point = Vector3(-0.40, 1.12, -0.46).lerp(Vector3(-0.20, 1.19 - dip, -0.82), thrust)
		shaft = Vector3(0.22, -0.10 - dip, -1.0)
		edge = Vector3.UP
	elif move == Blade.Move.OVERHEAD:
		var angle := lerpf(1.34, -0.34, cut)
		point = Vector3(-0.18, 1.73 - 0.72 * cut, -0.47 - 0.30 * sin(PI * cut))
		shaft = Vector3(0.20, sin(angle), -cos(angle))
		edge = Vector3.LEFT.cross(shaft)
	else:
		var side := -1.0 if move == Blade.Move.RIGHT else 1.0
		var across := cos(PI * cut) * side
		var low := move == Blade.Move.SWEEP
		point = Vector3(0.18 * across, 0.82 if low else 1.22 - 0.13 * cut, -0.46 - 0.32 * sin(PI * cut))
		shaft = Vector3(across, -0.36 if low else 0.25 - 0.62 * cut, -0.22 - sin(PI * cut))
		edge = Vector3.UP.cross(shaft) * side
	var pose := ready.interpolate_with(Grip.frame(point, shaft, edge), power)
	# Extend the elbows as the ferrule passes between the forearms.
	var forward := smoothstep(0.36, 0.86, -pose.basis.y.z)
	pose.origin.z -= 0.19 * forward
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
