extends Node

const Door := preload("res://spells/dimension_door.gd")
const Slots := preload("res://characters/slots.gd")
const SanctuaryPicker := preload("res://menu/sanctuary_picker.gd")
const Session := preload("res://multiplayer/session.gd")
const Companion := preload("res://multiplayer/companion.gd")
const MigrationScreen := preload("res://multiplayer/migration_screen.gd")
const Journey := preload("res://interface/journey.gd")
const ROAD := "res://levels/world/north_road/north_road.tscn"
const SPAWNS := [
	Vector3(-0.9, 0, 0), Vector3(0.9, 0, 0),
	Vector3(-2.85, 0, -1.7), Vector3(2.85, 0, -1.7),
]
const Practice := preload("res://multiplayer/practice.gd")
const LEVEL := preload("res://levels/test_level.tscn")
const Style := preload("res://interface/style.gd")
const Progression := preload("res://characters/progression.gd")
const Subclasses := preload("res://characters/subclasses.gd")
const PartyHUD := preload("res://multiplayer/party_hud.gd")
const Seat := preload("res://multiplayer/seat.gd")
const LobbyTheme := preload("res://multiplayer/lobby_theme.gd")

@onready var session: Session = $Session
var stops := SanctuaryPicker.new()
var level: Node3D
var companions: Dictionary[int, Companion] = {}
var _send_interval := 0.0
var _copy_timer := Timer.new()
var _last_pair: Array = []
var _migration_screen := MigrationScreen.new()
var _party: PartyHUD
var _journey: Journey
var _road_scene: PackedScene
var _seats: Array[int] = []


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	LobbyTheme.apply($Screen, %Action)
	$Screen/Header.draw.connect(func(): Style.rule($Screen/Header, 0, 105, 498))
	%PartyCount.draw.connect(_seat_count)
	for i in Session.MAX_PLAYERS:
		%Slots.add_child(Seat.new(i))
	session.changed.connect(_refresh)
	session.preparing.connect(_prepare)
	session.started.connect(_start)
	session.ended.connect(_reset)
	session.pose_received.connect(_update_target)
	session.attack_received.connect(_show_attack)
	add_child(_migration_screen)
	_migration_screen.leave.connect(_quit_to_menu)
	session.migration.read_world = _checkpoint
	session.migration.read_player = _player_snapshot
	session.migration.began.connect(_pause_for_host)
	session.migration.progress.connect(_migration_screen.update_count)
	session.migration.restored.connect(_restore)
	session.migration.spare.status_changed.connect(_refresh)
	%Join.toggled.connect(_set_mode)
	%Automatic.toggled.connect(func(_value): _set_mode(false))
	%Action.pressed.connect(_submit)
	%NorthRoad.pressed.connect(func(): session.launch(true, Session.Biomes.TRAILHEAD))
	stops.attach(%Tavern, true)
	%Tavern.pressed.connect(func(): session.launch(true, stops.destination()))
	%Back.pressed.connect(_back)
	%Copy.pressed.connect(_copy)
	%Paste.pressed.connect(_paste)
	%Address.item_selected.connect(func(_index): _reset_copy())
	%Invite.text_submitted.connect(func(_text): _submit())
	%Change.pressed.connect(_change_character)
	$Picker.return_label = "Back to lobby"
	$Picker.selected.connect(_return_to_setup)
	$Picker.cancelled.connect(_return_to_setup)
	_copy_timer.one_shot = true
	_copy_timer.timeout.connect(_reset_copy)
	add_child(_copy_timer)
	_profile()
	_set_mode(false)
	%Host.grab_focus()
	set_process(false)


func _profile() -> void:
	var hero := Slots.active
	%Face.display(hero)
	if hero.is_empty():
		%Nickname.text = "Choose a character"
		%Level.text = "Select a slot to play"
		return
	var title := "%s   ·   %s" % [hero.name, hero.base_class]
	%Nickname.text = title
	%Nickname.add_theme_font_size_override("font_size", Style.fit(%Nickname.get_theme_default_font(), title, 275, 20))
	var progress := Progression.new(hero)
	%Level.text = "Level %d   ·   Slot %02d" % [progress.level, hero.slot + 1]
	if progress.subclass:
		%Level.text += "   ·   " + Subclasses.title(progress.subclass)
	%Level.add_theme_font_size_override("font_size", Style.fit(%Level.get_theme_default_font(), %Level.text, 273, 16))


func _change_character() -> void:
	if session.state != Session.State.IDLE:
		return
	$Screen.hide()
	$Picker.open()


func _return_to_setup() -> void:
	$Picker.hide()
	$Screen.show()
	_profile()
	_set_mode(%Join.button_pressed)
	%Change.grab_focus()


