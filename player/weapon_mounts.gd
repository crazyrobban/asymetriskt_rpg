extends RefCounted

const Blade := preload("res://player/one_handed_blade.gd")
const Arc := preload("res://player/weapon_arc.gd")
const Grip := preload("res://player/grip_solver.gd")
const Gear := preload("res://inventory/gear.gd")


static func prepare(human, block: float, progress: float, move: int, left: bool) -> void:
	human.main_target = Transform3D.IDENTITY
	human.left_target = Transform3D.IDENTITY
	human.spacing = 0.0
	human.grip_slide = 0.43 if human.weapon_id & Gear.STAVES else 0.0
	if human.off_id == Gear.ITEMS.Torch:
		human.left_target = Grip.frame(Vector3(-0.38, 1.10, -0.27), Vector3.UP, Vector3.FORWARD)
	if not human.weapon_id or human.stow >= 1.0:
		return
	match human.weapon_id:
		Gear.ITEMS.Axe:
			var axe := Grip.frame(Vector3(0.42, 1.22, -0.28), Vector3(0.38, 0.89, 0.21), Vector3.FORWARD)
			var guard := Grip.frame(Vector3(0.22, 1.30, -0.52), Vector3(-0.65, 0.77, -0.13), Vector3.FORWARD)
			if human.off_id & Gear.SHIELDS:
				axe = Grip.frame(Vector3(0.48, 1.07, -0.27), Vector3(0.73, 0.24, -0.66), Vector3.FORWARD)
				guard = Grip.frame(Vector3(0.49, 1.31, -0.26), Vector3(0.24, 0.96, -0.15), Vector3.FORWARD)
			human.main_target = Arc.strike(axe.interpolate_with(guard, block), progress, move)
		Gear.ITEMS.Greatsword:
			human.spacing = 0.21
			human.grip_slide = 0.105 * Arc.weight(progress)
			var sword := Grip.frame(Vector3(0.19, 1.06, -0.39), Vector3(0.99, 0.11, -0.12), Vector3.FORWARD)
			var guard := Grip.frame(Vector3(-0.15, 1.26, -0.45), Vector3(0.82, 0.58, -0.12))
			human.main_target = Arc.strike(sword.interpolate_with(guard, block), progress, move, true, Arc.Style.BLADE)
			if human.stow > 0.0:
				_sheathe_heavy(human)
		Gear.ITEMS.Greataxe:
			human.spacing = 0.38
			human.grip_slide = 0.13 * Arc.weight(progress)
			var axe := Grip.frame(Vector3(0.10, 1.21, -0.40), Vector3(0.54, 0.83, 0.16), Vector3.FORWARD)
			var guard := Grip.frame(Vector3(0.0, 1.52, -0.48), Vector3(1, 0.22, 0), Vector3.FORWARD)
			human.main_target = Arc.strike(axe.interpolate_with(guard, block), progress, move, true)
			if human.stow > 0.0:
				_sheathe_heavy(human)
		Gear.ITEMS.Staff, Gear.ITEMS.FireboltStaff:
			# Carry the ferrule just clear of the trail. Move the hands
			# down the shaft when bracing or winding up for a strike.
			human.spacing = 0.30
			var staff := Grip.frame(Vector3(0.15, 1.04, -0.39), Vector3(0.19, 1, -0.07), Vector3.FORWARD)
			var low: float = 0.90 - (1.04 * human.scale.y + human.spacing * 0.5)
			# First turn the pole across the chest, then drive the attack.
			# Directly rotating an upright grip through a wide cut would
			# swing the long lower end through the torso on recovery.
			var turn := smoothstep(0.0, 0.42, Arc.weight(progress))
			var across := Grip.frame(Vector3(0.02, 1.13, -0.40), Vector3(0.87, 0.43, -0.35), Vector3.FORWARD)
			staff = staff.interpolate_with(across, turn)
			human.grip_slide = lerpf(low, 0.43, maxf(turn, block))
			var guard := Grip.frame(Vector3(0, 1.46, -0.48), Vector3(1, 0.12, 0), Vector3.FORWARD)
			human.main_target = Arc.staff_swing(staff.interpolate_with(guard, block), progress, move)
	match human.off_id:
		Gear.ITEMS.Shield, Gear.ITEMS.RoundShield:
			var rest := Vector3(-0.35, 1.13, -0.44)
			if human.weapon_id == Gear.ITEMS.Axe:
				rest = Vector3(-0.48, 1.07, -0.26)
			elif human.weapon_id == Gear.ITEMS.Mace:
				rest = Vector3(-0.34, 1.12, -0.39)
			var point := rest.lerp(Vector3(-0.12, 1.36, -0.50), block)
			# Turn the rim away before the backswing. Open the guard again after the cut.
			var tuck := smoothstep(0.0, 0.15, progress) * (1.0 - smoothstep(0.76, 0.92, progress))
			var yaw := lerpf(lerpf(0.53, 0.06, block), 1.48, tuck)
			var tucked := Vector3(-0.54, 1.02, 0.10)
			if human.weapon_id == Gear.ITEMS.Axe:
				tucked.z += 0.11
			if human.weapon_id == Gear.ITEMS.Mace:
				tucked = Vector3(-0.45, 1.01, 0.36)
			point = point.lerp(tucked, tuck)
			human.left_target = Transform3D(Basis(Vector3.UP, yaw), point)
		Gear.ITEMS.SecondDagger:
			human.left_target = _knife(-1.0, left, progress, move, block, human.reverse_grip)
			if move <= Blade.Move.STAB or progress >= Blade.READY:
				human.main_target = _knife(1.0, not left, progress, move, block, human.reverse_grip)
		Gear.ITEMS.Staff, Gear.ITEMS.FireboltStaff:
			var blade := Grip.frame(Vector3(0.38, 1.14, -0.26), Vector3(0.63, -0.30, -0.77))
			var guard := Grip.frame(Vector3(0.34, 1.28, -0.36), Vector3(0.30, 0.97, 0.14))
			# Turn the sword upright before the staff sweeps across it.
			blade = blade.interpolate_with(guard, smoothstep(0.0, 0.76, block))
			var parry := smoothstep(0.22, 1.0, block)
			var power := Arc.weight(progress)
			if left:
				var clear := Grip.frame(Vector3(0.51, 1.09, 0.06), Vector3(0.65, 0.53, -0.22))
				human.main_target = blade.interpolate_with(clear, power)
				human.left_target = Arc.staff(progress, move, parry, -1.0)
			else:
				human.main_target = Arc.strike(blade, progress, move, false, Arc.Style.BLADE)
				var staff := Arc.staff(1.0, move, parry, -1.0)
				var clear := Grip.frame(Vector3(-0.55, 1.09, 0.16), Vector3(-0.28, 1.0, 0.15))
				human.left_target = staff.interpolate_with(clear, power)

	if human.stow > 0.0:
		if human.weapon_id & Gear.STAVES:
			_raise_staff(human)
		elif human.off_id & (Gear.SHIELDS | Gear.ITEMS.Staff):
			_swing_left(human)


