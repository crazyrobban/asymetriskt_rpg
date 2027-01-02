extends Node3D

const ClimbMotion := preload("res://player/climbing/motion.gd")
const ClimbPose := preload("res://player/climbing/pose.gd")
const ClimbFoley := preload("res://player/climbing/foley.gd")
const Dodge := preload("res://player/dodge.gd")
const DodgePose := preload("res://player/dodge_pose.gd")
const Arc := preload("res://player/weapon_arc.gd")
const Mounts := preload("res://player/weapon_mounts.gd")
const Overhead := preload("res://player/greataxe_overhead.gd")
const Blade := preload("res://player/one_handed_blade.gd")
const Melee := preload("res://player/melee.gd")
const Appearance := preload("res://characters/appearance.gd")
const Locomotion := preload("res://player/locomotion.gd")
const Human := preload("res://player/human.gd")
const Gear := preload("res://inventory/gear.gd")
const BASE := preload("res://player/human.glb")
const RAIDER := preload("res://player/rogue.glb")

var climb := ClimbMotion.new()
var climbing_sounds: ClimbFoley
var _climb_pose: ClimbPose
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
var casting_stasis := false
var _reach := 0.0
var low_aim := 0.0
var _breath_phase := 0.0
var stride: Locomotion
var _raider_phase := 0.0
var gait := 0.0
var crouch := 0.0
var _guard := 0.0
var _jump := 0.0
var _air_time := 0.0
var _descending := false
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
		stride = Locomotion.new(self)
		animate_motion(0, 0, false, false)


func _joint(bone: String) -> Node3D:
	return human.joint(bone) if human else rig.find_child(bone, true, false)


func reset_airborne() -> void:
	_jump = 0.0
	_air_time = 0.0
	_descending = false
	if _climb_pose:
		_climb_pose.reset()
		climbing_sounds.sync(climb)


