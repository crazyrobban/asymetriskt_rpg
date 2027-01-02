extends Node3D
## The shaft and wick follow the off-hand socket. The flame trails the moving wick.

const Craft := preload("res://levels/world/architecture.gd")
const Embers := preload("res://levels/world/north_road/havens/embers.gd")
const WICK := Vector3.UP * 0.61

var light: OmniLight3D
var _heat: ShaderMaterial
var _last_tip: Vector3
var _trail := Vector3.ZERO


func _ready() -> void:
	name = "Torch"
	var shaft := Craft.new()
	shaft.taper(Vector3.DOWN * 0.1, 0.021, 0.032, 0.596, Craft.OAK)
	shaft.taper(Vector3.UP * 0.394, 0.033, 0.063, 0.085, Craft.IRON)
	shaft.taper(Vector3.UP * 0.479, 0.061, 0.073, 0.134, Color("4c3021", 0.6))
	for i in 7:
		var radius := 0.064 + i*0.002
		var tint := Craft.IRON if i%3 == 0 else Color("895130", 0.6)
		shaft.taper(Vector3.UP * (0.481 + 0.02*i), radius, radius, 0.016, tint)
	shaft.taper(Vector3.UP * 0.426, 0.049, 0.055, 0.015, Craft.BRASS)
	shaft.place(self, "WrappedTorch")
	# The wick is close to the face. Keep the beam useful several metres
	# down a tunnel without blowing out skin or rain on polished armour.
	light = Embers.flame(self, WICK, 0.295, 16.0, 1.86, true)
	light.omni_attenuation = 0.56
	light.light_specular = 0.46
	_heat = get_node("Embers").multimesh.mesh.material
	hide()
	set_process(false)
	visibility_changed.connect(_refresh)


func _refresh() -> void:
	set_process(is_visible_in_tree())
	if is_visible_in_tree():
		_last_tip = to_global(WICK)
		_trail = Vector3.ZERO


func _process(delta: float) -> void:
	var point := to_global(WICK)
	var drag := (_last_tip - point) / maxf(delta, 0.001)
	drag.y = 0.0
	_trail = _trail.lerp((drag * 0.136).limit_length(1.05), 1.0 - exp(-delta * 9.0))
	_heat.set_shader_parameter("trail", _trail)
	_last_tip = point
