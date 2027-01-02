extends RefCounted
## The soldier offers a forearm to the seated ward's attendant. The actual
## skinned arm, rather than a fixed world point, guides the compress.
## Watchmen walking on a splint put the crutch down with the injured foot.

const Embers := preload("res://levels/world/north_road/havens/embers.gd")
const Tailor := preload("res://levels/world/north_road/havens/tailor.gd")
const Pose := preload("res://levels/world/tavern/pose.gd")
const Craft := preload("res://levels/world/architecture.gd")
const Model := preload("res://player/class_model.gd")
const Grip := preload("res://player/grip_solver.gd")
const ROLES := [&"wounded", &"herbalist", &"limp"]
const ATTENDANT := Vector3(0.822, 0, -0.722)
const FACING := 109.0

var patient: Model
var _cloth: ShaderMaterial
var _settings: Node
var _planted := Vector3.INF


static func rest(parent: Node3D) -> void:
	_bench(parent, preload("res://assets/havens/chest.res"), "Seat", Vector3.ZERO, 0.486)


static func seat(q, x: float, z: float, yaw: float, attended := false) -> void:
	var watch = q.station(&"wounded", x, z, yaw, 1.14)
	rest(watch)
	if not attended:
		return
	# Both orientations use his right arm. Mirror the street placement
	# first, then place her and her work table in his frame of reference.
	var spot: Vector3 = watch.transform * ATTENDANT
	var nurse = q.station(&"herbalist", spot.x*q.side, spot.z, yaw+FACING*q.side)
	watch.partner = true
	nurse.tending = watch
	nurse.phase = watch.phase
	_bench(nurse, preload("res://assets/havens/remedies.res"), "Medicine", Vector3(0.786, 0, -0.24), 0.67)


static func _bench(parent: Node3D, mesh: ArrayMesh, label: String, p: Vector3, height: float) -> void:
	var bench := MeshInstance3D.new()
	bench.name = label
	bench.mesh = mesh
	bench.material_override = Tailor.FINISH
	bench.position = p
	bench.visibility_range_end = 108.0
	bench.lod_bias = 0.46
	parent.add_child(bench)
	if label == "Medicine":
		Embers.lamp(bench, Vector3(-0.066, 1.41, -0.435), 3.27, 0.878)
	Craft.solid(bench, Vector3.UP*height*0.5, Vector3(0.76, height, 0.486), "Frame")


func _init(actor) -> void:
	if actor.job == &"herbalist":
		actor.tool = actor.carry(preload("res://assets/havens/compress.res"), "Compress")
		return
	var seated: bool = actor.job == &"wounded"
	_cloth = ShaderMaterial.new()
	_cloth.shader = preload("res://assets/havens/linen.gdshader")
	_cloth.set_shader_parameter("fibres", preload("res://player/skin/relief.png"))
	var mesh := preload("res://assets/havens/dressing.res") if seated else preload("res://assets/havens/splint.res")
	Tailor.layer(actor, "Dressings", mesh, _cloth)
	_settings = actor.get_node("/root/Preferences")
	_settings.applied.connect(_gore)
	_gore()
	if not seated:
		actor.tool = actor.carry(preload("res://assets/havens/crutch.res"), "Crutch")


func _gore() -> void:
	_cloth.set_shader_parameter("stains", _settings.values.gore)


func _press(t: float) -> float:
	var beat := fposmod(t, 6.42)
	return smoothstep(0.44, 1.69, beat) * (1.0 - smoothstep(4.44, 5.84, beat))


func seated(actor, t: float, delta: float, attended: bool) -> void:
	var beat := sin(2.84*t+0.24*sin(t*4.2))
	var care := _press(t) if attended else 0.0
	var pain := smoothstep(0.57, 1.0, sin(t*0.99-0.64))
	Pose.sit(actor, delta, t*2.85, -0.23 if attended else 0.11*sin(t*1.35), 0.65+0.69*pain)
	var human = actor.human
	actor.torso.rotation.z = 0.093-0.08*care
	actor.head.rotation.x += -0.28 + 0.045*beat - 0.07*pain
	human.set_focus(0.27+0.64*pain)
	human.set_eyelids(maxf(0.19,pain))
	human.apply_pose(0.011*beat)
	var extension := Vector3(0.306, 0.846 + 0.009*beat, -0.634) if attended \
			else Vector3(-0.08, 0.824 + 0.016*beat, -0.346)
	actor.grasp(false, extension-Vector3.UP*actor.position.y, Vector3.LEFT if attended else Vector3.UP,
			Vector3.FORWARD if attended else Vector3.LEFT, 0.04)
	var support := Vector3(-0.03, 0.804+0.007*beat, -0.254) if attended else Vector3(0.087, 0.745, -0.31)
	actor.grasp(true, support-Vector3.UP*actor.position.y, Vector3.UP, Vector3.RIGHT, 0.13)


