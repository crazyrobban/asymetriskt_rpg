extends Node
## Machine-local preferences. Only confirmed display settings reach disk.

signal applied
signal window_scale_changed(factor: Vector2)

const GraphicsDrivers := preload("res://menu/settings/graphics_drivers.gd")
const MODES := {
	"Windowed": Window.MODE_WINDOWED,
	"Fullscreen": Window.MODE_EXCLUSIVE_FULLSCREEN,
	"Bordered fullscreen": Window.MODE_MAXIMIZED,
	"Borderless fullscreen": Window.MODE_FULLSCREEN,
}
const RESOLUTIONS := [
	Vector2i(854, 480), Vector2i(960, 540), Vector2i(1280, 720), Vector2i(1600, 900),
	Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(3840, 2160),
]
const UI_SCALES := [50, 75, 100, 125]
const FRAME_LIMITS := [0, 30, 40, 60, 75, 90, 120, 144, 165, 240]
# FSR 2.2 input size as a fraction of each output dimension.
const FSR_PRESETS := {"Off": 1.0, "Quality": 1.0 / 1.5, "Balanced": 1.0 / 1.7, "Performance": 0.5}
const DEFAULTS := {
	"display": "Windowed", "resolution": Vector2i(1280, 720),
	"driver": "", "vsync": true, "fps_limit": 0, "fsr": "Off",
	"grass": true, "shadows": true, "high_quality": true, "bloom": true,
	"sharpening": 25, "gore": true,
	"compact_hud": false, "ui_scale": 125, "sfx": 100, "music": 100,
}

var path := "user://settings.cfg"
var values := DEFAULTS.duplicate()
var drivers: GraphicsDrivers
var _render_size := Vector2i.ZERO
var _native_msaa: Viewport.MSAA
var _launch_limit := 0
var _launch_unsynced := false


func _ready() -> void:
	var probe := GraphicsDrivers.probe_result()
	if probe >= 0:
		# A minimized probe may never present frames. Exercise its pipeline
		# without swapping buffers, loading preferences or launching a second scan.
		await get_tree().process_frame
		RenderingServer.force_draw(false)
		await get_tree().process_frame
		RenderingServer.force_draw(false)
		get_tree().quit(probe)
		return
	drivers = GraphicsDrivers.new()
	drivers.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(drivers)
	# Honour --max-fps and --disable-vsync for this launch only.
	_launch_limit = Engine.max_fps
	_launch_unsynced = DisplayServer.window_get_vsync_mode() == DisplayServer.VSYNC_DISABLED
	_native_msaa = get_window().msaa_3d
	get_window().size_changed.connect(_scale_world)
	load_settings()


func resolutions() -> Array:
	if DisplayServer.get_name() == "headless":
		return RESOLUTIONS.duplicate()
	var screen := DisplayServer.screen_get_size(get_window().current_screen)
	var sizes := RESOLUTIONS.filter(func(s): return s.x <= screen.x and s.y <= screen.y)
	if sizes.is_empty() or (screen not in sizes and absf(screen.aspect() - 16.0 / 9.0) < 0.01):
		sizes.append(screen)
	return sizes


func load_settings() -> void:
	values = DEFAULTS.duplicate()
	var config := ConfigFile.new()
	if config.load(path) == OK:
		for key in DEFAULTS:
			var value = config.get_value("settings", key, DEFAULTS[key])
			if typeof(value) != typeof(DEFAULTS[key]):
				continue
			if key == "display" and not MODES.has(value):
				continue
			if key == "driver" and value not in GraphicsDrivers.LABELS:
				continue
			if key == "ui_scale" and value not in UI_SCALES:
				continue
			if key == "fps_limit" and value not in FRAME_LIMITS:
				continue
			if key == "fsr" and value not in FSR_PRESETS:
				continue
			if key in ["sharpening", "sfx", "music"]:
				value = clampi(value, 0, 100)
			values[key] = value
	# A missing driver can cause Godot to select a different backend before
	# scripts run. Use the actual backend and let Apply keep the fallback.
	drivers.previous = values.driver if values.driver != drivers.current else ""
	values.driver = drivers.current
	var sizes := resolutions()
	if values.resolution not in sizes:
		values.resolution = DEFAULTS.resolution if DEFAULTS.resolution in sizes else sizes.back()
		values.display = "Windowed"
	set_display(values.display, values.resolution)
	_apply()


