extends SubViewport
## Both rivers share one horizontal plane and one view of the valley.

const Layout := preload("res://levels/world/valley_layout.gd")
const WATER_MASK := 1 << 1  # Layer 2, also used by waterline.gdshaderinc.
const REFLECTION_END := 146.0
const BANK_MARGIN := 13.0 + Layout.RIVER_HALF_WIDTH

@onready var source: Viewport = get_parent().get_viewport()
@onready var mirror: Camera3D = $Camera3D


func _ready() -> void:
	# The mirror must never sample its own render target.
	mirror.cull_mask &= ~WATER_MASK
	source.size_changed.connect(_resize)
	_resize()


func _resize() -> void:
	var visible_size := source.get_visible_rect().size
	if visible_size.y > 0:
		size = Vector2i(visible_size * minf(0.5, 720.0 / visible_size.y))


func _process(_delta: float) -> void:
	var camera := source.get_camera_3d()
	if not camera:
		return
	var view := camera.get_camera_transform()
	# Frustum culling alone draws a second forest even when a distant
	# ribbon of water is hidden behind its banks. Include every bend and
	# wake the mirror before the shader starts sampling the local view.
	var nearest := INF
	for crossing: Vector2 in get_parent().plan.crossings:
		nearest = minf(nearest, absf(view.origin.z - crossing.y))
	var limit := REFLECTION_END + BANK_MARGIN
	if nearest < limit and render_target_update_mode == UPDATE_DISABLED:
		render_target_update_mode = UPDATE_WHEN_VISIBLE
	elif nearest > limit + 8.0 and render_target_update_mode != UPDATE_DISABLED:
		render_target_update_mode = UPDATE_DISABLED
	view.origin.y = 2.0 * Layout.WATER_LEVEL - view.origin.y
	# Reflect in world space, then flip local Y to keep a right-handed camera.
	# The water shader undoes the local flip when reading the texture.
	view.basis = Basis.FLIP_Y * view.basis * Basis.FLIP_Y
	mirror.global_transform = view
	mirror.fov = camera.fov
