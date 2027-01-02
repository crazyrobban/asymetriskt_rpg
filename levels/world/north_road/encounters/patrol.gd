extends RefCounted
## A single opponent keeps its wound state for the whole trip. Only the
## player it is pursuing runs its attacks and terrain collision. Other
## travellers see the resulting path and the same authored poses.

const Posts := preload("res://levels/world/north_road/encounters/posts.gd")
const Enemy := preload("res://enemies/road/road_enemy.gd")
const Wolf := preload("res://enemies/road/dire_wolf.gd")
const Motion := Enemy.Motion
const State := Enemy.State
const MODELS := [preload("res://enemies/road/dire_wolf.tscn"),
		preload("res://enemies/road/bandit.tscn"), preload("res://enemies/road/bandit_archer.tscn")]
const LEASH := 21.0
const GIVE_UP := 15.0
const VISIBLE_DISTANCE := 106.0
const UPDATE_INTERVAL := 1.0 / 18.0

var post: Posts.Post
var actor: Enemy
var home: Vector3
var driver := 0
var alerted := 0.0
var here := false
var _placed := false
var _remote := false
var _goal: Vector3
var _heading := 0.0
var _pace := Vector3.ZERO
var _side := 1
var _idle := 0.0
var _returning := false
var _stuck := 0.0
var _send_in := 0.0
var _last_pose := 0
var _obstacle := KinematicCollision3D.new()


func _init(site: Posts.Post, parent: Node3D, index: int) -> void:
	post = site
	actor = MODELS[post.kind].instantiate()
	actor.name = "Opponent%d" % index
	actor.position = post.point
	actor.rotation.y = post.heading
	actor.floor_snap_length = 0.38
	actor.floor_constant_speed = true
	actor.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	actor.process_mode = Node.PROCESS_MODE_DISABLED
	actor.hide()
	actor.patrol = advance
	parent.add_child(actor)
	home = post.point
	_goal = home
	_heading = post.heading
	_side = 1 if index % 2 else -1
	actor.motion.idle(fposmod(absf(home.z), 1.7))
	if post.kind == Posts.Kind.WOLF:
		# Ash-grey through russet, reproducible without rolling another RNG.
		var shade := Vector3(0.61, 0.73, 0.87).lerp(Vector3(1.32, 0.95, 0.76), fposmod(home.z, 1.0))
		actor.motion.finish.set_shader_parameter(&"coat", shade)
		if post.asleep:
			(actor as Wolf).rest(fposmod(absf(home.z), 3.6))


func sleeping() -> bool:
	return actor is Wolf and actor.sleeping


func nearby(eye: Vector3, resident: bool, exclude: Array[RID]) -> void:
	var range_limit := VISIBLE_DISTANCE + (12.0 if here else 0.0)
	var near := resident and eye.distance_squared_to(actor.position) < range_limit * range_limit
	if near and not _placed and not driver and actor.health > 0 and actor.position == post.point:
		_place(exclude)
	if here != near:
		here = near
		if here:
			actor.add_to_group(&"weather_residents")
		else:
			actor.remove_from_group(&"weather_residents")
			actor.remove_meta(&"was_outside")
			actor.rainfall(0.0, 12.0)
		actor.reset_physics_interpolation()
	# Keep clocks for a distant fight, particularly host-owned bleed ticks.
	actor.visible = here or actor.in_stasis
	# Finish the death pose off-screen too. A traveller arriving minutes
	# after the kill should find a body, not see it fall for the first time.
	var falling := actor.health == 0 and actor.is_physics_processing()
	var enabled := here or driver != 0 or falling or actor.bleed_ticks > 0 or actor.state in [State.PRONE, State.RISING]
	var mode := Node.PROCESS_MODE_INHERIT if enabled else Node.PROCESS_MODE_DISABLED
	if actor.process_mode != mode:
		actor.process_mode = mode


