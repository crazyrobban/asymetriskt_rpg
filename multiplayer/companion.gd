extends Node3D
## Visual replica only. Each machine has a single controllable Player and camera.

const Brandish := preload("res://player/brandish.gd")
const Footsteps := preload("res://player/footsteps.gd")
const Dodge := preload("res://player/dodge.gd")
const Melee := preload("res://player/melee.gd")
const ClassModel := preload("res://player/class_model.gd")

var model: ClassModel
var attack: Melee
var footsteps := Footsteps.new()
var brandish := Brandish.new()
var dodge := Dodge.new()
var _tag := Label3D.new()
var _tag_height: float
var _target: Vector3
var _heading := 0.0
var _speed := 0.0
var jumping := false
var sneaking := false
var is_blocking := false


func _init(character: Dictionary, spawn: Vector3) -> void:
	position = spawn
	_target = spawn
	attack = Melee.new(character.base_class, self)
	model = ClassModel.new(character.base_class, character.get("appearance", {}))
	add_child(model)
	add_child(footsteps)
	add_child(brandish)
	_tag.text = character.name
	_tag_height = model.appearance.height / 100.0 + 0.30
	_tag.font_size = 34
	_tag.modulate = Color("f7edda")
	_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_tag.position.y = _tag_height
	add_child(_tag)


func start_attack(weapon_id: int, move: int, origin: Vector3, left: bool) -> void:
	attack.start(weapon_id, move, left)
	if weapon_id != 0:
		# Stop at the sender's position instead of easing through the windup.
		position = origin
		_target = origin
		_speed = 0.0


func update_target(destination: Vector3, heading: float, speed: float,
		in_jump: bool, in_sneak: bool, blocking: bool, equipment: int,
		dodge_move: int, dodge_phase: float, sheathed := false) -> void:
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
	if equipment != model.human.equipment or model.human.sheathed != sheathed:
		if equipment != model.human.equipment:
			model.human.wear(equipment)
		model.human.sheathed = sheathed and model.human.weapon_id != 0
		var staff_strike := attack.use_left and attack.weapon_id == Melee.Gear.ITEMS.Staff
		var active_id := model.human.off_id if staff_strike and not sheathed else model.human.drawn_id
		if active_id != attack.weapon_id:
			attack.cancel()


func _physics_process(delta: float) -> void:
	var motion := _target - position
	var blend := 1.0 - exp(-18.0 * delta)
	if position.distance_squared_to(_target) > 16.0:
		position = _target
	else:
		position = position.lerp(_target, blend)
	rotation.y = _heading if dodge.active else lerp_angle(rotation.y, _heading, blend)
	attack.advance(delta)
	model.striking_left = attack.use_left and attack.locks_movement()
	model.animate_motion(_speed, delta, jumping, sneaking,
			attack.pose_progress(model.human.drawn_id != 0), is_blocking, attack.move, motion, dodge)
	# Use the replicated gait. A stalled position stream must not loop footsteps.
	var moving := Vector2(motion.x, motion.z).length_squared() > 0.0001
	footsteps.sync(model, _speed, sneaking, moving and not jumping and not dodge.active)
	dodge.advance_pose(delta)
	_tag.position.y = _tag_height - 0.38 * model.crouch
