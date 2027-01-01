extends Node3D
## A stationary sparring partner in the co-op test level. As with movement,
## peers report their own blade contact. Only the host awards the hit.

const Stasis := preload("res://spells/stasis.gd")
const Raider := preload("res://enemies/raider.tscn")
const Gear := preload("res://inventory/gear.gd")
const Melee := preload("res://player/melee.gd")
const Blade := preload("res://player/one_handed_blade.gd")
var raider: CharacterBody3D
var _holding := false
var _pending := {}
var _revision := 0
var _kills := 0
var _paid_kills := 0
var _respawn_in := 0.0
var _bar := preload("res://enemies/health_bar.tscn").instantiate()
var _caption := Label.new()


func _ready() -> void:
	position = Vector3(0, 0, -8)
	add_child(_bar)
	_bar.add_child(_caption)
	_caption.position = Vector2(30, -36)
	_caption.size = Vector2(264, 32)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caption.add_theme_font_size_override("font_size", 18)
	_spawn()


func _process(_delta: float) -> void:
	_bar.display(raider, _caption, get_parent().player)


func _physics_process(delta: float) -> void:
	var spell: Stasis = get_parent().player.stasis
	var active := spell != null and spell.channeling and spell.target == raider
	if active != _holding:
		_holding = active
		if multiplayer.is_server():
			_share_hold.rpc(1, active, _kills)
		else:
			_request_hold.rpc_id(1, active, _kills)
	if _respawn_in > 0.0:
		_respawn_in = maxf(0.0, _respawn_in - delta)
		if _respawn_in <= 0.0 and multiplayer.is_server():
			_spawn.rpc()


# The practice arena has one shared enemy. Match its life number so an
# in-flight request for a defeated raider cannot freeze the next one.
@rpc("any_peer", "call_remote", "reliable")
func _request_hold(active: bool, life: int) -> void:
	if not multiplayer.is_server() or life != _kills:
		return
	var id := multiplayer.get_remote_sender_id()
	var caster = get_parent().get_parent().companions.get(id)
	if not caster or caster.model.base_class != "Mage":
		return
	if active and (not raider.can_be_held() or caster.reported_position().distance_to(position) > Stasis.RANGE + 1.0):
		return
	raider.hold_stasis(caster, active)
	_share_hold.rpc(id, active, life)


@rpc("authority", "call_remote", "reliable")
func _share_hold(id: int, active: bool, life: int) -> void:
	# The local caster already applied the hold on the exact input tick.
	if life == _kills and id != multiplayer.get_unique_id():
		var caster = get_parent().get_parent().companions.get(id)
		if caster:
			raider.hold_stasis(caster, active)


@rpc("authority", "call_local", "reliable")
func _spawn() -> void:
	_revision += 1
	_respawn_in = 0.0
	_pending.clear()
	if raider:
		raider.queue_free()
	raider = Raider.instantiate()
	raider.rotation.y = PI
	add_child(raider)
	raider.contact.connect(_contact)
	# Every peer applies the same host-confirmed hits and Bleed ticks.
	# Each spawned raider pays the local character once, including on Trauma death.
	raider.defeated.connect(_defeated, CONNECT_ONE_SHOT)
	# Only the server emits these two signals. A promoted client already
	# has a living raider and must not wait for a fresh spawn to use them.
	raider.bleed_tick_due.connect(_bleed_tick.rpc)
	raider.trauma_expired.connect(_end_trauma.rpc)


@rpc("authority", "call_local", "reliable")
func _end_trauma() -> void:
	_revision += 1
	raider.end_trauma()


@rpc("authority", "call_local", "reliable")
func _bleed_tick() -> void:
	_revision += 1
	raider.apply_bleed_tick()


func _defeated() -> void:
	_set_kills(_kills + 1)
	_respawn_in = 3.0


func _set_kills(total: int) -> void:
	# Save data is local. A guest may already have seen the final blow
	# when the new host restores an earlier snapshot of the same raider.
	_kills = total
	if _kills > _paid_kills:
		get_parent().inventory.combat_reward(raider.xp_reward, raider)
		_paid_kills = _kills


func checkpoint() -> Dictionary:
	return {"revision": _revision, "kills": _kills, "respawn": _respawn_in,
			"health": raider.health, "helmet": raider.helmet_on, "state": raider.state,
			"elapsed": raider.elapsed, "window": raider.window_id, "consumed": raider.consumed,
			"bleed": raider.bleed_ticks, "partial": raider._bleed_elapsed,
			"trauma": raider.trauma_units, "active": raider.trauma_active,
			"remaining": raider.trauma_remaining, "severed": raider.severed, "jugular": raider.jugular_cut}


