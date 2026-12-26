extends CharacterBody3D

const Slots := preload("res://characters/slots.gd")
const ClassModel := preload("res://player/class_model.gd")

var character := Slots.active
var model: ClassModel
var health := 100
var is_blocking: bool:
	get:
		return Input.is_action_pressed("block")

@export var walk_speed := 3.4
@export var sprint_speed := 6.5
@export var acceleration := 24.0
@export var sensitivity := 0.0025

@onready var orbit: Node3D = $Orbit
@onready var shoulder: SpringArm3D = $Orbit/Shoulder
@onready var shield: TextureRect = $BlockShield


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
	model = ClassModel.new(character.get("base_class", "Warrior"))
	add_child(model)
	shoulder.add_excluded_object(get_rid())


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		orbit.rotate_y(-event.screen_relative.x * sensitivity)
		shoulder.rotation.x = clampf(shoulder.rotation.x - event.screen_relative.y * sensitivity,
			deg_to_rad(-60), deg_to_rad(20))


func _physics_process(delta: float) -> void:
	var axis := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := orbit.basis * Vector3(axis.x, 0, axis.y)
	var speed := sprint_speed if Input.is_action_pressed("sprint") else walk_speed
	var horizontal := Vector3(velocity.x, 0, velocity.z).move_toward(
		direction * speed, acceleration * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	if not is_on_floor():
		velocity += get_gravity() * delta
	move_and_slide()

	if not direction.is_zero_approx():
		var heading := atan2(-direction.x, -direction.z)
		model.rotation.y = lerp_angle(model.rotation.y, heading, 1.0 - exp(-16.0 * delta))
	var motion := get_real_velocity()
	model.animate_stride(Vector2(motion.x, motion.z).length(), delta)