static func _swing_left(human) -> void:
	# Open the guard around the shoulder. The inner rim must pass the
	# elbow before the shield can turn its face towards the back.
	var side := Transform3D(Basis.IDENTITY, Vector3(-0.585, 1.28, 0.16))
	if human.off_id & Gear.SHIELDS:
		side.basis = Basis(Vector3.UP, 1.89)
	var sweep := smoothstep(0.035, 0.46, human.stow)
	human.left_target = human.left_target.interpolate_with(side, sweep)
	human.left_target.origin.x -= 0.095 * sin(PI * sweep)
	# Peel the forearm forward before the inside of the shield reaches
	# the upper back. Holding it past release would trap the elbow.
	var release := smoothstep(0.49, 0.715, human.stow)
	human.left_target.origin += Vector3(0.12, -0.22, -0.31) * release


static func _raise_staff(human) -> void:
	if human.stow <= 0.10:
		return
	# Start at the two original grip positions. Release the lower hand
	# and bring the long staff upright outside the right shoulder.
	var grip: Transform3D = human.main_target
	var offset: Vector3 = grip.basis.y * 0.5 * human.spacing / human.scale
	human.spacing = 0.0
	var free := Grip.frame(Vector3(-0.34, 1.04, -0.24), Vector3.FORWARD)
	var side := Grip.frame(Vector3(0.59, 1.14, 0.15), Vector3.UP)
	var lift := smoothstep(0.10, 0.46, human.stow)
	human.left_target = grip.translated(-offset).interpolate_with(free, lift)
	human.main_target = grip.translated(offset).interpolate_with(side, lift)
	human.main_target.origin += Vector3(0.12, 0.08, -0.055) * sin(PI * lift)
	human.main_target.origin += Vector3(-0.14, 0.08, 0.20) * smoothstep(0.46, 0.66, human.stow)
	human.grip_slide = lerpf(human.grip_slide, 0.095, lift)


