extends RefCounted
## Each move winds up, makes contact, then blends back into the moving guard.

enum Move { LEFT, RIGHT, OVERHEAD, STAB, SWEEP, LOW_STAB, TRAUMA, LOW_TRAUMA }

const WINDUP := 0.23
const THRUST_CONTACT := 0.32
const FOLLOW := 0.59
const READY := 0.92
const GUARD := 0.13
const TIP := 0.962
const Gear := preload("res://inventory/gear.gd")
const DAMAGE := 10
const MACE_DAMAGE := 12
const DAGGER_DAMAGE := 15
const TRAUMA_DAMAGE := 5
const HELM_DAMAGE := 5
const EFFECTIVE_MASS := 1.55


static func base_damage(weapon: int) -> int:
	match weapon:
		Gear.ITEMS.Mace:
			return MACE_DAMAGE
		Gear.ITEMS.Dagger:
			return DAGGER_DAMAGE
	return DAMAGE


static func is_trauma(move: int) -> bool:
	return move in [Move.TRAUMA, Move.LOW_TRAUMA]


static func select_move(axis: Vector2) -> Move:
	# Use the dominant axis. Lateral input wins a diagonal tie.
	if absf(axis.y) > absf(axis.x):
		return Move.OVERHEAD if axis.y < 0.0 else Move.STAB
	return Move.RIGHT if axis.x > 0.0 else Move.LEFT


static func is_stab(move: int) -> bool:
	return move == Move.STAB or move == Move.LOW_STAB


static func pose(model, progress: float, swing: float, guard: float, move: Move) -> float:
	var torso: Node3D = model.torso
	var draw := smoothstep(0.0, WINDUP, progress)
	var cut := smoothstep(WINDUP, FOLLOW, progress)
	var recover := smoothstep(FOLLOW, READY, progress)
	var weight := draw * (1.0 - recover)
	var through := maxf(0.0, sin(PI * cut))
	var pitch := torso.rotation.x
	var stance := Vector3(0.27 + swing * 0.09, -0.21, 0.19)
	var wrist := Vector3(-0.45, -0.28, 0.3)
	stance = stance.lerp(Vector3(0.68, 0.16, 0.23), guard)
	wrist = wrist.lerp(Vector3(-0.55, 0.52, -0.12), guard)

	var turn: float
	var lean: float
	var arm: Vector3
	var elbow: float
	var hand: Vector3
	var drive := through
	match move:
		Move.SWEEP:
			# Dip into a low crossing cut at shin height.
			turn = lerpf(-0.74, 0.84, cut)
			lean = -0.28 - 0.42 * through
			arm = Vector3(0.54 + 0.22 * through, lerpf(-0.65, 0.66, cut), lerpf(0.5, -0.48, cut))
			elbow = 0.52 - 0.32 * through
			hand = Vector3(-0.76, lerpf(-0.36, 0.36, cut), -0.20)
			drive = weight
		Move.RIGHT:
			# Backhand. Draw across the chest and open the shoulder to the right.
			turn = lerpf(0.78, -0.52, cut)
			lean = -0.06 - 0.29 * through - 0.08 * cut
			arm = Vector3(1.30 - 0.63 * cut - 0.40 * through, lerpf(0.49, -0.61, cut),
					lerpf(-0.33, 0.44, cut))
			elbow = 0.91 - 0.09 * through - 0.23 * cut
			hand = Vector3(-1.04 - 0.31 * cut, lerpf(0.42, -0.48, cut), 0.24)
		Move.OVERHEAD, Move.TRAUMA:
			# Lift the hilt above the brow, then fold forward over the leading knee.
			turn = lerpf(-0.12, 0.20, cut)
			lean = 0.11 - 0.48 * cut
			arm = Vector3(2.28 - 1.49 * cut, -0.10, -0.23)
			elbow = 1.00 - 0.59 * cut
			hand = Vector3(-0.94 - 0.58 * cut, -0.12, 0.04)
			drive = smoothstep(0.0, 0.8, cut) * (1.0 - recover)
			if model.human.dagger.visible:
				# A compact high thrust reaches the face from close range.
				arm = Vector3(1.58 + 0.27 * cut, 0.32 - 0.54 * cut, -0.16)
				lean = -0.05 - 0.18 * cut
				hand = Vector3(-1.43, 0.0, 0.0)
				elbow = 1.15 - 1.05 * cut
			elif model.human.mace.visible:
				# Reach further down through the follow-through with the short haft.
				lean -= 0.14 * cut
		Move.STAB, Move.LOW_STAB, Move.LOW_TRAUMA:
			# Chamber beside the hip. Extend the point before drawing it back.
			var thrust := smoothstep(WINDUP, FOLLOW - 0.09, progress)
			turn = lerpf(-0.25, 0.28, thrust)
			lean = -0.04 - 0.24 * thrust
			arm = Vector3(0.05 + 1.39 * thrust, 0.60 - 0.89 * thrust, 0.09 - 0.22 * thrust)
			elbow = 1.65 - 1.54 * thrust
			hand = Vector3(-1.63, 0.0, 0.0)
			if move in [Move.LOW_STAB, Move.LOW_TRAUMA]:
				# Lower the point to meet the prone capsule, without extending reach.
				lean -= 0.25 * thrust
				arm.x -= 0.19 * thrust
				hand.x += 0.02 * thrust
				if model.human.dagger.visible:
					lean -= 0.21 * thrust
					arm.x -= 0.33 * thrust
					arm.y += 0.16 * thrust
			drive = thrust * (1.0 - recover)
		_:
			# Forehand. Drop the cutting edge as it passes in front of the player.
			var drop := smoothstep(WINDUP - 0.04, FOLLOW - 0.07, progress)
			turn = lerpf(-0.47, 0.73, cut)
			lean = -0.04 - 0.2 * through - 0.15 * cut
			arm = Vector3(1.20 - 0.60 * drop + 0.29 * through, lerpf(-0.53, 0.47, cut),
					lerpf(0.46, -0.23, cut))
			elbow = 0.98 - 0.44 * through - 0.32 * drop
			hand = Vector3(-0.86 - 0.07 * through - 0.43 * cut, lerpf(-0.34, 0.45, cut), -0.26)

	if model.human.mace.visible:
		turn *= 1.12
		stance.x -= 0.14
	torso.rotation.y = lerpf(torso.rotation.y, turn, weight)
	torso.rotation.x = lerpf(pitch, lean + 0.65 * pitch, weight)
	model.right_arm.rotation = stance.lerp(arm, weight)
	model.right_arm.rotation.x -= pitch * (1.0 - weight * 0.35)
	model.right_forearm.rotation = Vector3(lerpf(1.02, elbow, weight), 0.0, 0.0)
	model.right_hand.rotation = wrist.lerp(hand, weight)
	model.left_arm.rotation = model.left_arm.rotation.lerp(Vector3(-0.52, 0.0, -0.49), weight)
	model.left_forearm.rotation = model.left_forearm.rotation.lerp(Vector3(0.72, 0.0, 0.0), weight)
	model.rig.position.z = -0.115 * drive
	# Bend into the strike without fighting the running or jumping cycles.
	var step: float = drive * (1.0 - model.crouch) * (1.0 - model._jump)
	model.position.y -= (0.26 if move == Move.SWEEP else 0.10) * step
	model.left_thigh.rotation.x += 0.52 * step
	model.left_shin.rotation.x -= 0.74 * step
	model.right_thigh.rotation.x -= 0.38 * step
	return step
