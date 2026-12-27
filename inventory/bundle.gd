extends Node3D
## A small, non-colliding leather pouch. The name floats above the bundle.

func _init(item: String) -> void:
	name = item
	_section(0.0, 0.17, 0.1, 0.165, "8b4e2c")
	_section(0.17, 0.23, 0.165, 0.08, "6c3921")
	_section(0.23, 0.25, 0.085, 0.085, "edbc70")
	_section(0.25, 0.305, 0.06, 0.105, "a76238")
	var label := Label3D.new()
	label.text = preload("res://inventory/gear.gd").item_name(item)
	label.position.y = 0.46
	label.font_size = 36
	label.modulate = Color("ffe4af")
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.visibility_range_end = 10
	add_child(label)


func _section(low: float, high: float, bottom: float, top: float, color: String) -> void:
	var shape := CylinderMesh.new()
	shape.radial_segments = 10
	shape.height = high - low
	shape.bottom_radius = bottom * 0.7
	shape.top_radius = top * 0.7
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(color)
	shape.material = material
	var piece := MeshInstance3D.new()
	piece.mesh = shape
	piece.position.y = (low + high) / 2.0
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(piece)
