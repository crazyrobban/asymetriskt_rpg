extends Control

const LEVEL := "res://levels/test_level.tscn"


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	$Actions/Play.pressed.connect(func(): get_tree().change_scene_to_file(LEVEL))
	$Actions/Lobby.pressed.connect(func(): get_tree().change_scene_to_file("res://multiplayer/lobby.tscn"))
	$Actions/Controls.pressed.connect(_show_help.bind(true))
	$Actions/Quit.pressed.connect(get_tree().quit)
	$Help/Back.pressed.connect(_show_help.bind(false))
	$Actions/Play.grab_focus()
	$Header.draw.connect(_draw_divider)


func _show_help(enabled: bool) -> void:
	$Actions.visible = not enabled
	$Help.visible = enabled
	if enabled:
		$Help/Back.grab_focus()
	else:
		$Actions/Controls.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if $Help.visible and event.is_action_pressed("ui_cancel"):
		_show_help(false)


func _draw_divider() -> void:
	var gold := Color("e1b977")
	var header := $Header as Control
	for side in [-1, 1]:
		var start := Vector2(290 + side * 68, 196)
		header.draw_line(start, start + Vector2(side * 118, 0), gold, 1, true)
		header.draw_colored_polygon(PackedVector2Array([
			start + Vector2(-5, 0), start + Vector2(0, -3),
			start + Vector2(5, 0), start + Vector2(0, 3)
		]), gold)