func restore(frame: Dictionary) -> void:
	# Release concentration across a host handoff. Old peer IDs no longer
	# describe the same casters and an outstanding release may be lost.
	if get_parent().player.stasis:
		get_parent().player.stasis.cancel()
	raider.clear_stasis()
	_holding = false
	_pending.clear()
	# A fallen or disarmed model can have detached its helmet and limbs.
	if frame.health > 0 and (raider.health == 0 or frame.kills != _kills or (frame.helmet and not raider.helmet_on)):
		_spawn()
	_set_kills(frame.kills)
	_revision = frame.revision
	_respawn_in = maxf(frame.respawn, 0.01) if frame.health == 0 else 0.0
	raider.restore_practice(frame)


func record_remote(id: int, weapon: int, move: int, origin: Vector3, left: bool) -> void:
	record(weapon, move, origin, left, id)


func record(weapon: int, move: int, origin: Vector3, left: bool, id: int) -> void:
	_pending.erase(id)
	if raider.health <= 0 or origin.distance_to(position) > 2.5:
		return
	# Allow a guest's last-moment input to arrive during the get-up animation.
	var window: int = raider.opening()
	if id != 1 and raider.state == raider.State.RISING:
		window = raider.window_id
	_pending[id] = {"weapon": weapon, "move": move if weapon else Melee.PUNCH, "tick": Engine.get_physics_frames(),
			"window": window, "left": left}


func _contact(move: int, token: int, velocity: Vector3, _weapon: int, head: bool,
		point: Vector3, axis: Vector3) -> void:
	if not point.is_finite(): # Punches have no blade trace.
		point = raider.global_position + Vector3.UP
	if multiplayer.is_server():
		_resolve(1, move, token, head, point, velocity, axis)
	else:
		_report.rpc_id(1, move, token, head, point, velocity, axis)


@rpc("any_peer", "call_remote", "reliable")
func _report(move: int, token: int, head: bool, point: Vector3, velocity: Vector3, axis: Vector3) -> void:
	if multiplayer.is_server():
		_resolve(multiplayer.get_remote_sender_id(), move, token, head, point, velocity, axis)


func _resolve(id: int, move: int, token: int, head: bool, point: Vector3,
		velocity: Vector3, axis: Vector3) -> void:
	if not point.is_finite() or point.distance_to(raider.global_position) > 2.2 \
			or not velocity.is_finite() or not axis.is_finite():
		return
	if not _pending.has(id) or raider.health <= 0:
		return
	var started: Dictionary = _pending[id]
	_pending.erase(id)
	if move != started.move or Engine.get_physics_frames() - started.tick > Engine.physics_ticks_per_second:
		return
	if move == Blade.Move.SWEEP and raider.state in [raider.State.PRONE, raider.State.RISING]:
		return
	# Match the locally visible window at windup. A contact may arrive after expiry.
	if Blade.is_stab(move):
		token = token if token == raider.opening() else 0
	elif token != started.window or raider.consumed:
		token = 0
	# Resolve the posed limb once. Clients can be a few frames apart in the fall.
	var wound := preload("res://enemies/gore/contact.gd").new()
	wound.locate(raider, point, head)
	# Resolve damage from the host's copy of the equipped finish. A contact
	# report carries neither a damage amount nor a client-selected multiplier.
	var actor := _actor(id)
	if not actor:
		return
	var grade := Gear.Tailoring.hand_grade(actor.model.human.tailoring, started.left)
	_apply.rpc(move, token, started.weapon, head, id, started.left, wound.part,
			point, velocity.limit_length(60.0), axis.normalized(), grade)


func _actor(id: int) -> Node:
	if multiplayer.get_unique_id() == id:
		return get_parent().player
	return get_parent().get_node_or_null("Companion_%d" % id)


@rpc("authority", "call_local", "reliable")
func _apply(move: int, token: int, weapon: int, head: bool, id: int, left: bool, part: String,
		point: Vector3, velocity: Vector3, axis: Vector3, grade: int) -> void:
	_revision += 1
	var actor := _actor(id)
	var blade: Node3D
	if actor and weapon:
		blade = actor.model.human.weapons.get(Gear.striking_item(weapon, left))
	var before: int = raider.health
	raider.apply_hit(move, token, velocity, weapon, head, point, axis, blade, part, grade)
	# Replicas share damage and stains. Only the attacker writes their own kit.
	if weapon and multiplayer.get_unique_id() == id and raider.health < before:
		actor.wear_weapon(weapon, left)
