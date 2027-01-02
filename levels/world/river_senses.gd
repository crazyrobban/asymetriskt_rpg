extends CanvasLayer
## Local listener effects. Follow the active eye, including a detached camera.
## The reflected camera belongs to a different viewport and never drives audio.

const Layout := preload("res://levels/world/valley_layout.gd")
const BROOK := preload("res://assets/audio/road/river.ogg")
const WATER := Layout.WATER_LEVEL
var underwater := false
var brook := AudioStreamPlayer.new()
var _tint := ShaderMaterial.new()
var _filter := AudioEffectLowPassFilter.new()
var _gain := 0.0
@onready var _level: Node3D = get_parent()
@onready var _rivers: SubViewport = _level.get_node("RiverReflection")


func _ready() -> void:
	name = "Waterline"
	layer = -2
	_tint.shader = preload("res://levels/world/underwater.gdshader")
	var lens := ColorRect.new()
	lens.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lens.material = _tint
	add_child(lens)
	lens.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hide()
	brook.name = "River"
	brook.bus = &"SFX"
	brook.stream = BROOK
	add_child(brook)
	_filter.cutoff_hz = 725
	_filter.resonance = 0.32


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera and _rivers._surface:
		listen(camera.get_camera_transform().origin, delta)
		if underwater and _level.shower:
			_level.shower.drops.hide()
	else:
		_submerge(false)
		_mix(0.0, delta)


func depth_at(feet: Vector3) -> float:
	var depth := WATER - feet.y
	if depth < 0.015 or depth > 1.5 or not _rivers._surface or absf(feet.x) >= _rivers.extent:
		return 0.0
	if _level.plan.bank_distance(feet.x, feet.z) > Layout.RIVER_HALF_WIDTH:
		return 0.0
	return depth


func listen(eye: Vector3, delta: float) -> void:
	var bank: float = _level.plan.bank_distance(eye.x, eye.z)
	var edge := maxf(bank - 4.65, 0.0)
	var distance := Vector2(edge, eye.y - WATER).length()
	var near: bool = distance < 25.0 and absf(eye.x) < _rivers.extent
	var under: bool = near and eye.y < WATER and bank < Layout.RIVER_HALF_WIDTH \
			and _level.plan.height(eye.x, eye.z) < WATER
	_submerge(under)
	if under:
		_tint.set_shader_parameter("depth", clampf(WATER - eye.y, 0.0, 1.0))
	_mix(1.0 - smoothstep(2.0, 25.0, distance) if near else 0.0, delta)


func _mix(level: float, delta: float) -> void:
	_gain = move_toward(_gain, level, delta * 2.7)
	if _gain > 0.04 or (brook.playing and _gain > 0.001):
		brook.volume_linear = _gain * 0.174
		if not brook.playing:
			brook.play()
	elif brook.playing:
		brook.stop()


func _submerge(active: bool) -> void:
	if active == underwater:
		return
	underwater = active
	visible = active
	if active:
		AudioServer.add_bus_effect(0, _filter)
	else:
		# Preserve any other master effects and any changed volume settings.
		for i in AudioServer.get_bus_effect_count(0):
			if AudioServer.get_bus_effect(0, i) == _filter:
				AudioServer.remove_bus_effect(0, i)
				break


func _exit_tree() -> void:
	_submerge(false)