func _set_mode(joining: bool) -> void:
	%Automatic.visible = not joining
	%BackupMapping.visible = joining
	%Status.offset_top = 512.0 if joining else 472.0
	%Status.offset_bottom = 567.0 if joining else 540.0
	%Invite.visible = joining
	%Paste.visible = joining
	%Action.text = "Join lobby" if joining else "Create lobby"
	%Method.text = "Party invite" if joining else "Connection"
	%Status.modulate = Style.DIM
	if joining:
		%Status.text = "Paste the private invite from your host. It stays hidden on this screen."
		%Invite.grab_focus()
	elif %Automatic.button_pressed:
		%Status.text = "Ask your router to open one port while you host. Turn this off to play on your local network."
	else:
		%Status.text = "Local network only. Send the same invite to up to three friends on this network."


func _paste() -> void:
	%Invite.grab_focus()
	if not DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		%Status.text = "Clipboard unavailable. Type the host invite to join."
		return
	_replace_invite(DisplayServer.clipboard_get())


func _replace_invite(value: String) -> void:
	var field: LineEdit = %Invite
	var invite := value.strip_edges()
	if invite.is_empty() or invite.length() > field.max_length or invite != invite.strip_escapes():
		%Status.text = "Copy one full invite from the host, then try again."
		return
	field.text = invite
	field.deselect()
	field.caret_column = field.text.length()
	%Status.modulate = Style.DIM
	%Status.text = "Invite pasted. Select Join lobby to connect."


func _submit() -> void:
	if session.state == Session.State.READY:
		session.launch()
		return
	if session.state != Session.State.IDLE:
		return
	if Slots.active.is_empty():
		_change_character()
	elif %Join.button_pressed:
		session.join(Slots.active, %Invite.text, %BackupMapping.button_pressed)
	else:
		session.host(Slots.active, %Automatic.button_pressed)


func _refresh() -> void:
	if session.state == Session.State.MIGRATING:
		return
	if session.state in [Session.State.LOADING, Session.State.PLAYING]:
		for id in companions.keys():
			if not session.players.has(id):
				companions[id].queue_free()
				companions.erase(id)
		return
	_clear_level()
	var connecting := session.state == Session.State.CONNECTING
	_connecting(connecting)
	if connecting:
		return
	%Setup.hide()
	%Party.show()
	%Back.text = "Leave lobby"
	%Action.visible = session.hosting
	_destinations(session.hosting and session.state == Session.State.READY)
	_show_roster()
	var full := session.players.size() == Session.MAX_PLAYERS
	%Sharing.visible = session.hosting and not session.discovering and not full
	%Status.offset_top = 505 if %Sharing.visible else 464
	%Status.offset_bottom = 567
	%Status.modulate = Style.DIM
	if session.hosting:
		_host_controls(full)
	else:
		%Status.text = session.migration.spare.status
		if %Status.text.is_empty():
			%Status.text = "Connected. The host chooses practice, the road or a sanctuary."
		%Back.grab_focus()


func _destinations(ready: bool) -> void:
	%NorthRoad.visible = ready
	%Tavern.visible = ready
	%Back.offset_right = 315.0 if ready else 570.0
	%Action.offset_right = 315.0 if ready else 570.0


func _connecting(active: bool) -> void:
	set_process(active)
	for button in [%Host, %Join, %Paste, %Change, %Action, %BackupMapping]:
		button.disabled = active
	%Invite.editable = not active
	if active:
		%Back.text = "Cancel connection"
		%Status.text = "Waiting for a response from the host…"
		%Status.modulate = Style.GOLD
		%Action.text = "Connecting…"
		%Back.grab_focus()


func _process(_delta: float) -> void:
	%Action.text = "Connecting   ·   %d s" % session.connection_seconds_left()


func _host_controls(full: bool) -> void:
	# Leave the selected network interface alone when another guest joins.
	if %Address.item_count != session.addresses.size():
		%Address.clear()
		for ip in session.addresses:
			var kind := "Local" if ip != "127.0.0.1" else "This PC"
			if ip == session.public_address:
				kind = "Internet"
			%Address.add_item("%s   ·   %s" % [kind, ip])
		_reset_copy()
	%Status.text = "Party full. Choose a destination when everyone is ready." if full else session.network_status
	var waiting := session.state == Session.State.WAITING
	%Action.disabled = waiting
	%Action.text = "Waiting for a guest" if waiting else "Combat Practice"
	if waiting:
		if session.discovering:
			%Back.grab_focus()
		else:
			%Copy.grab_focus()
	else:
		%Action.grab_focus()


func _seat_count() -> void:
	for i in Session.MAX_PLAYERS:
		var center := Vector2(388 + i * 32, 17)
		Style.diamond(%PartyCount, center, 8, Style.BRASS)
		Style.diamond(%PartyCount, center, 6, Style.GOLD if i < session.players.size() else Style.INK)


