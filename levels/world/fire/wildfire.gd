extends Node3D
## Store the ignition points, not a network event for every sheaf. A loaded
## patch replays the same neighbour times against the shared street clock.

const Fuel := preload("res://levels/world/fire/fuel.gd")
const Embers := preload("res://levels/world/north_road/havens/embers.gd")
const STEP := 1.0 / Fuel.TICKS
const EXPOSURE := 1.8
const DURATION := 5.0
const CONTACT := 4
const BURN := 3

var fuel := Fuel.new()
var blaze := preload("res://levels/world/fire/blaze.gd").new()
var roots := {}
var _elapsed := 0.0
var _until_tick := 0.0
var _until_hurt := 0.0
var _exposure := 0.0
var _respawn := 0.0
var _scorched := {}
var _shared_clock := false
@onready var level: Node = get_parent()
@onready var player: CharacterBody3D = level.player


func _ready() -> void:
	name = "Wildfire"
	add_child(blaze)
	_shared_clock = "street_time" in level
	player.firebolts.wildfire = self


func now() -> float:
	return level.street_time if _shared_clock else _elapsed


func clear() -> void:
	fuel = Fuel.new()
	roots.clear()
	_elapsed = 0.0
	_until_tick = 0.0
	_until_hurt = 0.0
	_exposure = 0.0
	if _respawn > 0.0:
		player.health = player.MAX_HEALTH
		_respawn = 0.0
	player.firebolts.reset()
	player.enflamed = 0.0
	_clear_effects()
	blaze.refresh({}, Vector3.ZERO, 0.0)


func register_batch(batch: MultiMeshInstance3D, kind: String, transforms: Array, budget: Fuel.Budget) -> void:
	await fuel.add(batch, kind, transforms, budget)
	for id: Vector2i in roots:
		var plant := fuel.plants.get(id) as Fuel.Plant
		if plant and plant.mesh == batch.multimesh and plant.kind == int(roots[id].y):
			fuel.light(id, roots[id].x, roots[id].z)


func trace(origin: Vector3, end: Vector3) -> Dictionary:
	return fuel.trace(origin, end, now())


func ignite(plant: Dictionary) -> void:
	var id: Vector2i = plant.key
	if not valid_plant(id, plant.kind):
		return
	var at := now()
	var rain: float = level.weather.next_rain(at)
	if rain <= at:
		return
	# Keep the cutoff with the ignition for unloaded plots, late
	# reports from a distant caster and migration to a new host.
	var event := Vector3(at, plant.kind, rain)
	if not level.party_seed:
		_start(id, event)
	elif multiplayer.is_server():
		_start.rpc(id, event)


func valid_plant(id: Vector2i, kind: int) -> bool:
	if roots.has(id):
		var last: Vector3 = roots[id]
		if kind != int(last.y) or kind == Fuel.Kind.CROP or now() < last.z \
				or last.z - floori(last.x * Fuel.TICKS) * STEP >= Fuel.BURN_THROUGH * Fuel.LIFETIME[kind]:
			return false
	var plant := fuel.plants.get(id) as Fuel.Plant
	if plant:
		return plant.kind == kind and plant.available(now())
	# The caster can be several areas ahead of the host. A remote event
	# can only affect the matching species when that area streams in.
	return level.party_seed > 0 and kind in Fuel.Kind.values() and not level.stream.contains(
			Vector3(id.x * 0.01, 0, id.y * 0.01))


@rpc("authority", "call_local", "reliable")
func _start(id: Vector2i, event: Vector3) -> void:
	if roots.has(id) and roots[id].x >= event.x:
		return
	roots[id] = event
	if fuel.plants.has(id) and fuel.plants[id].kind == int(event.y):
		fuel.light(id, event.x, event.z)
	_until_tick = 0.0


func restore(saved: Dictionary) -> void:
	roots = saved.duplicate()
	_until_tick = 0.0
	for id: Vector2i in roots:
		if fuel.plants.has(id) and fuel.plants[id].kind == int(roots[id].y):
			fuel.light(id, roots[id].x, roots[id].z)


