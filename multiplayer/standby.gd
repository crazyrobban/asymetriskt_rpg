extends Node
## Each guest holds a spare UDP port. The current host gives the party one
## successor and a private, single-use ticket for each seat, never a nickname
## or the original lobby invite. No entity is replicated on the spare socket.

const Mapping := preload("res://multiplayer/port_mapping.gd")

signal mapped
signal status_changed

var socket: ENetMultiplayerPeer
var port := 0
var address := ""
var status := ""
var router: Mapping
var leader := 0
var _routes := {}
var _proofs := {}


func reserve() -> int:
	if not socket:
		var candidate := ENetMultiplayerPeer.new()
		if candidate.create_server(0, 3) != OK:
			return 0
		candidate.refuse_new_connections = true
		socket = candidate
		port = socket.host.get_local_port()
	return port


func allow_mapping() -> void:
	if not socket or router:
		return
	router = Mapping.new()
	add_child(router)
	status = "Connected. Checking UPnP for backup hosting…"
	router.finished.connect(_mapping_finished.bind(router))
	router.start(port)


func _mapping_finished(external: String, _message: String, owner: Mapping) -> void:
	if router != owner:
		return
	address = external
	if address.is_empty():
		status = "Connected. No backup port mapping. Local handoffs still work."
	else:
		status = "Connected. Your router opened a backup UDP port."
		mapped.emit()
	status_changed.emit()


func take_server() -> ENetMultiplayerPeer:
	var server := socket
	socket = null
	if server:
		server.refuse_new_connections = false
	return server


func release() -> void:
	if socket:
		socket.close()
		socket = null
	if router:
		router.close()
		router = null
	port = 0
	address = ""
	status = ""
	_routes.clear()
	_proofs.clear()
	leader = 0


func remember(id: int, endpoint: ENetPacketPeer, offered: int, forwarded := false) -> void:
	# Use the address that actually connected. Nobody can supply an
	# arbitrary third-party address as a destination for the other guests.
	var observed := endpoint.get_remote_address().trim_prefix("::ffff:")
	_routes[id] = {"ip": observed, "port": offered if offered >= 1 and offered <= 65535 else 0,
			"mapped": forwarded}
	_proofs[id] = Crypto.new().generate_random_bytes(16).hex_encode()


func forwarded(id: int) -> bool:
	if not _routes.has(id) or _routes[id].mapped:
		return false
	_routes[id].mapped = true
	return true


func forget(id: int) -> void:
	_routes.erase(id)
	_proofs.erase(id)


func elect(roster: Dictionary) -> void:
	# All clients use the host's seat order. Prefer a confirmed port
	# mapping when one is available, then a listening guest on the LAN.
	leader = 0
	for id: int in roster:
		if id == 1 or not _routes.has(id):
			continue
		var route: Dictionary = _routes[id]
		if not route.port or not route.ip.is_valid_ip_address():
			continue
		if not leader or route.mapped:
			leader = id
		if route.mapped:
			break


func offer(id: int) -> Dictionary:
	if not leader:
		return {}
	var endpoint: Dictionary = _routes[leader]
	return {"successor": leader, "ip": endpoint.ip, "port": endpoint.port,
			"ticket": _proofs[id], "tickets": _proofs.duplicate() if id == leader else {}}