func save_settings(draft: Dictionary) -> Error:
	if not draft.get("bloom") is bool or not draft.get("sharpening") is int \
			or draft.sharpening < 0 or draft.sharpening > 100:
		return ERR_INVALID_PARAMETER
	if not draft.get("ui_scale") is int or draft.ui_scale not in UI_SCALES:
		return ERR_INVALID_PARAMETER
	if draft.get("fsr") not in FSR_PRESETS:
		return ERR_INVALID_PARAMETER
	if not draft.get("driver") is String or (draft.driver != drivers.current and draft.driver not in drivers.available):
		return ERR_INVALID_PARAMETER
	if not draft.get("vsync") is bool or not draft.get("fps_limit") is int \
			or draft.fps_limit not in FRAME_LIMITS:
		return ERR_INVALID_PARAMETER
	var config := ConfigFile.new()
	for key in DEFAULTS:
		config.set_value("settings", key, draft[key])
	# Godot reads this section before loading autoloads on the next launch.
	# One file keeps startup and menu preferences in the same save operation.
	if draft.driver in ["vulkan", "d3d12"]:
		config.set_value("rendering", "renderer/rendering_method", GraphicsDrivers.method(draft.driver))
		config.set_value("rendering", "rendering_device/driver.windows", draft.driver)
	var result := config.save(path)
	if result == OK:
		values = draft.duplicate()
		drivers.previous = ""
		_apply()
	return result


func set_display(mode: String, resolution: Vector2i) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var window := get_window()
	_render_size = resolution if mode != "Windowed" else Vector2i.ZERO
	window.mode = MODES[mode]
	if mode == "Windowed":
		window.size = resolution
	_scale_world()


func supports_fsr() -> bool:
	return DisplayServer.get_name() != "headless" and not get_window().use_xr \
			and RenderingServer.get_current_rendering_method() == "forward_plus" \
			and RenderingServer.get_rendering_device() != null


func offers_fsr(driver: String) -> bool:
	if driver == drivers.current:
		return supports_fsr()
	# Allow one Apply for a preset and a verified switch to Forward+.
	return driver in ["vulkan", "d3d12"] and driver in drivers.available


func _scale_world() -> void:
	# Only scale the root 3D buffer. HUD, text and portrait viewports stay at output resolution.
	var window := get_window()
	if values.fsr != "Off" and supports_fsr():
		# FSR2 supplies temporal anti-aliasing. Its ratio replaces the fullscreen
		# resolution override so we never downscale the same frame twice.
		window.msaa_3d = Viewport.MSAA_DISABLED
		window.scaling_3d_scale = FSR_PRESETS[values.fsr]
		window.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2
		return
	window.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	window.msaa_3d = _native_msaa
	if _render_size == Vector2i.ZERO:
		window.scaling_3d_scale = 1.0
	elif window.size.x > 0 and window.size.y > 0:
		var ratio := Vector2(_render_size) / Vector2(window.size)
		window.scaling_3d_scale = clampf(maxf(ratio.x, ratio.y), 0.25, 2.0)


# Keep windows in the same 1280 × 720 coordinate system as their artwork.
# Control transforms also transform mouse hit tests, drag targets and focus.
# The 3D resolution, screen effects and title menus stay at their native scale.
func window_factor() -> float:
	return float(values.ui_scale) / 125.0


func fit_window(panel: Control, center := Vector2(640, 360)) -> void:
	panel.pivot_offset = center - panel.position
	panel.scale = Vector2.ONE * window_factor()
	if not window_scale_changed.is_connected(panel.set_scale):
		window_scale_changed.connect(panel.set_scale)


func _apply() -> void:
	if DisplayServer.get_name() != "headless":
		_scale_world()
		Engine.max_fps = _launch_limit if _launch_limit > 0 else values.fps_limit
		var sync := DisplayServer.VSYNC_ENABLED
		if not values.vsync or _launch_unsynced:
			sync = DisplayServer.VSYNC_DISABLED
		if DisplayServer.window_get_vsync_mode() != sync:
			DisplayServer.window_set_vsync_mode(sync)
	_set_volume("SFX", values.sfx)
	_set_volume("Music", values.music)
	window_scale_changed.emit(Vector2.ONE * window_factor())
	applied.emit()


func _set_volume(bus: StringName, percent: int) -> void:
	var index := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_mute(index, percent == 0)
	AudioServer.set_bus_volume_linear(index, percent / 100.0)
