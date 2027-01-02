extends Node3D
## The host owns the tab. Guests send a verb and, only for sitting, a chair
## number. Position, price, recipients and the assigned mug are resolved here.

const Tab := preload("res://levels/world/tavern/tab.gd")
const Pose := preload("res://levels/world/tavern/pose.gd")
const Counter := preload("res://levels/world/tavern/counter.gd")
const GULP_AT := 0.62
const Action = Tab.Action
const Mug = Tab.Mug

var tab := Tab.new([1])
var counter := Counter.new()
var ordering := false
var local_id := 1
var glasses: Dictionary[int, MeshInstance3D] = {}
var _level: Node3D
var _lobby: Node
var _player: CharacterBody3D
var _next_chime := 0.0
var _align_until := 0.0
var _watching: Dictionary[int, bool] = {}
var _pouring := 0
var _seat := -1
var _feet := Vector3.ZERO
var _yaw := 0.0
var _pitch := 0.0
var _arm_length := 0.0
var _time := 0.0
var _revision := 0
var _sips: Dictionary[int, float] = {}
var _settling: Dictionary[int, float] = {}
var _waiting := false
var _in_queue := false
var _camera := Camera3D.new()
var _original: Camera3D
var _view := 0.0
var _inn: Node3D:
	get:
		return _level.inn_at(_player.global_position)


func _init(level: Node3D) -> void:
	name = "Service"
	_level = level
	# Apply poses after both the controller and the remote interpolation.
	process_physics_priority = 12


func _ready() -> void:
	_player = _level.player
	_camera.name = "CounterView"
	_camera.cull_mask = _inn.INSIDE
	_camera.far = 35.0
	add_child(_camera)
	var overlay := CanvasLayer.new()
	overlay.name = "Inn"
	overlay.layer = 6
	add_child(overlay)
	overlay.add_child(counter)
	counter.selected.connect(_request)
	counter.leave.connect(close)


func party(lobby: Node) -> void:
	_lobby = lobby
	for guest: Node3D in lobby.companions.values():
		guest.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_ON
		guest.reset_physics_interpolation()
	local_id = multiplayer.get_unique_id()
	tab = Tab.new(_lobby.session.players.keys())
	_lobby.session.changed.connect(_roster_changed)
	# A slow machine may still be generating the road. Only send to peers
	# that have instantiated this RPC path and all the companion models.
	if local_id != 1:
		_arrived.rpc_id(1)


@rpc("any_peer", "call_remote", "reliable")
func _arrived() -> void:
	var id := multiplayer.get_remote_sender_id()
	if _lobby and local_id == 1 and _lobby.session.players.has(id):
		# The first rendered street can stall a peer after its initial sample.
		# Recheck once a second during arrival, then use the normal cadence.
		if not _watching.has(id):
			_align_until = _time + 4.0
			_next_chime = minf(_next_chime, _time + 1.0)
		_watching[id] = true
		_sync.rpc_id(id, tab.snapshot(), 0, _revision)
		_chime.rpc_id(id, _level.street_time)


# The party loads the road at different times. Send one clock sample to
# ready guests. These sparse samples also drive the weather. Keep them
# off the ordered, lossy pose stream, where a newer pose can discard one.
@rpc("authority", "call_remote", "reliable")
func _chime(seconds: float) -> void:
	_level.set_street_time(seconds)


func _roster_changed() -> void:
	# The host sends its roster and the next tab snapshot as separate
	# messages. A guest can render between them. Immediately release the
	# absent seat and mug on every peer using the confirmed roster.
	if not _lobby.level or not _lobby.session.players.has(local_id):
		return
	var changed := false
	for id: int in tab.coins.keys():
		if not _lobby.session.players.has(id):
			_watching.erase(id)
			tab.remove(id)
			changed = true
	if changed:
		if local_id == 1:
			_publish(0)
		else:
			_present(0)


func checkpoint() -> Dictionary:
	return {"revision": _revision, "tab": tab.snapshot(), "street": _level.street_time}


