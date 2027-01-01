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
const TRAUMA_DAMAGE := 5
const HELM_DAMAGE := 5
const EFFECTIVE_MASS := 1.55


static func base_damage(weapon: int, grade := Gear.Tailoring.NORMAL) -> int:
	if not Gear.WEAPON_DAMAGE.has(weapon):
		return 0
	var damage: Dictionary = Gear.WEAPON_DAMAGE[weapon]
	return Gear.Tailoring.adjusted_rating(damage.piercing + damage.slashing + damage.blunt, grade)


# Round the total once, then split it along the original damage proportions.
# Rounding cumulative boundaries keeps every tooltip equal to the hit.
static func damage_types(weapon: int, grade: int) -> Dictionary:
	var source: Dictionary = Gear.WEAPON_DAMAGE[weapon]
	if grade != Gear.Tailoring.DAMAGED:
		return source
	var amount := base_damage(weapon, grade)
	var full := float(base_damage(weapon))
	var pierce := roundi(amount * source.piercing / full)
	var cut := roundi(amount * (source.piercing + source.slashing) / full)
	return {"piercing": pierce, "slashing": cut - pierce, "blunt": amount - cut}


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
	# A mace hangs back in the windup, then carries the shoulder past impact.
	var weapon: int = model.human.weapon_id
	var club := weapon == Gear.ITEMS.Mace
	var heavy := bool(weapon & Gear.HEAVY)
	var staff := weapon == Gear.ITEMS.Staff
	var lateral := move == Move.LEFT or move == Move.RIGHT
	if club and lateral:
		cut = smoothstep(WINDUP + 0.035, FOLLOW, progress)
		recover = smoothstep(FOLLOW + 0.05, READY, progress)
		weight = draw * (1.0 - recover)
	var through := maxf(0.0, sin(PI * cut))
	var pitch := torso.rotation.x
	var brace := _ready_pose(model, swing, guard, weight)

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
			arm = Vector3(2.28 - 1.49 * cut + 0.11 * cut * cut, -0.10, -0.23)
			elbow = 1.00 - 0.59 * cut
			hand = Vector3(-0.94 - 0.58 * cut, -0.12, 0.04)
			drive = smoothstep(0.0, 0.8, cut) * (1.0 - recover)
			if model.human.dagger.visible:
				# A compact high thrust reaches the face from close range.
				arm = Vector3(1.58 + 0.27 * cut, 0.32 - 0.54 * cut, -0.16)
				lean = -0.05 - 0.18 * cut
				hand = Vector3(-1.43, 0.0, 0.0)
				elbow = 1.15 - 1.05 * cut
				if move == Move.OVERHEAD:
					# Pass the exposed head first, then carry the point down through
					# a shorter target. A focused Trauma strike stops at the brow.
					var finish := smoothstep(0.48, 0.575, progress)
					arm.x += 0.56 * (1.0 - cut) - 0.28 * finish
					hand.x += 0.28 * (1.0 - cut) - 0.51 * finish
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

	if model.human.weapon_id == Gear.ITEMS.Dagger:
		if lateral:
			turn *= 0.82
			arm.z *= 0.65
			elbow += 0.22 * (1.0 - through)
		elif move == Move.STAB:
			# Short chamber and early extension, with the point kept forward.
			arm.x += 0.36 * (1.0 - cut)
			elbow -= 0.26 * (1.0 - cut)
	if heavy or staff:
		# Let the upper hand lead the long weapon past the ribs. It must not
		# reach across a receding shoulder at the middle of the stroke.
		if lateral:
			if weapon == Gear.ITEMS.Greatsword:
				turn *= 1.19
			if weapon == Gear.ITEMS.Greataxe:
				lean -= 0.09 * cut
			turn += (0.39 if move == Move.RIGHT else 0.18) * through
			lean *= 0.72
		elif move == Move.OVERHEAD:
			turn = lerpf(0.10, 0.51, cut)
			lean = lerpf(0.12, -0.29, cut)
		elif move == Move.STAB:
			turn = lerpf(0.06 if staff else -0.12, 0.65, drive)
			lean = -0.04 - 0.20 * drive
	if club:
		turn *= 1.12
		if lateral:
			var side := 1.0 if move == Move.LEFT else -1.0
			arm.z += side * (0.18 - 0.36 * cut)
			arm.x += 0.25 * (1.0 - cut)
			elbow += 0.19 * (1.0 - cut)
			lean -= 0.10 * cut
	torso.rotation.y = lerpf(torso.rotation.y, turn, weight)
	torso.rotation.x = lerpf(torso.rotation.x, lean + 0.65 * pitch, weight)
	arm.x -= pitch * 0.65
	model.right_arm.rotation = model.right_arm.rotation.lerp(arm, weight)
	model.right_forearm.rotation.x = lerpf(model.right_forearm.rotation.x, elbow, weight)
	model.right_hand.rotation = model.right_hand.rotation.lerp(hand, weight)
	model.left_arm.rotation = model.left_arm.rotation.lerp(Vector3(-0.52, 0.0, -0.49), weight)
	model.left_forearm.rotation = model.left_forearm.rotation.lerp(Vector3(0.72, 0.0, 0.0), weight)
	model.rig.position.z -= 0.115 * drive
	if move <= Move.STAB:
		_transfer_weight(model, move, progress, weight, drive, heavy, staff)
		if not heavy and not staff:
			_recover_arm(model, weapon, move, progress, weight)
	# Bend into the strike without fighting the running or jumping cycles.
	var step: float = drive * (1.0 - model.crouch) * (1.0 - model._jump)
	model.position.y -= (0.26 if move == Move.SWEEP else 0.10) * step
	model.left_thigh.rotation.x += 0.52 * step
	model.left_shin.rotation.x -= 0.74 * step
	model.right_thigh.rotation.x -= 0.38 * step
	return maxf(step, brace)


