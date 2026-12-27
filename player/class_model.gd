extends Node3D

const Dodge := preload("res://player/dodge.gd")
const DodgePose := preload("res://player/dodge_pose.gd")
const Arc := preload("res://player/weapon_arc.gd")
const Mounts := preload("res://player/weapon_mounts.gd")
const Overhead := preload("res://player/greataxe_overhead.gd")
const Blade := preload("res://player/one_handed_blade.gd")
const Melee := preload("res://player/melee.gd")
const Appearance := preload("res://characters/appearance.gd")
const Human := preload("res://player/human.gd")
const BASE := preload("res://player/human.glb")
const RAIDER := preload("res://player/rogue.glb")

var overhead := Overhead.new()
var rig: Node3D
var human: Human
var base_class: String
var appearance: Dictionary
@onready var left_thigh: Node3D = _joint("LeftThigh")
@onready var right_thigh: Node3D = _joint("RightThigh")
@onready var torso: Node3D = _joint("Torso")
@onready var head: Node3D = _joint("Head") if human else null
@onready var left_arm: Node3D = _joint("LeftArm")
@onready var right_arm: Node3D = _joint("RightArm")
@onready var left_shin: Node3D = _joint("LeftShin")
@onready var right_shin: Node3D = _joint("RightShin")
@onready var left_forearm: Node3D = _joint("LeftForearm")
@onready var right_forearm: Node3D = _joint("RightForearm")
@onready var left_hand: Node3D = _joint("LeftHand") if human else null
@onready var right_hand: Node3D = _joint("RightHand") if human else null
@onready var cape: Node3D = null if human else _joint("Cape")

var left_handed: bool
var striking_left := false
var _breath_phase := 0.0
var phase := 0.0
var gait := 0.0
var crouch := 0.0
var _guard := 0.0
var _planted := false
var _jump := 0.0
var _air_time := 0.0
var _blink_stage := 0


func _init(role: String, options := {}, raider := false) -> void:
	name = "Model"
	base_class = role
	left_handed = role == "Mage"
	if raider:
		rig = RAIDER.instantiate()
	else:
		rig = BASE.instantiate()
		rig.set_script(Human)
		human = rig
		appearance = Appearance.normalize(role, options)
	add_child(rig)


func _ready() -> void:
	if human:
		human.apply(base_class, appearance)


func _joint(bone: String) -> Node3D:
	return human.joint(bone) if human else rig.find_child(bone, true, false)


