extends Node

signal changed
signal started
signal ended(reason: String)
signal attack_received(id: int, weapon_id: int, move: int, origin: Vector3, left: bool)
signal pose_received(id: int, position: Vector3, heading: float, speed: float,
		jumping: bool, sneaking: bool, blocking: bool, equipment: int, dodge_move: int, dodge_phase: float, sheathed: bool)

const Dodge := preload("res://player/dodge.gd")
const Gear := preload("res://inventory/gear.gd")
const Blade := preload("res://player/one_handed_blade.gd")
const Slots := preload("res://characters/slots.gd")
const Mapping := preload("res://multiplayer/port_mapping.gd")
const STOPS := preload("res://levels/world/north_road/biomes.gd").STOPS
const MAX_PLAYERS := 4
const TIMEOUT := 12.0

enum State { IDLE, CONNECTING, WAITING, READY, PLAYING }

var state := State.IDLE
var hosting := false
var tavern_seed := 0
var sanctuary := ""
# Only the host adds seats. Insertion order determines spawn positions at launch.
var players: Dictionary[int, Dictionary] = {}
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
var _peer: ENetMultiplayerPeer
var _mapper: Mapping
var _deadline := 0.0


func _ready() -> void:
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
	_peer = peer
	port = peer.host.get_local_port()
	hosting = true
	players[1] = {"name": character.name, "base_class": character.base_class,
			"appearance": Slots.Appearance.normalize(character.base_class, character.get("appearance"))}
	_code = Crypto.new().generate_random_bytes(6).hex_encode()
	for address in IP.get_local_addresses():
		if address.is_valid_ip_address() and ":" not in address and not address.begins_with("127."):
			addresses.append(address)
	addresses.append("127.0.0.1")
	multiplayer.multiplayer_peer = _peer
	state = State.WAITING
	network_status = "UPnP off. Share a local invite on the same network."
	if use_upnp:
		discovering = true
		network_status = "Looking for a UPnP router…"
		_mapper = Mapping.new()
		add_child(_mapper)
		_mapper.finished.connect(_mapping_finished)
		_mapper.start(port)
	changed.emit()


func _mapping_finished(address: String, message: String) -> void:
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
	changed.emit()


func invite(index: int) -> String:
	return "%s:%d#%s" % [addresses[index], port, _code]


func join(character: Dictionary, invitation: String) -> void:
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
	_code = pieces[2]
	state = State.CONNECTING
	_deadline = TIMEOUT
	multiplayer.multiplayer_peer = peer
	changed.emit()


func connection_seconds_left() -> int:
	return maxi(0, ceili(_deadline))


func _process(delta: float) -> void:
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
		if state == State.PLAYING or players.size() >= MAX_PLAYERS:
			_peer.disconnect_peer(id)
		else:
			_pending[id] = TIMEOUT


func _request_seat() -> void:
	if state == State.CONNECTING:
		_register.rpc_id(1, _code, _character.name, _character.base_class, _character.get("appearance", {}))


@rpc("any_peer", "call_remote", "reliable")
func _register(code: String, nickname: String, base_class: String, appearance: Dictionary) -> void:
	var sender := multiplayer.get_remote_sender_id()
	if not hosting or not _pending.erase(sender):
		return
	if state == State.PLAYING or players.size() >= MAX_PLAYERS or code != _code \
			or not Slots.valid_name(nickname) or base_class not in Slots.CLASSES:
		_peer.disconnect_peer(sender)
		return
	players[sender] = {"name": nickname, "base_class": base_class,
			"appearance": Slots.Appearance.normalize(base_class, appearance)}
	state = State.READY
	_publish_roster()


func _publish_roster() -> void:
	for id in players:
		if id != 1:
			_sync_roster.rpc_id(id, players)
	changed.emit()


@rpc("authority", "call_remote", "reliable")
func _sync_roster(roster: Dictionary) -> void:
	if state == State.IDLE or not roster.has(multiplayer.get_unique_id()):
		return
	players.assign(roster)
	if state == State.CONNECTING:
		_deadline = 0.0
		state = State.READY
	changed.emit()


func launch(visit_tavern := false, town := "") -> void:
	if town not in STOPS or (not visit_tavern and not town.is_empty()):
		return
	if hosting and state == State.READY:
		_peer.refuse_new_connections = true
		for id in _pending.keys():
			_peer.disconnect_peer(id)
		_pending.clear()
		var road_seed := randi_range(1, 999999) if visit_tavern else 0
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
		if tavern_seed:
			# Terrain generation and the first shader builds can block polling
			# for several seconds. Allow that pause on direct connections only.
			for id in players:
				if (hosting and id != 1) or (not hosting and id == 1):
					_loading[id] = _peer.get_peer(id)
					_loading[id].set_timeout(32, 30000, 60000)
			_peer.host.flush()
			_first_pose_frame = Engine.get_process_frames() + 2
		state = State.PLAYING
		started.emit()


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
		jumping: bool, sneaking: bool, blocking: bool, equipment: int, dodge_move: int, dodge_phase: float, sheathed: bool) -> void:
	if state == State.PLAYING and Engine.get_process_frames() >= _first_pose_frame:
		# Godot relays guest broadcasts through the host, preserving the sender ID.
		_receive_pose.rpc(position, heading, speed, jumping, sneaking, blocking, equipment, dodge_move, dodge_phase, sheathed)


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _receive_pose(position: Vector3, heading: float, speed: float,
		jumping: bool, sneaking: bool, blocking: bool, equipment: int, dodge_move: int, dodge_phase: float, sheathed: bool) -> void:
	var sender := multiplayer.get_remote_sender_id()
	if state != State.PLAYING or not players.has(sender):
		return
	var kind := absi(dodge_move)
	if not is_finite(dodge_phase) or dodge_phase < 0 or dodge_phase >= 1:
		return
	if kind != 0 and kind != Dodge.kind_for(players[sender].base_class, kind == Dodge.Kind.BLINK):
		return
	if position.is_finite() and is_finite(heading) and is_finite(speed):
		# The peer is drawing its level and sending poses again. Restore
		# ENet's normal disconnect detection for the rest of play.
		if _loading.has(sender) and Engine.get_process_frames() >= _first_pose_frame:
			_loading[sender].set_timeout(0, 0, 0)
			_loading.erase(sender)
		pose_received.emit(sender, position, heading, clampf(speed, 0.0, 10.0),
			jumping and players[sender].base_class == "Rogue", sneaking and not jumping, blocking, equipment,
			dodge_move, dodge_phase, sheathed)


func _on_disconnected(id: int) -> void:
	if not hosting:
		return
	_pending.erase(id)
	_loading.erase(id)
	if not players.erase(id):
		return
	if players.size() == 1:
		state = State.WAITING
		_peer.refuse_new_connections = false
	_publish_roster()


func _lost_host() -> void:
	if state != State.IDLE:
		close("Could not stay connected. Check the invite, host and available seats.")


func close(reason := "") -> void:
	if _mapper:
		_mapper.close()
		_mapper = null
	state = State.IDLE
	tavern_seed = 0
	sanctuary = ""
	_loading.clear()
	_first_pose_frame = 0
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
