extends Node3D
## A swept shot. The first segment starts at the caster, even when the
## animated staff tip is poking through a wall.

signal struck(point: Vector3, direction: Vector3, target: Object, plant: Dictionary)

const Staff := preload("res://spells/firebolt_staff.gd")
const BURST := 0.43
static var _particles: MultiMesh

var _ray := PhysicsRayQueryParameters3D.new()
var _direction := Vector3.ZERO
var _remaining := Staff.RANGE
var _age := 0.0
var _burst := -1.0
var _garden: Node
var _effect := MultiMeshInstance3D.new()
var _light := OmniLight3D.new()


func _ready() -> void:
	if not _particles:
		var material := ShaderMaterial.new()
		material.shader = preload("res://spells/firebolt.gdshader")
		material.set_shader_parameter("turbulence", preload("res://levels/world/weathering.tres"))
		var spark := QuadMesh.new()
		spark.material = material
		_particles = MultiMesh.new()
		_particles.transform_format = MultiMesh.TRANSFORM_3D
		_particles.use_custom_data = true
		_particles.mesh = spark
		_particles.instance_count = 45
		for i in _particles.instance_count:
			_particles.set_instance_transform(i, Transform3D.IDENTITY)
			_particles.set_instance_custom_data(i, Color(fposmod(i * 0.682, 1.0), fposmod(i * 0.317, 1.0),
					fposmod(i * 0.75488, 1.0), i / 45.0))
	_effect.multimesh = _particles
	_effect.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_effect.extra_cull_margin = 2.4
	add_child(_effect)
	_light.light_color = Color("ff893a")
	_light.light_energy = 1.8
	_light.omni_range = 2.7
	_light.light_specular = 0.45
	_light.distance_fade_enabled = true
	_light.distance_fade_begin = 18.0
	add_child(_light)
	add_to_group(&"firebolts")


func launch(body: CharacterBody3D, origin: Vector3, tip: Vector3, direction: Vector3, garden: Node) -> void:
	_direction = direction.normalized()
	_garden = garden
	_ray.hit_from_inside = true
	_ray.exclude = [body.get_rid()]
	_ray.collision_mask = 1
	_ray.from = origin
	_ray.to = tip
	global_position = tip
	look_at(tip + _direction, Vector3.RIGHT if absf(_direction.y) > 0.99 else Vector3.UP)
	# Arms can pass harmlessly through grass and wheat while winding up.
	# Solid masonry and actors still block the segment before release.
	_sweep(false)
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	_age += delta
	if _burst >= 0.0:
		_burst += delta
		if _burst >= BURST:
			queue_free()
			return
		_light.light_energy = 3.2 * (1.0 - smoothstep(0.0, 0.29, _burst))
	else:
		var step := minf(Staff.SPEED * delta, _remaining)
		_remaining -= step
		_ray.from = global_position
		_ray.to = global_position + _direction * step
		_sweep()
		if _remaining <= 0.0 and _burst < 0.0:
			# Expiry in open air does not ignite a nearby plant.
			_burst = 0.19
	_effect.set_instance_shader_parameter(&"flight", Vector2(_age, _burst))


func _sweep(released := true) -> void:
	var hit := get_world_3d().direct_space_state.intersect_ray(_ray)
	var end: Vector3 = hit.get("position", _ray.to)
	# Search only up to the nearest solid. Stems and shrubs don't have
	# physics bodies and a trunk may be part of a compound collider.
	var plant: Dictionary = _garden.trace(_ray.from, end) if released and is_instance_valid(_garden) else {}
	global_position = plant.get("contact", end)
	if hit.is_empty() and plant.is_empty():
		return
	_burst = 0.0
	_effect.set_instance_shader_parameter(&"flight", Vector2(_age, _burst))
	remove_from_group(&"firebolts")
	struck.emit(global_position, _direction, hit.get("collider") if plant.is_empty() else null, plant)
