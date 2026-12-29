extends RefCounted
## Two travellers share the campfire. The spoon stays in the broth while
## stirring, then follows the actual mouth at the top of each lift.

const Pose := preload("res://levels/world/tavern/pose.gd")
const Embers := preload("res://levels/world/north_road/havens/embers.gd")
const PERIOD := 7.61

var bowl: MeshInstance3D
var _look := 0.0


func _init(actor) -> void:
	if actor.job == &"supper":
		bowl = actor.carry(preload("res://assets/havens/broth.res"), "Stew")
		actor.tool = actor.carry(preload("res://assets/havens/spoon.res"), "Spoon")
		Embers.plume(bowl, Vector3.UP*0.058, 0.096, 0.289, true)


func seated(actor, t: float, delta: float, visitor: Vector3) -> void:
	var ahead := smoothstep(-0.2, 0.7, -visitor.z)*(1.0-smoothstep(2.4, 5.1, visitor.length()))
	var turn := clampf(atan2(-visitor.x,-visitor.z), -1.11, 1.11)
	_look = lerpf(_look, turn*ahead, 1.0-exp(-4.15*delta))
	if bowl:
		_meal(actor, t, delta)
	else:
		_warm(actor, t, delta)


func _warm(actor, t: float, delta: float) -> void:
	var beat := fposmod(t, 11.46)
	var rub := smoothstep(3.09, 4.38, beat)*(1.0-smoothstep(6.7, 7.92, beat))
	var look := smoothstep(6.1, 7.2, beat)*(1.0-smoothstep(9.3, 10.77, beat))
	Pose.sit(actor, delta, t*2.08, 0.04*sin(t) + _look*look, 1.26-0.64*rub)
	actor.head.rotation.x -= 0.31*(1.0-look)
	actor.torso.rotation.x -= 0.06*(1.0-rub)
	actor.human.apply_pose(0.009*sin(t*2.08))
	for s: int in [-1, 1]:
		var radius := 0.165 + 0.023*sin(t*2.57)
		var fire := Vector3(radius*s, 0.756+0.031*sin(t*2.86+s), -0.721)
		var palms := Vector3(0.009*s, 0.938 + 0.027*s*sin(t*16.8), -0.417 + 0.047*s*cos(t*16.8))
		var axis := Vector3(-s, 0.21, 0.08).lerp(Vector3.UP, rub)
		var edge := Vector3(0.0, -0.56+0.84*rub, -1.0)
		actor.grasp(s < 0, fire.lerp(palms, rub)-Vector3.UP*actor.position.y, axis, edge, 0.031)


func _meal(actor, t: float, delta: float) -> void:
	var beat := fposmod(t, PERIOD)
	var lift := smoothstep(1.67, 3.18, beat)*(1.0-smoothstep(3.74, 5.08, beat))
	var stir := 1.0 - smoothstep(1.27, 1.94, beat) + smoothstep(6.48, PERIOD, beat)
	var pause := smoothstep(4.29, 5.35, beat)*(1.0-smoothstep(6.26, 7.31, beat))
	Pose.sit(actor, delta, t*1.83, _look*pause, 0.72+0.46*lift-0.49*pause)
	actor.head.rotation.x -= 0.34*(1.0-lift)*(1.0-pause)+0.085*lift
	actor.human.set_focus(0.18*lift - 0.25*pause)
	actor.human.apply_pose(0.006*sin(t*1.83))
	var rig: Skeleton3D = actor.human.skeleton
	var skull := rig.get_bone_global_pose(rig.find_bone("Head"))
	var lips: Vector3 = (skull*Vector3(0,0.086,-0.139))*actor.human.scale
	bowl.position = Vector3(-0.083, 0.783 + 0.061*lift - actor.position.y, -0.411-0.048*lift)
	var hand := Vector3(-0.106, 0.018, 0.0)
	bowl.position += actor.grasp(true, bowl.position+hand, Vector3.FORWARD, Vector3.RIGHT, 0.19)
	var dip := bowl.position + Vector3(0.019+0.033*stir*cos(beat*4.13), 0.052, 0.041*stir*sin(beat*4.13))
	var bite := dip.lerp(lips, lift) + Vector3(0.052, 0.042, -0.084)*sin(lift*PI)
	var angle := Basis(Vector3.UP, 0.23+0.55*lift) * Basis(Vector3.BACK, 0.455-0.46*lift)
	var spoon := Transform3D(angle, bite)
	spoon.origin += actor.grasp(false, spoon*Vector3(0.147,0.012,0), -angle.x, Vector3.FORWARD, 0.73)
	actor.tool.transform = spoon
