extends RefCounted

const Blade := preload("res://player/one_handed_blade.gd")
const Arc := preload("res://player/weapon_arc.gd")
const Grip := preload("res://player/grip_solver.gd")
const Gear := preload("res://inventory/gear.gd")


static func prepare(human, block: float, progress: float, move: int, left: bool) -> void:
	human.main_target = Transform3D.IDENTITY
	human.left_target = Transform3D.IDENTITY
	human.spacing = 0.0
	if not human.weapon_id or human.stow >= 1.0:
		return
	match human.weapon_id:
		Gear.ITEMS.Axe:
			var axe := Grip.frame(Vector3(0.39, 1.18, -0.41), Vector3(0.29, 0.88, -0.41), Vector3.FORWARD)
			human.main_target = Arc.strike(axe, progress, move)
		Gear.ITEMS.Greatsword:
			human.spacing = 0.21
			var sword := Grip.frame(Vector3(0.20, 1.11, -0.38), Vector3(0.97, 0.27, -0.16), Vector3.FORWARD)
			var guard := Grip.frame(Vector3(-0.15, 1.26, -0.45), Vector3(0.82, 0.58, -0.12))
			human.main_target = Arc.strike(sword.interpolate_with(guard, block), progress, move, true)
			if human.stow > 0.0:
				_sheathe_heavy(human)
		Gear.ITEMS.Greataxe:
			human.spacing = 0.38
			var axe := Grip.frame(Vector3(0.03, 1.12, -0.4), Vector3(0.84, 0.57, -0.36), Vector3(-0.4, 0.7, -0.6))
			var guard := Grip.frame(Vector3(0.0, 1.52, -0.48), Vector3(1, 0.22, 0), Vector3.FORWARD)
			human.main_target = Arc.strike(axe.interpolate_with(guard, block), progress, move, true)
			if human.cloak and human.stow > 0.0:
				_sheathe_heavy(human)
		Gear.ITEMS.Staff:
			human.spacing = 0.30
			var staff := Grip.frame(Vector3(0, 1.16, -0.44), Vector3(0.78, 0.68, -0.24), Vector3.FORWARD)
			var guard := Grip.frame(Vector3(0, 1.46, -0.48), Vector3(1, 0.12, 0), Vector3.FORWARD)
			human.main_target = Arc.staff_swing(staff.interpolate_with(guard, block), progress, move)
	match human.off_id:
		Gear.ITEMS.Shield:
			var point := Vector3(-0.43, 1.12, -0.32).lerp(Vector3(-0.12, 1.33, -0.47), block)
			# Turn the rim away before the backswing. Open the guard again after the cut.
			var tuck := smoothstep(0.0, 0.15, progress) * (1.0 - smoothstep(0.76, 0.92, progress))
			if human.weapon_id == Gear.ITEMS.Mace:
				point.x += 0.085 * (1.0 - block)
				point.z -= 0.075 * (1.0 - block)
			var yaw := lerpf(lerpf(0.53, 0.06, block), 1.48, tuck)
			var tucked := Vector3(-0.54, 1.02, 0.10)
			if human.weapon_id == Gear.ITEMS.Mace:
				tucked = Vector3(-0.45, 1.01, 0.36)
			point = point.lerp(tucked, tuck)
			human.left_target = Transform3D(Basis(Vector3.UP, yaw), point)
		Gear.ITEMS.SecondDagger:
			human.left_target = _knife(-1.0, left, progress, move, block, human.reverse_grip)
			if move <= Blade.Move.STAB or progress >= Blade.READY:
				human.main_target = _knife(1.0, not left, progress, move, block, human.reverse_grip)
		Gear.ITEMS.Staff:
			var blade := Grip.frame(Vector3(0.39, 1.08, -0.39), Vector3(0.37, 0.34, -0.86))
			var guard := Grip.frame(Vector3(0.34, 1.28, -0.46), Vector3(0.2, 0.97, -0.1))
			blade = blade.interpolate_with(guard, block)
			var power := Arc.weight(progress)
			if left:
				var clear := Grip.frame(Vector3(0.51, 1.09, 0.06), Vector3(0.65, 0.53, -0.22))
				human.main_target = blade.interpolate_with(clear, power)
				human.left_target = Arc.staff(progress, move, block, -1.0)
			else:
				human.main_target = Arc.strike(blade, progress, move)
				var staff := Arc.staff(1.0, move, 0.0, -1.0)
				var clear := Grip.frame(Vector3(-0.55, 1.09, 0.16), Vector3(-0.28, 1.0, 0.15))
				human.left_target = staff.interpolate_with(clear, power)


static func _sheathe_heavy(human) -> void:
	# Release the off hand. Lift the sword over the shoulder or take the axe around the side.
	var axe: bool = human.weapon_id == Gear.ITEMS.Greataxe
	if not axe:
		human.main_target.origin += Vector3(0.09, 0.47, 0.08) * smoothstep(0.0, 0.36, human.stow)
	if human.stow <= 0.18:
		return
	var grip: Transform3D = human.main_target
	var offset: Vector3 = grip.basis.y * 0.5 * human.spacing / human.scale
	human.spacing = 0.0
	var waypoint := Grip.frame(Vector3(0.53, 1.64, 0.03), Vector3(0.75, -0.33, 0.65), Vector3.UP)
	if axe:
		waypoint = Grip.frame(Vector3(0.62, 1.21, 0.08), Vector3.UP)
	var free := Grip.frame(Vector3(-0.34, 1.04, -0.24), Vector3.FORWARD)
	var lift := smoothstep(0.18, 0.45, human.stow)
	human.left_target = grip.translated(-offset).interpolate_with(free, lift)
	human.main_target = grip.translated(offset).interpolate_with(waypoint, lift)
	var back: Transform3D = human.carrier.global_transform
	back.origin = human.skeleton.to_local(back.origin)
	back.basis = human.skeleton.global_basis.orthonormalized().inverse() * back.basis
	if axe:
		back.origin.x = 0.39
	human.main_target = human.main_target.interpolate_with(back, smoothstep(0.45, 0.60, human.stow))


static func _knife(side: float, active: bool, progress: float, move: int, block: float, reverse: bool) -> Transform3D:
	var ready := Grip.frame(Vector3(0.35 * side, 1.11 - 0.09 * side, -0.39),
			Vector3(0.32 * side, -0.36 * side, -0.87))
	if reverse:
		ready = Grip.frame(Vector3(side * 0.38, 1.18 - side * 0.10, -0.34), Vector3(0.42 * side, -0.86, 0.41))
	# Offset one blade towards the opponent so the edges cross without overlapping.
	var angle := -1.0 if reverse else 1.0
	var guard := Grip.frame(Vector3(0.173 * side, 1.38 - angle * 0.17, -0.47 - side * 0.034),
			Vector3(-0.73 * side, 0.70 * angle, -0.08))
	ready = ready.interpolate_with(guard, block)
	if active:
		return Arc.strike(ready, progress, move, false, side)
	var tucked := Grip.frame(Vector3(side * 0.53, 1.01, 0.06), Vector3(side, -0.65, -0.19))
	return ready.interpolate_with(tucked, Arc.weight(progress))
