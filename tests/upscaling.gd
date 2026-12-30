extends SceneTree
## Run under Forward+ to read the renderer's real input and output buffers.
## On Compatibility, Mobile or headless, test recovery from a saved FSR preset.

const SCALES := {"Off": 1.0, "Quality": 2.0 / 3.0, "Balanced": 10.0 / 17.0, "Performance": 0.5}
const LEVEL := "res://levels/test_level.tscn"

var prefs: Node
var failed := false
var native_msaa: Viewport.MSAA


class BufferCheck extends CompositorEffect:
	var input_size: Vector2i
	var output_size: Vector2i
	var mode: int

	func _init() -> void:
		effect_callback_type = EFFECT_CALLBACK_TYPE_POST_TRANSPARENT

	func _render_callback(_kind: int, data: RenderData) -> void:
		var buffers := data.get_render_scene_buffers() as RenderSceneBuffersRD
		if buffers:
			_record.call_deferred(buffers.get_internal_size(), buffers.get_target_size(),
					buffers.get_scaling_3d_mode())

	func _record(source: Vector2i, target: Vector2i, scaling: int) -> void:
		input_size = source
		output_size = target
		mode = scaling


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func open_settings() -> Control:
	current_scene.get_node("Actions/Settings").pressed.emit()
	return current_scene.get_node("Settings")


func run() -> void:
	var saves := DirAccess.create_temp("upscaling")
	prefs = root.get_node("Preferences")
	prefs.path = saves.get_current_dir().path_join("settings.cfg")
	prefs.load_settings()
	native_msaa = root.msaa_3d
	check(prefs.values.fsr == "Off", "Upscaling should be off by default")
	var config := ConfigFile.new()
	config.set_value("settings", "fsr", "Unknown")
	check(config.save(prefs.path) == OK, "Could not write test file")
	prefs.load_settings()
	check(prefs.values.fsr == "Off", "Invalid FSR preset survived loading")
	change_scene_to_file("res://menu/main_menu.tscn")
	await scene_changed
	var forward := DisplayServer.get_name() != "headless" \
			and RenderingServer.get_current_rendering_method() == "forward_plus"
	if forward:
		await edit()
		await compare()
	else:
		config.set_value("settings", "fsr", "Quality")
		check(config.save(prefs.path) == OK, "Could not save an unsupported preset")
		prefs.load_settings()
		var ui := open_settings()
		var field: Button = ui.form.get_node("fsr")
		check(field.disabled and field.text == "Off", "Unsupported FSR should be shown as off")
		field.stepped.emit(1)
		ui.form.get_node("Apply").pressed.emit()
		await process_frame
		prefs.load_settings()
		check(prefs.values.fsr == "Quality", "Saving on a fallback renderer lost the preferred preset")
		check(root.scaling_3d_mode == Viewport.SCALING_3D_MODE_BILINEAR and root.scaling_3d_scale == 1.0
				and root.msaa_3d == native_msaa, "Unsupported FSR must preserve normal rendering")
	if not failed:
		print("PASS: ", "FSR presets, render buffers and pixel-identical HUD" if forward else "FSR fallback")
	quit(1 if failed else 0)


