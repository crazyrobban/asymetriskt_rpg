extends Node3D
## A permanent job or route with a short-lived visual model. The scheduled
## position exists independently of cameras, draw distance and frame rate.

const Resident := preload("res://levels/world/north_road/havens/resident.gd")
const Rounds := preload("res://levels/world/north_road/havens/rounds.gd")
const Procession := preload("res://levels/world/north_road/havens/procession.gd")

const STEP := 0.84
# Start building the low-detail rig outside the visible fade in crowd.gdshader.
const APPROACH := 108.0
const RELEASE := 121.0

var job: StringName
var seed_value: int
var actor: Resident
var rounds: Rounds
var partner := false
var tending: Node3D
var phase: float
var footfalls := 0
var hardship: int
var _elapsed := 0.0
var _avoid := 0.0
var _last_lane := 0.0
var _side := 0
var _nearby := false
var _room := Vector2.ZERO


func _init(kind: StringName, dice: RandomNumberGenerator, tier: int) -> void:
	job = kind
	name = String(job).capitalize()
	seed_value = dice.randi()
	hardship = tier
	phase = dice.randf_range(0, 49.0)


func place(p: Vector3, yaw: float) -> void:
	position = p
	rotation.y = yaw


func follow(path: PackedVector2Array, pace: float, rest: float, offset: float) -> void:
	rounds = Rounds.new(path, pace, rest, offset)
	_walk(0.0, 0.0, Vector3.INF)


func dismiss() -> void:
	if actor:
		actor.queue_free()
		actor = null
	_elapsed = 0.0
	_avoid = 0.0
	_last_lane = 0.0
	_side = 0
	_nearby = false
	_room = Vector2.ZERO


func step(now: float, delta: float, visitor: Vector3, allow_spawn: bool,
		guests := PackedVector3Array()) -> bool:
	# Only the local camera determines detail. Travellers look at and make
	# room for the nearest member of the party, including remote players.
	# A returning district may have missed minutes of the shared clock.
	# Pick the nearest guest from today's route position, including the
	# common centre used by both bearers, before applying avoidance.
	var focus := position
	if rounds:
		rounds.locate(now)
		focus = rounds.center if rounds is Procession else Vector3(rounds.foot.x, 0, rounds.foot.y)
	var closest := visitor
	for guest in guests:
		if guest.distance_squared_to(focus) < closest.distance_squared_to(focus):
			closest = guest
	if rounds:
		_walk_from_route(delta, closest)
	var offset := closest - position
	var distance := visitor.distance_squared_to(rounds.center if rounds is Procession else position)
	if distance > RELEASE * RELEASE:
		dismiss()
		return false
	var created := false
	if not actor:
		if distance > APPROACH * APPROACH or (not allow_spawn and not rounds is Procession):
			return false
		actor = Resident.new(job, seed_value, hardship)
		add_child(actor)
		created = true
		reset_physics_interpolation()
	_elapsed += delta
	var interval := 0.0 if distance < 10.0*10.0 else (0.044 if distance < 23.0*23.0 else 0.089)
	if distance > 60.0 * 60.0:
		interval = 0.16
	# Don't reskin every passer-by on the same frame after a busy arrival.
	# Walking and avoidance still track the shared street clock every frame.
	var beat := now + phase
	if created or interval == 0.0 or floori(beat / interval) != floori((beat - delta) / interval) \
			or _elapsed > 1.5 * interval:
		actor.detail.update(distance)
		if tending:
			actor.care.patient = tending.actor
		var sidestep := clampf((_avoid-_last_lane)*STEP/maxf(_elapsed, 0.001), -2.35, 2.35)
		if rounds is Procession:
			sidestep += rounds.bend
		actor.work(now + phase, minf(_elapsed, 0.125), rounds.speed if rounds else 0.0,
				basis.inverse() * offset, partner, sidestep)
		_last_lane = _avoid
		_elapsed = 0.0
	return created


func _walk(now: float, delta: float, visitor: Vector3) -> void:
	rounds.locate(now)
	_walk_from_route(delta, visitor)


func _walk_from_route(delta: float, visitor: Vector3) -> void:
	place(Vector3(rounds.foot.x, 0, rounds.foot.y), rounds.bearing)
	if not visitor.is_finite():
		return
	if rounds is Procession:
		_avoid = rounds.make_room(visitor, _avoid, delta)
		position += basis.x * (STEP * _avoid)
		return
	var offset := basis.inverse() * (visitor - position)
	_nearby = offset.length_squared() < 5.0 * 5.0
	if not _nearby and _side == 0:
		_room = Vector2.ZERO
		return
	var desire := smoothstep(-4.45, -1.32, offset.z) * (1.0 - smoothstep(0.1, 1.24, offset.z))
	desire *= 1.0 - smoothstep(0.15, 0.96, absf(offset.x))
	if _side == 0 and desire > 0.0 and _room != Vector2.ZERO:
		# Pick a side once, preferring the open lane to a wall or a cart.
		_side = -1 if offset.x > 0.0 else 1
		if _room.x + 0.35 < _room.y and offset.x < 0.29:
			_side = 1
		elif _room.y + 0.35 < _room.x and offset.x > -0.29:
			_side = -1
	var target := lerpf(_avoid, desire * _side, 1.0 - exp(-8.1*delta))
	_avoid = move_toward(_avoid, target, 2.71 * delta)
	_avoid = clampf(_avoid, -_room.x, _room.y)
	if absf(_avoid) < 0.01 and desire == 0.0:
		_side = 0
		_avoid = 0.0
	position += basis.x * (STEP * _avoid)


func survey(space: PhysicsDirectSpaceState3D, query: PhysicsShapeQueryParameters3D) -> void:
	if not _nearby and _side == 0:
		return
	# Sweep from the original route, never from last frame's displacement.
	# Leave a small buffer for movement between physics and render frames.
	var p := Vector3(rounds.foot.x, 0.994, rounds.foot.y)
	query.transform = Transform3D(Basis.IDENTITY, get_parent().to_global(p))
	var shape := query.shape as CapsuleShape3D
	shape.radius = 0.51 if job in [&"water", &"limp"] else 0.421
	for i in 2:
		query.motion = global_basis.x * (STEP + 0.047) * (-1 if i == 0 else 1)
		var distance := space.cast_motion(query)[0] * (STEP + 0.047)
		_room[i] = clampf((distance - 0.047) / STEP, 0.0, 1.0)
