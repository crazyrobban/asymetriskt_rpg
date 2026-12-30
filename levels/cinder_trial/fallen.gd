extends RefCounted
## A visual ending for a failed trial. Release the drawn props and fold
## the avatar onto one knee without touching the actual gear or world drops.

const Model := preload("res://player/class_model.gd")
const Sound := preload("res://enemies/cinder_king/sound.gd")
const WOOD := preload("res://assets/audio/footsteps/wood_02.ogg")
const DROP := 0.54
const POSE := {
	"Hips": Vector3.ZERO,
	"LeftThigh": Vector3(1.69, 0.26, 0.0), "LeftShin": Vector3(-1.79, 0, 0),
	"LeftFoot": Vector3(0.10, 0, 0), "LeftToes": Vector3.ZERO,
	"RightThigh": Vector3(0.22, -0.12, 0.07), "RightShin": Vector3(-1.845, 0, 0),
	"RightFoot": Vector3(-0.80, 0, 0), "RightToes": Vector3.ZERO,
	"Torso": Vector3(-0.89, -0.16, -0.12), "Head": Vector3(-0.64, 0.23, -0.10),
	"RightArm": Vector3(0.68, 0.16, 0.23), "RightForearm": Vector3(0.36, 0.23, -0.06),
	"RightHand": Vector3(-0.29, -0.15, -0.12),
	"LeftArm": Vector3(0.57, -0.3, -0.21), "LeftForearm": Vector3(1.24, -0.48, 0.37),
	"LeftHand": Vector3(-0.44, -0.81, -0.08),
}

var _actor: Model
var _start: Dictionary[Node3D, Quaternion] = {}
var _from: Dictionary[Node3D, Transform3D] = {}
var _floor: Dictionary[Node3D, Transform3D] = {}
var _time := 0.0


func _init(actor: Model) -> void:
	_actor = actor
	var human := actor.human
	var rig := human.skeleton
	for name: String in POSE:
		var joint: Node3D = human.get_node(name)
		_start[joint] = rig.get_bone_pose_rotation(rig.find_bone(name))
	if human.drawn_id:
		_release(human.weapon, 1.0)
		if human.off_weapon:
			_release(human.off_weapon, -1.0)
	human.stow = 1.0
	human.main_target = Transform3D.IDENTITY
	human.left_target = Transform3D.IDENTITY
	human.spacing = 0.0
	human.show()


func _release(prop: Node3D, side: float) -> void:
	_from[prop] = prop.global_transform
	# All grip origins run along +Y. Rest the low side of the mesh on the
	# stone, including the deep handles on the back of a shield.
	var low := 0.0
	for part: MeshInstance3D in prop.find_children("*", "MeshInstance3D", true, false):
		var local := prop.global_transform.affine_inverse() * part.global_transform
		low = minf(low, (local * part.get_aabb()).position.z)
	var at := Transform3D(_actor.global_basis, _actor.get_parent_node_3d().global_position)
	var face := Basis(Vector3.UP, -side * 0.85) * Basis(Vector3.RIGHT, -PI * 0.5)
	_floor[prop] = at * Transform3D(face, Vector3(side * 0.69, 0.008 - low, -0.32))
	prop.top_level = true


func advance(delta: float, sound: Sound) -> void:
	if _time >= 1.7:
		return
	_time += delta
	var t := smoothstep(0.0, 0.72, _time)
	var fall := smoothstep(0.12, 1.08, _time)
	var human := _actor.human
	human.position = human.position.lerp(Vector3.ZERO, t)
	human.quaternion = human.quaternion.slerp(Quaternion.IDENTITY, t)
	for node: Node3D in _start:
		var lag := fall if node == _actor.torso or node == _actor.head else t
		node.quaternion = _start[node].slerp(Quaternion.from_euler(POSE[node.name]), lag)
	# Swing the trailing boot up as it rolls from sole to toe.
	var lift := sin(PI * t) * 0.48
	_actor.right_shin.rotation.x -= lift
	# Delay the toe roll until the shin has cleared the floor.
	var roll := smoothstep(0.0, 0.13, t) * (1.0 - smoothstep(0.13, 0.39, t))
	human.get_node("RightFoot").rotation.x += lift + 0.19 * roll
	human.pose_details(1.0, 0.0)
	human.set_eyelids(t)
	human.apply_pose()
	human.shape_knees()
	var rig := human.skeleton
	var knee := rig.get_bone_global_pose(rig.find_bone("RightShin")).origin.y
	var heel := rig.get_bone_global_pose(rig.find_bone("LeftFoot")).origin.y
	_actor.position.y = -minf(knee - 0.08, heel - 0.092) * human.scale.y
	human.hair_motion.advance(delta, 0.0)
	if human.cloak:
		human.cloak.advance(delta, 0.0, (0.04 - _actor.position.y) / human.scale.y, 1.0, Vector3.UP)
	if _from.is_empty():
		human.fit_weapon(1.0)
	for prop: Node3D in _from:
		var duration := DROP if prop == human.weapon else DROP + 0.08
		var p := clampf(_time / duration, 0.0, 1.0)
		var a := _from[prop]
		var b := _floor[prop]
		var pose := a.interpolate_with(b, smoothstep(0.0, 1.0, p))
		pose.origin.y = lerpf(a.origin.y, b.origin.y, p * p)
		prop.global_transform = pose
		if _time >= duration and _time - delta < duration:
			var wood := prop.name in [&"Staff", &"Torch"]
			sound.play(WOOD if wood else Sound.CLANG, pose.origin, -11.0, 1.18 if wood else 0.82)