func animate_motion(speed: float, delta: float, jumping: bool, sneaking: bool,
		attack_progress := 1.0, blocking := false, move := Blade.Move.LEFT,
		motion := Vector3.ZERO, dodge: Dodge = null, floor_normal := Vector3.UP) -> void:
	if not human:
		_animate_raider(speed, delta)
		return
	if climb.active and not _climb_pose:
		_climb_pose = ClimbPose.new(self)
		climbing_sounds = ClimbFoley.new()
		add_child(climbing_sounds)
	if _climb_pose:
		_climb_pose.prepare(self, climb, delta, jumping)
		climbing_sounds.sync(climb)
	var dodging := dodge != null and dodge.active
	if dodging:
		speed = 0.0
		gait = 0.0
	var target_gait := clampf(speed / 0.58, 0.0, 1.0)
	var armed := human.drawn_id != 0
	# Allow time for the wider weapon stance when coming to rest.
	var settle := 3.15 if armed else 3.72
	gait = move_toward(gait, target_gait, delta * (settle if target_gait < gait else 5.7))
	crouch = move_toward(crouch, 1.0 if sneaking else 0.0, delta * 3.5)
	# A guest's one-tick landing can fall between two 20 Hz snapshots.
	# In that case the ascent after a descent is the new takeoff.
	if not jumping or (_descending and motion.y > 0.35):
		_air_time = 0.0
		_descending = false
	elif motion.y < -0.35:
		_descending = true
	_jump = move_toward(_jump, 1.0 if jumping else 0.0, delta * 9.5)
	rig.quaternion = Quaternion.IDENTITY
	var ground := 0.0 if dodging else 1.0 - _jump
	var target := 1.0 if human.sheathed or climb.active else 0.0
	if climb.active:
		human.stow = 1.0
	if human.off_id == Gear.ITEMS.Torch:
		human.off_weapon.visible = not climb.active
	# Combat and evasions take priority over finishing a draw.
	if attack_progress < 1.0 or blocking or dodging:
		human.stow = target
	else:
		human.stow = move_toward(human.stow, target, delta / 0.46)
	human.stow = maxf(human.stow, climb.approach)
	_advance_guard(blocking, attack_progress, delta)
	# Step into and out of the weapon stance with the gait solver. Lunges
	# and attack recovery still use the combat solver after the swing.
	var drawn := 1.0 - smoothstep(0.0, 0.6, human.stow) if human.weapon_id else 0.0
	var on_stride := not dodging and _jump == 0.0 and attack_progress >= 1.0
	var stance_weight := drawn if on_stride else 0.0
	var swing := stride.pose(self, speed, delta, motion, ground, floor_normal, stance_weight)
	_animate_jump(delta, jumping)
	if attack_progress < Melee.RECOVERED and not armed:
		_animate_punch(attack_progress)
	var brace := _animate_guard(stance_weight)
	var chop := human.drawn_id == Blade.Gear.ITEMS.Greataxe and move == Blade.Move.OVERHEAD \
			and attack_progress < Blade.READY
	var base_pose := 1.0 if chop else attack_progress
	head.rotation = Vector3.ZERO
	if human.weapon_id and human.stow < 1.0:
		brace = maxf(brace, Blade.pose(self, base_pose, swing, _guard, move))
	stride.steady_head(head, 1.0 - Arc.weight(attack_progress))
	rig.visible = true
	var stage := 0
	var roll := 0.0
	if dodging:
		roll = DodgePose.apply(self, dodge, floor_normal)
		if absi(dodge.move) == Dodge.Kind.BLINK:
			stage = 1 if dodge.phase < Dodge.BLINK_AT else 2
			if stage != _blink_stage:
				DodgePose.flash(self)
	_blink_stage = stage
	Mounts.prepare(human, _guard, base_pose, move, striking_left)
	var step := overhead.apply(self, attack_progress) if chop else Vector3.ZERO
	if human.weapon_id and human.stow < 1.0 and (gait > 0.0 or crouch > 0.0):
		var carry := (1.0 - Arc.weight(attack_progress)) * (1.0 - human.stow)
		Mounts.travel(human, swing * carry * (1.0 - _guard), crouch * carry)
	_breath_phase = fmod(_breath_phase + TAU * delta / 3.6, TAU)
	var idle := (1.0 - gait) * (1.0 - _jump) * (1.0 - _guard)
	idle *= 1.0 - Arc.weight(attack_progress)
	idle *= 1.0 - 0.42 * crouch
	if dodging or climb.active:
		idle = 0.0
	if low_aim > 0.0 and attack_progress < Blade.READY and (not armed or move <= Blade.Move.STAB):
		_aim_down(attack_progress, move, armed)
	human.pose_details(attack_progress, _guard, stride.curl)
	# Extend the free hand without disturbing a shield or a two-handed grip.
	if casting_stasis or _reach > 0.0:
		if dodging or blocking or attack_progress < 1.0 or human.off_id or (armed and human.spacing > 0.0):
			_reach = 0.0
		else:
			_reach = move_toward(_reach, 1.0 if casting_stasis else 0.0, delta * 6.0)
			var weight := smoothstep(0.0, 1.0, _reach)
			var arm := left_arm if armed else right_arm
			var forearm := left_forearm if armed else right_forearm
			arm.rotation = arm.rotation.lerp(Vector3(1.13, 0.0, -0.12 if armed else 0.12), weight)
			forearm.rotation = forearm.rotation.lerp(Vector3(0.49, 0.0, 0.0), weight)
			human.set_focus(0.64 * weight)
	if climb.approach > 0.0:
		ClimbPose.approach(self, climb.approach)
	if _climb_pose:
		_climb_pose.apply(self, climb, delta)
	if climb.active:
		human.left_target = Transform3D.IDENTITY
		human.main_target = Transform3D.IDENTITY
		human.pose_details(1.0, 0.0, 0.4)
		human.set_focus(0.63)
	human.blink(delta)
	var breath := sin(_breath_phase) - 0.12 * sin(2.0 * _breath_phase)
	human.apply_pose(0.007 * breath * idle)
	var plant := 0.0 if dodging or stance_weight > 0.0 else brace
	var stance := 0.0
	if drawn > 0.0 and not dodging and not on_stride:
		stance = drawn * (1.0 - smoothstep(0.0, 0.65, gait))
		stance *= (1.0 - crouch) * (1.0 - _jump)
		# Low strikes and Trauma attacks use their own lunge.
		if move >= Blade.Move.SWEEP:
			stance *= 1.0 - Arc.weight(attack_progress)
		plant = maxf(plant, stance)
	if plant > 0.0:
		var drop := human.plant_feet(plant, stance, _guard, step)
		position.y = lerpf(position.y, drop, plant)
	human.shape_knees()
	var rolling := dodging and absi(dodge.move) == Dodge.Kind.ROLL
	if rolling:
		human.hair_motion.reset()
	human.hair_motion.advance(0.0 if rolling else delta, speed, stride.phase, jumping, motion.y)
	if human.weapon.visible:
		human.carrier.fold(roll, human.cloak)
	var carrying := human.weapon.visible and human.stow > 0.0
	if human.cloak or carrying:
		# Keep the world floor under the cloth even when the Rogue
		# tumbles about the hips or turns across a hillside.
		var floor_point := global_position + Vector3.UP * (0.04 - position.y)
		var plane := human.skeleton.global_transform.affine_inverse() * Plane(floor_normal, floor_point)
		if human.cloak:
			var floor_d := plane.d
			if human.cloak.length == Gear.Tailoring.LONG:
				floor_d -= 0.022 / human.scale.y
			human.cloak.advance(delta, speed, floor_d, human.stow, plane.normal)
		if carrying:
			human.rack.orient(plane, roll)
	human.fit_weapon(crouch)


