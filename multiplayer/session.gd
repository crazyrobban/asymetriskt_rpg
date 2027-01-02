extends Node

signal changed
signal preparing
signal progress_changed
signal started
signal ended(reason: String)
signal attack_received(id: int, weapon_id: int, move: int, origin: Vector3, left: bool)
signal pose_received(id: int, position: Vector3, heading: float, speed: float,
		jumping: bool, sneaking: bool, blocking: bool, equipment: int, dodge_move: int, dodge_phase: float,
		sheathed: bool, climb: Vector4, cloth: int)

const ClimbMotion := preload("res://player/climbing/motion.gd")
const Dodge := preload("res://player/dodge.gd")
const Gear := preload("res://inventory/gear.gd")
const Blade := preload("res://player/one_handed_blade.gd")
const Slots := preload("res://characters/slots.gd")
const Progression := preload("res://characters/progression.gd")
const Subclasses := preload("res://characters/subclasses.gd")
const Mapping := preload("res://multiplayer/port_mapping.gd")
const Migration := preload("res://multiplayer/host_migration.gd")
const Biomes := preload("res://levels/world/north_road/biomes.gd")
const STOPS := Biomes.STOPS + [Biomes.TRAILHEAD]
const MAX_PLAYERS := 4
const TIMEOUT := 12.0
const LOAD_TIMEOUT_MS := 90000

enum State { IDLE, CONNECTING, WAITING, READY, LOADING, PLAYING, MIGRATING }

var state := State.IDLE
var migration := Migration.new()
var _offer_mapping := false
var hosting := false
var tavern_seed := 0
var sanctuary := ""
# Only the host adds seats. Insertion order determines spawn positions at launch.
var players: Dictionary[int, Dictionary] = {}
var progress: Dictionary[int, int] = {}
var _last_progress: Dictionary[int, int] = {}
var network_status := ""
var public_address := ""
var discovering := false
var addresses: Array[String] = []
var port := 0
var _code := ""
var _character: Dictionary = {}
var _pending: Dictionary[int, float] = {}
var _loading: Dictionary[int, ENetPacketPeer] = {}
var _first_pose_frame := 0
var _pose_serial := 0
var _sent_gear := -1
var _sent_cloth := -1
var _last_pose: Dictionary[int, int] = {}
var _moving := false
var _peer: ENetMultiplayerPeer
var _mapper: Mapping
var _deadline := 0.0


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	migration.name = "HostMigration"
	add_child(migration)
	multiplayer.connected_to_server.connect(_request_seat)
	multiplayer.connection_failed.connect(_lost_host)
	multiplayer.server_disconnected.connect(_lost_host)
	multiplayer.peer_connected.connect(_on_connected)
	multiplayer.peer_disconnected.connect(_on_disconnected)


func host(character: Dictionary, use_upnp: bool) -> void:
	if state != State.IDLE:
		return
	var peer := ENetMultiplayerPeer.new()
	if peer.create_server(0, MAX_PLAYERS - 1) != OK:
		ended.emit("Could not open a UDP port. Try again.")
		return
	install_server(peer)
	players[1] = {"name": character.name, "base_class": character.base_class,
			"appearance": Slots.Appearance.normalize(character.base_class, character.get("appearance"))}
	var local := Progression.new(character)
	_set_subclass(1, local.subclass, local.level)
	state = State.WAITING
	if use_upnp:
		discovering = true
		network_status = "Looking for a UPnP router…"
		_mapper = Mapping.new()
		add_child(_mapper)
		_mapper.finished.connect(_mapping_finished)
		_mapper.start(port)
	changed.emit()


func replace_peer(peer: ENetMultiplayerPeer) -> void:
	if _peer:
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
		_peer.close()
	_peer = peer
	_clear_pose_order()
	multiplayer.multiplayer_peer = peer


func _clear_pose_order() -> void:
	# Peer 1 now belongs to a different person after a handoff.
	_last_pose.clear()
	_pose_serial = 0
	_sent_gear = -1
	_sent_cloth = -1
	_moving = false


