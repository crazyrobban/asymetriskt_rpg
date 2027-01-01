@tool
extends RefCounted
## Each hand owns its material override. All wearers share the same three
## immutable finishes and the original grip, mesh and blood overlay.

const Cloth := preload("res://inventory/tailoring.gd")
static var _finishes: Dictionary[int, ShaderMaterial] = {}


static func material(grade: int) -> ShaderMaterial:
	if not _finishes.has(grade):
		var finish := ShaderMaterial.new()
		finish.shader = preload("res://player/weapon_finish.gdshader")
		finish.set_shader_parameter("wear_grade", grade)
		finish.set_shader_parameter("patina", preload("res://player/armor/patina.png"))
		finish.set_shader_parameter("relief", preload("res://player/skin/relief.png"))
		_finishes[grade] = finish
	return _finishes[grade]


static func apply(art: Node3D, grade: int) -> void:
	var piece := art.get_child(0) as MeshInstance3D
	piece.material_override = material(grade)
	piece.set_blend_shape_value(0, 1.0 if grade == Cloth.DAMAGED else (.14 if grade == Cloth.NORMAL else 0.0))
