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

var carries_staff: bool
var phase := 0.0
var gait := 0.0


func _init(base_class: String) -> void:
	name = "Model"
	carries_staff = base_class == "Mage"
	rig = MODELS[base_class].instantiate()
	add_child(rig)


func animate_stride(speed: float, delta: float) -> void:
	gait = move_toward(gait, clampf(speed / 5.0, 0.0, 1.0), delta * 6.0)
	phase = fmod(phase + (7.0 + speed * 1.25) * delta, TAU)
	var swing := sin(phase) * gait
	left_thigh.rotation.x = 0.63 * swing + 0.17 * gait
	right_thigh.rotation.x = -0.63 * swing + 0.17 * gait
	left_thigh.get_node("LeftShin").rotation.x = -gait * (0.13 + maxf(0, cos(phase)) * 0.92)
	right_thigh.get_node("RightShin").rotation.x = -gait * (0.13 + maxf(0, -cos(phase)) * 0.92)
	left_arm.rotation.x = -0.56 * swing - 0.13 * gait
	right_arm.rotation.x = 0.12 * swing if carries_staff else 0.56 * swing - 0.13 * gait
	left_arm.get_node("LeftForearm").rotation.x = 0.52 * gait
	right_arm.get_node("RightForearm").rotation.x = 0.15 * gait if carries_staff else 0.52 * gait
	torso.rotation.y = 0.095 * swing
	torso.rotation.x = -0.15 * gait
	torso.get_node("Cape").rotation.x = -0.42 * gait + 0.065 * sin(phase * 2.0) * gait
	position.y = 0.055 * swing * swing
