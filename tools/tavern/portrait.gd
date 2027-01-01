extends RefCounted
## Compose the static proportions with Astrid's sculpt once, offline. Keep the
## four live morphs used by Human.blink and set_focus relative to this face.

const Human := preload("res://player/human.gd")
const Astrid := preload("res://levels/world/tavern/astrid.gd")
const Appearance := preload("res://characters/appearance.gd")


static func _bell(x: float, y: float, w: float, h: float) -> float:
	return exp(-x*x/(w*w) - y*y/(h*h))


# UV2 tracks the original face in millimetres, relative to the eye line.
# Zero displacement at the neck seam, eyelids and hairline.
static func _sculpt(p: Vector2) -> Vector3:
	var x := absf(p.x)
	var y := p.y
	var cheek := _bell(x - 44, y + 34, 20, 17)
	var lower := _bell(x - 45, y + 66, 17, 18)
	var nose := _bell(x, y + 44, 11, 9)
	var bridge := _bell(x, y + 26, 10, 11)
	var dimple := _bell(x - 31, y + 73, 4.3, 5.6)
	var smile := _bell(x - 24, y + 77, 12, 9)
	var chin := _bell(x, y + 105, 19, 9)
	var weight := smoothstep(-125.0, -107.0, y) * (1.0 - smoothstep(59.0, 76.0, x))
	weight *= 1.0 - smoothstep(-18.0, -9.0, y)
	var width := 1.2 * cheek - 1.1 * lower
	var height := 1.85 * nose + (2.1 if p.x < 0 else 0.9) * smile + cheek
	var depth := 2.3 * cheek - 0.9 * lower + 2.0 * nose - 1.8 * bridge - 1.45 * dimple + 1.3 * chin
	return Vector3(signf(p.x) * width, height, -depth) * weight


static func _pigment(p: Vector2) -> float:
	# A small beauty mark under one eye.
	return 0.92 * _bell(p.x + 43, p.y + 32, 2.05, 2.25)


static func bake(model: Node3D, root: Window) -> ArrayMesh:
	model.set_script(Human)
	root.add_child(model)
	model.call("apply", "Rogue", Appearance.normalize("Rogue", Astrid.LOOK))
	var face := model.get_node("Rig/Skeleton3D/Face") as MeshInstance3D
	return preload("res://tools/market/portrait.gd").bake(face, "Astrid", _sculpt, _pigment)
