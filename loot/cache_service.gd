extends CanvasLayer
## One owner at a time for a lock or chest. Actions use a reliable channel.
## Only the confirmed recipient adds a spare to their temporary travel kit.

const Cache := preload("res://loot/farm_cache.gd")
const CacheWindow := preload("res://loot/cache_window.gd")
const Style := preload("res://interface/style.gd")
const Action = Cache.Action

var active: Cache
var window := CacheWindow.new()
var revision := 0
var local_id := 1
var _road: Node
var _player: CharacterBody3D
var _party: Node
var _ready_peers := {}
var _pending := false
var _received: Dictionary[Vector2i, bool] = {}
var _prompt := Label.new()
var _notice := ""
var _timer := 0.0
var _range_check := 0.0


func _ready() -> void:
	name = "FarmSupplies"
	layer = 7
	_road = get_parent()
	_player = _road.player
	add_child(_prompt)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_prompt.add_theme_color_override("font_color", Style.PAPER)
	_prompt.add_theme_font_size_override("font_size", 18)
	_prompt.add_theme_stylebox_override("normal", Style.box(Color("08131ef5"), Style.BRASS, 1, 5))
	_prompt.size = Vector2(404, 45)
	_prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.position = get_viewport().get_visible_rect().size * Vector2(0.5, 1.0) - Vector2(202, 174)
	get_node("/root/Preferences").fit_window(_prompt, get_viewport().get_visible_rect().size * Vector2(0.5, 1.0))
	_prompt.hide()
	add_child(window)
	window.attempt.connect(_act.bind(Action.PIN))
	window.withdraw.connect(_act.bind(Action.TAKE))
	window.closed.connect(_close)


func party(lobby: Node) -> void:
	_party = lobby
	local_id = multiplayer.get_unique_id()
	_party.session.changed.connect(_departures)
	if local_id != 1:
		_arrived.rpc_id(1)


@rpc("any_peer", "call_remote", "reliable")
func _arrived() -> void:
	var id := multiplayer.get_remote_sender_id()
	if _party and local_id == 1 and _party.session.players.has(id):
		_ready_peers[id] = true
		_sync.rpc_id(id, snapshot(), 0, "")


func snapshot() -> Dictionary:
	var stocks := {}
	for cache: Cache in _road.plan.barns.values():
		stocks[cache.id] = cache.snapshot()
	return {"stocks": stocks, "revision": revision}


func restore(ids: Dictionary, frame: Dictionary) -> void:
	local_id = multiplayer.get_unique_id()
	_ready_peers.clear()
	if local_id == 1:
		for id in ids.values():
			if id != 1:
				_ready_peers[id] = true
	_pending = false
	revision = frame.revision
	for cache: Cache in _road.plan.barns.values():
		cache.read(frame.stocks[cache.id])
		cache.remap(ids)
	_notify(0, "")


func _departures() -> void:
	if not _party.level or local_id != 1:
		return
	for id in _ready_peers.keys():
		if not _party.session.players.has(id):
			_ready_peers.erase(id)
	_release_distant()


func _point(id: int) -> Vector3:
	if id == local_id:
		return _player.global_position
	if not _party or not _party.session.players.has(id):
		return Vector3.INF
	var guest: Node3D = _party.companions.get(id)
	return guest.reported_position() if guest else Vector3.INF


func _release_distant() -> void:
	for cache: Cache in _road.plan.barns.values():
		if cache.user and not cache.in_reach(_point(cache.user)):
			cache.release()
			_publish(0, "")


func _act(value: int, verb: int) -> void:
	if active:
		_request(active.id, verb, value)


func _close() -> void:
	_act(0, Action.CLOSE)


func _request(key: int, verb: int, value := 0) -> void:
	if _pending:
		return
	_pending = true
	if local_id == 1:
		_decide(1, key, verb, value)
	else:
		_ask.rpc_id(1, key, verb, value)