func edit() -> void:
	var ui := open_settings()
	var field: Button = ui.form.get_node("fsr")
	check(not field.disabled, "Forward+ should offer FSR")
	field.stepped.emit(-1)
	check(ui.draft.fsr == "Performance", "Left from Off did not wrap to Performance")
	field.pressed.emit()
	field.pressed.emit()
	check(ui.draft.fsr == "Quality" and root.scaling_3d_scale == 1.0, "FSR applied during editing")
	ui._cancel()
	await process_frame
	check(prefs.values.fsr == "Off", "Cancel saved FSR")
	ui = open_settings()
	ui.form.get_node("fsr").pressed.emit()
	ui.form.get_node("display").pressed.emit()
	check(ui.form.get_node("resolution").disabled, "Fullscreen FSR should use desktop output")
	ui.form.get_node("Apply").pressed.emit()
	check(root.scaling_3d_mode == Viewport.SCALING_3D_MODE_BILINEAR, "Preview enabled FSR early")
	ui._cancel()
	check(ui.draft.fsr == "Quality" and not ui.form.get_node("resolution").disabled,
			"Window rollback lost FSR or locked window size")
	ui.form.get_node("Apply").pressed.emit()
	await process_frame
	prefs.load_settings()
	check(prefs.values.fsr == "Quality" and root.scaling_3d_mode == Viewport.SCALING_3D_MODE_FSR2,
			"Reload did not restore the preset")
	# A desktop-sized preview should use a single FSR ratio and fall back to
	# the chosen 3D resolution as soon as the player turns FSR off.
	var size: Vector2i = prefs.values.resolution
	prefs.set_display("Borderless fullscreen", size)
	for i in 8:
		await process_frame
	check(is_equal_approx(root.scaling_3d_scale, SCALES.Quality), "Fullscreen scaled the frame twice")
	var draft: Dictionary = prefs.values.duplicate()
	draft.fsr = "Off"
	check(prefs.save_settings(draft) == OK, "Could not disable FSR")
	var ratio := Vector2(size) / Vector2(root.size)
	check(is_equal_approx(root.scaling_3d_scale, clampf(maxf(ratio.x, ratio.y), 0.25, 2.0)),
			"Off lost the selected fullscreen resolution")
	prefs.set_display("Windowed", size)


func compare() -> void:
	if "--full-hd" in OS.get_cmdline_user_args():
		root.borderless = true
		prefs.set_display("Windowed", Vector2i(1920, 1080))
	change_scene_to_file(LEVEL)
	await scene_changed
	var camera := root.get_camera_3d()
	var buffers := BufferCheck.new()
	camera.compositor = Compositor.new()
	camera.compositor.compositor_effects = [buffers]
	for i in 12:
		await process_frame
	current_scene.process_mode = Node.PROCESS_MODE_DISABLED
	# Put a solid backing behind the real translucent HUD. Changes in the 3D
	# background can no longer affect the text, meter or icon comparison.
	var backing := ColorRect.new()
	backing.color = Color("334455")
	backing.z_index = -1
	backing.position = Vector2(0, 500)
	backing.size = Vector2(1280, 220)
	current_scene.add_child(backing)
	var reference := PackedByteArray()
	for preset in ["Off", "Quality", "Balanced", "Performance", "Off"]:
		var draft: Dictionary = prefs.values.duplicate()
		draft.fsr = preset
		check(prefs.save_settings(draft) == OK, "Could not save " + preset)
		# A fresh callback must report this preset, including after switching back to Off.
		buffers.input_size = Vector2i.ZERO
		for i in 16:
			await process_frame
		await RenderingServer.frame_post_draw
		var picture := root.get_texture().get_image()
		var size := picture.get_size()
		var expected := Vector2i(Vector2(size) * SCALES[preset])
		print("%s: %s to %s" % [preset, buffers.input_size, buffers.output_size])
		check(buffers.output_size == size and buffers.input_size == expected, "Wrong internal resolution")
		if preset != "Off":
			check(buffers.mode == RenderingServer.VIEWPORT_SCALING_3D_MODE_FSR2, "Renderer ignored FSR2")
			check(root.msaa_3d == Viewport.MSAA_DISABLED, "MSAA should be disabled with FSR2")
		else:
			check(root.scaling_3d_mode == Viewport.SCALING_3D_MODE_BILINEAR and root.msaa_3d == native_msaa,
					"Off did not restore normal anti-aliasing")
		var top := floori(size.y * 0.72)
		var hud := picture.get_region(Rect2i(0, top, size.x, size.y - top))
		if reference.is_empty():
			check(current_scene.player.hud.visible and current_scene.player.hud.values.x > 0, "HUD is hidden")
			var red := hud.get_pixel(roundi(200.0 * size.x / 1280.0), roundi(596.0 * size.y / 720.0) - top)
			check(red.r > red.b + 0.2, "Health meter was not in the comparison")
			reference = hud.get_data()
		else:
			check(reference == hud.get_data(), "HUD pixels changed at " + preset)
