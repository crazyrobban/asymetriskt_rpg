extends "res://player/class_model.gd"
## Only the neighbours in sight have a skeleton. Each is driven by the
## player's planted-foot gait and dressed for one job for their whole shift.

const Tailor := preload("res://levels/world/north_road/havens/tailor.gd")
const Grip := preload("res://player/grip_solver.gd")
const Workshop := preload("res://levels/world/north_road/havens/workshop.gd")
const Grief := preload("res://levels/world/north_road/havens/grief.gd")
const Care := preload("res://levels/world/north_road/havens/care.gd")
const Harvest := preload("res://levels/world/north_road/havens/harvest.gd")
const Fireside := preload("res://levels/world/north_road/havens/fireside.gd")
const Benchwork := preload("res://levels/world/north_road/havens/benchwork.gd")
const Sounds := preload("res://levels/world/north_road/havens/street_sounds.gd")
const Greeting := preload("res://levels/world/north_road/havens/greeting.gd")
const Procession := preload("res://levels/world/north_road/havens/procession.gd")
const Windlass := preload("res://levels/world/north_road/havens/windlass.gd")
const Dig := preload("res://levels/world/north_road/havens/dig.gd")
const Distant := preload("res://levels/world/north_road/havens/distant.gd")
const LOADS := {
	&"basket": preload("res://assets/havens/basket.res"),
	&"porter": preload("res://assets/havens/firewood.res"),
	&"water": preload("res://assets/havens/pail.res"),
	&"sweep": preload("res://assets/havens/broom.res"),
	&"patrol": preload("res://assets/havens/pike.res"),
	&"guard": preload("res://assets/havens/pike.res"),
}

var job: StringName
var tool: MeshInstance3D
var hardship: int
var dye: int
var bench: Workshop
var grief: Grief
var care: Care
var field: Harvest
var fireside: Fireside
var artisan: Benchwork
var greeting: Greeting
var windlass: Windlass
var sexton: Dig
var detail: Distant
var _attention := 0.0
var _brush := -1.0
var _hands: MeshInstance3D


func _init(task: StringName, seed_value: int, distress: int) -> void:
	var profile := Tailor.profile(task, seed_value)
	super(profile["class"], profile.look)
	dye = profile.dye
	job = task
	hardship = distress
	if job in Greeting.RESIDENTS:
		greeting = Greeting.new(job, seed_value, distress)
	if job == &"mourner":
		# The skeleton caches the expression indices on entry to the tree.
		human.get_node("Rig/Skeleton3D/Face").mesh = preload("res://assets/havens/maren.res")
		name = "Maren"


func _ready() -> void:
	super()
	var base := human.skeleton.get_children()
	Tailor.dress(self, job, dye, hardship)
	detail = Distant.new(self, base)
	human.add_to_group(&"weather_residents")
	for piece in ["Livery", "StrawHat", "Cap", "Dirndl", "Apron"]:
		var garment := human.skeleton.get_node_or_null(piece) as MeshInstance3D
		if garment:
			human.rain_layers.append(garment)
	_hands = human.skeleton.get_node("Gloves")
	if not _hands.visible:
		_hands = human.skeleton.get_node("Hands")
	if job in LOADS:
		tool = carry(LOADS[job], "Cargo")
	elif job in Workshop.TOOLS:
		bench = Workshop.new(self)
	elif job == &"mourner":
		grief = Grief.new(self)
	elif job in Care.ROLES:
		care = Care.new(self)
	elif job in Harvest.TOOLS:
		field = Harvest.new(self)
	elif job in [&"warm", &"supper"]:
		fireside = Fireside.new(self)
	elif job in [&"cobbler", &"mend"]:
		artisan = Benchwork.new(self)
	elif job == &"sexton":
		sexton = Dig.new(self)
	elif job == &"draw":
		windlass = Windlass.new(get_parent())


func carry(mesh: ArrayMesh, label: String) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = label
	part.mesh = mesh
	part.material_override = Tailor.FINISH
	part.lod_bias = 0.46
	add_child(part)
	return part


