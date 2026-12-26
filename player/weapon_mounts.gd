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
			var sword := Grip.frame(Vector3(0.04, 1.14, -0.41), Vector3(0.38, 0.64, -0.73))
			var guard := Grip.frame(Vector3(-0.15, 1.26, -0.45), Vector3(0.82, 0.58, -0.12))
			human.main_target = Arc.strike(sword.interpolate_with(guard, block), progress, move, true)
		Gear.ITEMS.Greataxe:
			human.spacing = 0.38
			var axe := Grip.frame(Vector3(0.03, 1.12, -0.4), Vector3(0.84, 0.57, -0.36), Vector3(-0.4, 0.7, -0.6))
			var guard := Grip.frame(Vector3(0.0, 1.52, -0.48), Vector3(1, 0.22, 0), Vector3.FORWARD)
			human.main_target = Arc.strike(axe.interpolate_with(guard, block), progress, move, true)
		Gear.ITEMS.Staff:
			human.main_target = Grip.frame(Vector3(0.43, 1.14, -0.30), Vector3.UP)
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
			human.left_target = _knife(-1.0, left, progress, move, block)
			if move <= Blade.Move.STAB or progress >= Blade.READY:
				human.main_target = _knife(1.0, not left, progress, move, block)
		Gear.ITEMS.Staff:
			human.left_target = Grip.frame(Vector3(-0.45, 1.12, -0.33), Vector3.UP)


static func _knife(side: float, active: bool, progress: float, move: int, block: float) -> Transform3D:
	var ready := Grip.frame(Vector3(0.35 * side, 1.11 - 0.09 * side, -0.39),
			Vector3(0.32 * side, -0.36 * side, -0.87))
	var guard := Grip.frame(Vector3(0.24 * side, 1.34, -0.41), Vector3(-0.27 * side, 0.94, -0.23))
	ready = ready.interpolate_with(guard, block)
	if active:
		return Arc.strike(ready, progress, move, false, side)
	var tucked := Grip.frame(Vector3(side * 0.53, 1.01, 0.06), Vector3(side, -0.65, -0.19))
	return ready.interpolate_with(tucked, Arc.weight(progress))
