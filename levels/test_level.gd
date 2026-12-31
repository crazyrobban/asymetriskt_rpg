extends Node3D

@onready var player: CharacterBody3D = $Player
@onready var spawn := player.transform
@onready var inventory := $Inventory
@onready var escape_menu := $EscapeMenu


func _ready() -> void:
	escape_menu.controls_enabled.connect(player.set_controls_enabled)
	if self == get_tree().current_scene:
		escape_menu.quit_requested.connect(_quit_to_menu)


func _quit_to_menu() -> void:
	get_tree().change_scene_to_file("res://menu/main_menu.tscn")


# Levels with ambient loops opt in while they own the window, including
# a North Road instance inside the current co-op lobby. Leave any existing
# close handler alone and restore normal behavior on return to the menu.
func _drain_audio_on_close() -> void:
	var tree := get_tree()
	var scene := tree.current_scene
	if not tree.auto_accept_quit or not scene or (self != scene and not scene.is_ancestor_of(self)):
		return
	tree.auto_accept_quit = false
	tree.root.close_requested.connect(_close_window, CONNECT_ONE_SHOT)
	tree_exiting.connect(_release_window, CONNECT_ONE_SHOT)


func _close_window() -> void:
	# Tear down the world first. Give the mixer time to retire the stopped
	# playbacks, even if the player closed the window with the game paused.
	var tree := get_tree()
	tree.paused = false
	tree.unload_current_scene.call_deferred()
	tree.create_timer(0.25, true, false, true).timeout.connect(tree.quit)


func _release_window() -> void:
	var tree := get_tree()
	if tree.root.close_requested.is_connected(_close_window):
		tree.root.close_requested.disconnect(_close_window)
	tree.auto_accept_quit = true


func _physics_process(_delta: float) -> void:
	if player.position.y < -4.0:
		player.target_lock.clear()
		player.transform = spawn
		player.velocity = Vector3.ZERO
		player.reset_physics_interpolation()