func _place(exclude: Array[RID]) -> void:
	# Use the finished collision mesh, not a second approximation to the
	# sampled terrain. A tree or a rock can occupy the first candidate.
	_placed = true
	var space := actor.get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.87 if post.kind == Posts.Kind.WOLF else 0.4
	query.shape = shape
	query.exclude = exclude
	query.collision_mask = 1
	for i in 25:
		var step := Vector3.FORWARD.rotated(Vector3.UP, i * 2.4) * sqrt(float(i)) * 0.75
		var point := post.point + step
		var ray := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 2.3, point + Vector3.DOWN * 2.3, 1, exclude)
		var floor_hit := space.intersect_ray(ray)
		if not floor_hit or floor_hit.normal.y < 0.81 or absf(floor_hit.position.y - post.point.y) > 0.85:
			continue
		query.transform = Transform3D(Basis.IDENTITY, floor_hit.position + Vector3.UP * (shape.radius + 0.13))
		if space.intersect_shape(query, 1).is_empty():
			home = floor_hit.position
			if actor is Wolf:
				actor.lie_on(floor_hit.normal)
			break
	if not driver and actor.health > 0:
		actor.position = home


func assign(peer: int, local_id: int, player: CharacterBody3D) -> void:
	_returning = peer == 0 and driver != 0
	if peer and actor is Wolf:
		actor.hunt(_side)
	driver = peer
	if driver and sleeping():
		actor.wake()
	_remote = peer != 0 and peer != local_id
	actor.target = player if peer == local_id else null
	_goal = actor.position
	_heading = actor.rotation.y
	_pace = Vector3.ZERO
	_send_in = 0.0
	_last_pose = Time.get_ticks_msec()
	_stuck = 0.0
	if actor.state not in [State.PRONE, State.RISING]:
		actor.state = State.CHASE if peer else State.IDLE
		actor.elapsed = 0.0
		actor.velocity = Vector3.ZERO


func advance(delta: float) -> void:
	if _remote:
		_follow(delta)
		return
	if driver and here and actor.target and actor.target.health > 0:
		var offset := actor.target.global_position - actor.global_position
		var distance := offset.length()
		offset.y = 0
		actor.velocity = Vector3.ZERO
		if actor.state == State.IDLE:
			actor.state = State.CHASE
		actor.elapsed += delta
		actor._fight(delta, offset, distance)
		_walk(delta)
		return
	_return(delta)


# The town clock is shared even when only a guest has the den loaded.
# The path is sampled in home space, so it also survives a stream reload.
func wander_pose() -> Transform3D:
	var time: float = actor.get_parent().road.street_time
	var clock := fposmod(time + absf(post.point.z), 19.0)
	var a := Vector3(3.25 * _side, 0.0, 0.8)
	var b := Vector3(-2.75 * _side, 0.0, 1.85)
	var offset := Vector3.ZERO
	var facing := Vector3.FORWARD
	if clock >= 3.4:
		offset = offset.move_toward(a, Wolf.WALK_SPEED * (clock - 3.4))
		facing = a
	if clock >= 8.25:
		offset = offset.move_toward(b, Wolf.WALK_SPEED * (clock - 8.25))
		facing = b - a
	if clock >= 16.0:
		offset = offset.move_toward(Vector3.ZERO, Wolf.WALK_SPEED * (clock - 16.0))
		facing = Vector3.FORWARD if offset.is_zero_approx() else -b
	var angle := post.heading + atan2(-facing.x, -facing.z)
	return Transform3D(Basis(Vector3.UP, angle), home + offset.rotated(Vector3.UP, post.heading))


func _wander(delta: float) -> void:
	var way := wander_pose().origin - actor.position
	way.y = 0.0
	actor.state = State.IDLE
	actor.velocity = Vector3.ZERO
	if way.length_squared() > 0.055 * 0.055:
		var azimuth := atan2(-way.x, -way.z)
		actor.rotation.y = rotate_toward(actor.rotation.y, azimuth, 4.3 * delta)
		if absf(angle_difference(azimuth, actor.rotation.y)) < 0.48:
			actor.velocity = way.normalized() * minf(way.length() / delta, Wolf.WALK_SPEED * 1.16)
			_walk(delta, minf(way.length(), 0.5))
			return
	elif actor.position.distance_squared_to(home) < 0.16:
		actor.rotation.y = rotate_toward(actor.rotation.y, post.heading, delta * 2.1)
	actor._animate(delta)


