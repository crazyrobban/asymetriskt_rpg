extends RefCounted

const Cloth := preload("res://levels/world/north_road/banner.gdshader")
const Typeface := preload("res://assets/menu/cinzel.ttf")
const HAVEN := Color("125064")
const GLEN := Color("623c71")
const RIDGE := Color("9b3320")


static func inscription(root: Node3D, words: String, p: Vector3, width: float, height: float, yaw: float) -> Label3D:
	var label := Label3D.new()
	label.name = "Inscription"
	label.text = words
	label.font = Typeface
	label.font_size = 82
	label.outline_size = 4
	label.outline_modulate = Color("28160f")
	label.modulate = Color("ffe6aa")
	label.double_sided = false
	var extent := Typeface.get_string_size(words, HORIZONTAL_ALIGNMENT_CENTER, -1, label.font_size)
	label.pixel_size = minf(width / extent.x, height / extent.y)
	label.position = p
	label.rotation.y = yaw
	label.visibility_range_end = 70
	root.add_child(label, true)
	return label


# Anchor the full top edge to the beam. The point, seams and crest share the
# same grid, so the gold does not float away when a gust reaches a banner.
static func banner(root: Node3D, p: Vector3, size: Vector2, color: Color, yaw := 0.0) -> void:
	var grid := PlaneMesh.new()
	grid.orientation = PlaneMesh.FACE_Z
	grid.size = size
	grid.subdivide_width = 15
	grid.subdivide_depth = 8
	var material := ShaderMaterial.new()
	material.shader = Cloth
	material.set_shader_parameter("dye", color)
	grid.material = material
	var cloth := MeshInstance3D.new()
	cloth.name = "Banner"
	cloth.mesh = grid
	cloth.position = p - Vector3.UP * size.y * 0.5
	cloth.rotation.y = yaw
	cloth.extra_cull_margin = 0.5
	# Keep the fabric moving and the wall shadow stable.
	cloth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(cloth, true)


static func pennant(root: Node3D, seam: Vector3) -> void:
	var grid := PlaneMesh.new()
	grid.orientation = PlaneMesh.FACE_Z
	grid.size = Vector2(0.97, 0.54)
	grid.subdivide_width = 23
	grid.subdivide_depth = 11
	var material := ShaderMaterial.new()
	material.shader = preload("res://levels/world/north_road/cairn_flag.gdshader")
	grid.material = material
	var cloth := MeshInstance3D.new()
	cloth.name = "CairnPennant"
	cloth.mesh = grid
	cloth.position = seam + Vector3.RIGHT * grid.size.x * 0.5
	cloth.extra_cull_margin = 0.44
	root.add_child(cloth, true)
