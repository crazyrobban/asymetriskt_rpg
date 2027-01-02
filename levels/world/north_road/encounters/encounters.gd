extends Node3D
## Enemy identities belong to the journey, independent of streamed terrain.
## The host selects the player each enemy pursues. That player's copy can
## see every trunk, tent and ledge even if the host is in a different area.

const Posts := preload("res://levels/world/north_road/encounters/posts.gd")
const Patrol := preload("res://levels/world/north_road/encounters/patrol.gd")
const Route := preload("res://levels/world/north_road/route.gd")
const Enemy := preload("res://enemies/road/road_enemy.gd")
const Fight := preload("res://levels/world/north_road/encounters/shared_fight.gd")
const SIGHT := 8.6
const CAMP_SIGHT := 7.3
const WAKE_RANGE := 4.0
const CHECK_INTERVAL := 0.1

var patrols: Array[Patrol] = []
var opponents: Dictionary[Enemy, int] = {}
var player: CharacterBody3D
var fight: Fight
var lobby: Node
var _ignore: Array[RID] = []
var _bar := preload("res://enemies/health_bar.tscn").instantiate()
var _caption := Label.new()
var _check_in := 0.0
var _me := 1
var _defeated := false
var _down := {}
@onready var road: Node = get_parent()


func _init() -> void:
	name = "Encounters"


func _ready() -> void:
	player = road.player
	_ignore.append(player.get_rid())
	for mark in Posts.new(road.plan).posts:
		var id := patrols.size()
		var patrol := Patrol.new(mark, self, id)
		patrols.append(patrol)
		opponents[patrol.actor] = id
		_ignore.append(patrol.actor.get_rid())
		patrol.actor.defeated.connect(_fell.bind(id))
		patrol.actor.hurt.connect(_alert.bind(id))
		if mark.kind == Posts.Kind.ARCHER:
			patrol.actor.fired.connect(_loosed.bind(id))
	# Leave room for the seed and, in co-op, the area card below it.
	# Set the position before the bar registers its top-right scale pivot.
	_bar.position.y = 206.0 if road.party_seed else 122.0
	_bar.hide()
	road.get_node("HUD").add_child(_bar)
	# Reset height after parenting, when Godot has dropped the minimum
	# height of the default percentage label. Leave room for attack hints.
	_bar.size.y = 14.0
	_bar.add_child(_caption)
	_caption.position = Vector2(30, -36)
	_caption.size = Vector2(264, 32)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caption.add_theme_font_size_override("font_size", 18)


func _exit_tree() -> void:
	if is_instance_valid(_bar):
		_bar.queue_free()


func party(room: Node) -> void:
	lobby = room
	_me = multiplayer.get_unique_id()
	fight = Fight.new()
	add_child(fight)
	_check_in = 0.0


func _physics_process(delta: float) -> void:
	if road.arriving or (road.party_seed and (not lobby or lobby.session.state != lobby.session.State.PLAYING)):
		return
	if _defeated != (player.health <= 0):
		_defeated = player.health <= 0
		if lobby and _me != 1:
			_report_down.rpc_id(1, _defeated)
		_check_in = 0.0
	_check_in -= delta
	if _check_in <= 0.0:
		_check_in += CHECK_INTERVAL
		_watch()
	if lobby:
		for i in patrols.size():
			var p := patrols[i]
			if p.needs_update(delta):
				var foe := p.actor
				_pose.rpc(i, foe.position, foe.rotation.y, foe.velocity, foe.state, foe.elapsed, foe.motion.swing)


func _process(_delta: float) -> void:
	var focus: Enemy = player.target_lock.target as Enemy
	if not focus:
		var best := INF
		for p in patrols:
			if p.here and p.actor.health > 0 and p.driver == _me:
				var distance := player.position.distance_squared_to(p.actor.position)
				if distance < best:
					best = distance
					focus = p.actor
	if _bar.visible or focus:
		_bar.display(focus, _caption, player)
		_bar.visible = _bar.visible and player.hud.visible and not road.route_map.visible


func _watch() -> void:
	for i in patrols.size():
		var p := patrols[i]
		p.nearby(player.position, road.stream.contains(p.actor.position), _ignore)
		if _me != 1 or p.actor.health <= 0:
			continue
		var driver := _choose(p)
		p.alerted = maxf(0.0, p.alerted - CHECK_INTERVAL)
		if driver != p.driver:
			if driver and p.post.camp >= 0:
				_alert(i)
			if lobby:
				_assign.rpc(i, driver)
			else:
				_assign(i, driver)


# A hit attracts attention beyond ordinary sight. Other guards at the
# same fire hear the fight, but the next campsite is independent.
func _alert(id: int) -> void:
	var watch := patrols[id]
	watch.alerted = 3.0
	if watch.post.camp >= 0:
		for p in patrols:
			if p.post.camp == watch.post.camp:
				p.alerted = 3.0
	_check_in = 0.0


