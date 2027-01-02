extends Node3D
## Visual replica only. Each machine has a single controllable Player and camera.

const Door := preload("res://spells/dimension_door.gd")
const Brandish := preload("res://player/brandish.gd")
const Footsteps := preload("res://player/footsteps.gd")
const Dodge := preload("res://player/dodge.gd")
const Melee := preload("res://player/melee.gd")
const Motion := preload("res://player/climbing/motion.gd")
const ClassModel := preload("res://player/class_model.gd")

var door: Door
var model: ClassModel
var attack: Melee
var footsteps := Footsteps.new()
var brandish := Brandish.new()
var dodge := Dodge.new()
var _target: Vector3
var _heading := 0.0
var _climb := Vector4.ZERO
var _speed := 0.0
var _floor_normal := Vector3.UP
var _floor_gap := 0.0
var seated := false
var jumping := false
var sneaking := false
var is_blocking := false


func _init(character: Dictionary, spawn: Vector3) -> void:
	position = spawn
	_target = spawn
	attack = Melee.new(character.base_class, self)
	model = ClassModel.new(character.base_class, character.get("appearance", {}))
	add_child(model)
	if character.base_class == "Mage":
		door = Door.new()
		add_child(door)
	add_to_group(&"party_companions")
	model.human.add_to_group("blood_targets")
	add_child(footsteps)
	add_child(brandish)


func reported_position() -> Vector3:
	# Validate interactions against the received pose before interpolation.
	return _target


func restore_pose(pose: Dictionary) -> void:
	# Snap on the frozen frame so a late pose does not send the replica
	# running through a wall or replay a swing after the handoff.
	attack.cancel()
	if door and not pose.channeling:
		door.cancel()
	position = pose.position
	rotation.y = pose.heading
	var climb: Vector4 = pose.get("climb", Vector4.ZERO)
	update_target(position, rotation.y, 0.0, jumping or climb != Vector4.ZERO, sneaking, is_blocking,
			pose.gear, dodge.move, dodge.phase, pose.sheathed, climb, pose.get("cloth", 0))
	model.climb.follow(_climb, 1.0)
	reset_physics_interpolation()


func name_position() -> Vector3:
	var height: float = model.appearance.height / 100.0 - 0.38 * model.crouch
	return global_position + Vector3.UP * (height + 0.15 + (model.position.y if seated else 0.0))


func start_attack(weapon_id: int, move: int, origin: Vector3, left: bool) -> void:
	attack.start(weapon_id, move, left)
	if weapon_id != 0:
		# Stop at the sender's position instead of easing through the windup.
		position = origin
		_target = origin
		_speed = 0.0


func update_target(destination: Vector3, heading: float, speed: float,
		in_jump: bool, in_sneak: bool, blocking: bool, equipment: int,
		dodge_move: int, dodge_phase: float, sheathed := false, climb := Vector4.ZERO, cloth := 0) -> void:
	_climb = climb if Motion.allowed(climb, model.base_class) else Vector4.ZERO
	if _climb.x != 0.0:
		attack.cancel()
		blocking = false
		in_sneak = false
		speed = 0.0
	dodge.move = dodge_move
	dodge.phase = dodge_phase
	if absi(dodge_move) == Dodge.Kind.BLINK and dodge_phase >= Dodge.BLINK_AT and position != destination:
		position = destination
		reset_physics_interpolation()
	if attack.locks_movement():
		destination.x = position.x
		destination.z = position.z
		speed = 0.0
	_target = destination
	_heading = heading
	_speed = speed
	jumping = in_jump
	sneaking = in_sneak
	is_blocking = blocking
	brandish.sync(equipment, sheathed)
	var changed := equipment != model.human.equipment or \
			Melee.Gear.Tailoring.cut(model.human.tailoring) != Melee.Gear.Tailoring.cut(cloth)
	if not changed:
		model.human.refinish(cloth)
	if changed or model.human.sheathed != sheathed:
		if changed:
			model.human.wear(equipment, cloth)
		model.human.sheathed = sheathed and model.human.weapon_id != 0
		var staff_strike := attack.use_left and attack.weapon_id == Melee.Gear.ITEMS.Staff
		var active_id := model.human.off_id if staff_strike and not sheathed else model.human.drawn_id
		if active_id != attack.weapon_id:
			attack.cancel()


func _physics_process(delta: float) -> void:
	if seated:
		return
	var motion := _target - position
	var blend := 1.0 - exp(-18.0 * delta)
	var warped := motion.length_squared() > 16.0
	if warped:
		position = _target
		motion = Vector3.ZERO
	else:
		position = position.lerp(_target, blend)
	# Interpolate rim distances at the same rate as the body so the hands
	# stay on the edge between 20 Hz updates, including when descending.
	model.climb.follow(_climb, 1.0 if warped else blend)
	rotation.y = _heading if dodge.active else lerp_angle(rotation.y, _heading, blend)
	attack.advance(delta)
	model.striking_left = attack.use_left and attack.locks_movement()
	# Follow the transmitted pace, but keep the support foot in place during
	# interpolation between packets. A stalled stream must not loop steps.
	var moving := Vector2(motion.x, motion.z).length_squared() > 0.0001
	if not jumping and (moving or warped or absf(motion.y) > 0.001):
		var floor_plane := footsteps.ground_plane()
		_floor_normal = floor_plane.normal
		_floor_gap = clampf(floor_plane.distance_to(global_position) / maxf(0.89, _floor_normal.y), 0.0, 0.04)
	model.animate_motion(_speed if moving else 0.0, delta, jumping, sneaking,
			attack.pose_progress(model.human.drawn_id != 0), is_blocking, attack.move,
			motion * blend / delta, dodge, _floor_normal)
	if not jumping:
		model.position.y -= _floor_gap
	footsteps.sync(model, _speed if moving else 0.0, sneaking, not jumping and not dodge.active)
	dodge.advance_pose(delta)
