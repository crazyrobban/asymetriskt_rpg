extends Node
## Check alternative backends in a short-lived copy of this executable. A failed
## graphics context or an automatic fallback must never count as a working driver.

signal checked

const LABELS := {"opengl3": "OpenGL", "vulkan": "Vulkan", "d3d12": "DirectX 12"}
const PROBE := "--check-rpg-driver"
const PROBE_OK := 43 # A normal exit (0) without reaching the check is inconclusive.
const TIMEOUT_MS := 15000

var current := active_driver()
var available: Array[String] = []
var previous := ""
var scanning := false
var scanned := false
var _pid := -1


static func active_driver() -> String:
	if DisplayServer.get_name() == "headless":
		return ""
	var driver := RenderingServer.get_current_rendering_driver_name()
	if driver.begins_with("opengl3"):
		return "opengl3"
	return driver if driver in LABELS else ""


static func candidates(platform: String) -> Array[String]:
	match platform:
		"Windows": return ["opengl3", "vulkan", "d3d12"]
		"Linux", "FreeBSD", "NetBSD", "OpenBSD", "BSD": return ["opengl3", "vulkan"]
		_: return []


static func method(driver: String) -> String:
	return "gl_compatibility" if driver == "opengl3" else "forward_plus"


static func probe_result() -> int:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or args[0] != PROBE:
		return -1
	var driver := args[1]
	if driver not in candidates(OS.get_name()) or active_driver() != driver:
		return 1
	if RenderingServer.get_current_rendering_method() != method(driver):
		return 1
	if driver != "opengl3" and RenderingServer.get_rendering_device() == null:
		return 1
	return PROBE_OK


func _ready() -> void:
	if not current.is_empty():
		available.append(current)


func scan() -> void:
	if scanning or scanned or current.is_empty():
		return
	scanning = true
	for candidate in candidates(OS.get_name()):
		if candidate not in available and await _test(candidate):
			available.append(candidate)
	scanning = false
	scanned = true
	checked.emit()


func _test(driver: String) -> bool:
	var scratch := DirAccess.create_temp("rpg-driver")
	if not scratch:
		return false
	var log_path := scratch.get_current_dir().path_join("probe.log")
	var args := PackedStringArray()
	if OS.has_feature("editor"):
		args.append_array(["--path", ProjectSettings.globalize_path("res://")])
	args.append_array(["--display-driver", DisplayServer.get_name().to_lower(),
			"--audio-driver", "Dummy", "--rendering-method", method(driver),
			"--rendering-driver", driver, "--log-file", log_path, "--quiet",
			"--disable-render-loop", "--disable-vsync", "--max-fps", "30", "--quit-after", "10",
			"--resolution", "16x9", "--position", "-100,-100"])
	if DisplayServer.get_name() in ["X11", "Windows"]:
		var parent := DisplayServer.window_get_native_handle(DisplayServer.WINDOW_HANDLE)
		if parent:
			args.append_array(["--wid", str(parent)])
	args.append_array(["--", PROBE, driver])
	_pid = _launch(args, scratch.get_current_dir())
	if _pid <= 0:
		return false
	var deadline := Time.get_ticks_msec() + TIMEOUT_MS
	while OS.is_process_running(_pid):
		if Time.get_ticks_msec() >= deadline:
			_stop_probe()
			return false
		await get_tree().create_timer(0.1, true, false, true).timeout
	var result := OS.get_process_exit_code(_pid)
	_pid = -1
	if result != PROBE_OK:
		return false
	# Some drivers report a device but fail during shader compilation.
	return not FileAccess.file_exists(log_path) or not FileAccess.get_file_as_string(log_path).contains("ERROR:")


func _launch(args: PackedStringArray, scratch: String) -> int:
	if DisplayServer.get_name() != "Wayland":
		return OS.create_process(OS.get_executable_path(), args)
	# Native Wayland cannot embed a child window via --wid. Give the check
	# a private startup file so it opens minimized and never takes focus.
	var relative := OS.get_user_data_dir().trim_prefix(OS.get_data_dir() + "/")
	var directory := scratch.path_join(relative)
	if relative.is_absolute_path() or DirAccess.make_dir_recursive_absolute(directory) != OK:
		return -1
	var options := ConfigFile.new()
	options.set_value("display", "window/size/no_focus", true)
	options.set_value("display", "window/size/borderless", true)
	options.set_value("display", "window/size/mode", Window.MODE_MINIMIZED)
	if options.save(directory.path_join("settings.cfg")) != OK:
		return -1
	var child := PackedStringArray(["XDG_DATA_HOME=" + scratch, OS.get_executable_path()])
	child.append_array(args)
	return OS.create_process("/usr/bin/env", child)


func _stop_probe() -> void:
	if _pid > 0 and OS.is_process_running(_pid):
		OS.kill(_pid)
	_pid = -1


func _exit_tree() -> void:
	_stop_probe()
