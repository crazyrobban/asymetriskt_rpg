@tool
extends RefCounted
## Charts shared by armor sets. Only the pattern needs to know what is
## being worn. Read skin bind indices by name, never by Blender bone order.

const Tailor := preload("res://tools/armor/tailor.gd")
const VEST := Tailor.PHYSIQUE + ["Breast_Size"] + Tailor.ARMS
const GLOVES := Tailor.PHYSIQUE + Tailor.ARMS + ["Relax_Left", "Relax_Right", "Clench_Left", "Clench_Right"]
const LEGS := Tailor.PHYSIQUE + Tailor.KNEES
var shirt: MeshInstance3D
var pants: MeshInstance3D
var gloves: MeshInstance3D
var shoes: MeshInstance3D
# A chart's sample grid and bind order never change after finish().
# Patterns compose their vertices one at a time and share that grid.
var _chest: Tailor
var _waist: Tailor
var _shoulders: Dictionary[int, Tailor] = {}
var _sleeves: Dictionary[int, Tailor] = {}
var _hands: Dictionary[int, Tailor] = {}
var _legs: Dictionary[int, Tailor] = {}
var _feet: Dictionary[int, Tailor] = {}


func _init(rig: Skeleton3D) -> void:
	shirt = rig.get_node("Shirt")
	pants = rig.get_node("Pants")
	gloves = rig.get_node("Gloves")
	shoes = rig.get_node("Shoes")


func chest() -> Tailor:
	if _chest:
		return _chest
	var form := Tailor.new(shirt.skin, VEST, ["Hips", "Torso", "LeftArm", "RightArm"])
	form.measure(146, 975, 1475, 64, 37,
			func(h: float): return Vector2(0, clampf((h - 1400) * 0.1, -24, 5)))
	form.trace(pants, func(_p: Vector3, w: Vector4): return w.x + w.y > 0.38)
	form.trace(shirt, func(_p: Vector3, w: Vector4): return w.x + w.y > 0.58)
	form.finish(4)
	_chest = form
	return form


func shoulder(side: int) -> Tailor:
	if _shoulders.has(side):
		return _shoulders[side]
	var arm := "RightArm" if side > 0 else "LeftArm"
	var form := Tailor.new(shirt.skin, VEST, ["Torso", arm, "Head"], side)
	form.across_shoulder = true
	form.measure(110, -244, -86, 56, 16, func(_x): return Vector2(1390, 7))
	form.trace(shirt, func(p: Vector3, _w: Vector4): return p.x * side > 1250)
	form.finish(3)
	_shoulders[side] = form
	return form


func sleeve(side: int, upper: bool) -> Tailor:
	var index := side * (2 if upper else 1)
	if _sleeves.has(index):
		return _sleeves[index]
	var prefix := "Right" if side > 0 else "Left"
	var shapes := VEST if upper else GLOVES
	var form := Tailor.new(shirt.skin, shapes, [prefix + "Arm", prefix + "Forearm",
			prefix + "Hand", "Torso"], side)
	form.measure(68 if upper else 52, 1180 if upper else 875, 1450 if upper else 1145,
			36, 24, func(h: float):
				return Vector2(277.0 - (h - 955) * 0.145, minf(-2, (h - 1180) * 0.11)))
	var arm := func(_p: Vector3, w: Vector4): return w.x + w.y + w.z > 0.39
	form.trace(shirt, arm)
	if not upper:
		form.trace(gloves, arm)
	form.finish(2)
	_sleeves[index] = form
	return form


func hand(side: int) -> Tailor:
	if _hands.has(side):
		return _hands[side]
	var prefix := "Right" if side > 0 else "Left"
	var form := Tailor.new(shirt.skin, GLOVES, [prefix + "Hand", prefix + "Forearm"], side)
	form.measure(37, 779, 903, 36, 16, func(h: float):
		return Vector2(288, lerpf(-61, -33, smoothstep(805, 890, h))))
	form.trace(gloves, func(p: Vector3, _w: Vector4): return p.x * side > 0)
	form.finish(1)
	_hands[side] = form
	return form


func waist() -> Tailor:
	if _waist:
		return _waist
	var form := Tailor.new(shirt.skin, LEGS, ["Hips", "Torso", "LeftThigh", "RightThigh"])
	form.measure(151, 927, 1050, 60, 13, func(_h): return Vector2(0, -17))
	form.trace(shirt, func(_p: Vector3, w: Vector4): return w.x + w.y > 0.41)
	form.trace(pants, func(_p, _w): return true)
	form.finish(3)
	_waist = form
	return form


func leg(side: int, upper: bool) -> Tailor:
	var index := side * (2 if upper else 1)
	if _legs.has(index):
		return _legs[index]
	var prefix := "Right" if side > 0 else "Left"
	var bones := [prefix + "Thigh", prefix + "Shin"]
	bones += ["Hips", "Torso"] if upper else [prefix + "Foot", prefix + "Toes"]
	var form := Tailor.new(shirt.skin, LEGS if upper else Tailor.PHYSIQUE, bones, side)
	form.measure(78 if upper else 61, 425 if upper else 118, 1005 if upper else 462,
			40, 48 if upper else 35,
			func(h: float):
				var t := smoothstep(410, 720, h)
				return Vector2(111 - 12 * t, 10 + 9 * smoothstep(160, 260, h) - 41 * t + 15 * smoothstep(760, 945, h)))
	form.trace(pants, func(p: Vector3, w: Vector4):
		return p.x * side > 0.0 and (p.y > 790 or w.x + w.y > 0.48))
	if not upper:
		for surface in [0, 1, 2]:
			form.trace(shoes, func(p: Vector3, _w: Vector4): return p.x * side > 0, surface)
	form.finish(2)
	_legs[index] = form
	return form


func foot(side: int) -> Tailor:
	if _feet.has(side):
		return _feet[side]
	var prefix := "Right" if side > 0 else "Left"
	var form := Tailor.new(shirt.skin, Tailor.PHYSIQUE,
			[prefix + "Foot", prefix + "Shin", prefix + "Toes"], side)
	form.measure(83, 29, 142, 48, 34, func(h: float):
		return Vector2(112, lerpf(-68, 9, smoothstep(52, 126, h))))
	form.trace(shoes, func(p: Vector3, _w: Vector4): return p.x * side > 0)
	form.finish(1)
	_feet[side] = form
	return form
