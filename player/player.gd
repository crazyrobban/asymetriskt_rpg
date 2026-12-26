extends CharacterBody3D

signal attack_started(armed: bool)

const Melee := preload("res://player/melee.gd")
const Slots := preload("res://characters/slots.gd")
const ClassModel := preload("res://player/class_model.gd")

var character := Slots.active
var model: ClassModel
var attack: Melee
var jumping := false
var sneaking := false
var _sneak_enabled := false
var _controls_enabled := true
var _takeoff_y := 0.0
var health := 100
var is_blocking: bool:
	get:
		return _controls_enabled and Input.is_action_pressed("block") and attack.progress >= Melee.RECOVERED

@export var walk_speed := 3.4
@export var sneak_speed := 1.65
@export var sprint_speed := 6.5
@export var jump_speed := 5.0
@export var acceleration := 24.0
@export var sensitivity := 0.0025

@onready var orbit: Node3D = $Orbit
@onready var _orbit_height := orbit.position.y
@onready var shoulder: SpringArm3D = $Orbit/Shoulder
@onready var shield: TextureRect = $BlockShield


func set_controls_enabled(enabled: bool) -> void:
	_controls_enabled = enabled
	if not enabled:
		shield.hide()


func take_damage(amount: int) -> void:
	if amount > 0 and not is_blocking:
		health = maxi(0, health - amount)


func _process(_delta: float) -> void:
	shield.visible = is_blocking
	if shield.visible:
		var feet := get_viewport().get_camera_3d().unproject_position(global_position)
		var below := feet + Vector2(-shield.size.x / 2.0, 16.0)
		shield.position = below.clamp(Vector2.ZERO, get_viewport().get_visible_rect().size - shield.size)


func _ready() -> void:
	# Running the test scene directly in the editor bypasses character selection.
	var base_class: String = character.get("base_class", "Warrior")
	attack = Melee.new(base_class)
	model = ClassModel.new(base_class, character.get("appearance", {}))
	add_child(model)
	shoulder.add_excluded_object(get_rid())


func _unhandled_input(event: InputEvent) -> void:
	if _controls_enabled and event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		orbit.rotate_y(-event.screen_relative.x * sensitivity)
		shoulder.rotation.x = clampf(shoulder.rotation.x - event.screen_relative.y * sensitivity,
			deg_to_rad(-60), deg_to_rad(20))


func _physics_process(delta: float) -> void:
	if _controls_enabled and Input.is_action_just_pressed("sneak"):
		_sneak_enabled = not _sneak_enabled
	var sword := model.human.sword
	var previous := sword.global_transform
	var axis := Vector2.ZERO
	if _controls_enabled:
		axis = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := orbit.basis * Vector3(axis.x, 0, axis.y)
	var speed := sprint_speed if Input.is_action_pressed("sprint") else walk_speed
	if _sneak_enabled:
		speed = sneak_speed
	var horizontal := Vector3(velocity.x, 0, velocity.z).move_toward(
		direction * speed, acceleration * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	if not is_on_floor():
		velocity += get_gravity() * delta
	elif _controls_enabled and character.get("base_class") == "Rogue" and Input.is_action_just_pressed("jump"):
		_takeoff_y = position.y
		jumping = true
		velocity.y = jump_speed
	move_and_slide()
	if is_on_floor():
		jumping = false
	# Keep the toggle through jumps, but only grant stealth on the ground.
	sneaking = _sneak_enabled and is_on_floor()
	$SneakIndicator.visible = sneaking
	# Let the Rogue rise in frame instead of locking the camera to the jump.
	var lift := maxf(position.y - _takeoff_y, 0.0) if jumping else 0.0

	if not direction.is_zero_approx():
		var heading := atan2(-direction.x, -direction.z)
		model.rotation.y = lerp_angle(model.rotation.y, heading, 1.0 - exp(-16.0 * delta))
	if attack.advance(delta):
		attack.punch(self, -model.global_basis.z)
	if _controls_enabled and Input.is_action_just_pressed("attack") \
			and attack.progress >= 1.0 and not is_blocking and health > 0:
		attack.start(sword.visible)
		attack_started.emit(sword.visible)

	var motion := get_real_velocity()
	model.animate_motion(Vector2(motion.x, motion.z).length(), delta, jumping, sneaking,
			attack.pose_progress(sword.visible), is_blocking)
	if sword.visible:
		attack.slash(self, previous, sword.global_transform, delta)
	orbit.position.y = _orbit_height - lift * 0.55 - 0.18 * model.crouch