func animate_motion(speed: float, delta: float, jumping: bool, sneaking: bool,
		attack_progress := 1.0, blocking := false, move := Blade.Move.LEFT,
		motion := Vector3.ZERO, dodge: Dodge = null) -> void:
	var dodging := dodge != null and dodge.active
	if dodging:
		speed = 0.0
		gait = 0.0
	gait = move_toward(gait, clampf(speed / 5.0, 0.0, 1.0), delta * 6.0)
	crouch = move_toward(crouch, 1.0 if sneaking else 0.0, delta * 5.0)
	var cadence := lerpf(7.0 + speed * 1.25, 6.0, crouch)
	phase = fmod(phase + cadence * delta, TAU)
	var swing := sin(phase) * gait
	var side_step := 0.0
	var armed := human != null and human.drawn_id != 0
	if human and not motion.is_zero_approx():
		# An unarmed player can also strafe or back away while locked on.
		var stride := global_basis.inverse() * motion
		stride.y = 0.0
		if not stride.is_zero_approx():
			stride = stride.normalized()
			# Widen the stance so the feet never cross on a side step.
			side_step = swing * stride.x * 0.30 - absf(stride.x) * gait * 0.24
			swing *= -stride.z
	left_thigh.rotation.x = 0.63 * swing + 0.17 * gait
	right_thigh.rotation.x = -0.63 * swing + 0.17 * gait
	left_shin.rotation.x = -gait * (0.13 + maxf(0, cos(phase)) * 0.92)
	right_shin.rotation.x = -gait * (0.13 + maxf(0, -cos(phase)) * 0.92)
	left_arm.rotation = Vector3(-0.56 * swing - 0.13 * gait, 0, 0)
	right_arm.rotation = Vector3(0.56 * swing - 0.13 * gait, 0, 0)
	left_forearm.rotation = Vector3(0.52 * gait, 0, 0)
	right_forearm.rotation = left_forearm.rotation
	torso.rotation.y = 0.095 * swing
	torso.rotation.x = -0.15 * gait
	if cape:
		cape.rotation.x = -0.42 * gait + 0.065 * sin(phase * 2.0) * gait
	position.y = 0.055 * swing * swing
	_animate_jump(jumping, delta)
	_animate_sneak(swing)
	left_thigh.rotation.z += side_step
	right_thigh.rotation.z -= side_step
	rig.position.z = 0.0
	if attack_progress < Melee.RECOVERED and not armed:
		_animate_punch(attack_progress)
	if human:
		rig.rotation.z = 0
		rig.position.x = 0
		torso.rotation.z = 0
		var brace := _animate_guard(blocking, attack_progress, delta)
		head.rotation = Vector3.ZERO
		right_hand.rotation = Vector3.ZERO
		var target := 1.0 if human.sheathed else 0.0
		# Combat and evasions take priority over finishing a draw.
		if attack_progress < 1.0 or blocking or dodging:
			human.stow = target
		else:
			human.stow = move_toward(human.stow, target, delta / 0.46)
		var chop := human.drawn_id == Blade.Gear.ITEMS.Greataxe and move == Blade.Move.OVERHEAD \
				and attack_progress < Blade.READY
		var base_pose := 1.0 if chop else attack_progress
		if human.weapon_id and human.stow < 1.0:
			brace = maxf(brace, Blade.pose(self, base_pose, swing, _guard, move))
		rig.visible = true
		var stage := 0
		if dodging:
			DodgePose.apply(self, dodge)
			if absi(dodge.move) == Dodge.Kind.BLINK:
				stage = 1 if dodge.phase < Dodge.BLINK_AT else 2
				if stage != _blink_stage:
					DodgePose.flash(self)
		_blink_stage = stage
		left_hand.rotation = Vector3.ZERO
		Mounts.prepare(human, _guard, base_pose, move, striking_left)
		var step := overhead.apply(self, attack_progress) if chop else Vector3.ZERO
		if armed and (gait > 0.0 or crouch > 0.0):
			var carry := (1.0 - _guard) * (1.0 - Arc.weight(attack_progress)) * (1.0 - human.stow)
			Mounts.travel(human, swing * carry, crouch * carry)
		_breath_phase = fmod(_breath_phase + TAU * delta / 3.6, TAU)
		var idle := (1.0 - gait) * (1.0 - _jump) * (1.0 - _guard)
		if not armed or dodging:
			idle = 0.0
		idle *= (1.0 - Arc.weight(attack_progress)) * (1.0 - human.stow)
		human.pose_details(attack_progress, _guard)
		human.blink(delta)
		human.apply_pose(0.006 * sin(_breath_phase) * idle)
		var plant := 0.0 if dodging else maxf(crouch, brace)
		var stance := 0.0
		if human.weapon_id and not dodging and human.stow < 0.6:
			stance = (1.0 - smoothstep(0.0, 0.6, human.stow)) * (1.0 - smoothstep(0.0, 0.65, gait))
			stance *= (1.0 - crouch) * (1.0 - _jump)
			# Low strikes and Trauma attacks use their own lunge.
			if move >= Blade.Move.SWEEP:
				stance *= 1.0 - Arc.weight(attack_progress)
			plant = maxf(plant, stance)
		if plant > 0.0 or _planted:
			var drop := human.plant_feet(plant, stance, _guard, step)
			position.y = lerpf(position.y, drop, plant)
		_planted = plant > 0.0
		if human.cloak:
			if dodging and absi(dodge.move) == Dodge.Kind.ROLL:
				human.cloak.reset()
			else:
				human.cloak.advance(delta, speed, (0.04 - position.y) / human.scale.y)
		human.fit_weapon(crouch)


