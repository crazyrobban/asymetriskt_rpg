extends RefCounted
## The local player owns collision and input. Only Motion travels over the wire.

const Ledge := preload("res://player/climbing/ledge.gd")
const Motion := preload("res://player/climbing/motion.gd")
const KICK_OUT := 5.85
const KICK_UP := 6.62
const CHORD_TIME := 0.06

var pose := Motion.new()
var active: bool:
	get: return pose.active
var normal := Vector3.ZERO
var approaching := false
var ledge: Ledge
var _wall: StaticBody3D
var _contact: Vector3
var _start: Vector3
var _facing := 0.0
var near_edge := false
var _hint_wait := 0.0
var _wall_used := false
var _skimming := false
var _air_direction := Vector3.ZERO
var _tap_left := 0.0
var _kick_queued := false
var _release_side := false
var _pull_queued := false
var _last_position: Vector3
var _probe := KinematicCollision3D.new()
var _vault_top: Vector3
var _vault_exit: Vector3
var _land: Vector3


func reset() -> void:
	pose.start(Motion.FREE)
	approaching = false
	near_edge = false
	_wall = null
	ledge = null
	_pull_queued = false
	_wall_used = false
	_skimming = false
	_tap_left = 0.0
	_kick_queued = false
	_release_side = false


func _begin(player, move: int) -> void:
	pose.start(move)
	near_edge = false
	_start = player.global_position
	_facing = player.model.rotation.y
	_last_position = _start
	player.target_lock.clear()
	player.dodge.clear_taps()
	player.velocity = Vector3.ZERO


func _grab(player, edge: Ledge, move: int) -> void:
	ledge = edge
	_wall = ledge.wall
	normal = edge.normal
	pose.wood = edge.wood
	pose.open_below = edge.open_below
	if move in [Motion.CATCH, Motion.LOWER]:
		# Holding a direction through the catch shouldn't start a shimmy.
		_release_side = absf(Input.get_axis("move_left", "move_right")) > 0.5
	_begin(player, move)
	_measure(player)


func _measure(player) -> void:
	var offset: Vector3 = player.global_position - ledge.lip
	pose.height = -offset.y
	pose.distance = offset.dot(normal)


func _try_grip(player) -> bool:
	# A descending capsule can meet the very top of a ledge on a
	# diagonal. The wall removes inward velocity on this tick, so
	# remember the contact until the probe can actually see the lip.
	if not active and player.velocity.y < 0.0 and _contact.y - player.global_position.y < Ledge.MIN_LIP:
		_skimming = true
		_last_position = player.global_position
		return true
	var edge := Ledge.new()
	if not edge.catch_from(player, _wall, _contact, normal):
		return false
	# If the rim is still at our knees, fall naturally until the arms can
	# take the weight. No hand sound, IK target or movement lock before then.
	var height: float = edge.lip.y - player.global_position.y
	if not active and player.velocity.y < 0 and height < 1.48 * player.model.rig.scale.y:
		_skimming = true
		_last_position = player.global_position
		approaching = true
		pose.phase = 1.0
		return true
	_grab(player, edge, Motion.CATCH)
	return true


func _anticipate(player, direction: Vector3) -> void:
	# The Rogue turns and opens both hands on the approach. This sweep
	# never starts the kick timer or attaches the body before real contact.
	# On a backward jump the camera reaches the wall before the hands.
	var distance := 3.2 if direction.dot(player.orbit.basis.z) > 0.1 else 0.86
	if not player.test_move(player.global_transform, direction * distance, _probe):
		return
	var body := _probe.get_collider()
	var face := _probe.get_normal()
	if body is StaticBody3D and body.is_in_group(&"climbable") and absf(face.y) < 0.05 and face.dot(direction) < -0.5:
		normal = face.slide(Vector3.UP).normalized()
		approaching = true
		pose.phase = 1.0 - smoothstep(0.0, 0.86, _probe.get_travel().length())


