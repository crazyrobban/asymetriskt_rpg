extends Node

const Session := preload("res://multiplayer/session.gd")
const LEVEL := preload("res://levels/test_level.tscn")
const GOLD := Color("f1c984")
const IVORY := Color("f7edda")
const INK := Color("101b25")

@onready var session: Session = $Session
var level: Node3D
var remote: Node3D
var _model: Node3D
var _target: Vector3
var _heading := 0.0
var _speed := 0.0
var _send_interval := 0.0


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_style_screen()
	session.changed.connect(_refresh)
	session.started.connect(_start)
	session.ended.connect(_reset)
	session.pose_received.connect(_update_target)
	%Join.toggled.connect(_set_mode)
	%Automatic.toggled.connect(func(_value): _set_mode(false))
	%Action.pressed.connect(_submit)
	%Back.pressed.connect(_back)
	%Copy.pressed.connect(_copy)
	%Address.item_selected.connect(func(_index): %Copy.text = "Copy invite")
	%Invite.text_submitted.connect(func(_text): _submit())
	%Nickname.text_submitted.connect(func(_text):
		if %Join.button_pressed and %Invite.text.is_empty():
			%Invite.grab_focus()
		else:
			_submit()
	)
	_set_mode(false)
	%Nickname.grab_focus()


func _set_mode(joining: bool) -> void:
	%Automatic.visible = not joining
	%Invite.visible = joining
	%Action.text = "Join lobby" if joining else "Create lobby"
	if joining:
		%Status.text = "Ask the host to copy their invite and send it to you."
	elif %Automatic.button_pressed:
		%Status.text = "Opens one UDP port on a compatible router while you host. Only share your invite with a friend."
	else:
		%Status.text = "Play on the same local network without opening a router port."


func _submit() -> void:
	if session.state == Session.State.READY:
		session.launch()
		return
	if session.state != Session.State.IDLE:
		return
	var nickname: String = %Nickname.text.strip_edges().strip_escapes()
	if nickname.is_empty():
		%Status.text = "Enter a character name first."
		%Nickname.grab_focus()
	elif %Join.button_pressed:
		session.join(nickname, %Invite.text)
	else:
		session.host(nickname, %Automatic.button_pressed)


func _refresh() -> void:
	if session.state == Session.State.PLAYING:
		return
	_clear_level()
	%Setup.hide()
	%Party.visible = session.state != Session.State.CONNECTING
	%Back.text = "Leave lobby" if %Party.visible else "Cancel"
	%Action.visible = session.hosting
	if not %Party.visible:
		%Status.text = "Connecting to the host…"
		%Back.grab_focus()
		return
	%HostSlot.text = "   ◆    Host     ·     " + session.host_name
	var waiting := session.state == Session.State.WAITING
	%GuestSlot.text = "   ◇    Waiting for a companion…" if waiting else "   ◆    Guest    ·     " + session.guest_name
	%GuestSlot.modulate = Color("99aab9") if waiting else IVORY
	%Sharing.visible = session.hosting and not session.discovering
	if session.hosting:
		%Address.clear()
		for ip in session.addresses:
			var kind := "Local" if ip != "127.0.0.1" else "This PC"
			if ip == session.public_address:
				kind = "Internet"
			%Address.add_item("%s   ·   %s" % [kind, ip])
		%Copy.text = "Copy invite"
		%Status.text = session.network_status
		%Action.disabled = waiting
		%Action.text = "Start test level"
		if waiting and session.discovering:
			%Back.grab_focus()
		elif waiting:
			%Copy.grab_focus()
		else:
			%Action.grab_focus()
	else:
		%Status.text = "You’re connected. The host can now start the test level for both players."
		%Back.grab_focus()


func _copy() -> void:
	DisplayServer.clipboard_set(session.invite(%Address.selected))
	%Copy.text = "Copied"


func _back() -> void:
	if session.state == Session.State.IDLE:
		get_tree().change_scene_to_file("res://menu/main_menu.tscn")
	else:
		session.close()