func _aim_down(progress: float, move: int, armed: bool) -> void:
	# Bend from the hips, carrying the grip targets through the same arc
	# as the shoulders. Both damage traces and the visible blade follow.
	var item := human.off_id if striking_left else human.drawn_id
	var lean := 0.82
	if armed:
		if move == Blade.Move.OVERHEAD:
			lean = 0.50 if item in [Gear.ITEMS.Dagger, Gear.ITEMS.SecondDagger] else 0.15
		else:
			match item:
				Gear.ITEMS.Greatsword:
					lean = 0.31
				Gear.ITEMS.Staff, Gear.ITEMS.FireboltStaff, Gear.ITEMS.Greataxe:
					lean = 0.38
				Gear.ITEMS.Sword:
					lean = 0.31 if move == Blade.Move.RIGHT else 0.385
				Gear.ITEMS.Mace:
					lean = 0.49
				_:
					lean = 0.60
	var turn := Basis(Vector3.RIGHT, -lean * low_aim * Arc.weight(progress))
	torso.basis = turn * torso.basis
	var pivot := human.skeleton.get_bone_global_rest(human.skeleton.find_bone("Torso")).origin
	var bend := Transform3D(turn, pivot - turn * pivot)
	if human.main_target != Transform3D.IDENTITY:
		human.main_target = bend * human.main_target
	if human.left_target != Transform3D.IDENTITY:
		human.left_target = bend * human.left_target


func _advance_guard(blocking: bool, attack_progress: float, delta: float) -> void:
	# An attack can follow release immediately. Clear the guard before contact.
	var attacking := attack_progress < Melee.RECOVERED
	var target := 1.0 if blocking and not attacking else 0.0
	var duration := 0.15 if blocking else 0.21
	if attacking:
		duration = 0.09
	_guard = move_toward(_guard, target, delta / duration)