func contact(player, approach: Vector3) -> void:
	# A fresh takeoff arms one kick. Walking into a wall never starts a climb.
	if _skimming:
		_skimming = false
		# The capsule can fall vertically after grazing a corner. Recheck
		# the real lip each tick and let steering away cancel the attempt.
		var gap: float = (player.global_position - _contact).dot(normal)
		if player.jumping and player.velocity.y < 0 and _air_direction.dot(normal) <= 0.0 \
				and is_instance_valid(_wall) and _wall.is_inside_tree() \
				and player.global_position.distance_to(_last_position) <= 0.25 \
				and gap > 0.0 and gap <= Ledge.CLEARANCE and _try_grip(player):
			return
	if not player.jumping or approach.is_zero_approx():
		return
	if not player.is_on_wall():
		_anticipate(player, approach.normalized())
		return
	for i in player.get_slide_collision_count():
		var hit: KinematicCollision3D = player.get_slide_collision(i)
		var body := hit.get_collider()
		if not body is StaticBody3D or not body.is_in_group(&"climbable"):
			continue
		var face := hit.get_normal()
		var rim: bool = face.y > 0.05 and face.y < 0.65 and player.velocity.y < 0.0
		if absf(face.y) > 0.05 and not rim:
			continue
		# A boot grazing the rim can remove the inward velocity before the
		# hands reach the wall. Keep a descending grip if still steering in.
		var direct := face.dot(approach.normalized()) <= -0.5
		if not direct and (player.velocity.y >= 0.0 or face.dot(_air_direction) > -0.5):
			continue
		_wall = body
		_contact = hit.get_position()
		normal = face.slide(Vector3.UP).normalized()
		if _try_grip(player):
			return
		if direct and not rim and not _wall_used:
			var rise: float = player.velocity.y
			_wall_used = true
			_kick_queued = _tap_left > 0.0 and _air_direction.dot(normal) >= 0.52
			pose.wood = body.get_meta(&"footstep_surface", &"stone") == &"wood"
			_begin(player, Motion.BRACE)
			player.velocity.y = maxf(rise, 0.0)
		return


func _edge_at_feet(player, direction: Vector3) -> Ledge:
	var edge := Ledge.new()
	# Moving toward a rim selects it. At rest prefer the camera's forward
	# direction, then the edge behind the Rogue just after a pull-up.
	if not direction.is_zero_approx():
		return edge if edge.lower_from(player, direction.normalized()) else null
	for axis in [Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT]:
		if edge.lower_from(player, player.orbit.basis * axis):
			return edge
	return null


func _check_roof(player, delta: float, movement: Vector3, down: bool) -> void:
	# Probe occasionally while standing on a roof and always check again
	# on the actual key press. Ordinary movement never requires a raycast.
	_hint_wait -= delta
	if not down and _hint_wait > 0.0:
		return
	_hint_wait = 0.17
	near_edge = false
	for i in player.get_slide_collision_count():
		var hit: KinematicCollision3D = player.get_slide_collision(i)
		var floor_body := hit.get_collider()
		if hit.get_normal().y > 0.98 and floor_body is StaticBody3D and floor_body.is_in_group(&"climbable"):
			var edge := _edge_at_feet(player, movement)
			near_edge = edge != null
			if down and edge:
				_grab(player, edge, Motion.LOWER)
			return


func _let_go(player) -> void:
	var slipping := pose.move == Motion.BRACE
	_begin(player, Motion.DROP)
	# If the boot slipped, the arms were already at chest height.
	if slipping:
		pose.phase = 0.39
	ledge = null
	_wall = null
	_pull_queued = false
	_wall_used = true
	player.velocity = normal * 1.28 + Vector3.DOWN * 0.56


func _brace(player, delta: float, movement: Vector3, jump: bool) -> void:
	# Allow the two keys to overlap a few ticks apart, in either order.
	# Releasing Space or running out of wall time still cancels the tap.
	if jump:
		_tap_left = CHORD_TIME
	elif _tap_left > 0.0:
		_tap_left = maxf(0.0, _tap_left - delta) if Input.is_action_pressed("jump") else 0.0
	if _tap_left > 0.0 and movement.dot(normal) >= 0.52:
		_kick_queued = true
	# Always give the boot a few frames to plant. Accept a fresh away press
	# on the exact collision frame too, even if the key is released at once.
	if _kick_queued and pose.phase * Motion.WINDOW >= 0.05:
		_kick_queued = false
		_begin(player, Motion.KICK)
		# Preserve the launch vector if the key is released in midair.
		player.velocity = normal * KICK_OUT + Vector3.UP * KICK_UP
		return
	# A close jump may touch the wall before its lip is within reach.
	# Let the Rogue finish rising, then slide a little as the boot slips.
	player.velocity.y = maxf(-0.65, player.velocity.y + player.get_gravity().y * delta)
	player.move_and_slide()
	if player.is_on_floor():
		reset()
		return
	if _try_grip(player):
		return
	pose.phase = minf(1.0, pose.phase + delta / Motion.WINDOW)
	if pose.phase >= 0.99999:
		_let_go(player)


