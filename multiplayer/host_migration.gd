extends Node
## A controlled handoff and a lost ENet server take the same path. The old
## scene stays paused. Only the nominated guest can open a replacement host.
## All other seats prove their old identity before the roster is re-keyed.

const ClimbMotion := preload("res://player/climbing/motion.gd")
const Standby := preload("res://multiplayer/standby.gd")
const DISPLAY_MS := 1400
const GATHER_MS := 11500
const TIMEOUT_MS := 16000
const RETRY_MS := 1900
const SNAPSHOT_INTERVAL := 0.25
# Leave space for the RPC and ENet headers in a single datagram.
const SNAPSHOT_BUDGET := 1200

signal began(character: String, local: bool)
signal progress(connected: int, expected: int)
signal restored(ids: Dictionary, world: Dictionary)

var spare := Standby.new()
var read_world: Callable
var read_player: Callable
var active := false
var old_host_address := ""
var offer := {}
var successor: int:
	get:
		return spare.leader if _session.hosting else offer.get("successor", 0)
var _local := 0
var _session: Node
var _checkpoint := {}
var _next_save := 0.0
var _began_at := 0
var _retry_at := 0
var _switched := false
var _elected := false
var _accepted := false
var _ready_sent := false
var _seats := {}
var _poses := {}


func _ready() -> void:
	_session = get_parent()
	add_child(spare)
	spare.mapped.connect(_mapped)


func receive(plan: Dictionary) -> void:
	if plan.get("successor") != offer.get("successor"):
		_checkpoint = {}
	_local = multiplayer.get_unique_id()
	offer = plan


func _mapped() -> void:
	if not active and not _session.hosting and multiplayer.get_peers().has(1):
		_forwarded.rpc_id(1)


@rpc("any_peer", "call_remote", "reliable")
func _forwarded() -> void:
	if _session.hosting and not active and spare.forwarded(multiplayer.get_remote_sender_id()):
		_session._publish_roster()


func clear() -> void:
	spare.release()
	active = false
	old_host_address = ""
	offer = {}
	_local = 0
	_checkpoint = {}
	_next_save = 0.0
	_reset_transfer()


func _reset_transfer() -> void:
	_seats.clear()
	_poses.clear()
	_switched = false
	_accepted = false
	_ready_sent = false
	_elected = false
	_retry_at = 0


func _process(delta: float) -> void:
	if active:
		_advance(Time.get_ticks_msec())
	elif _session.hosting and _session.state == _session.State.PLAYING:
		_next_save -= delta
		if _next_save <= 0.0 and _session.players.size() > 1:
			_next_save = SNAPSHOT_INTERVAL
			# Only the successor needs a timed copy. Reliable gameplay
			# events may already be newer when this datagram arrives.
			var id := spare.leader
			if id and not _session._loading.has(id) and multiplayer.get_peers().has(id) and read_world.is_valid():
				var frame: Dictionary = read_world.call()
				# A full table, burned fields and a trail of defeated enemies
				# can outgrow a single datagram. ENet can safely fragment a
				# reliable copy on the backup channel without stalling poses.
				if var_to_bytes(frame).size() > SNAPSHOT_BUDGET:
					_save_large.rpc_id(id, frame)
				else:
					_save.rpc_id(id, frame)


@rpc("authority", "call_remote", "reliable", 1)
func _save_large(frame: Dictionary) -> void:
	_save(frame)


@rpc("authority", "call_remote", "unreliable_ordered", 1)
func _save(frame: Dictionary) -> void:
	if not active and successor == _local and _session.state == _session.State.PLAYING:
		# Different delivery modes can arrive out of order.
		if frame.revision >= _checkpoint.get("revision", -1):
			_checkpoint = frame


func announce() -> void:
	if not read_world.is_valid():
		return
	var frame: Dictionary = read_world.call()
	for id: int in _session.players:
		if id != 1 and multiplayer.get_peers().has(id):
			_departing.rpc_id(id, frame)
	_session._peer.host.flush()


