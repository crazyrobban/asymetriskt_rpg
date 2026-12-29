extends RefCounted
## Matching bench, gesture and contact points. The bench remains in place
## when the character is beyond draw distance. All measurements in metres.

const Embers := preload("res://levels/world/north_road/havens/embers.gd")
const Sounds := preload("res://levels/world/north_road/havens/street_sounds.gd")
const Craft := preload("res://levels/world/architecture.gd")
const Grip := preload("res://player/grip_solver.gd")
const FINISH := preload("res://assets/tavern/finish.tres")
const TOOLS := {
	&"smith": preload("res://assets/havens/hammer.res"),
	&"sawyer": preload("res://assets/havens/saw.res"),
	&"cook": preload("res://assets/havens/paddle.res"),
}
const IRON := Vector3(0.083, 0.822, -0.638)
const CUT := Vector3(0.172, 0.841, -0.643)
const POT := Vector3(0.0, 0.652, -0.604)

var _last := -1.0
var _source: AudioStreamPlayer3D
var _grit: CPUParticles3D
var tongs: MeshInstance3D
var lift := 0.0
var stroke := 0.0
var pace := 0.0


static func install(parent: Node3D, job: StringName) -> void:
	var bench := MeshInstance3D.new()
	bench.material_override = FINISH
	bench.lod_bias = 0.65
	parent.add_child(bench)
	match job:
		&"smith":
			bench.name = "Anvil"
			bench.mesh = preload("res://assets/havens/anvil.res")
			bench.position = Vector3(IRON.x, 0, IRON.z)
			Craft.column(bench, Vector3.ZERO, 0.312, 0.83, "Stump")
		&"sawyer":
			bench.name = "Trestle"
			bench.mesh = preload("res://assets/havens/trestle.res")
			bench.position = Vector3(CUT.x, 0, CUT.z)
			Craft.solid(bench, Vector3(-0.56, 0.4, 0), Vector3(2.11, 0.86, 0.46), "Plank")
		&"cook":
			bench.name = "Soup"
			bench.mesh = preload("res://assets/havens/cookfire.res")
			bench.position = Vector3(POT.x, 0, POT.z)
			Embers.plume(bench, Vector3.UP*0.657, 0.395, 1.1, true)
			Embers.flame(bench, Vector3.UP*0.153, 0.29)
			Craft.column(bench, Vector3.ZERO, 0.416, 0.744, "Hearth")


func _init(actor) -> void:
	actor.tool = actor.carry(TOOLS[actor.job], "Tool")
	match actor.job:
		&"smith":
			tongs = actor.carry(preload("res://assets/havens/tongs.res"), "Tongs")
			_source = Sounds.source(actor, Sounds.IRON, IRON, -8.0, 38.0, 6.0)
			_grit = Embers.sparks(actor, IRON)
		&"sawyer":
			_source = Sounds.source(actor, Sounds.SAW, CUT, -14.5, 23.0)
			_grit = Embers.sparks(actor, CUT, true)


func prepare(actor, t: float) -> void:
	match actor.job:
		&"smith":
			# Three blows, then a short pause to inspect the work.
			var beat := fposmod(t, 4.65)
			if _last >= 0.0 and beat > _last and int(beat/1.11) > int(_last/1.11):
				_strike(0.91 + 0.048*sin(t*7.0))
			_last = beat
			pace = minf(beat, 3.38)
			var cycle := fposmod(pace, 1.11)
			var up := smoothstep(0.056, 0.766, cycle)
			var down := smoothstep(0.81, 1.109, cycle)
			lift = up - down
			stroke = smoothstep(3.43, 3.85, beat) - smoothstep(4.29, 4.63, beat)
			actor.torso.rotation = Vector3(-0.548 + lift*0.42 - 0.064*stroke,
					0.19 - 0.45*lift, 0.031 + lift*0.077)
			actor.head.rotation = Vector3(-0.316 - 0.238*lift, -0.23 + 0.39*lift, 0.133*stroke)
		&"sawyer":
			pace = 5.94*t + 0.25*sin(2.97*t)
			var cut := floori((pace + 0.92)/PI)
			if _last >= 0.0 and cut != int(_last):
				_strike(0.84 if (cut % 2) else 0.98)
			_last = cut
			stroke = sin(pace)
			lift = cos(pace)
			actor.torso.rotation = Vector3(-0.766 + 0.056*stroke, -0.08 - 0.18*stroke, 0.136)
			actor.head.rotation = Vector3(-0.212, -0.1 + 0.18*stroke, -0.042)
		&"cook":
			pace = 2.63*t + 0.44*sin(1.13*t)
			stroke = sin(pace)
			lift = cos(pace)
			actor.torso.rotation = Vector3(-0.42 + 0.018*lift, -0.19*stroke-0.125, 0.092 - 0.021*stroke)
			actor.head.rotation = Vector3(-0.35 + lift*0.035, -0.06*stroke, -0.065)


func operate(actor) -> void:
	var tool: MeshInstance3D = actor.tool
	var scale_y: float = actor.human.scale.y
	match actor.job:
		&"smith":
			var grip := Vector3(0.0, 0.094, 0.263)
			var angle := 1.26*lift + 0.29*stroke
			var pose := Basis(Vector3.UP, -0.2-lift*0.118) * Basis(Vector3.RIGHT, angle)
			var hand := IRON + Basis(Vector3.UP, -0.2) * grip
			hand += Vector3(0.211, 0.529*scale_y, 0.097)*lift + Vector3(0.065, 0.108, 0.032)*stroke
			tool.transform = Transform3D(pose, hand - pose*grip)
			actor.grasp(false, hand, -pose.z, pose.y)
			var jaws := IRON + Vector3(-0.245, -0.011, 0)
			var axis := Vector3(-0.073, 0.164 + 0.055*lift, 0.25).normalized()
			tongs.transform = Grip.frame(jaws, axis, Vector3.UP)
			actor.grasp(true, jaws + axis*0.276, -axis, Vector3.UP)
		&"sawyer":
			var tilt := 0.178 + lift*0.024
			var pose := Basis(Vector3.RIGHT, -tilt)
			tool.transform = Transform3D(pose, CUT + pose.z * (0.33 + 0.163*stroke) - Vector3.UP*0.012)
			actor.grasp(false, tool.transform * Vector3(0, 0.049, 0.077), -pose.z, pose.y)
			actor.grasp(true, CUT + Vector3(-0.408, 0.043, 0.057), Vector3.RIGHT, Vector3.UP)
		&"cook":
			var tip := POT + Vector3(stroke*0.135, -0.077, 0.132*lift)
			var direction := Vector3(-0.106*stroke, 0.636, 0.292-0.131*lift).normalized()
			tool.transform = Grip.frame(tip, direction)
			actor.grasp(false, tip + direction*0.668*scale_y, direction)
			actor.grasp(true, tip + direction*0.535*scale_y, direction)


func _strike(pitch: float) -> void:
	_source.pitch_scale = pitch
	_source.play()
	_grit.restart()
