extends RefCounted
## Highhaven's two benches. The needle travels from the next stitch and
## the cobbler drives three tacks, then turns the boot to check the sole.

const Pose := preload("res://levels/world/tavern/pose.gd")
const Grip := preload("res://player/grip_solver.gd")
const Sounds := preload("res://levels/world/north_road/havens/street_sounds.gd")
const HEIGHT := 0.56
const PERIOD := 1.94
const NAIL := 0.68

var _work: MeshInstance3D
var _thread: MeshInstance3D
var _sound: AudioStreamPlayer3D
var _last := -1.0
var _look := 0.0


func _init(actor) -> void:
	if actor.job == &"cobbler":
		_work = actor.carry(preload("res://assets/havens/boot.res"), "Boot")
		actor.tool = actor.carry(preload("res://assets/havens/hammer.res"), "TackHammer")
		_sound = Sounds.source(actor, Sounds.IRON, Vector3(0, 1.22, -0.46), -22.0, 9.0, 2.4)
	else:
		_work = actor.carry(preload("res://assets/havens/sampler.res"), "Sampler")
		actor.tool = actor.carry(preload("res://assets/havens/needle.res"), "Needle")
		var filament := CylinderMesh.new()
		filament.radial_segments = 5
		filament.rings = 0
		filament.height = 1.0
		filament.top_radius = 0.0015
		filament.bottom_radius = 0.0015
		var dye := StandardMaterial3D.new()
		dye.albedo_color = Color("ac2d33")
		filament.material = dye
		_thread = MeshInstance3D.new()
		_thread.name = "Thread"
		_thread.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_thread.visibility_range_end = 12.0
		_thread.mesh = filament
		actor.add_child(_thread)


func seated(actor, t: float, delta: float, visitor: Vector3) -> void:
	var break_time := smoothstep(0.52, 1.0, cos(t*TAU/(PERIOD*5.0)))
	var near := smoothstep(0, 0.75, -visitor.z) * (1.-smoothstep(2.2, 4.2, visitor.length()))
	_look = lerpf(_look, clampf(atan2(-visitor.x,-visitor.z),-1.08,1.08)*near, 1.-exp(-4.4*delta))
	Pose.sit(actor, delta, t*1.83, _look*break_time, 0.91-0.58*break_time, 0, 0, 0, HEIGHT)
	actor.head.rotation.x -= 0.426*(1.-break_time)
	actor.human.set_focus(0.28-0.69*near*break_time)
	actor.human.apply_pose(0.006*sin(t*1.83))
	if _sound:
		_hammer(actor, t)
	else:
		_sew(actor, t)


func _hammer(actor, t: float) -> void:
	var beat := fposmod(t, NAIL*6.)
	var n := mini(2, floori(beat/NAIL))
	var check := smoothstep(2.35, 3.04, beat) * (1.-smoothstep(3.35, 4.08, beat))
	var pose := Basis(Vector3.RIGHT, 0.65*check) * Basis(Vector3.UP, 0.13*sin(t*1.54))
	var p := Vector3(-0.066, 0.922 + 0.095*check - actor.position.y, -0.463)
	_work.transform = Transform3D(pose, p)
	actor.grasp(true, _work.transform*Vector3(-0.128, -0.127, 0), pose.z, pose.x, 0.0)
	var u := fposmod(beat, NAIL)
	var raise := smoothstep(0.02, 0.447, u) * (1.0-smoothstep(0.46, 0.677, u)) if beat < NAIL*3.0 else 0.0
	var lift := smoothstep(2.05, 2.63, beat)*(1.0-smoothstep(3.36, 4.08, beat))
	var hit := _work.transform*Vector3(0.023 + 0.034*n, 0.003, 0.029)
	hit += Vector3(0.112*lift, 0.175*raise+0.153*lift, -0.026*raise)
	var turn := Basis(Vector3.UP, 1.04) * Basis(Vector3.RIGHT, 0.7*raise+0.29*lift)
	actor.tool.transform = Transform3D(turn.scaled_local(Vector3.ONE*0.52), hit)
	actor.grasp(false, actor.tool.transform*Vector3(0, 0.094, 0.263), turn.z, Vector3.DOWN, 0.58)
	if beat > _last and beat < 2.33 and _last >= 0.0 and int(beat/NAIL) != int(_last/NAIL):
		_sound.pitch_scale = 1.54+0.08*cos(4.6*t)
		_sound.play()
	_last = beat


func _sew(actor, t: float) -> void:
	var progress := fposmod(t, PERIOD)/PERIOD
	var pull := smoothstep(0.12, 0.55, progress)*(1.0-smoothstep(0.64, 1.0, progress))
	var step := floorf(t/PERIOD)+smoothstep(0.46, 0.93, progress)
	var hoop := Basis(Vector3.RIGHT, -0.34 + 0.07*pull) * Basis(Vector3.UP, 0.17*sin(step))
	_work.transform = Transform3D(hoop, Vector3(-0.016, 0.884 - actor.position.y, -0.423))
	actor.grasp(true, _work.transform * Vector3(-0.147, 0, 0), hoop.z, hoop.x)
	var stitch := _work.transform*Vector3(0.073, 0.008, 0.049*sin(1.47*step))
	var axis := Vector3(0.17+0.55*pull, 1, 0.06+0.54*pull).normalized()
	var finger := stitch + axis*(0.059+0.275*pull)
	var miss: Vector3 = actor.grasp(false, finger, axis, Vector3.DOWN+Vector3.FORWARD, 0.74)
	actor.tool.transform = Grip.frame(finger+miss, axis)
	var eye := finger + miss + axis*0.063
	var line := Grip.frame(stitch.lerp(eye,0.5),stitch.direction_to(eye))
	line.basis = line.basis.scaled_local(Vector3(1.,stitch.distance_to(eye),1.))
	_thread.transform = line
