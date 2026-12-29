extends RefCounted
## Maren's knees stay planted while she gathers herself, cries into a
## folded cloth, lowers it into her lap and looks up at the inscription.

const Sounds := preload("res://levels/world/north_road/havens/street_sounds.gd")
const CYCLE := 14.72

var _linen: MeshInstance3D
var _sound: AudioStreamPlayer3D
var _tears := ShaderMaterial.new()
var _last := -1.0


func _init(actor) -> void:
	_linen = actor.carry(preload("res://assets/havens/kerchief.res"), "Handkerchief")
	_sound = Sounds.source(actor, Sounds.SOBS, Vector3(0, 0.99, -0.23), -10.0, 11.6, 3.2)
	_tears.shader = preload("res://assets/havens/tears.gdshader")
	actor.human.skeleton.get_node("Face").material_overlay = _tears


func _rise(t: float, peak: float, width: float) -> float:
	var u := (t-peak)/width
	return exp(-u*u)


func pose(actor, now: float, delta: float) -> void:
	var t := fposmod(now, CYCLE)
	if t < _last or (_last < 0.0 and t < Sounds.SOBS.get_length()):
		_sound.play(t)
	_last = t
	var inhale := _rise(t, 1.61, 0.14) + 0.83*_rise(t, 2.64, 0.18) + 0.72*_rise(t, 6.14, 0.27)
	var sob := smoothstep(0.32, 1.6, t) * (1.0 - smoothstep(5.42, 7.8, t))
	var shake := sin(29.3*t)*inhale + 0.26*sob*sin(15.6*t)
	var bow := smoothstep(0.33, 2.95, t) * (1.0 - smoothstep(5.48, 9.2, t))
	var reach := smoothstep(1.87, 2.97, t) * (1.0 - smoothstep(5.65, 7.41, t))
	var blink := _rise(t, 1.69, 0.25) + _rise(t, 8.19, 0.23) + _rise(t, 12.26, 0.1)
	var close := smoothstep(2.46, 2.7, t) * (1.0-smoothstep(6.34, 7.33, t))
	var breath := 0.006*sin(now*1.72) + 0.021*inhale + 0.006*shake
	var human = actor.human
	actor.rig.position = Vector3.DOWN * (0.54*human.scale.y)
	actor.torso.rotation = Vector3(-0.174 - 0.237*bow + 0.027*shake + 0.031*sin(now*1.74),
			0.036*cos(now*1.23), -0.025 + 0.043*sin(now*0.67))
	actor.head.rotation = Vector3(-0.047 - 0.245*bow + 0.032*shake + 0.037*sin(now*1.24),
			-0.058 - 0.11*reach + 0.032*sin(now*2.7), -0.011 - 0.128*reach)
	human.pose_details(1.0, 0.0, 0.35)
	human.set_focus(-0.44-0.17*sob)
	human.set_eyelids(maxf(blink, close))
	human.apply_pose(breath)
	human.hair_motion.advance(delta, 0.0)
	_tears.set_shader_parameter("left_drop", smoothstep(0.16, 8.3, t))
	_tears.set_shader_parameter("right_drop", smoothstep(0.0, 3.97, t))
	_wipe(actor, t, reach)


func _wipe(actor, t: float, reach: float) -> void:
	var rig: Skeleton3D = actor.human.skeleton
	var face := rig.get_bone_global_pose(rig.find_bone("Head"))
	var dab := smoothstep(3.25, 4.25, t)
	var spot := face * Vector3(0.032 + 0.034*dab, 0.139-0.019*dab, -0.123 + 0.013*dab)
	var cheek: Vector3 = actor.rig.position + spot*actor.human.scale
	var arc := sin(reach*PI)
	var lap := Vector3(0.091, 0.414, -0.302)
	var palm := lap.lerp(cheek, reach) + Vector3(0.161, 0.012, -0.166)*arc
	var shaft := Vector3.UP.lerp(Vector3(0.94, 0.31, 0.0), reach)
	var edge := Vector3.FORWARD.lerp(Vector3.UP, reach)
	var miss: Vector3 = actor.grasp(false, palm, shaft, edge, 0.0)
	_linen.position = palm + miss + Vector3(-0.005, 0.007, 0.006)*reach
	_linen.rotation = Vector3(-0.17*arc, 0.59*dab*reach, -0.25*reach)
	actor.grasp(true, Vector3(-0.114, 0.343, -0.308), Vector3.RIGHT, Vector3.FORWARD, 0.04)
