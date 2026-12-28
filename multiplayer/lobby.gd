extends Node

const Door := preload("res://spells/dimension_door.gd")
const Slots := preload("res://characters/slots.gd")
const Session := preload("res://multiplayer/session.gd")
const Companion := preload("res://multiplayer/companion.gd")
const SPAWNS := [
	Vector3(-0.9, 0, 0), Vector3(0.9, 0, 0),
	Vector3(-2.85, 0, -1.7), Vector3(2.85, 0, -1.7),
]
const Practice := preload("res://multiplayer/practice.gd")
const LEVEL := preload("res://levels/test_level.tscn")
const GOLD := Color("f1c984")
const IVORY := Color("f7edda")
const INK := Color("101b25")

@onready var session: Session = $Session
var level: Node3D
var companions: Dictionary[int, Companion] = {}
var _send_interval := 0.0
var _last_pair: Array = []


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_style_screen()
	session.changed.connect(_refresh)
	session.started.connect(_start)
	session.ended.connect(_reset)
	session.pose_received.connect(_update_target)
	session.attack_received.connect(_show_attack)
	%Join.toggled.connect(_set_mode)
	%Automatic.toggled.connect(func(_value): _set_mode(false))
	%Action.pressed.connect(_submit)
	%Back.pressed.connect(_back)
	%Copy.pressed.connect(_copy)
	%Address.item_selected.connect(func(_index): %Copy.text = "Copy invite")
	%Invite.text_submitted.connect(func(_text): _submit())
	_set_mode(false)
	if not Slots.active.is_empty():
		%Nickname.text = "%s    ·    %s" % [Slots.active.name, Slots.active.base_class]
	%Host.grab_focus()


func _set_mode(joining: bool) -> void:
	%Automatic.visible = not joining
	%Invite.visible = joining
	%Action.text = "Join lobby" if joining else "Create lobby"
	if joining:
		%Status.text = "Ask the host to copy their invite and send it to you."
	elif %Automatic.button_pressed:
		%Status.text = "Opens one UDP port on a compatible router while you host. Share your invite privately with up to three guests."
	else:
		%Status.text = "Play on the same local network without opening a router port."


func _submit() -> void:
	if session.state == Session.State.READY:
		session.launch()
		return
	if session.state != Session.State.IDLE:
		return
	if Slots.active.is_empty():
		%Status.text = "Choose a character from the main menu first."
	elif %Join.button_pressed:
		session.join(Slots.active, %Invite.text)
	else:
		session.host(Slots.active, %Automatic.button_pressed)


func _refresh() -> void:
	if session.state == Session.State.PLAYING:
		for id in companions.keys():
			if not session.players.has(id):
				companions[id].queue_free()
				companions.erase(id)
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
	_show_roster()
	var waiting := session.state == Session.State.WAITING
	var full := session.players.size() == Session.MAX_PLAYERS
	%Sharing.visible = session.hosting and not session.discovering and not full
	if session.hosting:
		# Keep the selected LAN interface when another guest joins.
		if %Address.item_count != session.addresses.size():
			%Address.clear()
			for ip in session.addresses:
				var kind := "Local" if ip != "127.0.0.1" else "This PC"
				if ip == session.public_address:
					kind = "Internet"
				%Address.add_item("%s   ·   %s" % [kind, ip])
		%Copy.text = "Copy invite"
		%Status.text = "Party full. Everyone is ready to enter the test level." if full else session.network_status
		%Action.disabled = waiting
		%Action.text = "Start test level"
		if waiting and session.discovering:
			%Back.grab_focus()
		elif waiting:
			%Copy.grab_focus()
		else:
			%Action.grab_focus()
	else:
		%Status.text = "You’re connected. Waiting for the host to start the test level."
		%Back.grab_focus()


func _show_roster() -> void:
	var ids := session.players.keys()
	%PartyCount.text = "Party   ·   %d / %d" % [ids.size(), Session.MAX_PLAYERS]
	for index in Session.MAX_PLAYERS:
		var slot: Label = %Slots.get_child(index)
		if index >= ids.size():
			slot.text = "   ◇    Open seat"
			slot.modulate = Color("99aab9")
			continue
		var id: int = ids[index]
		var role := "Host" if id == 1 else "Guest"
		var you := "  (you)" if id == multiplayer.get_unique_id() else ""
		slot.text = "   ◆    %s    ·    %s%s" % [role, session.players[id].name, you]
		slot.modulate = GOLD if id == 1 else IVORY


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
	%Address.clear()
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
	if not level and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_back()