@rpc("authority", "call_remote", "reliable")
func _departing(frame: Dictionary) -> void:
	if not active and _session.state == _session.State.PLAYING:
		_checkpoint = frame
		begin()


func begin() -> void:
	if active:
		return
	if offer.is_empty() or not _session.players.has(offer.successor):
		_session.close("The host left before a replacement was ready.")
		return
	active = true
	_session.state = _session.State.MIGRATING
	_elected = _local == offer.successor
	_session._loading.clear()
	began.emit(_session.players[offer.successor].name, _elected)
	# Pausing a busy road can take a frame. Start the minimum display
	# time once the lobby has actually opened the migration screen.
	_began_at = Time.get_ticks_msec()
	if _elected:
		# Retain a confirmed event that arrived after the last clock sample.
		var live: Dictionary = read_world.call()
		if live.revision > _checkpoint.get("revision", -1):
			_checkpoint = live
		_seats[_local] = 1
		_poses[1] = read_player.call()
		progress.emit(1, _session.players.size() - 1)


func _advance(now: int) -> void:
	# Do not replace MultiplayerAPI's peer inside its disconnect callback.
	var elapsed := now - _began_at
	if elapsed >= TIMEOUT_MS:
		_session.close("Could not reach the new host. Ask for a new lobby invite.")
		return
	if not _switched:
		_switched = true
		if _elected:
			_promote()
		else:
			_connect_to_host(now)
		return
	if _elected:
		var complete: bool = _poses.size() == _session.players.size() - 1
		var settling := _poses.size() < _seats.size() and elapsed < GATHER_MS + DISPLAY_MS
		if elapsed >= DISPLAY_MS and (complete or (elapsed >= GATHER_MS and not settling)):
			_commit()
	elif _accepted:
		# Each machine detects abrupt loss at a slightly different time.
		# Hold the same frozen scene until the last guest is ready, too.
		if elapsed >= DISPLAY_MS and not _ready_sent:
			_ready_sent = true
			var pose: Dictionary = read_player.call()
			_ready_to_play.rpc_id(1, pose.position, pose.heading, pose.gear, pose.sheathed, pose.channeling,
					pose.climb, pose.cloth)
	elif _retry_at > 0 and now >= _retry_at:
		_connect_to_host(now)


func _promote() -> void:
	var server := spare.take_server()
	if not server:
		_session.close("Could not open a replacement host on this computer.")
		return
	_session.install_server(server, spare.router, spare.address)
	spare.router = null
	spare.port = 0
	spare.address = ""
	spare.status = ""


func _connect_to_host(now: int) -> void:
	var address: String = offer.ip
	if address.begins_with("127.") and not old_host_address.is_empty():
		# A second instance on the old host looks like loopback to it.
		address = old_host_address
	if not address.is_valid_ip_address() or offer.port < 1 or offer.port > 65535:
		_session.close("The replacement host did not have a usable address.")
		return
	var client := ENetMultiplayerPeer.new()
	_retry_at = now + RETRY_MS
	if client.create_client(address, offer.port) == OK:
		# ENet retransmits its own handshake. Replacing a connecting peer
		# sends fresh requests from different ports, which can fill every
		# slot on the reserved socket before the successor starts polling.
		# Only lost_connection() should schedule another attempt now.
		_retry_at = 0
		_session.replace_peer(client)
		old_host_address = address


func connected() -> void:
	if not _elected and _switched:
		_rejoin.rpc_id(1, _local, offer.ticket, spare.port, not spare.address.is_empty())


func lost_connection() -> void:
	if _switched and not _elected:
		_accepted = false
		_ready_sent = false
		_retry_at = Time.get_ticks_msec() + 230


