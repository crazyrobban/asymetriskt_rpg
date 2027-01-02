extends RefCounted
## The two staves share their wooden haft, grip and sling. Surface overrides
## keep the blue crystal intact on other characters and in the inventory.

const COST := 15
const DAMAGE := 24
const SPEED := 25.0
const RANGE := 32.0
const TIP := Vector3.UP * 1.08
static var _ember: ShaderMaterial
static var _ruby: ShaderMaterial


static func create() -> Node3D:
	var staff := preload("res://assets/weapons/staff.glb").instantiate()
	var mesh := staff.get_node("staff") as MeshInstance3D
	if not _ember:
		_ember = ShaderMaterial.new()
		_ember.shader = preload("res://spells/ember_crystal.gdshader")
		_ruby = _ember.duplicate()
		_ruby.set_shader_parameter("facet", 0.63)
	for i in mesh.mesh.get_surface_count():
		match mesh.mesh.surface_get_material(i).resource_name:
			"Glass": mesh.set_surface_override_material(i, _ember)
			"GlassDark": mesh.set_surface_override_material(i, _ruby)
	return staff
