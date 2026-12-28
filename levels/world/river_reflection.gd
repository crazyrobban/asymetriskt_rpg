extends SubViewport
## Both rivers share one horizontal plane and one view of the valley.

const Layout := preload("res://levels/world/valley_layout.gd")
const WATER_MASK := 1 << 1  # Layer 2, also used by waterline.gdshaderinc.

# Fine blades, gravel and flowers occupy a fraction of a pixel in the river.
const DETAIL_MASK := 1 << 2
const DISTANCE := 112.0
var bounds: Array[AABB] = []

@onready var source: Viewport = get_parent().get_viewport()
@onready var mirror: Camera3D = $Camera3D


func _ready() -> void:
	# The mirror must never sample its own render target.
	mirror.cull_mask &= ~(WATER_MASK | DETAIL_MASK)
	mirror.far = 245.0
	mesh_lod_threshold = 3.0
	source.size_changed.connect(_resize)
	_resize()


func include_river(stream: MeshInstance3D) -> void:
	# Use the full winding strip, including places far from the bridge.
	bounds.append((stream.global_transform * stream.get_aabb()).grow(DISTANCE + 4.0))
	stream.material_override.set_shader_parameter("reflection", get_texture())
	stream.material_override.set_shader_parameter("reflection_range", DISTANCE)


func _resize() -> void:
	var visible_size := source.get_visible_rect().size
	if visible_size.y > 0:
		size = Vector2i(visible_size * minf(0.5, 720.0 / visible_size.y))


func _process(_delta: float) -> void:
	var camera := source.get_camera_3d()
	if not camera:
		return
	var view := camera.get_camera_transform()
	# UPDATE_WHEN_VISIBLE alone also renders distant rivers behind mountains.
	var near_water := false
	for region in bounds:
		if region.has_point(view.origin):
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