func restore(ids: Dictionary, frame: Dictionary) -> void:
	local_id = multiplayer.get_unique_id()
	_revision = frame.revision
	_level.set_street_time(frame.street, true)
	_watching.clear()
	_waiting = false
	_next_chime = _time
	_align_until = _time + 4.0
	if local_id == 1:
		for id in ids.values():
			if id != 1:
				_watching[id] = true
	tab.restore(frame.tab.duplicate(true), ids)
	_sips.assign(tab._drinking)
	_settling.clear()
	for id in tab.seats:
		_settling[id] = 0.0
	var previous := glasses.duplicate()
	glasses.clear()
	for old: int in previous:
		if ids.has(old) and tab.mug(ids[old]) >= Mug.SERVED:
			glasses[ids[old]] = previous[old]
		else:
			previous[old].queue_free()
	_pouring = -1
	_present(0)


func _actor(id: int) -> Node3D:
	if id == local_id:
		return _player
	return _lobby.companions.get(id) if _lobby else null


func _request(action: int, target := -1) -> void:
	if _waiting:
		return
	_waiting = true
	if local_id == 1:
		_decide(1, action, target)
	else:
		_ask.rpc_id(1, action, target)


@rpc("any_peer", "call_remote", "reliable")
func _ask(action: int, target: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if local_id == 1 and _lobby and _watching.has(id) and _lobby.session.players.has(id):
		_decide(id, action, target)


func _decide(id: int, action: int, target: int) -> void:
	var actor := _actor(id)
	if not actor:
		return
	var position_now: Vector3 = actor.global_position if id == local_id else actor.reported_position()
	var venue: Node3D = _level.inn_at(position_now)
	var reason := ""
	if action == Action.DOOR and tab.doors.get(venue.town, 0):
		for peer in tab.coins:
			var guest := _actor(peer)
			if not guest:
				continue
			var p := venue.to_local(guest.global_position if peer == local_id else guest.reported_position())
			if absf(p.x) < 1.65 and absf(p.z - venue.THRESHOLD.z) < 0.48 and absf(p.y) < 2.7:
				reason = "Step clear of the doorway."
				break
	if reason.is_empty():
		reason = tab.request(venue, id, action, target, venue.to_local(position_now))
	if reason.is_empty():
		_publish(id)
	elif id == local_id:
		_rejected(reason)
	else:
		_rejected.rpc_id(id, reason)


@rpc("authority", "call_remote", "reliable")
func _rejected(reason: String) -> void:
	_waiting = false
	counter.notify(reason)


func _publish(requester: int) -> void:
	_revision += 1
	if not _watching.is_empty():
		var state := tab.snapshot()
		for id: int in _watching:
			_sync.rpc_id(id, state, requester, _revision)
	_present(requester)


@rpc("authority", "call_remote", "reliable")
func _sync(state: Dictionary, requester: int, revision: int) -> void:
	_revision = revision
	tab.read(state)
	_present(requester)


func _present(requester: int) -> void:
	if requester == local_id:
		_waiting = false
	var chair: int = tab.seats.get(local_id, -1)
	for venue: Node3D in _level.inns.values():
		venue.set_door(tab.doors.get(venue.town, 0))
		if venue.sounds:
			var here := {}
			for id in tab.seats:
				if tab.seat_towns[id] == venue.town:
					here[id] = tab.seats[id]
			venue.sounds.seats(here, venue.chairs)
	for id: int in _settling.keys():
		if not tab.seats.has(id):
			_settling.erase(id)
	for id in tab.seats:
		if not _settling.has(id):
			_settling[id] = 1.0
	if chair != _seat:
		_move_to(chair)
	var mug := tab.mug(local_id)
	if mug == Mug.ORDERED and not _in_queue and requester != local_id and _lobby and _lobby.session.players.has(requester):
		counter.notify("%s bought the party a round." % _lobby.session.players[requester].name)
	_in_queue = mug == Mug.ORDERED
	_player.set_resting(chair >= 0, mug >= Mug.HELD)
	if ordering:
		if mug >= Mug.HELD:
			close()
		else:
			counter.refresh(tab, local_id, _inn.can_take(_inn.to_local(_player.global_position), tab.coasters[local_id]))
	if _lobby:
		for id: int in _lobby.companions:
			_lobby.companions[id].seated = tab.seats.has(id)
	if _pouring != tab.serving():
		for venue: Node3D in _level.inns.values():
			if tab.serving() and tab.mug_towns[tab.serving()] == venue.town:
				var place: Vector3 = venue.serving_place(tab.coasters[tab.serving()])
				if venue.keeper:
					venue.keeper.serve(place)
				if venue.sounds:
					venue.sounds.pour(place)
			elif venue.keeper:
				venue.keeper.cancel_service()
		_pouring = tab.serving()
	for id: int in glasses.keys():
		if not tab.mugs.has(id):
			var actor := _actor(id)
			if _sips.has(id) and actor and tab.coins.has(id):
				_throw(glasses[id], actor.model)
			else:
				glasses[id].queue_free()
			glasses.erase(id)
			_sips.erase(id)
	update_coasters()
	for id: int in tab.mugs:
		if tab.mug(id) == Mug.ORDERED:
			continue
		if not glasses.has(id):
			var venue: Node3D = _level.inns[tab.mug_towns[id]]
			var spot: Vector3 = venue.to_global(venue.serving_place(tab.coasters[id]))
			glasses[id] = venue.piece(self, "Ale%d" % id, venue.MUG, to_local(spot), 0.38)
			glasses[id].material_override = venue.FINISH.duplicate()
			glasses[id].physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_ON
			if id == local_id and not ordering:
				counter.notify("Your ale is ready at %s." % venue.title)
		if tab.mug(id) == Mug.DRINKING and not _sips.has(id):
			_sips[id] = tab._drinking.get(id, 0.0)


func update_coasters() -> void:
	for venue: Node3D in _level.inns.values():
		if not venue.contact:
			continue
		for i in 4:
			var id: Variant = tab.coasters.find_key(i)
			venue.contact.served(i, id != null and tab.mug(id) == Mug.SERVED and tab.mug_towns[id] == venue.town)


func _move_to(index: int) -> void:
	if index >= 0:
		_feet = _player.global_position
		_yaw = _player.orbit.rotation.y
		_pitch = _player.shoulder.rotation.x
		_arm_length = _player.shoulder.spring_length
		_player.shoulder.spring_length = 2.45
		var chair: Transform3D = _inn.global_transform * _inn.chairs[index]
		_player.global_position = chair.origin
		_player.orbit.rotation.y = chair.basis.get_euler().y
		_player.model.rotation.y = _player.orbit.rotation.y
		_player.shoulder.rotation.x = -0.244
	else:
		# The original approach is a known clear place beside this chair.
		_player.global_position = _feet
		_player.orbit.rotation.y = _yaw
		_player.model.rotation.y = _yaw
		_player.shoulder.rotation.x = _pitch
		_player.shoulder.spring_length = _arm_length
		_player.model.position.y = 0.0
	_player.reset_physics_interpolation()
	_seat = index


func _gulp(id: int) -> void:
	# The mug follows either the local hand or its mirrored companion.
	var voice := AudioStreamPlayer3D.new()
	voice.name = "Gulp"
	voice.stream = preload("res://assets/audio/tavern/glugg.ogg")
	voice.bus = &"SFX"
	voice.volume_db = -6
	voice.unit_size = 3.2 if id == local_id else 1.65
	voice.max_distance = 11
	glasses[id].add_child(voice)
	voice.finished.connect(voice.queue_free)
	voice.play()


func _physics_process(delta: float) -> void:
	if not is_inside_tree() or _level.is_queued_for_deletion():
		return
	_time += delta
	if not _watching.is_empty() and _time >= _next_chime:
		_next_chime = _time + (1.0 if _time < _align_until else 6.0)
		for id: int in _watching:
			_chime.rpc_id(id, _level.street_time)
	if local_id == 1 and tab.advance(delta):
		_publish(0)
	for id: int in _sips:
		if _sips[id] < GULP_AT and _sips[id] + delta >= GULP_AT and glasses.has(id):
			_gulp(id)
		_sips[id] += delta
	for id: int in tab.seats:
		var actor := _actor(id)
		if not actor:
			continue
		_settling[id] = maxf(0.0, _settling[id] - delta / 0.39)
		var venue: Node3D = _level.inns[tab.seat_towns[id]]
		var chair: Transform3D = venue.global_transform * venue.chairs[tab.seats[id]]
		if id != local_id:
			actor.global_transform = chair
		var t: float = _sips.get(id, 0.0)
		var sip := Pose.sip_weight(t)
		Pose.sit(actor.model, delta, _time * 1.71 + tab.coasters[id],
				0.19 * sin(0.61 * _time) * (1.0 - sip), 0.0, 0.0, sip, _entry(id))
	for id: int in glasses:
		var glass := glasses[id]
		if tab.mug(id) == Mug.SERVED:
			var venue: Node3D = _level.inns[tab.mug_towns[id]]
			glass.visible = venue.room != null and venue.room.visible
			continue
		var actor := _actor(id)
		glass.visible = actor != null
		if actor:
			glass.layers = 1
			var t: float = _sips.get(id, 0.0)
			if not tab.seats.has(id) and t > 0.0:
				actor.model.head.rotation.x += 0.36 * Pose.sip_weight(t)
				var rig: Skeleton3D = actor.model.human.skeleton
				rig.set_bone_pose_rotation(rig.find_bone("Head"), actor.model.head.quaternion)
			if t > 0.0:
				glass.material_override.set_shader_parameter("drained", smoothstep(0.78, 1.56, t))
			Pose.hold(actor.model, glass, tab.seats.has(id), t, false, _entry(id))


# Once the host consumes the drink, each peer animates disposable scenery.
# It cannot push players, intercept combat rays or become an inventory item.
func _throw(glass: MeshInstance3D, model: Node3D) -> void:
	var body := RigidBody3D.new()
	body.name = "EmptyTankard"
	body.collision_layer = 0
	body.collision_mask = 1
	body.mass = 0.32
	body.continuous_cd = true
	body.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_ON
	body.physics_material_override = PhysicsMaterial.new()
	body.physics_material_override.bounce = 0.23
	var hull := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.087
	shape.height = 0.196
	hull.shape = shape
	body.add_child(hull)
	_level.add_child(body, true)
	body.add_to_group("empty_tankards")
	body.global_transform = glass.global_transform.translated_local(Vector3.UP * 0.098)
	glass.material_override.set_shader_parameter("drained", 1.0)
	glass.reparent(body)
	body.linear_velocity = model.global_basis.orthonormalized() * Vector3(1.53, 0.86, 1.71)
	body.angular_velocity = model.global_basis.orthonormalized() * Vector3(7.7, 1.35, -4.5)
	body.reset_physics_interpolation()
	get_tree().create_timer(12.0).timeout.connect(body.queue_free)


func _entry(id: int) -> float:
	return smoothstep(0.0, 1.0, _settling.get(id, 0.0))


func _available() -> bool:
	return _player.hud.visible and not _level.escape_menu.visible and not _level.inventory.screen.visible \
			and _player.health > 0 and not _player.spell_ready and not _player.dodge.active \
			and _player.attack.progress >= 1.0 and not _player.jumping and (_seat >= 0 or _player.is_on_floor())


func _nearest(p: Vector3) -> int:
	var best := INF
	var index := -1
	for i in _inn.chairs.size():
		if not _inn.can_sit(p, i) or tab.occupied(_inn.town, i):
			continue
		var distance := p.distance_squared_to(_inn.chairs[i].origin)
		if distance < best:
			index = i
			best = distance
	return index


func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var key: Key = event.physical_keycode if event.physical_keycode else event.keycode
	if ordering:
		if key in [KEY_TAB, KEY_DOWN, KEY_UP, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			return
		get_viewport().set_input_as_handled()
		if key == KEY_ESCAPE:
			close()
		elif key == KEY_F:
			if tab.mug(local_id) == Mug.SERVED and not counter.collect.disabled:
				_request(Action.TAKE)
			else:
				close()
		elif key == KEY_1 and counter.one.visible and not counter.one.disabled:
			_request(Action.ONE)
		elif key == KEY_2 and counter.rounds.visible and not counter.rounds.disabled:
			_request(Action.ROUND)
		return
	if key not in [KEY_F, KEY_G] or not _available():
		return
	if key == KEY_G:
		if tab.mug(local_id) == Mug.HELD:
			_request(Action.DRINK)
			get_viewport().set_input_as_handled()
		return
	var p := _inn.to_local(_player.global_position)
	if _seat >= 0:
		_request(Action.STAND)
	elif not _player.gear.nearest(_player.position).is_empty():
		return
	elif _inn.near_door(p):
		_request(Action.DOOR)
	elif _inn.at_bar(p):
		if tab.mug(local_id) in [Mug.SERVED, Mug.ORDERED] and tab.mug_towns[local_id] != _inn.town:
			counter.notify("Your ale is at %s." % _level.inns[tab.mug_towns[local_id]].title)
			get_viewport().set_input_as_handled()
			return
		if tab.mug(local_id) == Mug.SERVED and _inn.can_take(p, tab.coasters[local_id]):
			_request(Action.TAKE)
		elif tab.mug(local_id) < Mug.HELD:
			_open()
	elif _inn.shelter(_player.global_position) > 0.0:
		var chair := _nearest(p)
		if chair < 0:
			return
		_request(Action.SIT, chair)
	else:
		return
	get_viewport().set_input_as_handled()


func _open() -> void:
	# A distant respawn may reach the bar before the local actors load.
	if not _inn.keeper:
		return
	ordering = true
	_player.velocity = Vector3.ZERO
	_player.set_controls_enabled(false)
	_player.target_lock.clear()
	_inn.keeper.talking = true
	_original = get_viewport().get_camera_3d()
	_view = 0.0
	_frame(0.0)
	counter.venue = _inn.title
	counter.innkeeper = _inn.innkeeper
	counter.show()
	_camera.make_current()
	counter.refresh(tab, local_id, _inn.can_take(_inn.to_local(_player.global_position), tab.coasters[local_id]))
	counter.open()


func _frame(delta: float) -> void:
	# Leave the price card to Astrid's left, then widen to show all coasters.
	_view = move_toward(_view, 1.0 if tab.mug(local_id) else 0.0, delta * 1.95)
	var blend := smoothstep(0.0, 1.0, _view)
	_camera.global_position = _inn.to_global(Vector3(-0.49, 1.62, -0.83).lerp(Vector3(0, 1.85, 0.54), blend))
	var aim := Vector3(0.53, 1.394, -2.91).lerp(Vector3(0, 1.265, -2.66), blend)
	_camera.look_at(_inn.to_global(aim))
	_camera.fov = lerpf(33.0, 41.0, blend)


func close() -> void:
	if not ordering:
		return
	ordering = false
	counter.close()
	if _inn.keeper:
		_inn.keeper.talking = false
	if is_instance_valid(_original):
		_original.make_current()
	_player.set_controls_enabled(true)


func _process(delta: float) -> void:
	if _level.is_queued_for_deletion():
		return
	counter.visible = ordering or (_player.hud.visible and not _level.escape_menu.visible and not _level.inventory.screen.visible)
	var mug := tab.mug(local_id)
	var mine := Vector3.INF
	if mug == Mug.SERVED and tab.coins.size() > 1 and (ordering or _available()):
		var spot: Vector3 = glasses[local_id].global_position
		if _inn.shelter(_player.global_position) > 0.0 and spot.distance_squared_to(_player.global_position) < 14.0:
			mine = spot + Vector3.UP * 0.274
	counter.tag_ale(mine)
	if ordering:
		if not _inn.at_bar(_inn.to_local(_player.global_position)) or _player.health <= 0:
			close()
		else:
			_frame(delta)
		return
	if not _available():
		counter.prompt("")
		return
	var hint := ""
	var point := Vector3.INF
	if _seat >= 0:
		hint = "Stand up"
	elif _inn.room and _inn.near_door(_inn.to_local(_player.global_position)) and _player.gear.nearest(_player.position).is_empty():
		hint = "Close tavern doors" if _inn.door_target else "Open tavern doors"
	elif _inn.room and _inn.room.visible and _player.gear.nearest(_player.position).is_empty():
		var p := _inn.to_local(_player.global_position)
		if _inn.at_bar(p) and mug < Mug.HELD:
			if mug in [Mug.SERVED, Mug.ORDERED] and tab.mug_towns[local_id] != _inn.town:
				hint = "Ale at " + _level.inns[tab.mug_towns[local_id]].title
			elif mug == Mug.SERVED:
				if not mine.is_finite():
					point = glasses[local_id].global_position + Vector3.UP * 0.319
				if _inn.can_take(p, tab.coasters[local_id]):
					hint = "Take your ale"
			elif mug == Mug.ORDERED:
				hint = "Watch %s serve" % _inn.innkeeper
			else:
				hint = "Order ale from " + _inn.innkeeper
		elif _inn.shelter(_player.global_position) > 0.0:
			var chair := _nearest(p)
			if chair >= 0:
				hint = "Sit down"
				point = _inn.to_global(_inn.chairs[chair] * Vector3(0.0, 1.17, 0.235))
	counter.prompt(hint, mug == Mug.HELD, point)


func _exit_tree() -> void:
	if not is_instance_valid(_player) or not _player.is_inside_tree() or _level.is_queued_for_deletion():
		return
	# A solo reroll replaces the inn while the avatar stays in the scene.
	close()
	if _seat >= 0:
		_move_to(-1)
	_player.set_resting(false, false)
