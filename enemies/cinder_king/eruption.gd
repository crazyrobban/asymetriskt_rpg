extends Node3D
## Cosmetic only. Damage is resolved on the boss's physics clock, never by
## a particle, lifetime timer or a lingering area after an encounter ends.

enum Form { COLUMN, RING, COAL }
const EMBER := preload("res://enemies/cinder_king/ember.gdshader")
const NOISE := preload("res://levels/world/weathering.tres")
static var _column: CylinderMesh
static var _ring: PlaneMesh
static var _core: SphereMesh
static var _shard: CylinderMesh
static var _spark: SphereMesh

var _fire: ShaderMaterial
var _halo: ShaderMaterial
var _time := 0.0
var _duration := 0.8
var _teeth: Array[MeshInstance3D] = []


static func prepare() -> void:
	if _column:
		return
	_column = CylinderMesh.new()
	_column.top_radius = 1.0
	_column.bottom_radius = 1.0
	_column.height = 1.0
	_column.radial_segments = 24
	_column.rings = 5
	_column.cap_top = false
	_column.cap_bottom = false
	_ring = PlaneMesh.new()
	_core = SphereMesh.new()
	_core.radial_segments = 16
	_core.rings = 8
	_shard = CylinderMesh.new()
	_shard.top_radius = 0.012
	_shard.bottom_radius = 0.20
	_shard.radial_segments = 5
	_shard.rings = 1
	_shard.height = 1.0
	var obsidian := StandardMaterial3D.new()
	obsidian.albedo_color = Color("261c27")
	obsidian.roughness = 0.44
	obsidian.metallic = 0.56
	_shard.material = obsidian
	_spark = fleck(0.015, 0.105, Color(2.2, 0.55, 0.07))


static func fleck(radius: float, length: float, tint: Color) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radial_segments = 4
	mesh.rings = 1
	mesh.radius = radius
	mesh.height = length
	var heat := StandardMaterial3D.new()
	heat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	heat.albedo_color = tint
	# Don't let a particle crossing the near plane cover a whole face.
	heat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
	heat.distance_fade_min_distance = 0.85
	heat.distance_fade_max_distance = 2.45
	mesh.material = heat
	return mesh


static func flame(parent: Node3D, form: Form, size: Vector3) -> MeshInstance3D:
	prepare()
	var part := MeshInstance3D.new()
	part.mesh = [_column, _ring, _core][form]
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.extra_cull_margin = 1.5
	var ink := ShaderMaterial.new()
	ink.shader = EMBER
	ink.set_shader_parameter(&"clouds", NOISE)
	ink.set_shader_parameter(&"shape", form)
	part.material_override = ink
	part.scale = size
	parent.add_child(part)
	return part


static func sparks(count: int, speed: float, lift: float) -> CPUParticles3D:
	prepare()
	var burst := CPUParticles3D.new()
	burst.mesh = _spark
	burst.amount = count
	burst.one_shot = true
	burst.explosiveness = 0.94
	burst.particle_flag_align_y = true
	burst.direction = Vector3.UP
	burst.spread = 69.0
	burst.lifetime = 0.64
	burst.gravity = Vector3.UP * lift
	burst.initial_velocity_min = speed * 0.32
	burst.initial_velocity_max = speed
	burst.scale_amount_min = 0.27
	burst.scale_amount_max = 1.2
	burst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	burst.finished.connect(burst.queue_free)
	return burst


func _init(radius: float, height: float, shards := false) -> void:
	top_level = true
	var width := radius * (0.63 if shards else 0.78)
	var column := flame(self, Form.COLUMN, Vector3(width, height, width))
	var ring := flame(self, Form.RING, Vector3.ONE * (radius * (0.76 if shards else 1.2)))
	ring.position.y = 0.047
	_fire = column.material_override
	_halo = ring.material_override
	add_child(sparks(15 if shards else 36, height * 2.65, -12.0))
	if shards:
		_duration = 1.2
		for i in 3:
			var tooth := MeshInstance3D.new()
			tooth.mesh = _shard
			tooth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var side := float(i - 1)
			tooth.rotation = Vector3(0.24 * sin(1.9 * i), 0.0, -side * 0.43)
			tooth.position.x = side * radius * 0.31
			tooth.position.z = sin(i * 5.0) * 0.26
			tooth.scale.y = height * (0.74 - 0.25 * absf(side))
			_teeth.append(tooth)
			add_child(tooth)


func _ready() -> void:
	_fire.set_shader_parameter(&"seed", global_position.x * 0.21 + global_position.z * 0.83)
	_physics_process(0.0)


func _physics_process(delta: float) -> void:
	_time += delta
	var t := minf(1.0, _time / _duration)
	_fire.set_shader_parameter(&"age", t)
	_halo.set_shader_parameter(&"age", minf(1.0, t * 1.75))
	for shard in _teeth:
		var lift := smoothstep(0.0, 0.15, t) - smoothstep(0.28, 0.86, t)
		shard.position.y = (lift - 0.59) * shard.scale.y
	if t >= 1.0:
		queue_free()