static func _recover_arm(model, weapon: int, move: Move, progress: float, weight: float) -> void:
	# Return by a different path from the strike. Lift a heavy head, roll a
	# cutting edge outwards, or tuck a free fist back towards the ribs.
	var recover := smoothstep(FOLLOW, READY, progress)
	var lift := sin(PI * recover)
	var side := -1.0 if move == Move.RIGHT else 1.0
	if not model.human.off_id:
		model.left_arm.rotation.z -= 0.22 * weight
		model.left_arm.rotation.x += 0.30 * lift
		model.left_forearm.rotation.x += 0.28 * weight
	if weapon == Gear.ITEMS.Mace:
		model.right_arm.rotation.x += 0.29 * lift
		model.right_arm.rotation.z += 0.16 * lift
		model.right_hand.rotation.x -= 0.23 * lift
	elif weapon == Gear.ITEMS.Sword and model.human.off_id != Gear.ITEMS.Staff:
		model.right_forearm.rotation.x += 0.31 * lift
		model.right_hand.rotation.z += 0.42 * side * lift
		model.right_hand.rotation.y -= 0.22 * side * lift
	elif weapon == Gear.ITEMS.Dagger and not model.human.off_id:
		model.right_arm.rotation.z += 0.19 * lift
		model.right_forearm.rotation.x += 0.36 * lift


static func _transfer_weight(model, move: Move, progress: float, weight: float, drive: float,
		heavy: bool, staff: bool) -> void:
	# The hips load first. Transfer across the planted feet, letting the
	# shoulders finish after the cutting edge and the gaze stay on the target.
	var lead := smoothstep(WINDUP - 0.05, FOLLOW - 0.04, progress)
	var settle := smoothstep(FOLLOW, READY, progress)
	var coil := weight * (1.0 - lead)
	var trailing := sin(PI * settle)
	var side := -1.0 if move == Move.RIGHT else 1.0
	var lateral := move == Move.LEFT or move == Move.RIGHT
	var reach := 0.072 if heavy else 0.045
	var ground: float = (1.0 - model.crouch) * (1.0 - model._jump)
	var shift := 0.0
	if lateral:
		shift = side * reach * (1.0 - 2.0 * lead) * weight
		model.torso.rotation.z += side * (0.09 * (2.0 * lead - 1.0) * weight + 0.05 * trailing)
	elif move == Move.STAB:
		shift = (0.036 if staff else -0.023) * drive
	elif heavy:
		shift = -0.045 * drive
	model.rig.position.x += shift * ground
	model.rig.position.z += ground * (reach * coil - 0.035 * trailing)
	model.head.rotation.y -= model.torso.rotation.y * 0.70 * weight
	model.head.rotation.x -= model.torso.rotation.x * 0.62 * weight
	model.head.rotation.z -= model.torso.rotation.z * 0.72 * weight


