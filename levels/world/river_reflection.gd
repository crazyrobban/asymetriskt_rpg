extends SubViewport
## Both rivers share one horizontal plane and one view of the valley.

const Layout := preload("res://levels/world/valley_layout.gd")
const WATER_MASK := 1 << 1  # Layer 2, also used by waterline.gdshaderinc.

# Fine blades, gravel and flowers occupy a fraction of a pixel in the river.
const DETAIL_MASK := 1 << 2
const DISTANCE := 112.0
const Spray := preload("res://levels/world/splash.tscn")
const MAX_RINGS := 4
const LIFETIME := 1.38

var extent := 0.0
var bounds: Array[AABB] = []
var _surface: ShaderMaterial
var _rings := PackedVector4Array()
var _sprays: Array[CPUParticles3D] = []
var _next_ring := 0
var _remaining := 0.0

@onready var source: Viewport = get_parent().get_viewport()
@onready var mirror: Camera3D = $Camera3D


func _ready() -> void:
	# The mirror must never sample its own render target.
	mirror.cull_mask &= ~(WATER_MASK | DETAIL_MASK)
	mirror.far = 245.0
	mesh_lod_threshold = 3.0
	source.size_changed.connect(_resize)
	_resize()


func reset_rivers() -> void:
	bounds.clear()
	extent = 0.0
	_surface = null
	for spray in _sprays:
		spray.emitting = false
	_rings.resize(MAX_RINGS)
	_rings.fill(Vector4.ZERO)
	_next_ring = 0
	_remaining = 0.0


func include_river(stream: MeshInstance3D) -> void:
	# All streams lie on one plane. Share their view, material and wake
	# buffer so a step costs one uniform update regardless of river count.
	var region := (stream.global_transform * stream.get_aabb()).grow(DISTANCE + 4.0)
	extent = stream.get_aabb().end.x
	bounds.append(region)
	stream.tree_exiting.connect(_remove_river.bind(region), CONNECT_ONE_SHOT)
	if not _surface:
		_surface = stream.material_override
		# Either bank may leave first. Keep a single spray pool with the
		# world, independent of which section registered the first river.
		if _sprays.is_empty():
			for i in 2:
				var burst := Spray.instantiate() as CPUParticles3D
				get_parent().add_child(burst, true)
				_sprays.append(burst)
		_surface.set_shader_parameter("reflection", get_texture())
		_surface.set_shader_parameter("reflection_range", DISTANCE)
		_surface.set_shader_parameter("current", preload("res://levels/world/weathering.tres"))
		_surface.set_shader_parameter("rings", _rings)
	stream.material_override = _surface


func _remove_river(region: AABB) -> void:
	bounds.erase(region)
	if bounds.is_empty():
		reset_rivers()


func splash(point: Vector3) -> void:
	if not _surface:
		return
	var spray := _sprays[_next_ring % _sprays.size()]
	spray.global_position = Vector3(point.x, Layout.WATER_LEVEL, point.z)
	spray.restart()
	_rings[_next_ring] = Vector4(point.x, point.z, 0.0, 1.0)
	_next_ring = (_next_ring + 1) % MAX_RINGS
	_remaining = 1.0


func _advance_rings(delta: float) -> void:
	if _remaining <= 0.0:
		return
	# Use game time for both regular play and fixed-timestep tests.
	var advance := delta / LIFETIME
	_remaining -= advance
	for i in MAX_RINGS:
		if _rings[i].w > 0.0:
			_rings[i].z += advance
			if _rings[i].z >= 1.0 or _remaining <= 0.0:
				_rings[i] = Vector4.ZERO
	_surface.set_shader_parameter("rings", _rings)


func _resize() -> void:
	var visible_size := source.get_visible_rect().size
	if visible_size.y > 0:
		size = Vector2i(visible_size * minf(0.5, 720.0 / visible_size.y))


func _process(delta: float) -> void:
	_advance_rings(delta)
	var camera := source.get_camera_3d()
	if not camera:
		return
	var view := camera.get_camera_transform()
	# UPDATE_WHEN_VISIBLE alone also renders distant rivers behind mountains.
	var near_water := false
	var margin := 8.0 if render_target_update_mode != UPDATE_DISABLED else 0.0
	for region in bounds:
		if region.grow(margin).has_point(view.origin):
			near_water = true
			break
	var desired := SubViewport.UPDATE_WHEN_VISIBLE if near_water else SubViewport.UPDATE_DISABLED
	if render_target_update_mode != desired:
		render_target_update_mode = desired
	view.origin.y = 2.0 * Layout.WATER_LEVEL - view.origin.y
	# Reflect in world space, then flip local Y to keep a right-handed camera.
	# The water shader undoes the local flip when reading the texture.
	view.basis = Basis.FLIP_Y * view.basis * Basis.FLIP_Y
	mirror.global_transform = view
	mirror.fov = camera.fov
