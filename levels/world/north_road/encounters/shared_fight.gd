extends Node
## Damage, knockdowns, bleed ticks and holds are ordered by the host.
## Refer to the seeded post index, never a streamed node name or peer's RID.

const Enemy := preload("res://enemies/road/road_enemy.gd")
const Patrol := preload("res://levels/world/north_road/encounters/patrol.gd")
const Staff := preload("res://spells/firebolt_staff.gd")
const Stasis := preload("res://spells/stasis.gd")
const Gear := preload("res://inventory/gear.gd")
const Blade := preload("res://player/one_handed_blade.gd")
const Melee := preload("res://player/melee.gd")

var revision := 0
var _pending := {}
var _holding := -1
var _holds := {}
@onready var road: Node = get_parent()
@onready var _lobby: Node = road.lobby
@onready var _player: CharacterBody3D = road.player


func _init() -> void:
	name = "Combat"


func _ready() -> void:
	# A promoted guest already has all the signal connections.
	_player.attack_started.connect(_record.bind(1))
	_lobby.session.attack_received.connect(_record_remote)
	for i in road.patrols.size():
		var foe: Enemy = road.patrols[i].actor
		foe.contact.connect(_contact.bind(i))
		foe.bleed_tick_due.connect(_bleed.rpc.bind(i))


func _physics_process(_delta: float) -> void:
	var spell: Stasis = _player.stasis
	var target := -1
	if spell and spell.channeling and spell.target:
		target = road.opponents.get(spell.target, -1)
	if target != _holding:
		_holding = target
		if multiplayer.is_server():
			_set_hold.rpc(1, target)
		else:
			_request_hold.rpc_id(1, target)


@rpc("any_peer", "call_remote", "reliable")
func _request_hold(index: int) -> void:
	var sender := multiplayer.get_remote_sender_id()
	if not multiplayer.is_server() or not _lobby.companions.has(sender) or index < -1 or index >= road.patrols.size():
		return
	var mage: Node3D = _lobby.companions[sender]
	if mage.model.base_class != "Mage":
		return
	if index != -1:
		var foe: Enemy = road.patrols[index].actor
		if foe.health <= 0 or mage.reported_position().distance_to(foe.position) > Stasis.RANGE + 1.0:
			return
	_set_hold.rpc(sender, index)


@rpc("authority", "call_local", "reliable")
func _set_hold(peer: int, index: int) -> void:
	if peer == multiplayer.get_unique_id():
		return # The local caster has already started or released the spell.
	var mage: Node3D = road.traveller(peer)
	if not mage:
		return
	if _holds.has(peer):
		road.patrols[_holds[peer]].actor.hold_stasis(mage, false)
		_holds.erase(peer)
	if index != -1:
		var foe: Enemy = road.patrols[index].actor
		# A distant host still needs to freeze the clock for this actor.
		foe.show()
		foe.hold_stasis(mage, true)
		_holds[peer] = index


func _record_remote(peer: int, weapon: int, move: int, origin: Vector3, left: bool) -> void:
	_record(weapon, move, origin, left, peer)


func _record(weapon: int, move: int, origin: Vector3, left: bool, peer: int) -> void:
	if not multiplayer.is_server():
		return
	_pending.erase(peer)
	var actor: Node3D = road.traveller(peer)
	if not actor or actor.position.distance_to(origin) > 2.4:
		return
	var openings := {}
	for i in road.patrols.size():
		var enemy: Enemy = road.patrols[i].actor
		if enemy.opening() and enemy.position.distance_to(origin) < 3.8:
			openings[i] = enemy.opening()
	_pending[peer] = {"weapon": weapon, "move": move if weapon else Melee.PUNCH, "origin": origin,
			"left": left, "time": Time.get_ticks_msec(), "openings": openings}


