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


## One small emitter per exposed staff. Droplets boil off in the air
## where they landed, even when the wielder swings the staff away.
class Steam extends CPUParticles3D:
	var _rng := RandomNumberGenerator.new()
	var _remaining := 0.0

	func _init() -> void:
		name = "Steam"
		_remaining = _rng.randf_range(0.28, 1.45)
		position = TIP - Vector3.UP * 0.046
		local_coords = false
		emitting = false
		one_shot = true
		amount = 7
		lifetime = 0.69
		explosiveness = 0.86
		randomness = 0.35
		emission_shape = EMISSION_SHAPE_SPHERE
		emission_sphere_radius = 0.032
		# Gravity here is buoyancy in world space, independent of grip.
		direction = Vector3.UP
		spread = 66.0
		initial_velocity_min = 0.08
		initial_velocity_max = 0.22
		gravity = Vector3(0.17, 1.06, 0.04)
		scale_amount_min = 0.092
		scale_amount_max = 0.163
		color_ramp = Gradient.new()
		color_ramp.offsets = PackedFloat32Array([0.0, 0.16, 0.52, 1.0])
		color_ramp.colors = PackedColorArray([Color("ffe1ad00"), Color("fff3dcac"),
				Color("dae9fb70"), Color("d1e5ff00")])
		var puff := QuadMesh.new()
		var mist := ShaderMaterial.new()
		mist.shader = preload("res://loot/smoke.gdshader")
		mist.set_shader_parameter(&"clouds", preload("res://levels/world/weathering.tres"))
		puff.material = mist
		mesh = puff
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		visibility_range_end = 27.0

	func advance(strength: float, delta: float) -> void:
		_remaining -= strength * delta
		if _remaining <= 0.0:
			_remaining = _rng.randf_range(1.45, 4.2)
			restart()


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
