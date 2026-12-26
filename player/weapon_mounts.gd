extends RefCounted

const Grip := preload("res://player/grip_solver.gd")
const Gear := preload("res://inventory/gear.gd")


static func prepare(human, block: float) -> void:
	human.main_target = Transform3D.IDENTITY
	human.left_target = Transform3D.IDENTITY
	human.spacing = 0.0
	if not human.drawn_id:
		return
	match human.weapon_id:
		Gear.ITEMS.Greatsword:
			human.spacing = 0.21
			human.main_target = Grip.frame(Vector3(0.04, 1.14, -0.41), Vector3(0.38, 0.64, -0.73))
		Gear.ITEMS.Greataxe:
			human.spacing = 0.38
			human.main_target = Grip.frame(Vector3(0.03, 1.12, -0.4), Vector3(0.84, 0.57, -0.36), Vector3(-0.4, 0.7, -0.6))
		Gear.ITEMS.Staff:
			human.main_target = Grip.frame(Vector3(0.43, 1.14, -0.30), Vector3.UP)
	match human.off_id:
		Gear.ITEMS.Shield:
			var point := Vector3(-0.43, 1.12, -0.32).lerp(Vector3(-0.12, 1.33, -0.47), block)
			human.left_target = Transform3D(Basis(Vector3.UP, lerpf(0.53, 0.06, block)), point)
		Gear.ITEMS.SecondDagger:
			human.left_target = Grip.frame(Vector3(-0.38, 1.23, -0.39), Vector3(-0.38, 0.26, -0.87))
		Gear.ITEMS.Staff:
			human.left_target = Grip.frame(Vector3(-0.45, 1.12, -0.33), Vector3.UP)
