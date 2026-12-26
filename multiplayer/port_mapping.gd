extends Node
## Owns one host's UDP mapping. Keep blocking gateway calls off the game loop.

signal finished(address: String, message: String)

var _worker := Thread.new()
var _port: int
var _gateway: UPNPDevice
var _closing := false
var _deleting := false


func start(port: int) -> void:
	_port = port
	# Godot 4.8 initializes native UPnP types lazily, including devices found by discover().
	var router := UPNP.new()
	UPNPDevice.new()
	if _worker.start(_open.bind(router)) != OK:
		finished.emit("", "Could not start UPnP. Use a local invite.")


func _open(router: UPNP) -> Array:
	if router.discover(2500, 1) != UPNP.UPNP_RESULT_SUCCESS:
		return ["", "No UPnP router found. Use a local invite."]
	var gateway := router.get_gateway()
	if gateway == null or not gateway.is_valid_gateway():
		return ["", "No compatible UPnP gateway. Use a local invite."]
	var address := gateway.query_external_address()
	if not address.is_valid_ip_address() or ":" in address or address == "0.0.0.0":
		return ["", "Router has no external IPv4 address. Use a local invite."]
	# Call the device directly. UPNP.add_port_mapping may first delete an existing rule.
	var result := gateway.add_port_mapping(_port, _port, "Asymetriskt RPG", "UDP", 86400)
	if result == UPNP.UPNP_RESULT_ONLY_PERMANENT_LEASE_SUPPORTED:
		result = gateway.add_port_mapping(_port, _port, "Asymetriskt RPG", "UDP", 0)
	if result != UPNP.UPNP_RESULT_SUCCESS:
		return ["", "UPnP mapping failed (%d). Use a local invite." % result]
	_gateway = gateway
	return [address, "UPnP mapped UDP %d. Share your invite privately." % _port]


func _process(_delta: float) -> void:
	if not _worker.is_started() or _worker.is_alive():
		return
	var result = _worker.wait_to_finish()
	if _deleting:
		queue_free()
	elif _closing:
		close()
	else:
		finished.emit(result[0], result[1])


func close() -> void:
	_closing = true
	if _worker.is_started():
		return
	if _gateway == null:
		queue_free()
		return
	_deleting = true
	if _worker.start(_remove_mapping) != OK:
		queue_free()


func _remove_mapping() -> void:
	if _gateway.delete_port_mapping(_port, "UDP") != UPNP.UPNP_RESULT_SUCCESS:
		push_warning("Router could not remove UDP mapping %d. Check your router." % _port)
	_gateway = null


func _exit_tree() -> void:
	# Quitting during discovery must not leave a late mapping behind.
	if _worker.is_started():
		_worker.wait_to_finish()
	if _gateway:
		_remove_mapping()
