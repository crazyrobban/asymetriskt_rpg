extends CanvasLayer

signal controls_enabled(enabled: bool)
signal quit_requested

const Settings := preload("res://menu/settings/settings.gd")
const FADE_SECONDS := 0.18

var settings: Settings
var _online := false
var _open := false
var _fade: Tween


func _ready() -> void:
	get_node("/root/Preferences").fit_window($Overlay/Panel)
	get_node("/root/Preferences").fit_window($Overlay/Help)
	%Settings.pressed.connect(_settings)
	%Resume.pressed.connect(_toggle)
	%Quit.pressed.connect(_quit)
	%Controls.pressed.connect(_show_help.bind(true))
	$Overlay/Help/Back.pressed.connect(_show_help.bind(false))
	$Overlay.modulate.a = 0.0
	hide()


func configure_for_party(hosting: bool, alone := false) -> void:
	_online = true
	%Heading.text = "Game Menu"
	if alone:
		%Hint.text = "You are the last player. Quit to return to the main menu."
	elif hosting:
		%Hint.text = "If you quit, a remaining player takes over as host."
	else:
		%Hint.text = "Play continues. Quitting leaves the party."


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if settings:
			settings._cancel()
		elif $Overlay/Help.visible:
			_show_help(false)
		else:
			_toggle()


func _settings() -> void:
	if not _open or settings:
		return
	$Overlay/Panel.hide()
	settings = Settings.new()
	settings.in_game = true
	settings.name = "GameSettings"
	$Overlay.add_child(settings)
	settings.closed.connect(func():
		settings.hide()
		settings.queue_free()
		settings = null
		$Overlay/Panel.show()
		%Settings.grab_focus()
	)


func _show_help(enabled: bool) -> void:
	$Overlay/Panel.visible = not enabled
	if enabled:
		$Overlay/Help.open($"../Player".skill_slots, _online)
	else:
		$Overlay/Help.hide()
		%Controls.grab_focus()


func _toggle() -> void:
	if _fade:
		_fade.kill()
	_open = not _open
	%Resume.disabled = not _open
	%Quit.disabled = not _open
	%Controls.disabled = not _open
	%Settings.disabled = not _open
	if _open:
		controls_enabled.emit(false)
		if not _online:
			get_tree().paused = true
		show()
		%Resume.grab_focus()
	_fade = create_tween().set_trans(Tween.TRANS_SINE)
	_fade.tween_property($Overlay, "modulate:a", 1.0 if _open else 0.0, FADE_SECONDS)
	if not _open:
		_fade.tween_callback(_resume)


func _resume() -> void:
	# Keep gameplay input locked until the click that closed the menu has cleared.
	hide()
	if not _online:
		get_tree().paused = false
	controls_enabled.emit(true)


func _quit() -> void:
	if not _online:
		get_tree().paused = false
	quit_requested.emit()