func install_server(peer: ENetMultiplayerPeer, mapping: Mapping = null, external := "") -> void:
	replace_peer(peer)
	port = peer.host.get_local_port()
	hosting = true
	_code = Crypto.new().generate_random_bytes(6).hex_encode()
	addresses.clear()
	for address in IP.get_local_addresses():
		if address.is_valid_ip_address() and ":" not in address and not address.begins_with("127."):
			addresses.append(address)
	addresses.append("127.0.0.1")
	_mapper = mapping
	network_status = "UPnP off. Share a local invite on the same network."
	if _mapper:
		if not external.is_empty():
			_mapping_finished(external, "UPnP mapped UDP %d. Share your invite privately." % port)
		else:
			_mapper.finished.connect(_mapping_finished)


func _mapping_finished(address: String, message: String) -> void:
	if not hosting:
		return
	discovering = false
	network_status = message
	public_address = address
	if not address.is_empty():
		addresses.push_front(address)
		var parts := address.split(".")
		var first := parts[0].to_int()
		var second := parts[1].to_int()
		if first == 10 or (first == 192 and second == 168) \
				or (first == 172 and second in range(16, 32)) \
				or (first == 100 and second in range(64, 128)):
			network_status = "Router behind another NAT. Internet invites may fail."
	if state != State.MIGRATING:
		changed.emit()


func invite(index: int) -> String:
	return "%s:%d#%s" % [addresses[index], port, _code]


func join(character: Dictionary, invitation: String, allow_mapping := false) -> void:
	if state != State.IDLE:
		return
	var pieces := invitation.strip_edges().replace("#", ":").split(":")
	if pieces.size() != 3 or not pieces[0].is_valid_ip_address() or not pieces[1].is_valid_int() \
			or pieces[1].to_int() < 1 or pieces[1].to_int() > 65535 \
			or pieces[2].length() != 12 or not pieces[2].is_valid_hex_number():
		ended.emit("Paste the full invite copied by the host.")
		return
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(pieces[0], pieces[1].to_int()) != OK:
		ended.emit("Could not connect. Check the invite and try again.")
		return
	_peer = peer
	_character = character
	_offer_mapping = allow_mapping
	migration.old_host_address = pieces[0]
	_code = pieces[2]
	state = State.CONNECTING
	_deadline = TIMEOUT
	multiplayer.multiplayer_peer = peer
	changed.emit()


func connection_seconds_left() -> int:
	return maxi(0, ceili(_deadline))


func _process(delta: float) -> void:
	if state == State.LOADING:
		_check_stalls()
	if state == State.CONNECTING:
		_deadline -= delta
		if _deadline <= 0.0:
			close("No response. Check the invite and whether the party is full or already playing.")
	for id in _pending.keys():
		_pending[id] -= delta
		if _pending[id] <= 0.0:
			_pending.erase(id)
			_peer.disconnect_peer(id)


func _on_connected(id: int) -> void:
	if hosting:
		if state == State.MIGRATING:
			_pending[id] = TIMEOUT
			return
		if state in [State.LOADING, State.PLAYING] or players.size() >= MAX_PLAYERS:
			_peer.disconnect_peer(id)
		else:
			_pending[id] = TIMEOUT


func _request_seat() -> void:
	if state == State.MIGRATING:
		migration.connected()
	elif state == State.CONNECTING:
		var local := Progression.new(_character)
		_register.rpc_id(1, _code, _character.name, _character.base_class,
				_character.get("appearance", {}), migration.spare.reserve(), local.subclass, local.level)


@rpc("any_peer", "call_remote", "reliable")
func _register(code: String, nickname: String, base_class: String, appearance: Dictionary,
		backup_port: int, subclass := "", level := 1) -> void:
	var sender := multiplayer.get_remote_sender_id()
	if not hosting or not _pending.erase(sender):
		return
	if state not in [State.WAITING, State.READY] or players.size() >= MAX_PLAYERS or code != _code \
			or not Slots.valid_name(nickname) or base_class not in Slots.CLASSES:
		_peer.disconnect_peer(sender)
		return
	players[sender] = {"name": nickname, "base_class": base_class,
			"appearance": Slots.Appearance.normalize(base_class, appearance)}
	_set_subclass(sender, subclass, level)
	migration.spare.remember(sender, _peer.get_peer(sender), backup_port)
	state = State.READY
	_publish_roster()


