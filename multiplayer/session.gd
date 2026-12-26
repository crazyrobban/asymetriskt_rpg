extends Node

signal changed
signal started
signal ended(reason: String)
signal pose_received(position: Vector3, heading: float, speed: float)

const Mapping := preload("res://multiplayer/port_mapping.gd")
const TIMEOUT := 12.0

enum State { IDLE, CONNECTING, WAITING, READY, PLAYING }

var state := State.IDLE
var hosting := false
var host_name := ""
var guest_name := ""
var network_status := ""
var public_address := ""
var discovering := false
var addresses: Array[String] = []
var port := 0
var _code := ""
var _guest_id := 0
var _peer: ENetMultiplayerPeer
var _mapper: Mapping
var _deadline := 0.0


func _ready() -> void:
	multiplayer.connected_to_server.connect(_request_seat)
	multiplayer.connection_failed.connect(_lost_host)
	multiplayer.server_disconnected.connect(_lost_host)
	multiplayer.peer_connected.connect(_on_connected)
	multiplayer.peer_disconnected.connect(_on_disconnected)


func host(nickname: String, use_upnp: bool) -> void:
	if state != State.IDLE:
		return
	var peer := ENetMultiplayerPeer.new()
	if peer.create_server(0, 1) != OK:
		ended.emit("Could not open a UDP port. Try again.")
		return
	_peer = peer
	port = peer.host.get_local_port()
	hosting = true
	host_name = nickname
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


func join(nickname: String, invitation: String) -> void:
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
	guest_name = nickname
	_code = pieces[2]
	state = State.CONNECTING
	_deadline = TIMEOUT
	multiplayer.multiplayer_peer = peer
	changed.emit()


func _process(delta: float) -> void:
	if _deadline <= 0.0:
		return
	_deadline -= delta
	if _deadline <= 0.0:
		if hosting:
			multiplayer.multiplayer_peer.disconnect_peer(_guest_id)
		else:
			close("Connection timed out. Ask the host for a new invite.")


func _on_connected(id: int) -> void:
	if hosting:
		_guest_id = id
		_deadline = TIMEOUT


func _request_seat() -> void:
	if state == State.CONNECTING:
		_register.rpc_id(1, _code, guest_name)


@rpc("any_peer", "call_remote", "reliable")
func _register(code: String, nickname: String) -> void:
	var sender := multiplayer.get_remote_sender_id()
	if not hosting or state != State.WAITING or sender != _guest_id:
		return
	if code != _code or nickname.length() > 16 \
			or nickname.strip_edges().is_empty() or nickname != nickname.strip_escapes():
		_peer.disconnect_peer(sender)
		return
	_deadline = 0.0
	guest_name = nickname
	state = State.READY
	_accepted.rpc_id(sender, host_name)
	changed.emit()


@rpc("authority", "call_remote", "reliable")
func _accepted(nickname: String) -> void:
	if state == State.CONNECTING:
		_deadline = 0.0
		host_name = nickname
		state = State.READY
		changed.emit()


func launch() -> void:
	if hosting and state == State.READY:
		_peer.refuse_new_connections = true
		_enter_level.rpc()


@rpc("authority", "call_local", "reliable")
func _enter_level() -> void:
	if state == State.READY:
		state = State.PLAYING
		started.emit()


func send_pose(position: Vector3, heading: float, speed: float) -> void:
	if state == State.PLAYING:
		_receive_pose.rpc_id(_guest_id if hosting else 1, position, heading, speed)


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _receive_pose(position: Vector3, heading: float, speed: float) -> void:
	if state != State.PLAYING or multiplayer.get_remote_sender_id() != (_guest_id if hosting else 1):
		return
	if position.is_finite() and is_finite(heading) and is_finite(speed):
		pose_received.emit(position, heading, clampf(speed, 0.0, 10.0))


func _on_disconnected(id: int) -> void:
	if not hosting or id != _guest_id:
		return
	_guest_id = 0
	_deadline = 0.0
	guest_name = ""
	state = State.WAITING
	_peer.refuse_new_connections = false
	changed.emit()


func _lost_host() -> void:
	if state != State.IDLE:
		close("Host disconnected or invite expired. Check the invite.")


func close(reason := "") -> void:
	if _mapper:
		_mapper.close()
		_mapper = null
	state = State.IDLE
	hosting = false
	_deadline = 0.0
	_guest_id = 0
	host_name = ""
	guest_name = ""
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
