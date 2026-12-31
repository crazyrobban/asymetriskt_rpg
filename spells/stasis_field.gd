extends MeshInstance3D
## Follow the hit capsule, including its rotation on a fallen target.

func _init(body: Transform3D, height: float, radius: float) -> void:
	name = "Stasis"
	var shell := CylinderMesh.new()
	shell.cap_top = false
	shell.cap_bottom = false
	shell.height = 1.0
	shell.top_radius = maxf(0.55, radius * 2.1)
	shell.bottom_radius = shell.top_radius
	var finish := ShaderMaterial.new()
	finish.shader = preload("res://spells/stasis.gdshader")
	shell.material = finish
	mesh = shell
	transform = body
	scale.y = height * 1.17
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