@rpc("any_peer", "call_remote", "reliable")
func _rejoin(old: int, ticket: String, port: int, forwarded: bool) -> void:
	if not active or not _elected or not _switched:
		return
	var sender := multiplayer.get_remote_sender_id()
	if not _session._pending.erase(sender):
		return
	if old == 1 or _seats.has(old) or not _session.players.has(old) or ticket.is_empty() \
			or offer.tickets.get(old) != ticket:
		_session._peer.disconnect_peer(sender)
		return
	_seats[old] = sender
	spare.remember(sender, _session._peer.get_peer(sender), port, forwarded)
	_confirm.rpc_id(sender, old)
	_report_progress()


@rpc("authority", "call_remote", "reliable")
func _confirm(old: int) -> void:
	if active and not _elected and old == _local:
		_accepted = true


@rpc("any_peer", "call_remote", "reliable")
func _ready_to_play(point: Vector3, heading: float, gear: int, sheathed: bool, channeling: bool,
		climb: Vector4, cloth := 0) -> void:
	var id := multiplayer.get_remote_sender_id()
	if active and _elected and id in _seats.values() and point.is_finite() and is_finite(heading):
		# Each player owns their movement and gear. A crash can strand the
		# last few seconds of pose packets on the vanished relay.
		_poses[id] = {"position": point, "heading": heading, "gear": gear,
				"sheathed": sheathed, "channeling": channeling, "cloth": cloth,
				"climb": climb if ClimbMotion.valid(climb) else Vector4.ZERO}


func _report_progress() -> void:
	var total: int = _session.players.size() - 1
	progress.emit(_seats.size(), total)
	for id: int in _seats.values():
		if id != 1:
			_gathering.rpc_id(id, _seats.size(), total)


@rpc("authority", "call_remote", "reliable")
func _gathering(connected_count: int, total: int) -> void:
	if active and _accepted:
		progress.emit(connected_count, total)


func disconnected(id: int) -> void:
	if not _elected or not _switched:
		return
	if not _seats.erase(_seats.find_key(id)):
		return
	_poses.erase(id)
	spare.forget(id)
	_report_progress()


func _commit() -> void:
	_session._peer.refuse_new_connections = true
	var ids := {_local: 1}
	for old: int in _session.players:
		if old != _local and _seats.has(old) and _poses.has(_seats[old]):
			ids[old] = _seats[old]
	for id in multiplayer.get_peers():
		if not _poses.has(id):
			_session._peer.disconnect_peer(id)
	_session._pending.clear()
	_checkpoint.poses = _poses.duplicate()
	# Publish a fresh set of tickets in the same reliable message. A
	# subsequent host loss must not reuse identities from this transfer.
	spare.elect(_roster(ids))
	for id: int in ids.values():
		if id != 1:
			_resume.rpc_id(id, ids, _checkpoint, spare.offer(id))
	_finish(ids, _checkpoint)


func _roster(ids: Dictionary) -> Dictionary:
	var roster := {}
	for old: int in ids:
		roster[ids[old]] = _session.players[old]
	return roster


@rpc("authority", "call_remote", "reliable")
func _resume(ids: Dictionary, world: Dictionary, plan: Dictionary) -> void:
	if not active or _elected or not _accepted or ids.get(offer.successor) != 1 \
			or ids.get(_local) != multiplayer.get_unique_id():
		return
	for old: int in ids:
		if old == 1 or not _session.players.has(old):
			return
	receive(plan)
	_finish(ids, world)


func _finish(ids: Dictionary, world: Dictionary) -> void:
	if _elected:
		offer = {}
	else:
		_session.watch_host()
	_session.players.assign(_roster(ids))
	_checkpoint = {}
	_next_save = 0.0
	_reset_transfer()
	active = false
	_session.state = _session.State.PLAYING
	restored.emit(ids, world)
	_session.changed.emit()
	# A gateway lookup may have finished during the closed admission window.
	if not _session.hosting and not spare.address.is_empty():
		_mapped()