# A peer's reported level only qualifies a cosmetic title. It never grants
# XP, changes its base class or writes to another player's character slot.
func _set_subclass(peer: int, id: String, level: int) -> bool:
	if not players.has(peer) or players[peer].has("subclass") or level < Subclasses.UNLOCK_LEVEL \
			or not Subclasses.valid(players[peer].base_class, id):
		return false
	players[peer].subclass = id
	return true


func share_subclass(id: String, level: int, after_handoff := false) -> void:
	if state != State.PLAYING:
		return
	if hosting:
		# The new host may know titles that other guests never received.
		if _set_subclass(1, id, level) or after_handoff:
			_publish_roster()
	elif id and multiplayer.get_peers().has(1):
		_report_subclass.rpc_id(1, id, level)


@rpc("any_peer", "call_remote", "reliable")
func _report_subclass(id: String, level: int) -> void:
	if hosting and state == State.PLAYING and _set_subclass(multiplayer.get_remote_sender_id(), id, level):
		_publish_roster()


func _publish_roster() -> void:
	migration.spare.elect(players)
	for id in players:
		if _connected_guest(id):
			_sync_roster.rpc_id(id, players, migration.spare.offer(id))
	changed.emit()


func _connected_guest(id: int) -> bool:
	return id != 1 and multiplayer.get_peers().has(id) \
			and _peer.get_peer(id).get_state() == ENetPacketPeer.STATE_CONNECTED


@rpc("authority", "call_remote", "reliable")
func _sync_roster(roster: Dictionary, plan: Dictionary) -> void:
	if state in [State.IDLE, State.MIGRATING] or not roster.has(multiplayer.get_unique_id()):
		return
	players.assign(roster)
	if state == State.LOADING:
		for id in progress.keys():
			if not players.has(id):
				progress.erase(id)
				_last_progress.erase(id)
		progress_changed.emit()
	migration.receive(plan)
	if state == State.CONNECTING:
		_deadline = 0.0
		state = State.READY
		if _offer_mapping:
			migration.spare.allow_mapping()
	changed.emit()


func launch(travel := false, town := "") -> void:
	if town not in STOPS or (not travel and not town.is_empty()):
		return
	if hosting and state == State.READY:
		_peer.refuse_new_connections = true
		for id in _pending.keys():
			_peer.disconnect_peer(id)
		_pending.clear()
		var road_seed := randi_range(1, 999999) if travel else 0
		for id in players:
			if id != 1:
				_enter_level.rpc_id(id, road_seed, town)
		_enter_level(road_seed, town)


@rpc("authority", "call_remote", "reliable")
func _enter_level(road_seed: int, town: String) -> void:
	if town not in STOPS or (road_seed == 0 and not town.is_empty()):
		return
	if state == State.READY and road_seed >= 0 and road_seed <= 999999:
		tavern_seed = road_seed
		sanctuary = town
		state = State.LOADING
		# The first shader builds can block either end of the connection.
		# Terrain needs a longer grace period than the practice arena.
		for id in players:
			progress[id] = 0
			_last_progress[id] = Time.get_ticks_msec()
			if (hosting and id != 1) or (not hosting and id == 1):
				_loading[id] = _peer.get_peer(id)
				if tavern_seed:
					_loading[id].set_timeout(32, 30000, 60000)
				else:
					_loading[id].set_timeout(16, 11000, 20000)
		_peer.host.flush()
		preparing.emit()


func report_progress(percent: int) -> void:
	var id := multiplayer.get_unique_id()
	if not _advance(id, percent):
		return
	if hosting:
		_publish_progress(id)
	elif percent == 100:
		_finished.rpc_id(1)
	else:
		_report.rpc_id(1, percent)


# Intermediate values supersede older ones. A dropped percentage must never
# delay a ready message on ENet's reliable channel.
@rpc("any_peer", "call_remote", "unreliable")
func _report(percent: int) -> void:
	if percent < 100:
		_receive_progress(percent)


@rpc("any_peer", "call_remote", "reliable")
func _finished() -> void:
	_receive_progress(100)


func _receive_progress(percent: int) -> void:
	# A guest can only advance their own bar. Two characters can have the
	# same name, and a guest can leave while another PC is drawing its level.
	var id := multiplayer.get_remote_sender_id()
	if hosting and _advance(id, percent):
		_publish_progress(id)


