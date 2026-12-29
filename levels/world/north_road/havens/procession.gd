extends "res://levels/world/north_road/havens/rounds.gd"
## Two ends of one funeral bier. Solve the centre of the frame on an
## arc-length path, then place the pallbearers, including during turns.

const BIER := preload("res://assets/havens/bier.res")
const SHROUD := preload("res://assets/havens/shroud.res")
const ARM := 1.313
const CORNER := 2.43
const EDGE := 0.55228475 * CORNER

var center: Vector3
var bend := 0.0
var pole := 0.0
var _path := Curve2D.new()


func _measure() -> void:
	# Two cubic control points per corner yield a tangent join with
	# the straight sections. The two bearers never pivot on the spot.
	_path.bake_interval = 0.09
	for i in route.size():
		var corner := route[i]
		var incoming := route[i-1].direction_to(corner)
		var onward := corner.direction_to(route[(i+1) % route.size()])
		_path.add_point(corner - incoming*CORNER, Vector2.ZERO, incoming*EDGE)
		_path.add_point(corner + onward*CORNER, -onward*EDGE, Vector2.ZERO)
	_path.add_point(_path.get_point_position(0))
	period = _path.get_baked_length() / pace


func _at(s: float) -> Vector2:
	return _path.sample_baked(fposmod(s, _path.get_baked_length()), true)


func locate(seconds: float) -> void:
	var s := (seconds + offset) * pace
	var mid := _at(s)
	var tangent := _at(s-0.18).direction_to(_at(s+0.18))
	var curve := _at(s-0.37).direction_to(mid).angle_to(mid.direction_to(_at(s+0.37)))
	center = Vector3(mid.x, 0, mid.y)
	foot = mid - tangent*pole
	bearing = atan2(-tangent.x, -tangent.y)
	speed = pace
	bend = -pole * pace * curve / 0.37


func make_room(visitor: Vector3, previous: float, delta: float) -> float:
	# One displacement for both workers and the frame, even when a guest
	# stands alongside the rear bearer. Commit to one side until clear.
	var p := (visitor-center).rotated(Vector3.UP, -bearing)
	var side := signf(previous) if absf(previous) > 0.01 else (-1.0 if p.x > 0 else 1.0)
	var near := smoothstep(-5.3,-2.16,p.z) * (1.0-smoothstep(1.9,3.8,p.z))
	var target := side * near * (1.0-smoothstep(0.13,1.14,absf(p.x)))
	return move_toward(previous, target, delta * 1.83)


static func carry(actor, t: float, rear: bool) -> void:
	var end := 1.0 if rear else -1.0
	var lift := 0.728 + 0.012*sin(t*7.31) + 0.006*cos(t*2.35)
	var tilt := Basis(Vector3.RIGHT, 0.011*cos(t*3.1)) * Basis(Vector3.BACK, 0.014*sin(t*3.655))
	# The gait lowers each actor independently as a boot takes weight.
	var frame := Transform3D(tilt, Vector3(0, lift - actor.position.y, -end*ARM))
	if not rear:
		if not actor.tool:
			actor.tool = actor.carry(BIER, "Bier")
			var burden: MeshInstance3D = actor.carry(SHROUD, "Shroud")
			burden.reparent(actor.tool, false)
			burden.position = Vector3.UP*0.285
		actor.tool.transform = frame
	for hand in [-1, 1]:
		var grip := frame * Vector3(hand*0.441, 0.243, end*1.202)
		actor.grasp(hand < 0, grip, -tilt.z, -tilt.y - 0.13*hand*tilt.x, 0.56)