func _contact(move: int, token: int, velocity: Vector3, _weapon: int, _head: bool,
		point: Vector3, axis: Vector3, index: int) -> void:
	if not point.is_finite():
		point = road.patrols[index].actor.position + Vector3.UP
	if multiplayer.is_server():
		_resolve(1, index, move, token, velocity, point, axis)
	else:
		_report.rpc_id(1, index, move, token, velocity, point, axis)


@rpc("any_peer", "call_remote", "reliable")
func _report(index: int, move: int, token: int, velocity: Vector3, point: Vector3, axis: Vector3) -> void:
	if multiplayer.is_server():
		_resolve(multiplayer.get_remote_sender_id(), index, move, token, velocity, point, axis)


func _resolve(peer: int, index: int, move: int, token: int, velocity: Vector3, point: Vector3, axis: Vector3) -> void:
	if not _pending.has(peer) or index < 0 or index >= road.patrols.size() \
			or not velocity.is_finite() or not point.is_finite() or not axis.is_finite():
		return
	var started: Dictionary = _pending[peer]
	_pending.erase(peer)
	var foe: Enemy = road.patrols[index].actor
	var reach := 2.35 if move == Melee.PUNCH else 3.95
	if foe.health <= 0 or started.move != move or Time.get_ticks_msec() - started.time > 1350 \
			or started.origin.distance_to(foe.position) > reach or point.distance_to(foe.position) > 2.6:
		return
	if move == Blade.Move.SWEEP and foe.state in [Enemy.State.PRONE, Enemy.State.RISING]:
		return
	if Blade.is_stab(move):
		token = token if token == foe.opening() else 0
	elif token != started.openings.get(index, 0) or foe.consumed:
		token = 0
	_hit.rpc(index, peer, move, token, started.weapon, started.left, velocity.limit_length(60.0), point, axis)


@rpc("authority", "call_local", "reliable")
func _hit(index: int, peer: int, move: int, token: int, weapon: int, left: bool,
		velocity: Vector3, point: Vector3, axis: Vector3) -> void:
	revision += 1
	var actor: Node3D = road.traveller(peer)
	var blade: Node3D
	if actor and weapon:
		var key: String = "SecondDagger" if left and weapon == Gear.ITEMS.Dagger else Gear.ITEMS.find_key(weapon)
		blade = actor.model.human.weapons.get(key)
	road.patrols[index].actor.apply_hit(move, token, velocity, weapon, false, point, axis, blade)


@rpc("authority", "call_local", "reliable")
func _bleed(index: int) -> void:
	revision += 1
	road.patrols[index].actor.apply_bleed_tick()


@rpc("authority", "call_local", "reliable")
func scorch(index: int, direction: Vector3) -> void:
	revision += 1
	road.patrols[index].actor.take_damage(Staff.DAMAGE, direction * 7.0)


func checkpoint() -> Dictionary:
	var wounds := {}
	for i in road.patrols.size():
		var foe: Enemy = road.patrols[i].actor
		if foe.health < foe.max_health:
			wounds[i] = [foe.health, foe.position, foe.rotation.y, foe.bleed_ticks, foe._bleed_elapsed]
	return {"revision": revision, "wounds": wounds}


func restore(frame: Dictionary) -> void:
	_pending.clear()
	_holds.clear()
	_holding = -1
	_player.attack.cancel()
	if _player.stasis:
		_player.stasis.cancel()
	for patrol: Patrol in road.patrols:
		patrol.actor.clear_stasis()
	revision = maxi(revision, frame.revision)
	for index: int in frame.wounds:
		var foe: Enemy = road.patrols[index].actor
		var wound: Array = frame.wounds[index]
		if foe.health <= 0:
			continue
		if wound[0] == 0:
			foe.position = wound[1]
			foe.rotation.y = wound[2]
			foe.take_damage(foe.health)
		else:
			foe.health = mini(foe.health, wound[0])
			if wound[3]:
				foe._start_bleed(wound[3], wound[4])
