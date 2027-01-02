extends Node3D
## Only the local caster reads the camera. The host checks a shot, then
## everyone flies the same ray. The host resolves damage on every map.

const Gear := preload("res://inventory/gear.gd")
const Staff := preload("res://spells/firebolt_staff.gd")
const Bolt := preload("res://spells/firebolt.gd")
const Mana := preload("res://spells/mana.gd")
const CHEST := Vector3.UP * 1.13
const AIM_LIMIT := deg_to_rad(30.0)
var lobby: Node
var wildfire: Node
var _last_cast := {}
var _reserves := {}
var _remote_paths := {}


func _init() -> void:
	name = "Firebolts"
	top_level = true


func reset() -> void:
	for shot in get_children():
		shot.queue_free()
	_last_cast.clear()
	_reserves.clear()
	_remote_paths.clear()


func _aim(player: CharacterBody3D, muzzle: Vector3) -> Vector3:
	var locked: Node3D = player.target_lock.target
	if is_instance_valid(locked):
		return muzzle.direction_to(locked.get_node("Collision").global_position)
	var camera := get_viewport().get_camera_3d()
	var middle := get_viewport().get_visible_rect().get_center()
	var origin := camera.project_ray_origin(middle)
	var forward := camera.project_ray_normal(middle)
	var far := origin + forward * (Staff.RANGE + origin.distance_to(muzzle))
	var query := PhysicsRayQueryParameters3D.create(origin, far, 1, [player.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var point: Vector3 = hit.get("position", far)
	# A stem next to the crystal can sit on the camera ray at zero depth
	# from the muzzle. Converge on the reticle further ahead in that case.
	# The actual bolt still checks every centimetre from the staff onward.
	var aligned := origin + forward * forward.dot(muzzle - origin)
	var near := aligned + forward * maxf(1.0, muzzle.distance_to(aligned) / tan(AIM_LIMIT))
	if forward.dot(point - near) <= 0.0:
		point = near
	elif is_instance_valid(wildfire):
		point = wildfire.trace(near, point).get("contact", point)
	return muzzle.direction_to(point)


func cast() -> void:
	var player: CharacterBody3D = get_parent()
	if not player.door or player.model.human.drawn_id != Gear.ITEMS.FireboltStaff or player.health <= 0 \
			or not player._controls_enabled or not player._window_focused or not player.magic.spend(Staff.COST):
		return
	var muzzle: Vector3 = player.model.human.weapon.to_global(Staff.TIP)
	var direction := _aim(player, muzzle)
	if not lobby:
		_launch(1, player.global_position, muzzle, direction)
	elif multiplayer.is_server():
		_launch.rpc(1, player.global_position, muzzle, direction)
	else:
		_request.rpc_id(1, muzzle, direction)


@rpc("any_peer", "call_remote", "reliable")
func _request(muzzle: Vector3, direction: Vector3) -> void:
	if not lobby or not multiplayer.is_server() or lobby.session.state != lobby.session.State.PLAYING:
		return
	var id := multiplayer.get_remote_sender_id()
	var caster: Node = lobby.companions.get(id)
	if not caster or not caster.door or caster.seated or caster.model.human.drawn_id != Gear.ITEMS.FireboltStaff:
		return
	var feet: Vector3 = caster.reported_position()
	if not muzzle.is_finite() or not direction.is_finite() or not direction.is_normalized() \
			or muzzle.distance_to(feet + CHEST) > 2.85:
		return
	# Allow packet jitter, but never let a peer manufacture rapid-fire
	# impacts or repeatedly shoot on an empty bar.
	var now := Time.get_ticks_msec()
	if not _reserves.has(id):
		_reserves[id] = Mana.new()
	var limit: Mana = _reserves[id]
	if _last_cast.has(id):
		var elapsed: float = (now - _last_cast[id]) * 0.001
		if elapsed < 0.72:
			return
		limit.recover(elapsed)
	_last_cast[id] = now
	if limit.spend(Staff.COST):
		_launch.rpc(id, feet, muzzle, direction)


@rpc("authority", "call_local", "reliable")
func _launch(id: int, feet: Vector3, muzzle: Vector3, direction: Vector3) -> void:
	if wildfire and lobby and multiplayer.is_server() and id != 1:
		# Only the host and the caster ever resolve a plant. Keep the two
		# possible simultaneous flights around for a distant road section.
		var paths: Array = _remote_paths.get(id, [])
		paths.append([muzzle, muzzle + direction * Staff.RANGE, Time.get_ticks_msec()])
		if paths.size() > 2:
			paths.pop_front()
		_remote_paths[id] = paths
	var bolt := Bolt.new()
	add_child(bolt)
	bolt.struck.connect(_impact.bind(id), CONNECT_ONE_SHOT)
	bolt.launch(get_parent(), feet + CHEST, muzzle, direction, wildfire)


func _impact(point: Vector3, direction: Vector3, target: Object, plant: Dictionary, caster: int) -> void:
	if not plant.is_empty() and is_instance_valid(wildfire):
		if not lobby or multiplayer.is_server():
			wildfire.ignite(plant)
		elif caster == multiplayer.get_unique_id():
			_report.rpc_id(1, plant.key, plant.kind, point)
	elif is_instance_valid(target) and target.is_in_group(&"enemies"):
		if not lobby:
			target.take_damage(Staff.DAMAGE, direction * 7.0)
		elif wildfire:
			var index: int = lobby.level.encounters.opponents.get(target, -1)
			if index < 0:
				return
			if multiplayer.is_server() and lobby.level.stream.contains(point):
				lobby.level.encounters.fight.scorch.rpc(index, direction)
			elif caster == multiplayer.get_unique_id():
				_report_hit.rpc_id(1, index, point)
		elif multiplayer.is_server() and lobby.level.has_node("Practice"):
			var practice: Node = lobby.level.get_node("Practice")
			if practice.raider == target:
				practice.scorch.rpc(direction)


@rpc("any_peer", "call_remote", "reliable")
func _report(id: Vector2i, kind: int, point: Vector3) -> void:
	if not lobby or not multiplayer.is_server() or not wildfire or not point.is_finite() \
			or lobby.session.state != lobby.session.State.PLAYING or lobby.level.stream.contains(point):
		return # Loaded sections use the host's own projectile and collision.
	var sender := multiplayer.get_remote_sender_id()
	if not lobby.companions.has(sender) or not _remote_paths.has(sender) or not wildfire.valid_plant(id, kind):
		return
	var reach := 3.2 if kind == wildfire.Fuel.Kind.TREE else 1.05
	if Vector2(point.x, point.z).distance_to(Vector2(id) * 0.01) > reach:
		return
	if _claim_shot(sender, point) != Vector3.ZERO:
		wildfire.ignite({"key": id, "kind": kind})


@rpc("any_peer", "call_remote", "reliable")
func _report_hit(index: int, point: Vector3) -> void:
	if not lobby or not multiplayer.is_server() or not wildfire or not point.is_finite() \
			or lobby.session.state != lobby.session.State.PLAYING or lobby.level.stream.contains(point):
		return
	var sender := multiplayer.get_remote_sender_id()
	var guards: Node = lobby.level.encounters
	if not lobby.companions.has(sender) or index < 0 or index >= guards.patrols.size():
		return
	var foe: CharacterBody3D = guards.patrols[index].actor
	if foe.health <= 0 or foe.position.distance_to(point) > 2.6:
		return
	var direction := _claim_shot(sender, point)
	if direction != Vector3.ZERO:
		guards.fight.scorch.rpc(index, direction)


func _claim_shot(sender: int, point: Vector3) -> Vector3:
	for path: Array in _remote_paths.get(sender, []):
		if Time.get_ticks_msec() - path[2] > 2200:
			continue
		# As in the local sweep, a plant has to meet the released bolt.
		var shot := Geometry3D.get_closest_point_to_segment(point, path[0], path[1])
		if point.distance_to(shot) < 0.1:
			_remote_paths[sender].erase(path)
			return path[0].direction_to(path[1])
	return Vector3.ZERO
