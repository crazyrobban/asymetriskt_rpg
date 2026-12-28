extends Node
## Machine-local preferences. Only confirmed display settings reach disk.

signal applied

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
const DEFAULTS := {
	"display": "Windowed", "resolution": Vector2i(1280, 720),
	"grass": true, "shadows": true, "high_quality": true, "gore": true,
	"compact_hud": false, "sfx": 100, "music": 100,
}

var path := "user://settings.cfg"
var values := DEFAULTS.duplicate()
var _render_size := Vector2i.ZERO


func _ready() -> void:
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
			if key in ["sfx", "music"]:
				value = clampi(value, 0, 100)
			values[key] = value
	var sizes := resolutions()
	if values.resolution not in sizes:
		values.resolution = DEFAULTS.resolution if DEFAULTS.resolution in sizes else sizes.back()
		values.display = "Windowed"
	set_display(values.display, values.resolution)
	_apply()


func save_settings(draft: Dictionary) -> Error:
	var config := ConfigFile.new()
	for key in DEFAULTS:
		config.set_value("settings", key, draft[key])
	var result := config.save(path)
	if result == OK:
		values = draft.duplicate()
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


func _scale_world() -> void:
	# Fullscreen uses the desktop video mode. Scale the 3D world, keeping UI at native resolution.
	var window := get_window()
	if _render_size == Vector2i.ZERO:
		window.scaling_3d_scale = 1.0
	elif window.size.x > 0 and window.size.y > 0:
		var ratio := Vector2(_render_size) / Vector2(window.size)
		window.scaling_3d_scale = clampf(maxf(ratio.x, ratio.y), 0.25, 2.0)


func _apply() -> void:
	_set_volume("SFX", values.sfx)
	_set_volume("Music", values.music)
	applied.emit()


func _set_volume(bus: StringName, percent: int) -> void:
	var index := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_mute(index, percent == 0)
	AudioServer.set_bus_volume_linear(index, percent / 100.0)
