extends Node3D

@onready var player: CharacterBody3D = $Player
@onready var spawn := player.transform
@onready var inventory := $Inventory
@onready var escape_menu := $EscapeMenu


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	escape_menu.controls_enabled.connect(player.set_controls_enabled)
	if self == get_tree().current_scene:
		escape_menu.quit_requested.connect(_quit_to_menu)


func _quit_to_menu() -> void:
	get_tree().change_scene_to_file("res://menu/main_menu.tscn")


func _physics_process(_delta: float) -> void:
	if player.position.y < -4.0:
		player.transform = spawn
		player.velocity = Vector3.ZERO
		player.reset_physics_interpolation()
