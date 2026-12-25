extends Node3D

var phase := 0.0
var gait := 0.0


func animate_stride(speed: float, delta: float) -> void:
	gait = move_toward(gait, clampf(speed / 5.0, 0.0, 1.0), delta * 6.0)
	phase = fmod(phase + (7.0 + speed * 1.25) * delta, TAU)
	var swing := sin(phase) * gait
	$LeftThigh.rotation.x = 0.63 * swing + 0.17 * gait
	$RightThigh.rotation.x = -0.63 * swing + 0.17 * gait
	$LeftThigh/LeftShin.rotation.x = -gait * (0.13 + maxf(0, cos(phase)) * 0.92)
	$RightThigh/RightShin.rotation.x = -gait * (0.13 + maxf(0, -cos(phase)) * 0.92)
	$Torso/LeftArm.rotation.x = -0.56 * swing - 0.13 * gait
	$Torso/RightArm.rotation.x = 0.56 * swing - 0.13 * gait
	$Torso/LeftArm/LeftForearm.rotation.x = 0.52 * gait
	$Torso/RightArm/RightForearm.rotation.x = 0.52 * gait
	$Torso.rotation.y = 0.095 * swing
	$Torso.rotation.x = -0.15 * gait
	$Torso/Cape.rotation.x = -0.42 * gait + 0.065 * sin(phase * 2.0) * gait
	position.y = 0.055 * swing * swing