func prepare(actor, t: float) -> void:
	var breath := sin(t*2.05)
	if actor.job == &"herbalist":
		var press := _press(t)
		actor.torso.rotation = Vector3(-0.29 - 0.37*press + 0.03*breath, -0.21*(1.-press), 0.02)
		actor.head.rotation = Vector3(-0.47+0.15*press, -0.09+0.057*sin(t*3.1), -0.081)
	else:
		var rest: float = sin(TAU*actor.stride.phase)*actor.gait
		actor.torso.rotation = Vector3(-0.24 - 0.11*rest + 0.028*breath, -0.08*rest, -0.131-0.12*rest)
		actor.head.rotation = Vector3(-0.16 - 0.093*rest, 0.13*sin(1.09*t), -0.043+0.053*rest)


func operate(actor, t: float) -> void:
	if actor.job == &"herbalist":
		_bandage(actor, t)
	else:
		_support(actor, t)


func _bandage(actor, t: float) -> void:
	var contact := Vector3(0.07, 0.934, -0.51)
	if is_instance_valid(patient):
		var bone := patient.human.skeleton
		var forearm := bone.get_bone_global_pose(bone.find_bone("RightForearm"))
		contact = actor.to_local(bone.to_global(forearm * Vector3(0, -0.135, -0.019)))
	var press := _press(t)
	var wipe := 0.049*sin(t*4.5)*press
	var target := contact + Vector3(wipe, 0.107, 0.0)
	var palm := Vector3(0.285, 0.971, -0.293).lerp(target, press)
	palm.y += 0.107*sin(PI*press)
	var slip: Vector3 = actor.grasp(false, palm, Vector3.RIGHT, Vector3.DOWN, 0.15)
	actor.tool.position = palm + slip
	actor.grasp(true, contact+Vector3(-0.137, 0.043, 0.034), Vector3.RIGHT, Vector3.FORWARD, 0.16)


func _support(actor, t: float) -> void:
	var human = actor.human
	var rig: Skeleton3D = human.skeleton
	var shoulder := rig.get_bone_global_pose(rig.find_bone("RightArm")).origin
	var pad: Vector3 = actor.rig.position + shoulder*human.scale + Vector3(0.049, -0.134, -0.042)
	var phase: float = actor.stride.phase
	# Match the distance travelled during support. The ferrule only moves
	# forward while the left leg is in the air.
	var free := smoothstep(0.57, 1.0, phase)
	var dz: float = (phase-free-0.284)*actor.stride.stride_length*human.scale.z
	var tip := Vector3(0.411, sin(PI*free)*0.103*actor.gait - actor.position.y, -0.152 + dz*actor.gait)
	# Kneeling into a painful step shortens the gait. Preserve the actual
	# contact until lift-off even as the stride length changes.
	if actor.gait < 0.62 or phase > 0.73:
		_planted = Vector3.INF
	else:
		var goal: Vector3 = actor.to_global(tip)
		if not _planted.is_finite() or _planted.distance_to(goal) > 0.18:
			_planted = goal
		tip = actor.to_local(_planted).lerp(tip, smoothstep(0.57, 0.73, phase))
	var pose := Grip.frame(tip, tip.direction_to(pad))
	pose.basis = pose.basis.scaled_local(Vector3(1.0, tip.distance_to(pad)/1.3, 1.0))
	actor.tool.transform = pose
	actor.grasp(false, pose * Vector3(0, 0.866, 0), -pose.basis.z, Vector3.DOWN)
	actor.grasp(true, Vector3(0.031, 1.145*human.scale.y + 0.008*sin(t*2.05), -0.307), Vector3.UP, Vector3.RIGHT)