func _advance(id: int, percent: int) -> bool:
	if state != State.LOADING or not progress.has(id) or percent <= progress[id] or percent > 100:
		return false
	progress[id] = percent
	_last_progress[id] = Time.get_ticks_msec()
	progress_changed.emit()
	return true


func _publish_progress(id: int) -> void:
	for guest in players:
		if guest == id or not _connected_guest(guest):
			continue
		if progress[id] == 100:
			_ready_seat.rpc_id(guest, id)
		else:
			_progress.rpc_id(guest, id, progress[id])
	if progress[id] == 100:
		_check_ready()


@rpc("authority", "call_remote", "unreliable")
func _progress(id: int, percent: int) -> void:
	if percent < 100:
		_advance(id, percent)


@rpc("authority", "call_remote", "reliable")
func _ready_seat(id: int) -> void:
	_advance(id, 100)


func _check_ready() -> void:
	if not hosting or state != State.LOADING:
		return
	for id in players:
		if progress[id] != 100 or (id != 1 and not _connected_guest(id)):
			return
	# The final roster, each 100% report and the release use the same
	# reliable channel. No level-specific RPC can precede this barrier.
	for id in players:
		if id != 1:
			_begin_play.rpc_id(id)
	_begin_play()


@rpc("authority", "call_remote", "reliable")
func _begin_play() -> void:
	if state != State.LOADING:
		return
	_first_pose_frame = Engine.get_process_frames() + 2
	state = State.PLAYING
	started.emit()
	_clear_progress()


func _clear_progress() -> void:
	progress.clear()
	_last_progress.clear()


func _check_stalls() -> void:
	# ENet detects a dead connection. Also handle a connected loader that
	# stops advancing. Let the host finish its own blocking draws first.
	if progress[multiplayer.get_unique_id()] < 100:
		return
	var now := Time.get_ticks_msec()
	for id in progress.keys():
		if progress[id] == 100 or now - _last_progress[id] < LOAD_TIMEOUT_MS:
			continue
		if hosting:
			_last_progress[id] = now
			_peer.disconnect_peer(id)
		elif id == 1:
			close("The host stopped loading. Rejoin the lobby to try again.")
			return


func watch_host() -> void:
	# Detect an ungraceful exit without applying this shorter timeout
	# while the host is still building the level.
	_peer.get_peer(1).set_timeout(8, 2800, 5500)


func send_attack(weapon_id: int, move: int, origin: Vector3, left: bool) -> void:
	if state == State.PLAYING:
		_receive_attack.rpc(weapon_id, move, origin, left)


@rpc("any_peer", "call_remote", "reliable")
func _receive_attack(weapon_id: int, move: int, origin: Vector3, left: bool) -> void:
	var sender := multiplayer.get_remote_sender_id()
	if state == State.PLAYING and players.has(sender) and move in Blade.Move.values() \
			and Gear.valid_weapon(weapon_id) and origin.is_finite() \
			and (not left or weapon_id in [Gear.ITEMS.Dagger, Gear.ITEMS.Staff]):
		attack_received.emit(sender, weapon_id, move, origin, left)


func send_pose(position: Vector3, heading: float, speed: float,
		jumping: bool, sneaking: bool, blocking: bool, equipment: int, dodge_move: int, dodge_phase: float,
		sheathed: bool, climb := Vector4.ZERO, cloth := 0) -> void:
	if state != State.PLAYING or Engine.get_process_frames() < _first_pose_frame:
		return
	# A stalled relay can drop the last steps of a walk. Guarantee the
	# resting pose and one sample per second without queueing every frame.
	var moving := speed > 0.02 or jumping or dodge_move != 0
	# The first pose after a wardrobe edit also carries the new cut, dye
	# and condition reliably. Unchanged motion still uses the cheap stream.
	var dressed := equipment != _sent_gear or cloth != _sent_cloth
	var ensure := dressed or (_moving and not moving) or _pose_serial % 20 == 0
	_sent_gear = equipment
	_sent_cloth = cloth
	_moving = moving
	_pose_serial += 1
	if ensure:
		_confirm_pose.rpc(_pose_serial, position, heading, speed, jumping, sneaking, blocking,
				equipment, dodge_move, dodge_phase, sheathed, climb, cloth)
	else:
		_receive_pose.rpc(_pose_serial, position, heading, speed, jumping, sneaking, blocking,
				equipment, dodge_move, dodge_phase, sheathed, climb, cloth)