func _show_roster() -> void:
	var ids := session.players.keys()
	%PartyCount.text = "Party   ·   %d / %d" % [ids.size(), Session.MAX_PLAYERS]
	%PartyCount.queue_redraw()
	for i in Session.MAX_PLAYERS:
		var seat: Seat = %Slots.get_child(i)
		if i >= ids.size():
			seat.show_seat()
		else:
			var id: int = ids[i]
			seat.show_seat(session.players[id], id == 1, id == multiplayer.get_unique_id(),
					id == session.migration.successor)


func _copy() -> void:
	if not %Sharing.is_visible_in_tree() or not session.hosting or %Address.selected < 0:
		return
	if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		DisplayServer.clipboard_set(session.invite(%Address.selected))
		%Copy.text = "Copied"
		_copy_timer.start(3.0)
	else:
		%Status.text = "Could not copy the invite. Check clipboard access and try again."
		%Status.modulate = Style.RED


func _reset_copy() -> void:
	_copy_timer.stop()
	%Copy.text = "Copy invite"


func _back() -> void:
	if session.state == Session.State.IDLE:
		get_tree().change_scene_to_file("res://menu/main_menu.tscn")
	else:
		session.close()


func _reset(reason: String) -> void:
	_migration_screen.release()
	_clear_level()
	_profile()
	_connecting(false)
	%Address.clear()
	_reset_copy()
	%Setup.show()
	%Party.hide()
	%Back.text = "Back to menu"
	%Action.show()
	_destinations(false)
	_set_mode(%Join.button_pressed)
	if not reason.is_empty():
		%Status.text = reason
		%Status.modulate = Style.RED
	if %Join.button_pressed:
		%Invite.grab_focus()
		%Invite.select_all()
	else:
		%Host.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if not level and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if $Picker.visible:
			$Picker.go_back()
		else:
			_back()


func _prepare() -> void:
	$Screen.hide()
	_seats = session.players.keys()
	var screen := Journey.new()
	_journey = screen
	add_child(screen)
	var visiting := session.tavern_seed > 0
	screen.party(self)
	screen.destination(session.sanctuary, session.sanctuary.is_empty(), not visiting)
	screen.advance(1)
	# Let everyone see the destination, even when the arena is already cached.
	await screen.next_frame()
	if not is_instance_valid(screen) or screen != _journey:
		return
	var local_id := multiplayer.get_unique_id()
	if visiting:
		# Keep the inherited scene alive with its instance. Releasing it while
		# the road is still building leaks GL textures on Compatibility.
		_road_scene = load(ROAD)
		if not _road_scene:
			session.close("Could not load the North Road. Check the game files and try again.")
			return
		level = _road_scene.instantiate()
		level.party_seed = session.tavern_seed
		level.sanctuary = session.sanctuary
		level.party_index = _seats.find(local_id)
		level.journey = screen
		level.assembled.connect(_populate_party, CONNECT_ONE_SHOT)
		add_child(level)
	else:
		screen.advance(20)
		level = LEVEL.instantiate()
		level.get_node("Player").position = SPAWNS[_seats.find(local_id)]
		add_child(level)
		screen.hold(level)
		screen.advance(40)
		await screen.next_frame()
		if not is_instance_valid(screen) or screen != _journey:
			return
		var practice := Practice.new()
		level.inventory.place_debug_chest(level, Vector3(-3.3, 0, 0.65), 1.35)
		practice.name = "Practice"
		level.add_child(practice)
		if session.hosting:
			_host_practice(practice)
		_populate_party()
		screen.show_world()
		screen.advance(75)
		await screen.next_frame()
		if is_instance_valid(screen) and screen == _journey:
			screen.advance(100)


func seat(id: int) -> Seat:
	# Keep the original portraits and spawn points when a seat empties in transit.
	return %Slots.get_child(_seats.find(id))


func _populate_party() -> void:
	var visiting := session.tavern_seed > 0
	var local_id := multiplayer.get_unique_id()
	level.inventory.online = true
	level.escape_menu.configure_for_party(session.hosting)
	level.escape_menu.quit_requested.connect(_quit_to_menu)
	level.player.attack_started.connect(session.send_attack)
	level.player.firebolts.lobby = self
	level.player.progression.subclass_chosen.connect(_share_subclass)
	for index in _seats.size():
		var id := _seats[index]
		if id == local_id or not session.players.has(id):
			continue
		var entry: Vector3 = level.arrival(index) if visiting else SPAWNS[index]
		var companion := Companion.new(session.players[id], entry)
		companion.name = "Companion_%d" % id
		companions[id] = companion
		level.add_child(companion)
		if visiting:
			companion.add_to_group("tavern_guests")
	_party = PartyHUD.new()
	level.player.hud.add_child(_party)
	_party.follow(self)