func _physics_process(delta: float) -> void:
	_elapsed += delta
	if _respawn > 0.0:
		_respawn = maxf(0.0, _respawn - delta)
		if _respawn == 0.0:
			player.health = player.MAX_HEALTH
			player.transform = level.spawn
			player.velocity = Vector3.ZERO
			player.reset_traversal()
			player.reset_physics_interpolation()
	if not fuel.pending() and fuel.active.is_empty() and fuel.smoking.is_empty() \
			and _scorched.is_empty() and not blaze.visible and _exposure <= 0.0:
		return
	_until_tick -= delta
	if _until_tick > 0.00001:
		if fuel.behind:
			fuel.advance(now())
		return
	_until_tick = maxf(0.0, _until_tick + STEP)
	advance(now())


func advance(time: float) -> void:
	fuel.advance(time)
	var feet := player.global_position
	fuel.update_heat(time)
	var in_fire := false
	var crops := false
	# Damage is per player, never per overlapping stalk. The same small
	# spatial bins serve the projectile, the burn and the player's feet.
	if not fuel.active.is_empty():
		for plant: Fuel.Plant in fuel.nearby(feet):
			if plant.start <= time and time < plant.stop and plant.touching(feet):
				in_fire = true
				if plant.kind == Fuel.Kind.CROP:
					crops = true
					break
	blaze.refresh(fuel.active, feet, time, fuel.smoking)
	_contact(in_fire, crops, time)
	_update_effects(time)


func _contact(in_fire: bool, crops: bool, time: float) -> void:
	var immersed: bool = level.river_senses.depth_at(player.global_position) > 0.04
	if immersed or level.weather.exposed() or player.health <= 0:
		_exposure = 0.0
		if player.enflamed > 0.0:
			_publish(0.0)
		return
	_exposure = _exposure + STEP if crops else 0.0
	if _exposure >= EXPOSURE and player.enflamed <= 0.0:
		_publish(time + DURATION)
		_exposure = 0.0
	if player.enflamed > 0.0:
		var burning: float = _scorched[player].until
		player.enflamed = maxf(0.0, burning - time)
		if player.enflamed > 0.0:
			_kindle_nearby()
	if (in_fire or player.enflamed > 0.0) and time >= _until_hurt:
		_until_hurt = time + 1.0 - 0.00001
		player.singe((CONTACT if in_fire else 0) + (BURN if player.enflamed > 0.0 else 0))
		if player.health <= 0:
			_publish(0.0)
			_respawn = 2.0


func _kindle_nearby() -> void:
	var p := player.global_position
	for plant: Fuel.Plant in fuel.nearby(p):
		if not plant.available(now()) or not plant.touching(p):
			continue
		var id := Fuel.key(plant.point)
		if not level.party_seed or multiplayer.is_server():
			ignite({"key": id, "kind": plant.kind})
		else:
			_touch.rpc_id(1, id, plant.kind)


@rpc("any_peer", "call_remote", "reliable")
func _touch(id: Vector2i, kind: int) -> void:
	if not level.party_seed or not multiplayer.is_server():
		return
	var actor: Node = player.firebolts.lobby.companions.get(multiplayer.get_remote_sender_id())
	if not actor or not _scorched.has(actor):
		return
	var p: Vector3 = actor.reported_position()
	if Vector2(p.x, p.z).distance_to(Vector2(id) * 0.01) < 1.85:
		ignite({"key": id, "kind": kind})


func _publish(until: float) -> void:
	player.enflamed = maxf(0.0, until - now())
	_show(player, until)
	if level.party_seed:
		_flare.rpc(until)


@rpc("any_peer", "call_remote", "reliable")
func _flare(until: float) -> void:
	if not level.party_seed or not is_finite(until):
		return
	var actor: Node = player.firebolts.lobby.companions.get(multiplayer.get_remote_sender_id())
	if actor:
		_show(actor, minf(now() + DURATION, until))


func _show(actor: Node3D, until: float) -> void:
	if until <= now():
		_quench(actor)
		return
	if not _scorched.has(actor):
		var effect := Node3D.new()
		effect.name = "Enflamed"
		actor.model.add_child(effect)
		Embers.flame(effect, Vector3(0, 0.29, 0.08), 0.75, 2.3, 0.96)
		_scorched[actor] = {"effect": effect, "until": until}
	_scorched[actor].until = until


func _quench(actor) -> void:
	if not _scorched.has(actor):
		return
	var effect = _scorched[actor].effect
	if is_instance_valid(effect):
		effect.queue_free()
	_scorched.erase(actor)


func _update_effects(time: float) -> void:
	for actor in _scorched.keys():
		if not is_instance_valid(actor) or time >= _scorched[actor].until:
			_quench(actor)


func _clear_effects() -> void:
	for actor in _scorched.keys():
		_quench(actor)