@rpc("any_peer", "call_remote", "reliable")
func _confirm_pose(serial: int, position: Vector3, heading: float, speed: float,
		jumping: bool, sneaking: bool, blocking: bool, equipment: int, dodge_move: int, dodge_phase: float,
		sheathed: bool, climb := Vector4.ZERO, cloth := 0) -> void:
	_receive_pose(serial, position, heading, speed, jumping, sneaking, blocking, equipment, dodge_move, dodge_phase, sheathed, climb, cloth)


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _receive_pose(serial: int, position: Vector3, heading: float, speed: float,
		jumping: bool, sneaking: bool, blocking: bool, equipment: int, dodge_move: int, dodge_phase: float,
		sheathed: bool, climb := Vector4.ZERO, cloth := 0) -> void:
	var sender := multiplayer.get_remote_sender_id()
	if state != State.PLAYING or not players.has(sender) or serial <= _last_pose.get(sender, 0):
		return
	var kind := absi(dodge_move)
	if not is_finite(dodge_phase) or dodge_phase < 0 or dodge_phase >= 1:
		return
	if kind != 0 and kind != Dodge.kind_for(players[sender].base_class, kind == Dodge.Kind.BLINK):
		return
	if not ClimbMotion.allowed(climb, players[sender].base_class) or not Gear.Tailoring.valid(cloth):
		return
	if climb != Vector4.ZERO and (not jumping or kind != 0):
		return
	if position.is_finite() and is_finite(heading) and is_finite(speed):
		_last_pose[sender] = serial
		# The peer is drawing its level and sending poses again. Restore
		# ENet's normal disconnect detection for the rest of play.
		if _loading.has(sender) and Engine.get_process_frames() >= _first_pose_frame:
			if hosting:
				_loading[sender].set_timeout(0, 0, 0)
			else:
				watch_host()
			_loading.erase(sender)
		pose_received.emit(sender, position, heading, clampf(speed, 0.0, 10.0),
			jumping and (players[sender].base_class == "Rogue" or climb.x == -ClimbMotion.VAULT),
			sneaking and not jumping, blocking and climb.x == 0.0, equipment,
			dodge_move, dodge_phase, sheathed, climb, cloth)


func _on_disconnected(id: int) -> void:
	_last_pose.erase(id)
	if not hosting:
		return
	_pending.erase(id)
	_loading.erase(id)
	if state == State.MIGRATING:
		migration.disconnected(id)
		return
	if not players.erase(id):
		return
	migration.spare.forget(id)
	progress.erase(id)
	_last_progress.erase(id)
	if players.size() == 1:
		_clear_progress()
		tavern_seed = 0
		sanctuary = ""
		state = State.WAITING
		_peer.refuse_new_connections = false
	_publish_roster()
	if state == State.LOADING:
		progress_changed.emit()
		_check_ready()


func _lost_host() -> void:
	if state == State.MIGRATING:
		migration.lost_connection()
	elif state == State.PLAYING and not hosting:
		migration.begin()
	elif state == State.LOADING:
		close("The host left during loading. Join a new lobby to try again.")
	elif state != State.IDLE:
		close("Could not stay connected. Check the invite, host and available seats.")


func close(reason := "") -> void:
	if state == State.PLAYING and hosting:
		migration.announce()
	migration.clear()
	_offer_mapping = false
	if _mapper:
		_mapper.close()
		_mapper = null
	state = State.IDLE
	port = 0
	tavern_seed = 0
	sanctuary = ""
	_loading.clear()
	_clear_progress()
	_first_pose_frame = 0
	_clear_pose_order()
	hosting = false
	_deadline = 0.0
	_character = {}
	_pending.clear()
	players.clear()
	addresses.clear()
	public_address = ""
	discovering = false
	_code = ""
	if _peer:
		_peer.close()
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
		_peer = null
	ended.emit(reason)


func _exit_tree() -> void:
	if _peer:
		_peer.close()
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
