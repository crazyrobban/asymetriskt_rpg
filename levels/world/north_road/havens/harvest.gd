extends RefCounted
## Cut and collect the crop planted on this particular strip. Pegs on the
## scythe and the two ends of the rake match tools/havens/harvest.py.

const TOOLS := {
	&"reap": preload("res://assets/havens/scythe.res"),
	&"rake": preload("res://assets/havens/rake.res"),
	&"sheaf": preload("res://assets/havens/sheaf.res"),
	&"flax": preload("res://assets/havens/flax.res"),
}
const HEEL := Vector3(0, 0.083, -1.162)
const TOP := Vector3(-0.069, 1.314, -0.114)

var rotate := 0.0
var lift := 0.0


func _init(actor) -> void:
	actor.tool = actor.carry(TOOLS[actor.job], "Harvest")


func prepare(actor, t: float) -> void:
	match actor.job:
		&"reap":
			# Cut with a fast flat sweep. Clear the stems before the slower return.
			var beat := fposmod(t, 3.23)
			var cut := smoothstep(0.35, 1.28, beat)
			var reset := smoothstep(1.47, 3.15, beat)
			lift = smoothstep(1.25, 1.74, beat)*(1.0-smoothstep(2.6, 3.18, beat))
			rotate = -0.46 + 0.98 * (cut-reset)
			actor.torso.rotation = Vector3(-0.371 + 0.16*lift, 0.86*rotate, 0.14*rotate)
			actor.head.rotation = Vector3(-0.32 - 0.079*lift, 0.23*sin(1.94*t), 0.038)
		&"rake":
			var pull := sin(t*2.7)
			lift = maxf(0.0, -cos(t*2.7))
			rotate = pull * 0.047 + 0.12*sin(1.35*t)
			actor.torso.rotation = Vector3(-0.43 + 0.196*pull, rotate + 0.16, -0.069)
			actor.head.rotation = Vector3(-0.29 - 0.198*pull, 0.094*sin(t*1.35), -0.012)
		_:
			actor.torso.rotation.x += 0.053
			actor.head.rotation.x -= 0.026


func operate(actor, t: float, swing: float) -> void:
	var tool: MeshInstance3D = actor.tool
	var height: float = actor.human.scale.y
	var turn := Basis(Vector3.UP, rotate)
	turn = turn.scaled_local(Vector3(1, height, 1))
	match actor.job:
		&"reap":
			tool.transform = Transform3D(turn, Vector3(0, 0.118*lift - actor.position.y, 0))
			actor.grasp(false, tool.transform * Vector3(0.285, 0.902, -0.438), turn.x, -turn.z)
			actor.grasp(true, tool.transform * Vector3(-0.294, 1.202, -0.296), -turn.z, Vector3.UP)
		&"rake":
			var offset := 0.144*sin(t*2.7)
			tool.transform = Transform3D(turn, Vector3(0, 0.145*lift - actor.position.y, offset))
			var shaft := turn * (TOP-HEEL)
			actor.grasp(false, tool.transform * HEEL.lerp(TOP, 0.693), shaft, Vector3.LEFT)
			actor.grasp(true, tool.transform * HEEL.lerp(TOP, 0.905), shaft, Vector3.RIGHT)
		_:
			var tilt: float = swing*0.086*actor.gait
			var pose := Basis(Vector3.UP, actor.torso.rotation.y*0.71) * Basis(Vector3.BACK, 1.41+tilt)
			tool.transform = Transform3D(pose, Vector3(0, 1.197*height+0.009*sin(t*2.1), -0.362))
			for sign_value: int in [-1, 1]:
				var grip := tool.transform * Vector3(-0.118, -0.216*sign_value, -0.069)
				actor.grasp(sign_value < 0, grip, Vector3.UP, Vector3.FORWARD, 0.0)
