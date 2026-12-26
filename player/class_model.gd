extends Node3D

## All three GLBs use the same articulated limb hierarchy.
const MODELS := {
	"Warrior": preload("res://player/knight.glb"),
	"Rogue": preload("res://player/rogue.glb"),
	"Mage": preload("res://player/mage.glb"),
}

var rig: Node3D
@onready var left_thigh: Node3D = rig.get_node("LeftThigh")
@onready var right_thigh: Node3D = rig.get_node("RightThigh")
@onready var torso: Node3D = rig.get_node("Torso")
@onready var left_arm: Node3D = torso.get_node("LeftArm")
@onready var right_arm: Node3D = torso.get_node("RightArm")
@onready var left_shin: Node3D = left_thigh.get_node("LeftShin")
@onready var right_shin: Node3D = right_thigh.get_node("RightShin")
@onready var left_forearm: Node3D = left_arm.get_node("LeftForearm")
@onready var right_forearm: Node3D = right_arm.get_node("RightForearm")
@onready var cape: Node3D = torso.get_node("Cape")

var carries_staff: bool
var phase := 0.0
var gait := 0.0
var _jump := 0.0
var _air_time := 0.0


func _init(base_class: String) -> void:
	name = "Model"
	carries_staff = base_class == "Mage"
	rig = MODELS[base_class].instantiate()
	add_child(rig)


func animate_motion(speed: float, delta: float, jumping: bool) -> void:
	gait = move_toward(gait, clampf(speed / 5.0, 0.0, 1.0), delta * 6.0)
	phase = fmod(phase + (7.0 + speed * 1.25) * delta, TAU)
	var swing := sin(phase) * gait
	left_thigh.rotation.x = 0.63 * swing + 0.17 * gait
	right_thigh.rotation.x = -0.63 * swing + 0.17 * gait
	left_shin.rotation.x = -gait * (0.13 + maxf(0, cos(phase)) * 0.92)
	right_shin.rotation.x = -gait * (0.13 + maxf(0, -cos(phase)) * 0.92)
	left_arm.rotation.x = -0.56 * swing - 0.13 * gait
	right_arm.rotation.x = 0.12 * swing if carries_staff else 0.56 * swing - 0.13 * gait
	left_forearm.rotation.x = 0.52 * gait
	right_forearm.rotation.x = 0.15 * gait if carries_staff else 0.52 * gait
	torso.rotation.y = 0.095 * swing
	torso.rotation.x = -0.15 * gait
	cape.rotation.x = -0.42 * gait + 0.065 * sin(phase * 2.0) * gait
	position.y = 0.055 * swing * swing
	_animate_jump(jumping, delta)


func _animate_jump(jumping: bool, delta: float) -> void:
	_jump = move_toward(_jump, 1.0 if jumping else 0.0, delta * 8.0)
	left_arm.rotation.z = -0.85 * _jump
	right_arm.rotation.z = 0.52 * _jump
	if _jump == 0.0:
		_air_time = 0.0
		return
	# Tuck one knee on takeoff, then extend the legs before touching down.
	_air_time += delta
	var tuck := 1.0 - smoothstep(0.48, 1.0, _air_time)
	left_thigh.rotation.x = lerpf(left_thigh.rotation.x, 0.18 + 1.1 * tuck, _jump)
	right_thigh.rotation.x = lerpf(right_thigh.rotation.x, -0.28 * tuck, _jump)
	left_shin.rotation.x = lerpf(left_shin.rotation.x, -0.32 - 1.33 * tuck, _jump)
	right_shin.rotation.x = lerpf(right_shin.rotation.x, -0.92 * tuck, _jump)
	left_arm.rotation.x = lerpf(left_arm.rotation.x, -0.6 * tuck, _jump)
	right_arm.rotation.x = lerpf(right_arm.rotation.x, 0.88 * tuck, _jump)
	left_forearm.rotation.x = lerpf(left_forearm.rotation.x, 0.5, _jump)
	right_forearm.rotation.x = lerpf(right_forearm.rotation.x, 0.9, _jump)
	torso.rotation.x = lerpf(torso.rotation.x, -0.27 * tuck, _jump)
	cape.rotation.x = lerpf(cape.rotation.x, -0.52, _jump)
