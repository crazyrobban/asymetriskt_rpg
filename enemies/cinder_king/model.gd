extends Node3D
## The animation clock advances with physics. Weapon traces, wing launches
## and the visible rig all sample the same pose, including during blends.

const Gaze := preload("res://enemies/cinder_king/gaze.gd")
const FINISH := {
	&"Cinder": preload("res://enemies/cinder_king/furnace.tres"),
	&"Membrane": preload("res://enemies/cinder_king/membrane.tres"),
	&"Blaze": preload("res://enemies/cinder_king/blaze.tres"),
}
# Distances in bind space from the forward fist, along Greatsword's local Y.
const TIP := 1.29
const GUARD := 0.11
const STRIDE := 0.70
const PIVOT := 2.0 * PI / 3.0
const FPS := 30.0
const MOUTH := Vector3(0.0, 1.108, -0.315)

var _materials: Array[ShaderMaterial] = []
var _body: ShaderMaterial
var _hurt := 0.0
var _blade: int
var _claws: Array[int] = []
var _feet: Array[int] = []
var _heel := 0.0
var _head: int
var _jaw: int
var _palate: Vector3
var _chin: Vector3
@onready var rig: Skeleton3D = $ImpRig/Skeleton3D
@onready var player: AnimationPlayer = $AnimationPlayer
@onready var gaze := Gaze.new(rig)


func _ready() -> void:
	rig.add_child(gaze)
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	player.playback_default_blend_time = 0.15
	_blade = rig.find_bone(&"Greatsword")
	_head = rig.find_bone(&"Head")
	_jaw = rig.find_bone(&"Mandible")
	_palate = rig.get_bone_global_rest(_head).affine_inverse() * MOUTH
	_chin = rig.get_bone_global_rest(_jaw).affine_inverse() * MOUTH
	for side: String in ["L", "R"]:
		_claws.append(rig.find_bone("Ray0." + side))
		_feet.append(rig.find_bone("Foot." + side))
	_heel = rig.get_bone_global_rest(_feet[0]).origin.y
	for key: StringName in FINISH:
		var mesh: MeshInstance3D = rig.get_node(NodePath(key))
		var material: ShaderMaterial = FINISH[key].duplicate()
		_materials.append(material)
		mesh.material_override = material
		# The sculpt needs its fine loops in the close-up. At combat range
		# use the imported body LOD and preserve the thin edges of the wings.
		mesh.lod_bias = 0.19 if key == &"Cinder" else 2.0
		if key == &"Cinder":
			_body = material
		elif key == &"Blaze":
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mesh.extra_cull_margin = 1.0
		elif key == &"Membrane":
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	play(&"Dormant", 0.0)
	gaze.bind_face(_body)


func play(clip: StringName, blend := 0.15) -> void:
	player.play(clip, blend)
	player.advance(0.0)


func advance(delta: float) -> void:
	player.advance(delta)


func fade_hit(delta: float) -> void:
	if _hurt > 0.0:
		_hurt = move_toward(_hurt, 0.0, delta * 4.7)
		_body.set_shader_parameter(&"hurt", _hurt)


func heat(charge: float, fury: float, ash: float, awake: float) -> void:
	for material in _materials:
		material.set_shader_parameter(&"charge", charge)
		material.set_shader_parameter(&"fury", fury)
		material.set_shader_parameter(&"ash", ash)
		material.set_shader_parameter(&"awake", awake)


func hurt(point: Vector3) -> void:
	_hurt = 1.0
	_body.set_shader_parameter(&"contact", rig.to_local(point))
	_body.set_shader_parameter(&"hurt", _hurt)


func summon(progress: float) -> void:
	_body.set_shader_parameter(&"summon", progress)


func weapon_frame() -> Transform3D:
	return rig.global_transform * rig.get_bone_global_pose(_blade)


func ankle(index: int) -> Transform3D:
	return rig.global_transform * rig.get_bone_global_pose(_feet[index])


func flight_height() -> float:
	var y := minf(ankle(0).origin.y, ankle(1).origin.y)
	return maxf(0.0, y - global_position.y - _heel * scale.y)


func mouth() -> Vector3:
	var upper := rig.get_bone_global_pose(_head) * _palate
	var lower := rig.get_bone_global_pose(_jaw) * _chin
	return rig.to_global((upper + lower) * 0.5)


func claw(right: bool) -> Vector3:
	return rig.to_global(rig.get_bone_global_pose(_claws[int(right)]).origin)