@rpc("any_peer", "call_remote", "reliable")
func _ask(key: int, verb: int, value: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if local_id == 1 and _party and _ready_peers.has(id) and _party.session.players.has(id):
		_decide(id, key, verb, value)


func _decide(id: int, key: int, verb: int, value: int) -> void:
	var cache: Cache = _road.plan.barns.get(key)
	if not cache:
		return
	if verb == Action.USE:
		for other: Cache in _road.plan.barns.values():
			if other.user == id:
				_publish(id, "Finish your current search.")
				return
	var was_locked := cache.locked
	var message := cache.request(id, _point(id), verb, value)
	if was_locked and not cache.locked:
		message = "Lock opened"
	if verb == Action.TAKE and message.is_empty():
		message = "Took " + Cache.Gear.item_name(cache.items[value]).to_lower()
	_publish(id, message)


func _publish(id: int, message: String) -> void:
	revision += 1
	var frame := snapshot()
	for peer: int in _ready_peers:
		_sync.rpc_id(peer, frame, id, message)
	_notify(id, message)


@rpc("authority", "call_remote", "reliable")
func _sync(frame: Dictionary, id: int, message: String) -> void:
	revision = frame.revision
	for cache: Cache in _road.plan.barns.values():
		cache.read(frame.stocks[cache.id])
	_notify(id, message)


func _notify(id: int, message: String) -> void:
	if id == local_id:
		_pending = false
		_notice = message
		_timer = 1.7 if message else 0.0
	var current: Cache
	for cache: Cache in _road.plan.barns.values():
		for i in cache.taken.size():
			var token := Vector2i(cache.id, i)
			if cache.taken[i] == local_id and not _received.has(token):
				_received[token] = true
				_road.inventory.receive_leather(cache.items[i])
		if cache.user == local_id:
			current = cache
		cache.changed.emit()
	_present(current)


func _present(selected: Cache) -> void:
	if not active and not selected:
		return
	# A reply may arrive just after the user opened an independent menu.
	if selected and (_road.escape_menu.visible or _road.inventory.screen.visible):
		_request(selected.id, Action.CLOSE)
		return
	var changed := active != selected
	active = selected
	window.present(active, _road.inventory.board)
	if active:
		_prompt.hide()
	if changed and not _road.escape_menu.visible and not _road.inventory.screen.visible:
		_player.set_controls_enabled(active == null)


func _nearby() -> Cache:
	if not _player.hud.visible or not _player.is_on_floor() or _player.health <= 0 or _player.hands_busy \
			or _player.spell_ready or _player.dodge.active or _player.climb.active or _player.attack.progress < 1.0:
		return null
	for cache: Cache in _road.plan.barns.values():
		if not cache.gone() and cache.in_reach(_player.global_position) and _player.gear.nearest(_player.position).is_empty():
			return cache
	return null


func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var key: Key = event.physical_keycode if event.physical_keycode else event.keycode
	if _pending and not active and key in [KEY_F, KEY_ESCAPE]:
		get_viewport().set_input_as_handled()
		return
	if active:
		get_viewport().set_input_as_handled()
		if key == KEY_ESCAPE:
			_close()
		elif active.locked and key in [KEY_F, KEY_SPACE, KEY_ENTER]:
			_act(window.cursor, Action.PIN)
		elif not active.locked and key in [KEY_1, KEY_2, KEY_F, KEY_ENTER]:
			var index := key - KEY_1 if key in [KEY_1, KEY_2] else active.taken.find(0)
			if index < 0:
				_close()
			elif not active.taken[index]:
				_act(index, Action.TAKE)
		return
	if key == KEY_F:
		var cache := _nearby()
		if cache:
			get_viewport().set_input_as_handled()
			_request(cache.id, Action.USE)


func _process(delta: float) -> void:
	if _party and local_id == 1:
		_range_check -= delta
		if _range_check <= 0.0:
			_range_check = 0.2
			_release_distant()
	_timer -= delta
	if active:
		if not active.in_reach(_player.global_position) or _player.health <= 0:
			_close()
		return
	var candidate := _nearby()
	var text := _notice if _timer > 0.0 and _player.hud.visible else ""
	if candidate and not text:
		if candidate.user:
			text = "In use by another player"
		else:
			text = "F    Pick the barn lock" if candidate.locked else "F    Search the chest"
	_prompt.visible = not text.is_empty()
	_prompt.text = text
