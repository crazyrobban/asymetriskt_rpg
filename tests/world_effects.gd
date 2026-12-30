extends SceneTree
## Use a real renderer. A fixed target makes sharpening and light spill measurable
## independently of the character's breathing, weather and the monitor's gamma.

var prefs: Node
var reference := PackedByteArray()
var failed := false


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Run tests/world_effects.gd with a display")
		quit(1)
		return
	var saves := DirAccess.create_temp("world-effects")
	prefs = root.get_node("Preferences")
	prefs.path = saves.get_current_dir().path_join("settings.cfg")
	prefs.load_settings()
	await check_low_steps()
	root.borderless = true
	if "--full-hd" in OS.get_cmdline_user_args():
		prefs.set_display("Windowed", Vector2i(1920, 1080))
	change_scene_to_file("res://levels/test_level.tscn")
	await scene_changed
	for i in 12:
		await process_frame
	current_scene.process_mode = Node.PROCESS_MODE_DISABLED
	add_target(root.get_camera_3d())
	# Keep the real HUD opaque for a byte-for-byte comparison.
	var backing := ColorRect.new()
	backing.color = Color("334455")
	backing.z_index = -1
	backing.position = Vector2(0, 500)
	backing.size = Vector2(1280, 220)
	current_scene.add_child(backing)
	await compare("Off")
	if prefs.supports_fsr():
		for preset in ["Quality", "Balanced", "Performance"]:
			await compare(preset)
	if not failed:
		print("PASS: sharpening response, bloom spill and unchanged HUD")
	quit(1 if failed else 0)


func check_low_steps() -> void:
	# Check actual preview pixels. On an 8-bit target a nonzero uniform can
	# still produce exactly the same image as bypassing the sharpening pass.
	var preview := preload("res://menu/settings/effects_preview.tscn").instantiate() as SubViewport
	root.add_child(preview)
	var previous := PackedByteArray()
	for strength in [0, 1, 2]:
		preview.get_node("WorldEnvironment").configure(strength, false)
		preview.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		var pixels := preview.get_texture().get_image().get_data()
		check(previous != pixels, "Preview lost sharpening step %d" % strength)
		previous = pixels
	preview.queue_free()


func add_target(camera: Camera3D) -> void:
	# Fine gray bars on the left, a single HDR light on the right.
	var card := Image.create_empty(256, 144, false, Image.FORMAT_RGB8)
	card.fill(Color.BLACK)
	for x in range(8, 120, 2):
		card.fill_rect(Rect2i(x, 24, 1, 60), Color("252525"))
		card.fill_rect(Rect2i(x + 1, 24, 1, 60), Color("303030"))
	card.fill_rect(Rect2i(184, 48, 16, 16), Color("ff913b"))
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color.BLACK
	mat.emission_enabled = true
	mat.emission_texture = ImageTexture.create_from_image(card)
	mat.emission_energy_multiplier = 4.0
	mat.disable_fog = true
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	var quad := QuadMesh.new()
	quad.size = Vector2(16.0 / 9.0, 1) * tan(deg_to_rad(camera.fov) * 0.5)
	quad.material = mat
	var target := MeshInstance3D.new()
	target.position.z = -0.5
	target.mesh = quad
	camera.add_child(target)


func compare(preset: String) -> void:
	var base := await sample(preset, 0, false)
	var mid := await sample(preset, 50, false)
	var high := await sample(preset, 100, false)
	var glow := await sample(preset, 0, true)
	var both := await sample(preset, 100, true)
	print("%s %s: detail %.2f / %.2f / %.2f, halo %.3f to %.3f" % [
			RenderingServer.get_current_rendering_method(), preset, base.x, mid.x, high.x, base.y, glow.y])
	check(base.x > 0 and mid.x > base.x and high.x > mid.x, "Sharpening lost contrast steps")
	check(glow.y > base.y + 0.015 and both.y > high.y + 0.015, "Missing light outside the emitter")
	check(both.x > glow.x, "Bloom disabled sharpening")


func sample(preset: String, strength: int, bloom: bool) -> Vector2:
	var draft: Dictionary = prefs.values.duplicate()
	draft.fsr = preset
	draft.sharpening = strength
	draft.bloom = bloom
	check(prefs.save_settings(draft) == OK, "Could not apply effects")
	for i in 24:
		await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var size := image.get_size()
	var top := roundi(size.y * 0.72)
	var hud := image.get_region(Rect2i(0, top, size.x, size.y - top)).get_data()
	if reference.is_empty():
		var red := image.get_pixel(roundi(200.0 * size.x / 1280.0), roundi(596.0 * size.y / 720.0))
		check(red.r > red.b + 0.2, "Health meter missing")
		reference = hud
	else:
		check(reference == hud, "Effects changed HUD pixels")
	var detail := 0.0
	var y := roundi(size.y * 0.4)
	for x in range(roundi(size.x * 0.1), roundi(size.x * 0.4)):
		detail += absf(image.get_pixel(x, y).r - image.get_pixel(x - 1, y).r)
	# Sample the dark background just above the bright rectangle.
	var halo := image.get_pixel(roundi(size.x * 0.75), roundi(size.y / 3.0) - 6).r
	return Vector2(detail, halo)