func _reset(reason: String) -> void:
	_clear_level()
	%Setup.show()
	%Party.hide()
	%Back.text = "Back to menu"
	%Action.show()
	%Action.disabled = false
	_set_mode(%Join.button_pressed)
	if not reason.is_empty():
		%Status.text = reason
	%Action.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_back()


func _start() -> void:
	$Screen.hide()
	level = LEVEL.instantiate()
	var offset := Vector3(-0.9 if session.hosting else 0.9, 0, 0)
	level.get_node("Player").position = offset
	add_child(level)
	# Only the local knight owns a controller, collision body and camera.
	remote = Node3D.new()
	_model = preload("res://player/knight.glb").instantiate()
	_model.set_script(preload("res://player/knight.gd"))
	remote.add_child(_model)
	remote.name = "Companion"
	_target = -offset
	remote.position = _target
	_heading = 0.0
	_speed = 0.0
	level.add_child(remote)
	var tag := Label3D.new()
	tag.text = session.guest_name if session.hosting else session.host_name
	tag.position.y = 2.12
	tag.font_size = 34
	tag.modulate = IVORY
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	remote.add_child(tag)


func _clear_level() -> void:
	if level:
		level.queue_free()
		level = null
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		$Screen.show()


func _update_target(position: Vector3, heading: float, speed: float) -> void:
	_target = position
	_heading = heading
	_speed = speed


func _physics_process(delta: float) -> void:
	if not level:
		return
	_send_interval -= delta
	if _send_interval <= 0.0:
		_send_interval = 0.05
		var player: CharacterBody3D = level.player
		var v := player.get_real_velocity()
		session.send_pose(player.position, player.get_node("Knight").rotation.y, Vector2(v.x, v.z).length())
	var blend := 1.0 - exp(-18.0 * delta)
	if remote.position.distance_squared_to(_target) > 16.0:
		remote.position = _target
	else:
		remote.position = remote.position.lerp(_target, blend)
	remote.rotation.y = lerp_angle(remote.rotation.y, _heading, blend)
	_model.animate_stride(_speed, delta)


func _box(fill: Color, edge: Color, border := 1) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(border)
	box.set_content_margin_all(10)
	box.set_corner_radius_all(3)
	return box


func _style_screen() -> void:
	var theme := Theme.new()
	theme.default_font_size = 18
	theme.set_color("font_color", "Label", IVORY)
	var field := _box(Color("0b1621d9"), Color("756752"))
	var highlight := _box(Color("293239"), GOLD)
	var focus := _box(Color.TRANSPARENT, IVORY, 2)
	theme.set_stylebox("normal", "LineEdit", field)
	theme.set_stylebox("focus", "LineEdit", focus)
	theme.set_color("caret_color", "LineEdit", GOLD)
	theme.set_color("font_color", "LineEdit", IVORY)
	for type in ["Button", "OptionButton", "CheckBox"]:
		theme.set_stylebox("focus", type, focus)
		theme.set_color("font_color", type, IVORY)
		theme.set_color("font_hover_color", type, GOLD)
		theme.set_color("font_pressed_color", type, GOLD)
		if type != "CheckBox":
			theme.set_stylebox("normal", type, field)
			for state in ["hover", "pressed", "hover_pressed"]:
				theme.set_stylebox(state, type, highlight)
	$Screen.theme = theme
	for button in [%Host, %Join, %Automatic, %Copy, %Action, %Back, %Address]:
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for slot in [%HostSlot, %GuestSlot]:
		slot.clip_text = true
		slot.add_theme_stylebox_override("normal", field)
	%HostSlot.modulate = GOLD
	%Status.modulate = Color("c9d6e5")
	%Action.add_theme_stylebox_override("normal", _box(Color("e5ba77"), GOLD))
	%Action.add_theme_stylebox_override("hover", _box(GOLD, IVORY))
	%Action.add_theme_stylebox_override("pressed", _box(Color("c79a5c"), GOLD))
	%Action.add_theme_stylebox_override("disabled", field)
	for key in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color"]:
		%Action.add_theme_color_override(key, INK)