func _animate_guard(blocking: bool, attack_progress: float, delta: float) -> float:
	# An attack can follow release immediately. Clear the guard before contact.
	var attacking := attack_progress < Melee.RECOVERED
	var target := 1.0 if blocking and not attacking else 0.0
	var duration := 0.15 if blocking else 0.21
	if attacking:
		duration = 0.09
	_guard = move_toward(_guard, target, delta / duration)
	if _guard == 0.0:
		return 0.0

	var weight := smoothstep(0.0, 1.0, _guard)
	var lead := -1.0 if left_handed and not human.drawn_id else 1.0
	torso.rotation.y = lerpf(torso.rotation.y, -0.24 * lead, weight)
	torso.rotation.x = lerpf(torso.rotation.x, -0.18 - 0.26 * crouch, weight)
	# Brace at rest and leave footwork to the running, crouching and jump cycles.
	var brace := weight * (1.0 - gait) * (1.0 - crouch) * (1.0 - _jump)
	left_thigh.rotation.x += (0.18 + 0.14 * lead) * brace
	right_thigh.rotation.x += (0.18 - 0.14 * lead) * brace
	left_thigh.rotation.z -= 0.12 * brace
	right_thigh.rotation.z += 0.12 * brace
	left_shin.rotation.x -= 0.36 * brace
	right_shin.rotation.x -= 0.36 * brace
	# Lift both fists in front of the cheeks, with the lead arm slightly farther out.
	for side in [-1, 1]:
		var arm := left_arm if side < 0 else right_arm
		var forearm := left_forearm if side < 0 else right_forearm
		var forward := 0.08 if side == -lead else 0.0
		arm.rotation.x = lerpf(arm.rotation.x, 1.22 + forward + 0.14 * crouch, weight)
		arm.rotation.y = side * 0.31 * weight
		arm.rotation.z = lerpf(arm.rotation.z, side * 0.17, weight)
		forearm.rotation.x = lerpf(forearm.rotation.x, 1.96 - 2.0 * forward, weight)
		forearm.rotation.z = -side * 0.46 * weight
	return brace


func _animate_punch(progress: float) -> void:
	# Preserve the Mage’s left-handed stance for future staff equipment.
	var arm := left_arm if left_handed else right_arm
	var forearm := left_forearm if left_handed else right_forearm
	var side := -1.0 if left_handed else 1.0
	var guard := smoothstep(0.0, 0.15, progress) * (1.0 - smoothstep(0.54, Melee.RECOVERED, progress))
	var extension := smoothstep(0.14, Melee.IMPACT, progress) * (1.0 - smoothstep(0.38, 0.61, progress))
	var windup := guard - extension
	# Step into the blow without shifting the collision body or camera.
	var step := extension * (1.0 - _jump) * (1.0 - crouch)
	rig.position.z = -0.25 * extension
	position.y -= 0.06 * step
	var lead_leg := right_thigh if left_handed else left_thigh
	var lead_shin := right_shin if left_handed else left_shin
	var back_leg := left_thigh if left_handed else right_thigh
	lead_leg.rotation.x += 0.44 * step
	lead_shin.rotation.x -= 0.68 * step
	back_leg.rotation.x -= 0.35 * step
	torso.rotation.y += side * (0.50 * extension - 0.29 * windup)
	torso.rotation.x -= 0.32 * extension
	arm.rotation.z = lerpf(arm.rotation.z, side * (0.48 * windup - 0.11 * extension), guard)
	arm.rotation.x = lerpf(arm.rotation.x, 0.08 + 1.36 * extension - torso.rotation.x, guard)
	forearm.rotation.x = lerpf(forearm.rotation.x, 1.91 - 1.78 * extension, guard)
	var other_arm := right_arm if left_handed else left_arm
	var other_forearm := right_forearm if left_handed else left_forearm
	other_arm.rotation.x = lerpf(other_arm.rotation.x, 0.32 - 0.57 * extension, guard)
	other_forearm.rotation.x = lerpf(other_forearm.rotation.x, 1.86, guard)
	if cape:
		cape.rotation.x -= 0.21 * extension


func _animate_sneak(swing: float) -> void:
	left_thigh.rotation.z = -0.18 * crouch
	right_thigh.rotation.z = 0.18 * crouch
	if crouch == 0.0:
		return
	# Bend the knees under the hips and carry the torso low, even at rest.
	position.y -= 0.27 * crouch
	torso.rotation.x = lerpf(torso.rotation.x, -0.55, crouch)
	if cape:
		cape.rotation.x = lerpf(cape.rotation.x, 0.19, crouch)
	left_thigh.rotation.x = lerpf(left_thigh.rotation.x, 1.14 + 0.75 * swing, crouch)
	right_thigh.rotation.x = lerpf(right_thigh.rotation.x, 1.14 - 0.75 * swing, crouch)
	left_shin.rotation.x = lerpf(left_shin.rotation.x, -1.96 - 0.32 * swing, crouch)
	right_shin.rotation.x = lerpf(right_shin.rotation.x, -1.96 + 0.32 * swing, crouch)
	left_arm.rotation.z -= 0.35 * crouch
	right_arm.rotation.z += 0.35 * crouch
	left_arm.rotation.x = lerpf(left_arm.rotation.x, 0.22 - 0.74 * swing, crouch)
	left_forearm.rotation.x = lerpf(left_forearm.rotation.x, 1.04, crouch)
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
	if cape:
		cape.rotation.x = lerpf(cape.rotation.x, -0.52, _jump)