func _flight(player, delta: float, movement: Vector3) -> void:
	var kicking := pose.move == Motion.KICK
	pose.phase = minf(1.0, pose.phase + delta / (0.78 if kicking else 0.51))
	player.velocity += player.get_gravity() * delta
	if not kicking:
		var drift := Vector3.ZERO
		if pose.phase > 0.7:
			# Steer a long descent without catching the same ledge again.
			drift = movement - normal * minf(movement.dot(normal), 0.0)
		player.velocity = player.velocity.move_toward(Vector3.UP * player.velocity.y + drift * 2.45, 7.0 * delta)
	var launch: Vector3 = player.velocity.slide(Vector3.UP)
	player.move_and_slide()
	if player.is_on_floor():
		reset()
	elif kicking:
		if player.is_on_wall():
			contact(player, launch)
		if pose.move == Motion.KICK and (pose.phase >= 1.0 or player.is_on_wall()):
			# Resume ordinary air control, keeping the kick spent until landing.
			pose.start(Motion.FREE)


func _hang(player, delta: float, axis: Vector2) -> void:
	pose.phase = fmod(pose.phase + delta / 2.64, 1.0)
	if _pull_queued:
		_pull_queued = false
		_begin(player, Motion.PULL)
	elif not _release_side and absf(axis.x) > 0.5:
		var step := Ledge.new()
		var side := signi(roundi(axis.x))
		if step.beside(player, ledge, side):
			_grab(player, step, Motion.LEFT if side < 0 else Motion.RIGHT)


func _advance(delta: float, duration: float) -> void:
	pose.phase = minf(1.0, pose.phase + delta / duration)


func _path() -> Vector3:
	# Sweep vertically clear of the rim before stepping onto it. Reverse
	# the same path to lower down, turning to face the wall on the roof.
	if pose.move == Motion.LOWER and pose.phase < Motion.TURN:
		return _start.lerp(ledge.stand, smoothstep(0.0, Motion.TURN, pose.phase))
	var t := pose.ascent
	if t < Motion.OVER:
		return ledge.hang.lerp(ledge.corner, smoothstep(0.0, Motion.OVER, t))
	return ledge.corner.lerp(ledge.stand, smoothstep(Motion.OVER, 0.94, t))


func _attached(player, delta: float, axis: Vector2, jump: bool, down: bool) -> void:
	if absf(axis.x) <= 0.5:
		_release_side = false
	if down and pose.move in [Motion.CATCH, Motion.HANG, Motion.LEFT, Motion.RIGHT]:
		_let_go(player)
		return
	if jump and pose.move != Motion.PULL:
		_pull_queued = true
	var next: Vector3
	match pose.move:
		Motion.HANG:
			_hang(player, delta, axis)
			return
		Motion.CATCH:
			_advance(delta, Motion.CATCH_TIME)
			next = _start.lerp(ledge.hang, smoothstep(0.0, 1.0, pose.phase))
		Motion.LEFT, Motion.RIGHT:
			_advance(delta, Motion.STEP_TIME)
			next = _start.lerp(ledge.hang, smoothstep(0.0, 1.0, pose.phase))
		Motion.PULL, Motion.LOWER:
			_advance(delta, Motion.PULL_TIME if pose.move == Motion.PULL else Motion.LOWER_TIME)
			next = _path()
	# The path was clear when the grip started. Still sweep every step
	# in case another body has since moved into it.
	if player.is_on_floor():
		# A swept move alone leaves CharacterBody3D's last floor flag set.
		# Take the first small upward step off the roof through the slide API.
		player.velocity = (next - player.global_position) / delta
		player.move_and_slide()
		player.velocity = Vector3.ZERO
	else:
		player.move_and_collide(next - player.global_position)
	if player.global_position.distance_to(next) > 0.008:
		_let_go(player)
		return
	_measure(player)
	if pose.phase < 1.0:
		return
	if pose.move == Motion.PULL:
		player.velocity = Vector3.DOWN * (0.05 / delta)
		player.move_and_slide()
		reset()
	else:
		_begin(player, Motion.HANG)


func _face_wall(player) -> void:
	var aim := atan2(normal.x, normal.z)
	match pose.move:
		Motion.KICK:
			aim += PI * smoothstep(0.0, 0.52, pose.phase)
		Motion.BRACE, Motion.CATCH:
			aim = lerp_angle(_facing, aim, smoothstep(0.0, 0.55, pose.phase))
		Motion.LOWER:
			aim = lerp_angle(_facing, aim, smoothstep(0.0, Motion.TURN, pose.phase))
	player.model.rotation.y = aim