func work(t: float, delta: float, speed: float, observer: Vector3, partner: bool,
		sidestep := 0.0) -> void:
	if fireside:
		fireside.seated(self, t, delta, observer)
		return
	if artisan:
		artisan.seated(self, t, delta, observer)
		return
	if grief:
		grief.pose(self, t, delta)
		return
	if job == &"wounded":
		care.seated(self, t, delta, partner)
		return
	var travel := global_basis * Vector3(sidestep, 0.0, -speed)
	speed = travel.length()
	var gaze := 0.16 * sin(t*0.86) + 0.07 * sin(t*1.98)
	var breath := sin(t*2.15)
	gait = move_toward(gait, minf(speed*2.2, 1.0), delta*4.5)
	if job == &"limp":
		# Yield at the knee while the left foot and crutch bear weight.
		crouch = 0.059 + gait * 0.263 * smoothstep(-0.4, 0.94, sin(TAU*stride.phase+0.29))
	elif sexton:
		crouch = sexton.bend(t)
	stride.pose(self, speed, delta, travel, 1.0, Vector3.UP, 0.0)
	var near := smoothstep(0.1, 0.9, -observer.z) * (1.0 - smoothstep(2.6, 6.7, observer.length()))
	_attention = lerpf(_attention, clampf(atan2(-observer.x, -observer.z), -1.02, 1.02)*near, 1.0-exp(-5.3*delta))
	var swing := sin(TAU*stride.phase)
	head.rotation = Vector3(0.025 * breath - 0.042, gaze + _attention, 0.021*sin(t*1.1))
	stride.steady_head(head, 1.0)
	torso.rotation.x -= hardship * 0.035
	match job:
		&"basket", &"porter":
			torso.rotation.x += 0.041
			head.rotation.x -= 0.063
		&"bearer":
			torso.rotation.x -= 0.102 + 0.025*sin(t*7.31)
			head.rotation.x -= 0.19
		&"talk":
			_converse(t, partner)
		&"sweep":
			torso.rotation = Vector3(-0.257 + 0.042*cos(5.2*t), 0.52*sin(2.6*t) - 0.075, 0.027*sin(2.6*t))
			head.rotation = Vector3(-0.26, 0.08*sin(2.6*t), 0.045)
		&"guard", &"patrol":
			head.rotation.y += 0.35*sin(t*0.97) * (1.0-near)
			torso.rotation.x += 0.047
	if bench:
		bench.prepare(self, t)
	elif care:
		care.prepare(self, t)
	elif field:
		field.prepare(self, t)
	elif sexton:
		sexton.prepare(self)
	elif windlass:
		windlass.prepare(self, t)
	var fist := greeting.pose(self, delta, observer) if greeting else 0.0
	human.pose_details(1.0, 0.0, maxf(fist, stride.curl))
	human.set_focus(0.23 * hardship - 0.39 * near)
	human.blink(delta)
	human.apply_pose(0.006 * breath)
	human.shape_knees()
	human.hair_motion.advance(delta, speed)
	if bench:
		bench.operate(self)
	elif care:
		care.operate(self, t)
	elif field:
		field.operate(self, t, swing)
	elif sexton:
		sexton.operate(self)
	elif windlass:
		windlass.operate(self)
	elif job == &"bearer":
		Procession.carry(self, t, partner)
	elif tool:
		_hold(t, swing, breath)


func _converse(t: float, partner: bool) -> void:
	var turn := sin(t*0.89) * (-1.0 if partner else 1.0)
	var talking := smoothstep(-0.13, 0.3, turn)
	var beat := 0.5 + 0.5 * sin(t*4.26)
	var emphasis := talking * (0.53 + 0.47 * beat)
	torso.rotation.y += 0.13 * cos(t*2.11) * talking
	head.rotation.x += -0.095 * talking + 0.112 * sin(t*4.1) * (1.0 - talking)
	right_arm.rotation = Vector3(0.45*emphasis, 0.4*emphasis, 0.16)
	right_forearm.rotation = Vector3(0.26 + 1.36*emphasis, -0.19, 0)
	right_hand.rotation = Vector3(-0.19, 1.72*emphasis, -0.14)
	left_forearm.rotation = Vector3(0.19 + maxf(0, turn)*0.63, -0.38, 0.0)