static func _ready_pose(model, swing: float, guard: float, strike: float) -> float:
	# The feet and the leading shoulder present the same side to the target.
	var arm := Vector3(0.53, -0.1, 0.10)
	var elbow := 0.87
	var wrist := Vector3(-0.95, -0.12, 0.12)
	var turn := 0.39
	var bend := 0.18
	var off_arm := Vector3(-0.15, 0.08, -0.53)
	var off_elbow := 1.20
	match model.human.weapon_id:
		Gear.ITEMS.Staff:
			turn = 0.46
			bend = 0.14
			off_arm = Vector3(0.41, 0.1, -0.34)
			off_elbow = 1.25
		Gear.ITEMS.Greatsword:
			turn = -0.42
			bend = 0.28
		Gear.ITEMS.Greataxe:
			turn = -0.28
			bend = 0.44
		Gear.ITEMS.Axe:
			turn = -0.39
			bend = 0.30
			off_arm = Vector3(0.72, -0.06, -0.33)
			off_elbow = 1.45
		Gear.ITEMS.Mace:
			arm = Vector3(0.03, -0.13, 0.28)
			elbow = 1.74
			wrist = Vector3(-0.32, 0.02, 0.14)
			turn = -0.28
			bend = 0.23
			off_arm = Vector3(0.64, -0.12, -0.16)
			off_elbow = 1.05
			if model.human.off_id & Gear.SHIELDS:
				# Lead with the shield and keep the mace head outside its upper rim.
				bend = 0.32
				arm.z = 0.42
				elbow = 1.88
		Gear.ITEMS.Dagger:
			arm = Vector3(0.01, 0.20, 0.21)
			elbow = 1.32
			wrist = Vector3(-1.88, 0.4, 0.22)
			if model.human.reverse_grip:
				arm = Vector3(0.28, 0.14, 0.34)
				elbow = 1.41
				wrist = Vector3(-2.75, -0.22, 0.26)
			turn = 0.35
			bend = 0.47
			off_arm = Vector3(0.88, -0.18, -0.22)
			off_elbow = 1.21
	match model.human.off_id:
		Gear.ITEMS.Shield, Gear.ITEMS.RoundShield:
			turn = -0.42
			if model.human.weapon_id == Gear.ITEMS.Sword:
				# Keep the blade upright behind the shield's outside edge.
				arm = Vector3(0.28, 0.02, 0.25)
				elbow = 1.34
				wrist = Vector3(-0.49, -0.21, 0.09)
				bend = 0.26
			elif model.human.weapon_id == Gear.ITEMS.Axe:
				turn = -0.56
				bend = 0.37
		Gear.ITEMS.SecondDagger:
			turn = -0.47
			bend = 0.55
		Gear.ITEMS.Staff:
			turn = 0.17
			bend = 0.12
	var stow: float = model.human.stow
	var ready := 1.0 - smoothstep(0.0, 0.6, stow)
	var idle: float = ready * (1.0 - guard) * (1.0 - strike) * (1.0 - model.gait) * (1.0 - model._jump)
	var plant: float = idle * (1.0 - model.crouch)
	model.torso.rotation.y += turn * idle
	model.torso.rotation.x -= 0.55 * bend * plant
	# Keep looking along the aim direction when presenting one shoulder.
	model.head.rotation = Vector3(0.55 * bend * plant, -turn * idle, 0.0)
	model.left_arm.rotation = model.left_arm.rotation.lerp(off_arm, idle)
	model.left_forearm.rotation.x = lerpf(model.left_forearm.rotation.x, off_elbow, idle)
	arm.x += 0.09 * swing
	var shield := bool(model.human.off_id & Gear.SHIELDS)
	var raised := Vector3(0.44, -0.22, 0.41) if shield else Vector3(0.68, 0.16, 0.23)
	var parry := Vector3(-0.36, -0.12, 0.06) if shield else Vector3(-0.55, 0.52, -0.12)
	var bent := 1.02
	if model.human.weapon_id == Gear.ITEMS.Dagger:
		# Keep the short blade close and the empty hand protecting the cheek.
		raised = Vector3(0.95, 0.12, 0.26)
		bent = 1.31
		parry = Vector3(-0.96, 0.69, -0.29)
	elif model.human.weapon_id == Gear.ITEMS.Mace:
		raised.x = 0.36 if shield else 0.57
		bent = 1.28
		parry.y = -0.32 if shield else 0.34
	arm = arm.lerp(raised, guard)
	arm.x -= model.torso.rotation.x
	model.right_arm.rotation = model.right_arm.rotation.lerp(arm, ready)
	model.right_forearm.rotation.x = lerpf(model.right_forearm.rotation.x, lerpf(elbow, bent, guard), ready)
	model.right_hand.rotation = wrist.lerp(parry, guard) * ready

	if model.human.weapon_id in [Gear.ITEMS.Greatsword, Gear.ITEMS.Staff]:
		return plant
	# Reach across the belt, then let go. Drawing plays the same arc in reverse.
	var reach := smoothstep(0.0, 0.62, stow) * (1.0 - smoothstep(0.68, 1.0, stow))
	model.torso.rotation.y = lerpf(model.torso.rotation.y, 0.84, reach)
	model.torso.rotation.x *= 1.0 - reach
	model.right_arm.rotation = model.right_arm.rotation.lerp(Vector3(0.14, 1.15, 0.21), reach)
	model.right_forearm.rotation.x = lerpf(model.right_forearm.rotation.x, 0.98, reach)
	model.left_arm.rotation.z -= 0.42 * reach
	return plant