static func _sheathe_heavy(human) -> void:
	var axe: bool = human.weapon_id == Gear.ITEMS.Greataxe
	var release := 0.18 if axe else 0.055
	if human.stow <= release:
		return
	var grip: Transform3D = human.main_target
	var offset: Vector3 = grip.basis.y * 0.5 * human.spacing / human.scale
	human.spacing = 0.0
	var back: Transform3D = human.carrier.global_transform
	back.origin = human.skeleton.to_local(back.origin)
	back.basis = human.skeleton.global_basis.orthonormalized().inverse() * back.basis
	var lift: float
	var slide: float
	var waypoint: Transform3D
	if axe:
		waypoint = Grip.frame(Vector3(0.62, 1.21, 0.08), Vector3.UP)
		lift = smoothstep(release, 0.45, human.stow)
		slide = smoothstep(0.45, 0.60, human.stow)
		back.origin.x = 0.39
	else:
		# Roll the crossguard away from the elbow and swing the long
		# pommel outside the breastplate before reaching over the shoulder.
		waypoint = Grip.frame(Vector3(0.62, 1.57, -0.15), Vector3(0.36, -0.20, 0.91),
				Vector3(-0.49, 0.95, 0.0))
		lift = _arc(release, 0.335, human.stow)
		slide = 1.0 - _arc(0.60, 0.335, human.stow)
	var free := Grip.frame(Vector3(-0.34, 1.04, -0.24), Vector3.FORWARD)
	human.left_target = grip.translated(-offset).interpolate_with(free, lift)
	human.main_target = grip.translated(offset).interpolate_with(waypoint, lift)
	if not axe:
		human.main_target.origin += Vector3(0.08, 0.0, -0.11) * sin(PI * lift)
	human.main_target = human.main_target.interpolate_with(back, slide)
	if not axe:
		human.main_target.origin += Vector3(0.045, 0.11, 0.035) * sin(PI * slide)


# Ease at the hand and the sling while keeping the blade moving through the turn.
static func _arc(start: float, turn: float, progress: float) -> float:
	var t := clampf(inverse_lerp(start, turn, progress), 0.0, 1.0)
	return t * t * (2.0 - t)


static func _knife(side: float, active: bool, progress: float, move: int, block: float, reverse: bool) -> Transform3D:
	var ready := Grip.frame(Vector3(0.36 * side, 1.19 - 0.16 * side, -0.39 + 0.12 * side),
			Vector3(0.32 * side, -0.36 * side, -0.87))
	if reverse:
		ready = Grip.frame(Vector3(side * 0.37, 1.22 - side * 0.17, -0.36 + side * 0.12),
				Vector3(0.61 * side, -0.76, 0.38 * side))
	# The leading edge changes hands with the grip. Keep it ahead through the entire parry.
	var angle := -1.0 if reverse else 1.0
	var guard := Grip.frame(Vector3(0.173 * side, 1.38 - angle * 0.17, -0.47 - side * angle * 0.038),
			Vector3(-0.73 * side, 0.70 * angle, -0.08))
	ready = ready.interpolate_with(guard, block)
	if reverse and side > 0.0:
		# Roll the low point away from the rising knee en route to the cross.
		ready.basis = ready.basis.rotated(Vector3.RIGHT, 0.44 * sin(PI * block))
	if active:
		return Arc.strike(ready, progress, move, false, Arc.Style.KNIFE, side)
	var tucked := Grip.frame(Vector3(side * 0.53, 1.01, 0.06), Vector3(side, -0.65, -0.19))
	return ready.interpolate_with(tucked, Arc.weight(progress))


static func travel(human, swing: float, crouch: float) -> void:
	# Hand targets live outside the torso animation. Carry their weight in
	# time with the opposite leg, keeping two-handed weapons on one axis.
	if human.main_target != Transform3D.IDENTITY:
		var step := swing * (0.55 if human.spacing > 0.0 else 1.0)
		human.main_target.origin += Vector3(0.018, 0.032, -0.066) * step
		human.main_target.basis = human.main_target.basis.rotated(Vector3.UP, 0.085 * step)
		if human.weapon_id & Gear.STAVES:
			# Keep lifting the low end after the second hand releases it.
			var lift := 1.0 - smoothstep(0.10, 0.46, human.stow)
			human.grip_slide += 0.29 * crouch * lift * (1.0 - smoothstep(-0.15, 0.43, human.grip_slide))
		if human.spacing > 0.0 or human.weapon_id == Gear.ITEMS.Greatsword:
			# The rib cage leans over the knees even while blocking. Keep
			# the whole shaft in front of it throughout the transition.
			var room := 0.14 if human.weapon_id == Gear.ITEMS.Greataxe else 0.09
			human.main_target.origin.z -= room * crouch
	if human.left_target != Transform3D.IDENTITY:
		human.left_target.origin += Vector3(0.018, -0.031, 0.053) * swing
		human.left_target.basis = human.left_target.basis.rotated(Vector3.UP, 0.065 * swing)
		# The knees come well forward when sneaking. Keep both blades on
		# the far side of the lead knee while entering and leaving a parry.
		if human.off_id == Gear.ITEMS.SecondDagger:
			human.main_target.origin.z -= 0.157 * crouch
			human.left_target.origin.z -= 0.157 * crouch
		elif human.off_id == Gear.ITEMS.Staff:
			# Short characters need to raise the staff to clear the floor.
			human.left_target.origin += Vector3(0, 0.143, -0.15) * crouch
			human.main_target.origin.z -= 0.15 * crouch