func _return(delta: float) -> void:
	if here and actor is Wolf and not sleeping() and not _returning:
		_wander(delta)
		return
	var way := home - actor.position
	if not here or _stuck > 2.2:
		actor.position = home
		actor.reset_physics_interpolation()
		_stuck = 0.0
		way = Vector3.ZERO
	way.y = 0.0
	if way.length_squared() > 0.08 * 0.08:
		actor.state = State.CHASE
		actor.rotation.y = atan2(-way.x, -way.z)
		actor.velocity = way.normalized() * minf(way.length() / delta, actor.chase_speed * 0.69)
		_walk(delta, minf(0.65, way.length()))
		return
	_returning = false
	actor.state = State.IDLE
	actor.velocity = Vector3.ZERO
	actor.rotation.y = lerp_angle(actor.rotation.y, post.heading, minf(1.0, delta * 4.0))
	_idle += delta
	if _idle >= 0.08 or actor.position.distance_squared_to(actor.get_parent().player.position) < 28.0 * 28.0:
		actor._animate(_idle)
		_idle = 0.0


func _walk(delta: float, probe := 0.65) -> void:
	if actor.velocity.is_zero_approx():
		actor._animate(delta)
		return
	var before := actor.position
	var direction := actor.velocity.normalized()
	# Steer around trunks and other attackers instead of pushing a single
	# file of enemies into the same spot. Probe just above sloping ground.
	var pose := actor.global_transform.translated(Vector3.UP * 0.15)
	# A steep but walkable upslope can touch the bottom of the probe.
	# Let move_and_slide handle the floor instead of sidestepping it.
	if actor.state in [State.CHASE, State.IDLE] and actor.test_move(pose, direction * probe, _obstacle) \
			and _obstacle.get_normal().y < cos(actor.floor_max_angle):
		for turn in [0.87, -0.87, 1.5, -1.5]:
			var detour := direction.rotated(Vector3.UP, turn * _side)
			if not actor.test_move(pose, detour * 0.48):
				actor.velocity = detour * actor.velocity.length()
				actor.rotation.y = atan2(-detour.x, -detour.z)
				break
	actor.velocity.y = -1.3
	actor.move_and_slide()
	actor.velocity.y = 0
	if actor.position.distance_squared_to(before) < 0.000015:
		_stuck += delta
	else:
		_stuck = 0.0
	actor._animate(delta)


func needs_update(delta: float) -> bool:
	if not driver or _remote or not here or actor.health <= 0 or actor.in_stasis:
		return false
	_send_in -= delta
	if _send_in > 0.0 or actor.state not in [State.CHASE, State.SWING, State.RECOVER]:
		return false
	_send_in = UPDATE_INTERVAL
	return true


func receive(point: Vector3, angle: float, velocity: Vector3, state: int, time: float, swing: StringName) -> void:
	if not _remote or actor.health <= 0 or actor.in_stasis or actor.state in [State.PRONE, State.RISING]:
		return
	# Validate travel since the last packet, not distance from the den.
	# Allow the initial ground correction, dropped packets and a full leap.
	var now := Time.get_ticks_msec()
	var allowance := Wolf.LEAP + 0.7 if actor is Wolf and swing == Motion.POUNCE else 4.0
	var travel := allowance + actor.chase_speed * (now - _last_pose) * 0.001
	if not point.is_finite() or not velocity.is_finite() or not is_finite(angle) or not is_finite(time) \
			or point.distance_to(_goal) > travel or state not in [State.CHASE, State.SWING, State.RECOVER]:
		return
	if swing not in [Motion.ATTACK, Motion.ALTERNATE] and not (actor is Wolf and swing == Motion.POUNCE):
		return
	_last_pose = now
	_goal = point
	_heading = angle
	_pace = velocity.limit_length(16.0 if swing == Motion.POUNCE else actor.chase_speed)
	if state in [State.SWING, State.RECOVER] and actor.motion.swing != swing:
		if swing == Motion.POUNCE:
			actor.pounce()
		else:
			actor.choose_strike(swing == Motion.ALTERNATE)
	actor.state = state
	actor.elapsed = clampf(time, 0.0, 3.0)


func _follow(delta: float) -> void:
	if not here:
		actor.position = _goal
		actor.rotation.y = _heading
		return
	var weight := 1.0 - exp(-27.0 * delta)
	actor.position = actor.position.lerp(_goal, weight)
	actor.rotation.y = lerp_angle(actor.rotation.y, _heading, weight)
	actor.velocity = _pace
	actor.elapsed += delta
	actor._animate(delta)
