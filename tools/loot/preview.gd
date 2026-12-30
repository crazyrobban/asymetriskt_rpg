extends SceneTree
## Capture the still life in linear HDR so the menu can use real bloom without
## loading every prop, shadow map and material when opening Effects & audio.

const STILL := preload("res://tools/loot/preview.tscn")


func _initialize() -> void:
	bake.call_deferred()


func bake() -> void:
	if RenderingServer.get_current_rendering_method() != "forward_plus":
		push_error("Use Forward+ for the HDR capture")
		quit(1)
		return
	var scene := STILL.instantiate() as SubViewport
	root.add_child(scene)
	for i in 12:
		await RenderingServer.frame_post_draw
	var hdr: Image = scene.get_texture().get_image()
	hdr.resize(1440, 900, Image.INTERPOLATE_LANCZOS)
	var image := Image.create_empty(hdr.get_width(), hdr.get_height(), false, Image.FORMAT_RGBA8)
	# Store the highlights above white in WebP's lossless alpha channel.
	for y in image.get_height():
		for x in image.get_width():
			var pixel := hdr.get_pixel(x, y)
			var gain := clampf(maxf(pixel.r, maxf(pixel.g, pixel.b)), 1.0, 8.0)
			var color := (pixel / gain).linear_to_srgb()
			color.a = 1.0 - (gain - 1.0) / 7.0
			image.set_pixel(x, y, color)
	var result := image.save_webp("res://assets/menu/effects.webp", true, 0.97)
	quit(0 if result == OK else 1)
