extends RefCounted


# Fixed lanterns stay steady. An exposed flame casts a slow, uneven
# flicker on nearby hands and stonework, offset for each fire.
class Firelight extends OmniLight3D:
	var _phase: float
	var _elapsed := 0.0
	var energy := 0.0 # Sanctuary fires share the district clock. Others advance independently.

	func _ready() -> void:
		set_process(energy > 0.0)
		_phase = fposmod(global_position.dot(Vector3(0.31, 0.79, 0.43)), TAU)

	func _process(delta: float) -> void:
		if is_visible_in_tree():
			_elapsed += delta
			advance(_elapsed)

	func advance(now: float) -> void:
		var t := now + _phase
		var sway := sin(4.5*t + 1.7*sin(1.81*t))
		light_energy = (energy if energy > 0.0 else 2.75) * (1.0 + 0.10*sway + 0.061*sin(t*11.87) + 0.029*sin(t*21.31))


static func flame(parent: Node3D, p: Vector3, size: float, reach := 0.0,
		energy := 0.0, carried := false) -> Firelight:
	var tongues := MultiMesh.new()
	tongues.transform_format = MultiMesh.TRANSFORM_3D
	tongues.use_custom_data = true
	var sprite := QuadMesh.new()
	var heat := ShaderMaterial.new()
	heat.shader = preload("res://assets/havens/coals.gdshader")
	heat.set_shader_parameter("clouds", preload("res://levels/world/weathering.tres"))
	heat.set_shader_parameter("carried", carried)
	sprite.material = heat
	tongues.mesh = sprite
	tongues.instance_count = 34
	for i in tongues.instance_count:
		var ember := i >= 11
		# Keep the wick inside the 76 mm torch rim at every angle.
		var radius_scale := 0.085 if carried else 0.39
		var distance := radius_scale * sqrt(fposmod(i*0.68, 1.0))
		var source := Vector3.RIGHT.rotated(Vector3.UP, i*2.39)*distance
		var scale := size * (0.72 + 0.31*cos(i*71.0))
		tongues.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE*scale), source*size))
		tongues.set_instance_custom_data(i, Color(fposmod(i*0.374, 1.0), 0.53+sin(i*4.9)*0.46, float(ember), 0))
	var effect := MultiMeshInstance3D.new()
	effect.name = "Embers"
	effect.position = p
	effect.multimesh = tongues
	effect.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	effect.extra_cull_margin = size*3.1
	effect.visibility_range_end = 145.0
	parent.add_child(effect, true)
	var radius := reach if reach > 0.0 else size*4.8
	var light := Firelight.new()
	light.energy = energy
	_place(light, parent, p+Vector3.UP*size*0.55, radius, energy if energy > 0.0 else 2.75,
			Color("ffbb79" if carried else "ff883b"))
	return light


static func lamp(parent: Node3D, p: Vector3, reach: float, energy: float, dye := Color("ffc07c")) -> void:
	_place(OmniLight3D.new(), parent, p, reach, energy, dye)


static func _place(light: OmniLight3D, parent: Node3D, p: Vector3,
		reach: float, energy: float, dye: Color) -> void:
	light.name = "Firelight"
	light.position = p
	light.light_color = dye
	light.light_energy = energy
	light.omni_range = reach
	light.distance_fade_enabled = true
	light.distance_fade_begin = 36
	light.distance_fade_length = 18
	parent.add_child(light, true)


static func plume(parent: Node3D, base: Vector3, width: float, height: float, steam := false) -> void:
	var column := MultiMeshInstance3D.new()
	column.name = "Steam" if steam else "Smoke"
	column.position = base
	column.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	column.visibility_range_end = 48.0 if steam else 358.0
	column.extra_cull_margin = height + width*2.0
	var quads := MultiMesh.new()
	quads.transform_format = MultiMesh.TRANSFORM_3D
	quads.use_custom_data = true
	var sheet := QuadMesh.new()
	var cloud := ShaderMaterial.new()
	cloud.shader = preload("res://assets/havens/plume.gdshader")
	cloud.set_shader_parameter("clouds", preload("res://levels/world/weathering.tres"))
	cloud.set_shader_parameter("width", width)
	cloud.set_shader_parameter("height", height)
	cloud.set_shader_parameter("pace", clampf(1.86 / height, 0.057, 0.61))
	if steam:
		cloud.set_shader_parameter("smoke", Color(0.94, 0.89, 0.85, 0.116))
	sheet.material = cloud
	quads.mesh = sheet
	quads.instance_count = 13 if steam else 28
	for i in quads.instance_count:
		quads.set_instance_transform(i, Transform3D.IDENTITY)
		quads.set_instance_custom_data(i, Color(float(i)/quads.instance_count, fposmod(0.617*i, 1.0), 0.0, 0.0))
	column.multimesh = quads
	parent.add_child(column, true)


static func sparks(parent: Node3D, p: Vector3, dust := false) -> CPUParticles3D:
	var grit := CPUParticles3D.new()
	grit.name = "Shavings" if dust else "Sparks"
	grit.position = p
	grit.emitting = false
	grit.one_shot = true
	grit.explosiveness = 0.68 if dust else 0.94
	grit.amount = 11 if dust else 26
	grit.lifetime = 0.39 if dust else 0.32
	grit.gravity = Vector3.DOWN * 12.0
	grit.initial_velocity_min = 0.4 if dust else 1.38
	grit.initial_velocity_max = 1.34 if dust else 3.7
	grit.direction = Vector3.BACK if dust else Vector3.UP
	grit.spread = 69.0
	grit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	grit.scale_amount_min = 0.38
	grit.scale_amount_max = 1.08
	var part := BoxMesh.new()
	part.size = Vector3(0.009, 0.019, 0.009)
	var shader := StandardMaterial3D.new()
	shader.albedo_color = Color("cda264" if dust else "ffb12b")
	if not dust:
		shader.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		shader.emission_enabled = true
		shader.emission = Color("ff500d")
		shader.emission_energy_multiplier = 1.71
	part.material = shader
	grit.mesh = part
	parent.add_child(grit)
	return grit