func advance(player, delta: float, axis: Vector2, enabled: bool) -> bool:
	var down := enabled and Input.is_action_just_pressed("climb_down")
	var jump := enabled and Input.is_action_just_pressed("jump")
	if not enabled:
		axis = Vector2.ZERO
		_tap_left = 0.0
		_kick_queued = false
		_pull_queued = false
	var movement: Vector3 = player.orbit.basis * Vector3(axis.x, 0, axis.y)
	if not active:
		pose.phase = 0.0
		# Only the collision frame can supply a jump from free flight.
		_tap_left = CHORD_TIME if jump and player.jumping and not player.is_on_floor() else 0.0
		_air_direction = movement
		approaching = false
		if player.is_on_floor():
			_wall_used = false
			_skimming = false
			if enabled and not player.dodge.active and not player.is_blocking and player.attack.progress >= 1.0:
				_check_roof(player, delta, movement, down)
			else:
				near_edge = false
		else:
			near_edge = false
		return active
	if player.global_position.distance_to(_last_position) > 0.25 or player.health <= 0 or player.hands_busy:
		reset()
		return false
	if pose.move in [Motion.KICK, Motion.DROP]:
		_flight(player, delta, movement)
	elif not is_instance_valid(_wall) or not _wall.is_inside_tree() or (ledge and not ledge.available(player)):
		_let_go(player)
	elif pose.move == Motion.BRACE:
		_brace(player, delta, movement, jump)
	else:
		_attached(player, delta, axis, jump, down)
	if active:
		_face_wall(player)
	_last_position = player.global_position
	return true


# A marked farm rail is the only take-off point. Sweep the full capsule
# up, across and down before lifting either foot. Never disable collision.
func _rail(player: CharacterBody3D, direction: Vector3) -> bool:
	var start := player.global_position
	var ray := start + Vector3.UP * 0.74
	var world := player.get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(ray, ray + direction * 1.0,
			player.collision_mask, [player.get_rid()])
	var hit := world.intersect_ray(query)
	if hit.is_empty() or not hit.collider.is_in_group(&"vaultable"):
		return false
	normal = hit.normal
	if absf(normal.y) > 0.02 or normal.dot(direction) > -0.61:
		return false
	var fence: StaticBody3D = hit.collider
	var gap := (start - fence.global_position).dot(normal)
	var local := fence.to_local(start)
	var shape: BoxShape3D = fence.get_child(0).shape
	if absf(local.x) > shape.size.x * 0.5 - 0.19 or gap < 0.37:
		return false
	_contact = start - normal * gap
	_contact.y = fence.global_position.y + 0.435 # Upper face of the wooden rail.
	var rise := _contact.y - start.y
	if rise < 0.67 or rise > 1.14:
		return false
	_vault_top = start + Vector3.UP * (rise + 0.28)
	_vault_exit = _vault_top - normal * (gap + 0.86)
	var at := player.global_transform
	if player.test_move(at, _vault_top - start):
		return false
	at.origin = _vault_top
	if player.test_move(at, _vault_exit - _vault_top):
		return false
	at.origin = _vault_exit
	if not player.test_move(at, Vector3.DOWN * 1.75, _probe) or _probe.get_normal().y < 0.89:
		return false
	_land = _vault_exit + _probe.get_travel()
	if absf(_land.y - start.y) > 0.26:
		return false
	_wall = fence
	return true


func vault(player, delta: float, axis: Vector2, enabled: bool) -> bool:
	if not active:
		if not enabled or not Input.is_action_just_pressed("jump") or not player.is_on_floor() \
				or player.dodge.active or player.is_blocking or player.attack.progress < 1.0:
			return false
		var forward: Vector3 = player.orbit.basis * Vector3(axis.x, 0, axis.y)
		if not _rail(player, -player.orbit.basis.z if axis.is_zero_approx() else forward.normalized()):
			return false
		_begin(player, Motion.VAULT)
		pose.wood = true
		pose.open_below = false
	if not is_instance_valid(_wall) or not _wall.is_inside_tree() or player.health <= 0 \
			or player.global_position.distance_to(_last_position) > 0.25:
		reset()
		return false
	_advance(delta, 0.86)
	var t := pose.phase
	var point := _start.lerp(_vault_top, smoothstep(0.10, 0.36, t))
	point = point.lerp(_vault_exit, smoothstep(0.36, 0.68, t))
	point = point.lerp(_land, smoothstep(0.68, 0.93, t))
	player.model.rotation.y = lerp_angle(_facing, atan2(normal.x, normal.z), smoothstep(0.0, 0.24, t))
	var contact: KinematicCollision3D = player.move_and_collide(point - player.global_position)
	_last_position = player.global_position
	if contact and contact.get_normal().y < 0.89:
		# A dynamic obstacle appeared after takeoff. Release gravity here.
		reset()
		return false
	pose.height = _contact.y - _last_position.y
	pose.distance = (_last_position - _contact).dot(normal)
	if t >= 1.0:
		player.velocity = Vector3.DOWN * (0.05 / delta)
		player.move_and_slide()
		reset()
	return true