func _share_subclass(id: String) -> void:
	session.share_subclass(id, level.player.progression.level)


func _start() -> void:
	if session.tavern_seed:
		level.tavern.service.party(self)
		level.barns.party(self)
		level.encounters.party(self)
	_journey.release(true)
	_send_interval = 0.0


func _host_practice(practice: Practice) -> void:
	level.player.attack_started.connect(practice.record.bind(1))
	session.attack_received.connect(practice.record_remote)


func _checkpoint() -> Dictionary:
	if session.tavern_seed:
		var frame: Dictionary = level.tavern.service.checkpoint()
		frame.barns = level.barns.snapshot()
		frame.fires = level.wildfire.roots.duplicate()
		frame.encounters = level.encounters.fight.checkpoint()
		frame.revision += frame.barns.revision + frame.fires.size() + frame.encounters.revision
		return frame
	return level.get_node("Practice").checkpoint()


func _pause_for_host(character: String, local: bool) -> void:
	level.player.firebolts.reset()
	_migration_screen.open(level, character, local)


func _player_snapshot() -> Dictionary:
	var player: CharacterBody3D = level.player
	return {"position": player.position, "heading": player.model.rotation.y,
			"gear": player.model.human.equipment, "sheathed": player.model.human.sheathed,
			"cloth": player.model.human.tailoring,
			"climb": player.climb.pose.snapshot(),
			"channeling": player.door != null and player.door.channeling}


func _restore(ids: Dictionary, world: Dictionary) -> void:
	# Keep every surviving model, including its animation, outfit and
	# effects. Release old node names before assigning ENet's new IDs.
	var old := companions.duplicate()
	companions.clear()
	for id: int in old:
		var actor: Companion = old[id]
		actor.name = "Previous_%d" % id
		if not ids.has(id):
			actor.queue_free()
	for id: int in old:
		if ids.has(id):
			var actor: Companion = old[id]
			actor.name = "Companion_%d" % ids[id]
			actor.restore_pose(world.poses[ids[id]])
			companions[ids[id]] = actor
	_party.remap(ids)
	# A choice saved just as the old host went away may never have reached it.
	var progress: Progression = level.player.progression
	session.share_subclass(progress.subclass, progress.level, true)
	# Force an open portal to be sent again. If the caster released the
	# button while paused, keep the old pair until its close is sent.
	if level.player.focusing:
		_last_pair.clear()
	_send_interval = 0.0
	level.escape_menu.configure_for_party(session.hosting, companions.is_empty())
	if session.tavern_seed:
		var service_frame := world.duplicate()
		service_frame.revision -= world.barns.revision + world.fires.size() + world.encounters.revision
		level.tavern.service.restore(ids, service_frame)
		level.barns.restore(ids, world.barns)
		level.wildfire.restore(world.fires)
		level.encounters.restore(ids, world.encounters)
	else:
		var practice: Practice = level.get_node("Practice")
		practice.restore(world)
		# An unconfirmed contact from the previous host must not land twice.
		level.player.attack.cancel()
		if session.hosting:
			_host_practice(practice)
	_migration_screen.release()


func _quit_to_menu() -> void:
	session.close()
	get_tree().change_scene_to_file("res://menu/main_menu.tscn")


func _clear_level() -> void:
	if is_instance_valid(_journey):
		if level:
			# Don't tick a partial street between unpausing and queued deletion.
			level.process_mode = PROCESS_MODE_DISABLED
		_journey.release(false)
		_journey.queue_free()
		_journey = null
		$Screen.show()
	_seats.clear()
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
		dodge_move: int, dodge_phase: float, sheathed: bool, climb: Vector4, cloth: int) -> void:
	if companions.has(id):
		companions[id].update_target(position, heading, speed, jumping, sneaking, blocking, equipment,
				dodge_move, dodge_phase, sheathed, climb, cloth)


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
	if session.state != Session.State.PLAYING or not level or not companions.has(id):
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
	if not level or session.state != Session.State.PLAYING:
		return
	_send_interval -= delta
	if _send_interval <= 0.0:
		# The first pose tells peers they can drop their loading timeout.
		if session.tavern_seed and level.arriving:
			return
		_send_interval = 0.05
		var player: CharacterBody3D = level.player
		_send_door(player.door)
		var v := Vector3.ZERO if player.focusing or player.seated or player.climb.active else player.get_real_velocity()
		session.send_pose(player.position, player.model.rotation.y, Vector2(v.x, v.z).length(),
			player.jumping, player.sneaking, player.is_blocking, player.model.human.equipment,
			player.dodge.move, player.dodge.phase, player.model.human.sheathed, player.climb.pose.snapshot(),
			player.model.human.tailoring)
