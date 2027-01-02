extends WorldEnvironment
## Bloom belongs to the scene lighting. Sharpen the resolved 3D frame below the HUD.

const SHARPEN := preload("res://menu/settings/sharpen.gdshader")

var _guard: CompositorEffect
var sharpen_layer: CanvasLayer
var sharpen_material: ShaderMaterial


func _ready() -> void:
	# The same candle reaches the glow pass in sRGB on OpenGL and linear light on Forward+.
	var compatibility := RenderingServer.get_current_rendering_method() == "gl_compatibility"
	environment.glow_hdr_threshold = 0.88 if compatibility else 0.7
	environment.glow_hdr_scale = 0.36
	environment.glow_hdr_luminance_cap = 3.2
	environment.glow_intensity = 0.72 if compatibility else 0.6
	# The settings preview owns its own environment and follows the unsaved draft.
	if get_viewport() == get_tree().root:
		get_node("/root/Preferences").applied.connect(_apply)
		_apply()


func _apply() -> void:
	var settings: Dictionary = get_node("/root/Preferences").values
	configure(settings.sharpening, settings.bloom)


func configure(sharpening: int, bloom: bool) -> void:
	environment.glow_enabled = bloom
	if bloom and not _guard and RenderingServer.get_current_rendering_method() == "forward_plus" \
			and RenderingServer.get_rendering_device():
		_guard = preload("res://menu/settings/bloom_guard.gd").new()
		if not compositor:
			compositor = Compositor.new()
		compositor.compositor_effects = compositor.compositor_effects + [_guard]
	if _guard:
		_guard.enabled = bloom
	if sharpening == 0:
		# An invisible layer skips the shader and Godot's screen copy.
		if sharpen_layer:
			sharpen_layer.hide()
		return
	if not sharpen_layer:
		_create_sharpening()
	sharpen_material.set_shader_parameter("amount", sharpening / 100.0)
	sharpen_layer.show()


func _create_sharpening() -> void:
	sharpen_layer = CanvasLayer.new()
	sharpen_layer.name = "Sharpening"
	sharpen_layer.layer = -1
	add_child(sharpen_layer)
	sharpen_material = ShaderMaterial.new()
	sharpen_material.shader = SHARPEN
	var quad := ColorRect.new()
	quad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quad.material = sharpen_material
	sharpen_layer.add_child(quad)
	quad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
