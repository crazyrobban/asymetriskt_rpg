extends Node3D
## A stationary sparring partner in the co-op test level. As with movement,
## peers report their own blade contact. Only the host awards the hit.

const Raider := preload("res://enemies/raider.tscn")
const Gear := preload("res://inventory/gear.gd")
const Melee := preload("res://player/melee.gd")
const Blade := preload("res://player/one_handed_blade.gd")
var raider: CharacterBody3D
var _pending := {}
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


@rpc("authority", "call_local", "reliable")
func _spawn() -> void:
	_pending.clear()
	if raider:
		raider.queue_free()
	raider = Raider.instantiate()
	raider.rotation.y = PI
	add_child(raider)
	raider.contact.connect(_contact)
	# Every peer applies the same host-confirmed hits and Bleed ticks.
	# Each spawned raider pays the local character once, including on Trauma death.
	raider.defeated.connect(get_parent().player.gain_xp.bind(raider.xp_reward), CONNECT_ONE_SHOT)
	if multiplayer.is_server():
		raider.defeated.connect(_respawn)
		raider.bleed_tick_due.connect(_bleed_tick.rpc)
		raider.trauma_expired.connect(_end_trauma.rpc)


@rpc("authority", "call_local", "reliable")
func _end_trauma() -> void:
	raider.end_trauma()


@rpc("authority", "call_local", "reliable")
func _bleed_tick() -> void:
	raider.apply_bleed_tick()


func _respawn() -> void:
	await get_tree().create_timer(3.0).timeout
	if multiplayer.has_multiplayer_peer():
		_spawn.rpc()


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
	_apply.rpc(move, token, started.weapon, head, id, started.left, wound.part,
			point, velocity.limit_length(60.0), axis.normalized())


@rpc("authority", "call_local", "reliable")
func _apply(move: int, token: int, weapon: int, head: bool, id: int, left: bool, part: String,
		point: Vector3, velocity: Vector3, axis: Vector3) -> void:
	var actor: Node = get_parent().player if multiplayer.get_unique_id() == id \
			else get_parent().get_node_or_null("Companion_%d" % id)
	var blade: Node3D
	if actor and weapon:
		var key: String = "SecondDagger" if left and weapon == Gear.ITEMS.Dagger else Gear.ITEMS.find_key(weapon)
		blade = actor.model.human.weapons.get(key)
	raider.apply_hit(move, token, velocity, weapon, head, point, axis, blade, part)