func _choose(p: Patrol) -> int:
	# Don't drag an enemy home in the middle of a fight. Prefer the
	# current quarry, then a nearby party member, then the fleeing quarry
	# until the enemy itself has left its territory.
	var pursuing := p.driver != 0
	var fallback := 0
	var nearest := INF
	var chosen := 0
	var wolf := p.post.kind == Posts.Kind.WOLF
	var radius := SIGHT if wolf else CAMP_SIGHT
	var pose := p.actor.transform
	if not pursuing and not p.here and wolf and not p.sleeping():
		# A guest can see a patrol well outside the host's loaded terrain.
		# Use the same leg for the sight line and its forward direction.
		pose = p.wander_pose()
	var origin := pose.origin
	var ids: Array = lobby.session.players.keys() if lobby else [1]
	for id: int in ids:
		var actor := traveller(id)
		if not actor or not _up(id):
			continue
		var point: Vector3 = actor.position
		var distance := origin.distance_squared_to(point)
		if distance >= Patrol.VISIBLE_DISTANCE ** 2 or Route.is_safe(point.z, point.x):
			continue
		if pursuing and id == p.driver:
			if distance <= Patrol.GIVE_UP ** 2:
				return id
			if p.actor.position.distance_squared_to(p.home) < Patrol.LEASH ** 2:
				fallback = id
		var sight := radius * (0.5 if actor.sneaking else 1.0)
		if p.sleeping():
			sight = 0.0 if actor.sneaking else WAKE_RANGE
		elif wolf:
			# The horizontal half-plane includes both shoulders. Look in
			# the wolf's current direction, including turns during a patrol.
			var ahead := -pose.basis.z
			var offset := point - origin
			if ahead.x * offset.x + ahead.z * offset.z >= -0.00001:
				sight *= 2.0
		if pursuing or p.alerted > 0:
			sight = maxf(sight, Patrol.GIVE_UP)
		if distance >= sight * sight or distance >= nearest:
			continue
		# Sloping wilderness can hide the attacker's feet from a wolf
		# that has just been hit by a projectile coming over the ridge.
		if not pursuing and not (wolf and p.alerted > 0) \
				and (absf(point.y - origin.y) > 3.5 \
				or (road.stream.contains(point) and not _in_sight(p, origin, point))):
			continue
		nearest = distance
		chosen = id
	return chosen if chosen else fallback


func _in_sight(p: Patrol, origin: Vector3, point: Vector3) -> bool:
	var start := origin + Vector3.UP * p.actor.body_height * 0.76
	var ray := PhysicsRayQueryParameters3D.create(start, point + Vector3.UP, 1, _ignore)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _up(id: int) -> bool:
	return player.health > 0 and player.is_physics_processing() if id == _me else not _down.has(id)


func traveller(id: int) -> Node3D:
	if id == _me:
		return player
	return lobby.companions.get(id) if lobby else null


func _fell(id: int) -> void:
	var p := patrols[id]
	p.driver = 0
	p.actor.target = null
	# Hosts and guests apply the same confirmed death. Restoring a
	# checkpoint skips already dead enemies, so it cannot pay twice.
	if p.actor.xp_reward > 0:
		road.inventory.combat_reward(p.actor.xp_reward, p.actor)


@rpc("any_peer", "call_remote", "reliable")
func _report_down(down: bool) -> void:
	if not lobby or not multiplayer.is_server():
		return
	var sender := multiplayer.get_remote_sender_id()
	if down:
		_down[sender] = true
	else:
		_down.erase(sender)


@rpc("authority", "call_local", "reliable")
func _assign(id: int, peer: int) -> void:
	patrols[id].assign(peer, _me, player)


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _pose(id: int, point: Vector3, angle: float, velocity: Vector3, action: int, time: float, swing: StringName) -> void:
	if not lobby or id < 0 or id >= patrols.size() or patrols[id].driver != multiplayer.get_remote_sender_id():
		return
	patrols[id].receive(point, angle, velocity, action, time, swing)


func _loosed(arrow: MeshInstance3D, id: int) -> void:
	if lobby and patrols[id].driver == _me:
		# The archer stretches the shaft to the bow length before firing.
		# Send a unit vector so the receiver can validate it independently.
		_arrow.rpc(id, arrow.global_position, arrow.global_basis.y.normalized())


@rpc("any_peer", "call_remote", "reliable")
func _arrow(id: int, muzzle: Vector3, direction: Vector3) -> void:
	if not lobby or id < 0 or id >= patrols.size() or not muzzle.is_finite() or not direction.is_normalized():
		return
	var p := patrols[id]
	if p.driver != multiplayer.get_remote_sender_id() or p.post.kind != Posts.Kind.ARCHER \
			or not p.here or p.actor.position.distance_to(muzzle) > 3.0:
		return
	var shot := preload("res://enemies/warband/bolt.gd").new()
	p.actor.add_child(shot)
	shot.launch(p.actor, muzzle, muzzle + direction, 1.4, true)
	shot.scale = Vector3(0.78, 0.821 / 0.435, 0.78)


func restore(ids: Dictionary, frame: Dictionary) -> void:
	_me = multiplayer.get_unique_id()
	_down.clear()
	_defeated = false
	fight.restore(frame)
	for p in patrols:
		p.assign(ids.get(p.driver, 0), _me, player)
	_check_in = 0.0