func _start() -> void:
	$Screen.hide()
	level = LEVEL.instantiate()
	var ids := session.players.keys()
	var local_id := multiplayer.get_unique_id()
	level.get_node("Player").position = SPAWNS[ids.find(local_id)]
	add_child(level)
	var practice := Practice.new()
	practice.name = "Practice"
	level.add_child(practice)
	if session.hosting:
		level.player.attack_started.connect(practice.record.bind(local_id))
		session.attack_received.connect(practice.record_remote)
	level.inventory.online = true
	level.escape_menu.configure_for_party(session.hosting)
	level.escape_menu.quit_requested.connect(_quit_to_menu)
	level.player.attack_started.connect(session.send_attack)
	for index in ids.size():
		var id: int = ids[index]
		if id == local_id:
			continue
		var companion := Companion.new(session.players[id], SPAWNS[index])
		companion.name = "Companion_%d" % id
		companions[id] = companion
		level.add_child(companion)


func _quit_to_menu() -> void:
	session.close()
	get_tree().change_scene_to_file("res://menu/main_menu.tscn")


func _clear_level() -> void:
	if level:
		_last_pair.clear()
		companions.clear()
		level.queue_free()
		level = null
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		$Screen.show()


func _show_attack(id: int, weapon_id: int, move: int, origin: Vector3, left: bool) -> void:
	if companions.has(id):
		companions[id].start_attack(weapon_id, move, origin, left)


func _update_target(id: int, position: Vector3, heading: float, speed: float,
		jumping: bool, sneaking: bool, blocking: bool, equipment: int,
		dodge_move: int, dodge_phase: float, sheathed: bool) -> void:
	if companions.has(id):
		companions[id].update_target(position, heading, speed, jumping, sneaking, blocking, equipment,
				dodge_move, dodge_phase, sheathed)


# The caster sweeps locally at physics rate. Send only changes at the pose
# cadence, ordered with the reliable close so a late update cannot reopen it.
func _send_door(door: Door) -> void:
	if not door or not door.channeling:
		if not _last_pair.is_empty():
			_last_pair.clear()
			_door_changed.rpc(false, Vector3.ZERO, 0.0, Vector3.ZERO, 0.0)
		return
	var state := [door.entrance.global_position, door.entrance.global_rotation.y,
			door.exit.global_position, door.exit.global_rotation.y]
	if state != _last_pair:
		_last_pair = state
		_door_changed.rpc(true, state[0], state[1], state[2], state[3])


@rpc("any_peer", "call_remote", "reliable")
func _door_changed(active: bool, a: Vector3, yaw_a: float, b: Vector3, yaw_b: float) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not level or not companions.has(id):
		return
	var caster := companions[id]
	if not caster.door:
		return
	if not active:
		caster.door.cancel()
		return
	if not a.is_finite() or not b.is_finite() or not is_finite(yaw_a) or not is_finite(yaw_b):
		return
	# Allow for the last movement packet still being interpolated.
	if maxf(a.distance_to(caster.global_position), b.distance_to(caster.global_position)) > Door.MAX_RANGE + 2.0:
		return
	caster.door.replicate(a, yaw_a, b, yaw_b)


func _physics_process(delta: float) -> void:
	if not level:
		return
	_send_interval -= delta
	if _send_interval <= 0.0:
		_send_interval = 0.05
		var player: CharacterBody3D = level.player
		_send_door(player.door)
		var v := Vector3.ZERO if player.focusing else player.get_real_velocity()
		session.send_pose(player.position, player.model.rotation.y, Vector2(v.x, v.z).length(),
			player.jumping, player.sneaking, player.is_blocking, level.inventory.gear.worn,
			player.dodge.move, player.dodge.phase, player.model.human.sheathed)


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
	var row := _box(Color("0b1621d9"), Color("756752"))
	row.set_content_margin_all(5)
	for index in Session.MAX_PLAYERS:
		var slot := Label.new()
		slot.custom_minimum_size.y = 37
		slot.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		slot.clip_text = true
		slot.add_theme_stylebox_override("normal", row)
		%Slots.add_child(slot)
	%Status.modulate = Color("c9d6e5")
	%Action.add_theme_stylebox_override("normal", _box(Color("e5ba77"), GOLD))
	%Action.add_theme_stylebox_override("hover", _box(GOLD, IVORY))
	%Action.add_theme_stylebox_override("pressed", _box(Color("c79a5c"), GOLD))
	%Action.add_theme_stylebox_override("disabled", field)
	for key in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color"]:
		%Action.add_theme_color_override(key, INK)
