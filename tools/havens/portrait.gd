extends RefCounted
## Maren. High bridge, long lower face, tired cheeks and a downturned
## asymmetric mouth. The live lids, hairline and neck boundary stay intact.

const Sculpt := preload("res://tools/market/portrait.gd")
const Maren := preload("res://levels/world/north_road/havens/maren.gd")
const Appearance := preload("res://characters/appearance.gd")
const Human := preload("res://player/human.gd")


static func _bell(x: float, y: float, w: float, h: float) -> float:
	return exp(-x*x/(w*w) - y*y/(h*h))


static func _features(p: Vector2) -> Vector3:
	var x := absf(p.x)
	var y := p.y
	var cheek := _bell(x-46, y+34, 17, 15)
	var hollow := _bell(x-45, y+61, 17, 18)
	var jaw := _bell(x-44, y+86, 15, 16)
	var bridge := _bell(x, y+28, 8, 15)
	var nose := _bell(x, y+47, 14, 11)
	var frown := _bell(x-24, y+76, 11, 9.5)
	var lip := _bell(x, y+83, 14, 8)
	var chin := _bell(x, y+102, 20, 10)
	var weight := smoothstep(-125.0, -108.0, y) * (1.0 - smoothstep(58.0, 76.0, x))
	weight *= 1.0 - smoothstep(-18.0, -9.0, y)
	var width := 1.7*cheek - 1.4*hollow - 2.4*jaw
	var height := -1.35*nose - (4.9 if p.x < 0 else 3.9)*frown - 1.6*chin + 0.9*lip
	var depth := 1.9*cheek - 2.15*hollow + 2.4*bridge + 1.05*lip - 1.55*frown + 0.9*chin
	return Vector3(signf(p.x)*width, height, -depth) * weight


static func _pigment(p: Vector2) -> float:
	var tired := _bell(absf(p.x)-29, p.y+14, 16, 5)
	return 0.19*tired + 0.82*_bell(p.x-34, p.y+64, 1.9, 1.54)


static func bake(model: Node3D, root: Window) -> ArrayMesh:
	model.set_script(Human)
	root.add_child(model)
	model.call("apply", "Rogue", Appearance.normalize("Rogue", Maren.LOOK))
	return Sculpt.bake(model.get_node("Rig/Skeleton3D/Face"), "Maren", _features, _pigment)