func _animate_guard(stance_weight: float) -> float:
	if _guard == 0.0:
		return 0.0

	var weight := smoothstep(0.0, 1.0, _guard)
	var lead := -1.0 if left_handed and not human.drawn_id else 1.0
	torso.rotation.y = lerpf(torso.rotation.y, -0.24 * lead, weight)
	torso.rotation.x = lerpf(torso.rotation.x, -0.18 - 0.26 * crouch, weight)
	# Brace at rest and leave footwork to the running, crouching and jump cycles.
	var brace := weight * (1.0 - gait) * (1.0 - crouch) * (1.0 - _jump) * (1.0 - stance_weight)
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
	var punch_left := left_handed and human.off_id != Gear.ITEMS.Torch
	var arm := left_arm if punch_left else right_arm
	var forearm := left_forearm if punch_left else right_forearm
	var side := -1.0 if punch_left else 1.0
	var guard := smoothstep(0.0, 0.15, progress) * (1.0 - smoothstep(0.54, Melee.RECOVERED, progress))
	var extension := smoothstep(0.14, Melee.IMPACT, progress) * (1.0 - smoothstep(0.38, 0.61, progress))
	var windup := guard - extension
	# Step into the blow without shifting the collision body or camera.
	var step := extension * (1.0 - _jump) * (1.0 - crouch)
	rig.position.z -= 0.25 * extension
	position.y -= 0.06 * step
	var lead_leg := right_thigh if punch_left else left_thigh
	var lead_shin := right_shin if punch_left else left_shin
	var back_leg := left_thigh if punch_left else right_thigh
	lead_leg.rotation.x += 0.44 * step
	lead_shin.rotation.x -= 0.68 * step
	back_leg.rotation.x -= 0.35 * step
	torso.rotation.y += side * (0.50 * extension - 0.29 * windup)
	torso.rotation.x -= 0.32 * extension
	arm.rotation.z = lerpf(arm.rotation.z, side * (0.48 * windup - 0.11 * extension), guard)
	arm.rotation.x = lerpf(arm.rotation.x, 0.08 + 1.36 * extension - torso.rotation.x, guard)
	forearm.rotation.x = lerpf(forearm.rotation.x, 1.91 - 1.78 * extension, guard)
	var other_arm := right_arm if punch_left else left_arm
	var other_forearm := right_forearm if punch_left else left_forearm
	other_arm.rotation.x = lerpf(other_arm.rotation.x, 0.32 - 0.57 * extension, guard)
	other_forearm.rotation.x = lerpf(other_forearm.rotation.x, 1.86, guard)


func _animate_raider(speed: float, delta: float) -> void:
	# The practice raider has rigid limbs, with no skeleton or ankle joints.
	gait = move_toward(gait, clampf(speed / 5.0, 0.0, 1.0), delta * 6.0)
	_raider_phase = fmod(_raider_phase + (7.0 + speed * 1.25) * delta, TAU)
	var swing := sin(_raider_phase) * gait
	left_thigh.rotation.x = 0.63 * swing + 0.17 * gait
	right_thigh.rotation.x = -0.63 * swing + 0.17 * gait
	left_shin.rotation.x = -gait * (0.13 + maxf(0, cos(_raider_phase)) * 0.92)
	right_shin.rotation.x = -gait * (0.13 + maxf(0, -cos(_raider_phase)) * 0.92)
	left_arm.rotation = Vector3(-0.56 * swing - 0.13 * gait, 0, 0)
	right_arm.rotation = Vector3(0.56 * swing - 0.13 * gait, 0, 0)
	left_forearm.rotation = Vector3(0.52 * gait, 0, 0)
	right_forearm.rotation = left_forearm.rotation
	torso.rotation.y = 0.095 * swing
	torso.rotation.x = -0.15 * gait
	cape.rotation.x = -0.42 * gait + 0.065 * sin(_raider_phase * 2.0) * gait
	position.y = 0.055 * swing * swing


func _animate_jump(delta: float, jumping: bool) -> void:
	if _jump == 0.0:
		_air_time = 0.0
		return
	# Tuck one knee on takeoff, then extend the legs before touching down.
	if jumping:
		_air_time += delta
	var tuck := smoothstep(0.0, 0.14, _air_time) * (1.0 - smoothstep(0.31, 0.74, _air_time))
	left_arm.rotation.z -= (0.32 + 0.23 * tuck) * _jump
	right_arm.rotation.z += (0.29 + 0.12 * tuck) * _jump
	left_thigh.rotation.x = lerpf(left_thigh.rotation.x, 0.18 + 1.1 * tuck, _jump)
	right_thigh.rotation.x = lerpf(right_thigh.rotation.x, -0.28 * tuck, _jump)
	left_shin.rotation.x = lerpf(left_shin.rotation.x, -0.32 - 1.33 * tuck, _jump)
	right_shin.rotation.x = lerpf(right_shin.rotation.x, -0.92 * tuck, _jump)
	left_arm.rotation.x = lerpf(left_arm.rotation.x, -0.6 * tuck, _jump)
	right_arm.rotation.x = lerpf(right_arm.rotation.x, 0.88 * tuck, _jump)
	left_forearm.rotation.x = lerpf(left_forearm.rotation.x, 0.5, _jump)
	right_forearm.rotation.x = lerpf(right_forearm.rotation.x, 0.9, _jump)
	torso.rotation.x = lerpf(torso.rotation.x, -0.27 * tuck, _jump)
