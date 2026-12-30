extends Node3D
## One fixed destination, sampled as the coal leaves a wing. The marker,
## projectile and damage check use the same world point and flight clock.

const Sigil := preload("res://enemies/cinder_king/sigil.gd")
const Eruption := preload("res://enemies/cinder_king/eruption.gd")
const Ribbon := preload("res://enemies/warband/ribbon.gd")
const RADIUS := 1.65
const FLIGHT := 27.0

var landing: Vector3
var wave: int
var start: Vector3
var launch_frame: float
var floor_circle := Vector3.ZERO
var _seal := Sigil.new(Sigil.Form.SEAL, RADIUS)
var _ribbon := Ribbon.new(Color(1.0, 0.26, 0.029, 0.8))
var _coal: MeshInstance3D
var _flame: MeshInstance3D


func _init(origin: Vector3, destination: Vector3, frame: float, volley: int) -> void:
	top_level = true
	start = origin
	landing = destination
	wave = volley
	launch_frame = frame
	_coal = Eruption.flame(self, Eruption.Form.COAL, Vector3.ONE * 0.58)
	_flame = Eruption.flame(self, Eruption.Form.COLUMN, Vector3(0.44, 1.18, 0.44))
	add_child(_seal)
	add_child(_ribbon)


func _ready() -> void:
	_seal.pin(Transform3D(Basis.IDENTITY, landing), floor_circle)
	advance(launch_frame)


func advance(frame: float) -> bool:
	var t := clampf((frame - launch_frame) / FLIGHT, 0.0, 1.0)
	_seal.advance(t)
	var point := start.lerp(landing, t) + Vector3.UP * 8.0 * t * (1.0 - t)
	_coal.position = point
	_flame.position = point
	var velocity := landing - start + Vector3.UP * (8.0 - 16.0 * t)
	_flame.basis = Basis(Quaternion(Vector3.UP, -velocity.normalized())).scaled_local(Vector3(0.44, 1.18, 0.44))
	_flame.material_override.set_shader_parameter(&"age", 0.15 + 0.25 * t)
	_coal.material_override.set_shader_parameter(&"age", t)
	var side := Vector3.RIGHT.rotated(Vector3.UP, 2.2 * t) * 0.22
	_ribbon.trace(point - side, point + side)
	return t >= 1.0
