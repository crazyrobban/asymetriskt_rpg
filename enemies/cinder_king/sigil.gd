extends MeshInstance3D
## Ground warnings are authored in metres, in the same frame as the hit test.
## Local +X is across the attack, local -Z is the direction of travel.

enum Form { ARC, FISSURE, SEAL }

const RUNE := preload("res://enemies/cinder_king/sigil.gdshader")
const LEAD_SLOPE := 0.176327 # tan(10°), where the descending edge enters reach

var _ink := ShaderMaterial.new()


func _init(form: Form, radius: float, distance := 0.0) -> void:
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var floor_mark := PlaneMesh.new()
	if form == Form.FISSURE:
		floor_mark.size = Vector2(2.0 * radius + 0.5, distance + 0.5)
		floor_mark.center_offset.z = -distance * 0.5
	elif form == Form.ARC:
		floor_mark.size = Vector2(2.0 * radius + 0.5, radius + 0.5)
		floor_mark.center_offset.z = -radius * 0.5
	else:
		floor_mark.size = Vector2.ONE * (radius * 2.0 + 0.5)
	mesh = floor_mark
	_ink.shader = RUNE
	_ink.set_shader_parameter(&"form", form)
	_ink.set_shader_parameter(&"radius", radius)
	_ink.set_shader_parameter(&"lead_slope", LEAD_SLOPE)
	_ink.set_shader_parameter(&"distance_limit", distance)
	material_override = _ink


func pin(where: Transform3D, floor_circle := Vector3.ZERO) -> void:
	_ink.set_shader_parameter(&"floor_circle", floor_circle)
	global_transform = where
	global_position.y += 0.035


func advance(progress: float, release := 0.0) -> void:
	_ink.set_shader_parameter(&"progress", clampf(progress, 0.0, 1.0))
	_ink.set_shader_parameter(&"release", clampf(release, 0.0, 1.0))
