extends RefCounted
## Right-handed diagonal cut. Keys are fractions of the attack clock.
const WINDUP := 0.23
const FOLLOW := 0.59
const READY := 0.92
const GUARD := 0.13
const TIP := 0.962
const DAMAGE := 30
const EFFECTIVE_MASS := 1.55


static func pose(model, progress: float, swing: float, guard: float) -> float:
	var arm: Node3D = model.right_arm
	var elbow: Node3D = model.right_forearm
	var hand: Node3D = model.right_hand
	var torso: Node3D = model.torso
	var draw := smoothstep(0.0, WINDUP, progress)
	var cut := smoothstep(WINDUP, FOLLOW, progress)
	var recover := smoothstep(FOLLOW, READY, progress)
	var weight := draw * (1.0 - recover)
	var drop := smoothstep(WINDUP - 0.04, FOLLOW - 0.07, progress)
	var through := maxf(0.0, sin(PI * cut))
	var pitch := torso.rotation.x
	var stance := Vector3(0.27 + swing * 0.09, -0.21, 0.19)
	var wrist := Vector3(-0.45, -0.28, 0.3)
	stance = stance.lerp(Vector3(0.68, 0.16, 0.23), guard)
	wrist = wrist.lerp(Vector3(-0.55, 0.52, -0.12), guard)
	# Counter-rotate the shoulders through the swing while retaining footwork.
	torso.rotation.y = lerpf(torso.rotation.y, lerpf(-0.47, 0.73, cut), weight)
	torso.rotation.x = lerpf(pitch, -0.04 - 0.2 * through - 0.15 * cut + 0.65 * pitch, weight)
	arm.rotation = stance.lerp(Vector3(1.20 - 0.60 * drop + 0.29 * through, lerpf(-0.53, 0.47, cut),
			lerpf(0.46, -0.23, cut)), weight)
	arm.rotation.x -= pitch * (1.0 - weight * 0.35)
	elbow.rotation = Vector3(lerpf(1.02, 0.98 - 0.44 * through - 0.32 * drop, weight), 0.0, 0.0)
	hand.rotation = wrist.lerp(Vector3(-0.86 - 0.07 * through - 0.43 * cut,
			lerpf(-0.34, 0.45, cut), -0.26), weight)
	model.left_arm.rotation = model.left_arm.rotation.lerp(Vector3(-0.52, 0.0, -0.49), weight)
	model.left_forearm.rotation = model.left_forearm.rotation.lerp(Vector3(0.72, 0.0, 0.0), weight)
	model.rig.position.z = -0.115 * through
	# Bend into the cut without fighting the running or jumping cycles.
	var step: float = through * (1.0 - model.crouch) * (1.0 - model._jump)
	model.position.y -= 0.10 * step
	model.left_thigh.rotation.x += 0.52 * step
	model.left_shin.rotation.x -= 0.74 * step
	model.right_thigh.rotation.x -= 0.38 * step
	return step
