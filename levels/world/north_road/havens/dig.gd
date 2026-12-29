extends RefCounted
## Spade in millimetres in burial.py. Keep the cutting edge planted until
## the ground gives, then lever the load up before throwing it on the grave.

const Sounds := preload("res://levels/world/north_road/havens/street_sounds.gd")
const Grip := preload("res://player/grip_solver.gd")
const PERIOD := 3.94
const RELEASE := 1.86
const SHAFT := 1.416

var _load: MeshInstance3D
var _soil: MultiMeshInstance3D
var _beat := -1.0
var _sound: AudioStreamPlayer3D
var _press := 0.0
var _pry := 0.0
var _cast := 0.0
var _relax := 0.0


func _init(actor) -> void:
	actor.tool = actor.carry(preload("res://assets/havens/spade.res"), "Spade")
	_load = actor.carry(preload("res://assets/havens/mound.res"), "Sod")
	_load.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var clod := SphereMesh.new()
	clod.radial_segments = 5
	clod.rings = 2
	var coat := StandardMaterial3D.new()
	coat.albedo_color = Color("49352a")
	clod.material = coat
	_soil = MultiMeshInstance3D.new()
	_soil.multimesh = MultiMesh.new()
	_soil.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_soil.multimesh.mesh = clod
	_soil.multimesh.instance_count = 21
	_soil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	actor.add_child(_soil)
	_sound = Sounds.source(actor, Sounds.DIG, Vector3(0, 0.24, -1.12), -10.0, 16.0)


func bend(t: float) -> float:
	var before := _beat
	_beat = fposmod(t, PERIOD)
	if before >= 0.0 and before < 0.32 and _beat >= 0.32:
		_sound.pitch_scale = 0.98+0.03*cos(t)
		_sound.play()
	_press = smoothstep(0.13, 0.51, _beat)
	_pry = smoothstep(0.61, 1.22, _beat)
	_cast = smoothstep(1.38, 2.01, _beat)
	_relax = smoothstep(2.16, 3.54, _beat)
	return 0.16*_press + 0.36*_pry - 0.44*_cast - 0.08*_relax


func prepare(actor) -> void:
	var turn := _pry - _cast
	var effort := _press - _cast
	actor.torso.rotation = Vector3(-0.169-0.281*effort-0.345*turn, -0.162-0.131*turn, -0.096*turn)
	actor.head.rotation = Vector3(-0.44+0.223*turn, 0.16+0.071*turn, 0.034)


func operate(actor) -> void:
	var height: float = actor.human.scale.y
	var rest := Vector3(-0.089, 0.235, -0.642)
	var raised := Vector3(0.179, 1.587, -0.361)
	var tip := rest.lerp(Vector3(-0.056, -0.047, -0.688), _press)
	var handle := raised.lerp(Vector3(0.222, 1.318, -0.32), _press)
	tip = tip.lerp(Vector3(-0.191, 0.029, -0.898), _pry)
	handle = handle.lerp(Vector3(0.272, 1.02, -0.053), _pry)
	tip = tip.lerp(Vector3(-0.144, 0.707, -1.414), _cast)
	handle = handle.lerp(Vector3(0.18, 1.417, -0.231), _cast)
	tip = tip.lerp(rest, _relax)
	handle = handle.lerp(raised, _relax)
	tip.y -= actor.position.y
	var local := Grip.frame(tip, handle-tip)
	var basis := local.basis
	actor.tool.transform = local
	actor.grasp(false, tip + basis.y*SHAFT, basis.x, basis.y)
	actor.grasp(true, tip + basis.y*(1.042*height), basis.y, basis.x)
	_load.visible = _beat >= 0.83 and _beat < RELEASE
	if _load.visible:
		_load.transform = local.translated_local(Vector3(0, 0.161, -0.038)) \
				.rotated_local(Vector3.RIGHT, -PI/2).scaled_local(Vector3(0.155, 0.39, 0.104))
	_scatter(_beat-RELEASE)


func _scatter(t: float) -> void:
	_soil.visible = t >= 0 and t <= 0.47
	if not _soil.visible:
		return
	# Sample the short ballistic arcs on the same clock as the hands so
	# walking into range mid-throw always shows the correct part of the cast.
	for i in _soil.multimesh.instance_count:
		var p := Vector3(-0.108 + 0.067*sin(i), 0.739, -1.193 - 0.092*cos(i))
		var v := Vector3(0.25+0.65*cos(i*4.5), 0.52+0.36*sin(i*3.31), -1.08+0.43*sin(i*1.76))
		p += v*t + Vector3.DOWN*4.905*t*t
		var size := (0.055+0.027*sin(i*1.9))*smoothstep(0.128, 0.252, p.y)
		var rot := Basis(Vector3(1,1,1).normalized(), i + t*(5.2+i))
		_soil.multimesh.set_instance_transform(i, Transform3D(rot.scaled(Vector3(1,0.7,1.3)*size), p))
