extends Node3D

@onready var player: CharacterBody3D = $Player
@onready var spawn := player.transform


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if self == get_tree().current_scene and event.is_action_pressed("ui_cancel"):
		get_tree().change_scene_to_file("res://menu/main_menu.tscn")


func _physics_process(_delta: float) -> void:
	if player.position.y < -4.0:
		player.transform = spawn
		player.velocity = Vector3.ZERO
		player.reset_physics_interpolation()