func _hold(t: float, swing: float, breath: float) -> void:
	var s := human.scale.y
	var lift := rig.position.y + 0.007*breath + absf(swing)*0.009*gait
	match job:
		&"basket", &"porter":
			var basket := job == &"basket"
			var pose := Basis(Vector3.UP, torso.rotation.y*0.56) * Basis(Vector3.BACK, swing*gait*0.048)
			tool.transform = Transform3D(pose, Vector3(0.0, (0.84 if basket else 0.997)*s + lift, -0.414))
			for sign_value: int in [-1, 1]:
				var grip := Vector3(0.269*sign_value, 0.243, 0) if basket else Vector3(0.208*sign_value, -0.012, 0.014)
				grasp(sign_value < 0, tool.transform * grip, -pose.z, pose.y if basket else pose.x * -sign_value)
		&"water":
			var tilt := 0.22 * swing * gait + 0.031*sin(t*3.21)
			var handle := Vector3(0.405, s*0.913 + lift, -0.025 - 0.205*swing*gait)
			tool.transform = Transform3D(Basis(Vector3.RIGHT, tilt)*Basis(Vector3.UP, PI/2), handle)
			tool.position += grasp(false, handle, Vector3.FORWARD, Vector3.UP)
		&"sweep":
			var cycle := fposmod(2.6*t, TAU)
			if _brush >= 0.0 and _brush < 2.04 and cycle >= 2.04:
				var clip: AudioStream = Sounds.BRUSH[floori(t*2.6/TAU) % 2]
				Sounds.cue(self, clip, Vector3(-0.2, 0.1, -0.67), -15.0, 10.0, 0.91+0.07*sin(t))
			_brush = cycle
			var stroke := sin(cycle)
			var clear := maxf(0, cos(2.6*t))
			var tip := Vector3(-0.18 - stroke*0.36, 0.008 + 0.072*clear - position.y, -0.668 + 0.046*stroke)
			var shoulder := Vector3(0.102 - 0.049*stroke, 1.35*s, -0.372)
			var shaft := tip.direction_to(shoulder)
			tool.transform = Grip.frame(tip, shaft)
			grasp(false, tip + shaft*1.36*s, shaft)
			grasp(true, tip + shaft*1.131*s, shaft)
		&"guard", &"patrol":
			var angle := 0.056 + gait*(0.25 + 0.069*swing)
			var staff := Vector3(0.39 + 0.023*gait*swing, 0.003 - position.y + 0.115*gait, -0.214 - angle)
			var pose := Basis(Vector3.RIGHT, angle) * Basis(Vector3.BACK, 0.048)
			tool.transform = Transform3D(pose, staff)
			grasp(false, staff + pose.y * 1.18*s, pose.y)


# Match the player's palm centre in unscaled skeleton coordinates. The
# tool stays rigid as the stance, breathing and arm lengths change.
func grasp(left: bool, point: Vector3, shaft: Vector3, edge := Vector3.FORWARD, curl := 0.27) -> Vector3:
	var handle := (point - rig.position) / human.scale
	Grip.fit(human, Grip.frame(handle, shaft, edge), left, 0.0)
	var side := "Left" if left else "Right"
	for part in [_hands, human.skeleton.get_node("Shirt")]:
		part.set_blend_shape_value(part.find_blend_shape_by_name("Relax_" + side), 0.0)
	_hands.set_blend_shape_value(_hands.find_blend_shape_by_name("Clench_" + side), curl)

	var rigging := human.skeleton
	var palm := rigging.get_bone_global_pose(rigging.find_bone(side + "Hand"))
	var grip := palm * human.grip_offset(-1.0 if left else 1.0)
	return rig.position + grip * human.scale - point
