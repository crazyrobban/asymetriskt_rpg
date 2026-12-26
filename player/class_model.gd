extends Node3D

## All three GLBs use the same articulated limb hierarchy.
const Punch := preload("res://player/punch.gd")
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
var crouch := 0.0
var _jump := 0.0
var _air_time := 0.0


func _init(base_class: String) -> void:
	name = "Model"
	carries_staff = base_class == "Mage"
	rig = MODELS[base_class].instantiate()
	add_child(rig)


func animate_motion(speed: float, delta: float, jumping: bool, sneaking: bool,
		punch_progress := 1.0) -> void:
	gait = move_toward(gait, clampf(speed / 5.0, 0.0, 1.0), delta * 6.0)
	crouch = move_toward(crouch, 1.0 if sneaking else 0.0, delta * 5.0)
	var cadence := lerpf(7.0 + speed * 1.25, 6.0, crouch)
	phase = fmod(phase + cadence * delta, TAU)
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
	_animate_sneak(swing)
	rig.position.z = 0.0
	if punch_progress < Punch.RECOVERED:
		_animate_punch(punch_progress)


func _animate_punch(progress: float) -> void:
	# The Mage jabs with the free hand and keeps the staff upright.
	var arm := left_arm if carries_staff else right_arm
	var forearm := left_forearm if carries_staff else right_forearm
	var side := -1.0 if carries_staff else 1.0
	var guard := smoothstep(0.0, 0.15, progress) * (1.0 - smoothstep(0.54, Punch.RECOVERED, progress))
	var extension := smoothstep(0.14, Punch.IMPACT, progress) * (1.0 - smoothstep(0.38, 0.61, progress))
	var windup := guard - extension
	# Step into the blow without shifting the collision body or camera.
	var step := extension * (1.0 - _jump) * (1.0 - crouch)
	rig.position.z = -0.25 * extension
	position.y -= 0.06 * step
	var lead_leg := right_thigh if carries_staff else left_thigh
	var lead_shin := right_shin if carries_staff else left_shin
	var back_leg := left_thigh if carries_staff else right_thigh
	lead_leg.rotation.x += 0.44 * step
	lead_shin.rotation.x -= 0.68 * step
	back_leg.rotation.x -= 0.35 * step
	torso.rotation.y += side * (0.50 * extension - 0.29 * windup)
	torso.rotation.x -= 0.32 * extension
	arm.rotation.z = lerpf(arm.rotation.z, side * (0.48 * windup - 0.11 * extension), guard)
	arm.rotation.x = lerpf(arm.rotation.x, 0.08 + 1.36 * extension - torso.rotation.x, guard)
	forearm.rotation.x = lerpf(forearm.rotation.x, 1.91 - 1.78 * extension, guard)
	if not carries_staff:
		left_arm.rotation.x = lerpf(left_arm.rotation.x, 0.32 - 0.57 * extension, guard)
		left_forearm.rotation.x = lerpf(left_forearm.rotation.x, 1.86, guard)
	cape.rotation.x -= 0.21 * extension


func _animate_sneak(swing: float) -> void:
	left_thigh.rotation.z = -0.18 * crouch
	right_thigh.rotation.z = 0.18 * crouch
	if crouch == 0.0:
		return
	# Bend the knees under the hips and carry the torso low, even at rest.
	position.y -= 0.27 * crouch
	torso.rotation.x = lerpf(torso.rotation.x, -0.55, crouch)
	cape.rotation.x = lerpf(cape.rotation.x, 0.19, crouch)
	left_thigh.rotation.x = lerpf(left_thigh.rotation.x, 1.14 + 0.75 * swing, crouch)
	right_thigh.rotation.x = lerpf(right_thigh.rotation.x, 1.14 - 0.75 * swing, crouch)
	left_shin.rotation.x = lerpf(left_shin.rotation.x, -1.96 - 0.32 * swing, crouch)
	right_shin.rotation.x = lerpf(right_shin.rotation.x, -1.96 + 0.32 * swing, crouch)
	left_arm.rotation.z -= 0.35 * crouch
	right_arm.rotation.z += 0.35 * crouch
	left_arm.rotation.x = lerpf(left_arm.rotation.x, 0.22 - 0.74 * swing, crouch)
	left_forearm.rotation.x = lerpf(left_forearm.rotation.x, 1.04, crouch)
	if carries_staff:
		# Tilt the long staff clear of the ground.
		right_arm.rotation.x = lerpf(right_arm.rotation.x, 1.04, crouch)
		right_forearm.rotation.x = lerpf(right_forearm.rotation.x, 0.32, crouch)
	else:
		right_arm.rotation.x = lerpf(right_arm.rotation.x, 0.34 + 0.74 * swing, crouch)
		right_forearm.rotation.x = lerpf(right_forearm.rotation.x, 1.04, crouch)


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
