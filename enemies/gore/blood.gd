extends Node3D
## Cosmetic traces never participate in melee, targeting or pickup queries.
## Arenas use layer 2. North Road has sloped, streamed terrain on layer 1.

const Splatter := preload("res://enemies/gore/splatter.gd")
const FLOOR := 2
const POOL_LIMIT := 32
const POOLS := &"bleed_pools"
const JET_BURSTS := 18
const JET_DURATION := 0.3
const WET := Color("8c0814")
const DARK := Color("590610")
var _spray: Splatter
var _neck: Node3D
var _direction: Vector3
var _elapsed := 0.0
var _pulse := 0
var _source: RigidBody3D
var _cut: Vector3
var _last: Transform3D
var _quiet := 0.0
var _drip := 0.0
var _droplets: Array[Dictionary] = []
var _pending := Vector3.INF
var _pool: Node3D
var _growth := 0.0
var _volume := 1.0
var _rng := RandomNumberGenerator.new()
var _drop_mesh := SphereMesh.new()


func _ready() -> void:
	top_level = true
	get_tree().create_timer(20.0, false).timeout.connect(queue_free)
	global_transform = Transform3D.IDENTITY
	_drop_mesh.radius = 1.0
	_drop_mesh.height = 2.0
	_drop_mesh.radial_segments = 8
	_drop_mesh.rings = 4
	_drop_mesh.material = wet_material(WET)
	get_node("/root/Preferences").applied.connect(_settings)


func _settings() -> void:
	if not get_node("/root/Preferences").values.gore:
		queue_free()


static func wet_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.16
	material.metallic_specular = 0.83
	return material


static func spray(parent: Node, point: Vector3, direction: Vector3, speed: float) -> void:
	var fx = new()
	fx.name = "BloodSpray"
	parent.add_child(fx)
	for i in 18:
		var scatter := Vector3(fx._rng.randf_range(-1, 1), fx._rng.randf_range(-0.4, 1.1),
				fx._rng.randf_range(-1, 1))
		var velocity: Vector3 = direction * clampf(speed * 0.23, 1.5, 4.7) * fx._rng.randf_range(0.3, 1.1)
		fx._drop(point, velocity + scatter * 0.83, fx._rng.randf_range(0.009, 0.024))


static func jet(parent: Node, neck: Node3D, point: Vector3, direction: Vector3) -> void:
	var fx = new()
	fx.name = "JugularSpray"
	parent.add_child(fx)
	fx._spray = Splatter.new(point)
	fx._neck = neck
	fx._cut = neck.to_local(point)
	fx._direction = direction
	# Replicas emit the same fan. A player can still move out of its path.
	fx._rng.seed = hash(point.snapped(Vector3.ONE * 0.1))
	fx._emit_pulse()


func _emit_pulse() -> void:
	var point := _neck.to_global(_cut)
	var side := _direction.cross(Vector3.UP)
	var pressure := 1.0 - 0.52 * _pulse / JET_BURSTS
	for i in 4:
		var speed := _rng.randf_range(4.5, 6.3) * pressure
		var velocity := _direction * speed + side * _rng.randf_range(-1.35, 1.35)
		velocity.y = _rng.randf_range(-0.15, 2.05)
		_drop(point, velocity, _rng.randf_range(0.005, 0.014))
	_pulse += 1


static func ooze(parent: Node, source: RigidBody3D, cut: Vector3) -> void:
	var fx = new()
	fx.name = "BloodTrail"
	parent.add_child(fx)
	fx._source = source
	fx._cut = source.to_local(cut)
	fx._last = source.global_transform
	fx._drip = 0.01


# Tick messages may arrive outside the physics step. Snapshot the wound's
# location here and project it onto the terrain on the next physics frame.
static func bleed(actor: CharacterBody3D) -> void:
	if not actor.get_node("/root/Preferences").values.gore:
		return
	var pools := actor.get_tree().get_nodes_in_group(POOLS)
	var point := actor.global_position
	for pool in pools:
		if pool._pending.distance_squared_to(point) < 0.075:
			return
		if pool._pool and pool._pool.global_position.distance_squared_to(point) < 0.075:
			pool._volume = minf(1.5, pool._volume + 0.09)
			pool.set_physics_process(true)
			return
	if pools.size() >= POOL_LIMIT:
		# Several bleed ticks can arrive before deferred deletion runs.
		# Retire the entry now so the next tick evicts a different pool.
		var oldest: Node = pools.front()
		oldest.remove_from_group(POOLS)
		oldest.queue_free()
	var fx = new()
	fx.name = "BleedPool"
	fx._pending = point
	actor.get_parent().add_child(fx, true)
	fx.add_to_group(POOLS)


func _drop(point: Vector3, velocity: Vector3, radius: float) -> void:
	var drop := MeshInstance3D.new()
	drop.mesh = _drop_mesh
	drop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(drop)
	drop.position = point
	drop.scale = Vector3.ONE * radius
	_droplets.append({"node": drop, "velocity": velocity, "radius": radius})


func _spot(parent: Node3D, p: Vector3, radius: float, color: Color) -> void:
	var spot := MeshInstance3D.new()
	spot.mesh = _drop_mesh
	spot.material_override = wet_material(color)
	spot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(spot)
	spot.position = p
	spot.rotation.y = _rng.randf_range(0, TAU)
	spot.scale = Vector3(radius, 0.0035, radius * _rng.randf_range(0.58, 0.94))


func _floor(point: Vector3, mask := FLOOR) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 0.35,
			point - Vector3.UP * 2.5, mask)
	var space := get_world_3d().direct_space_state
	var skip: Array[RID] = []
	for attempt in 8:
		var hit := space.intersect_ray(query)
		if hit.is_empty() or hit.collider is StaticBody3D:
			return hit
		skip.append(hit.rid)
		query.exclude = skip
	return {}


func _spread(point: Vector3) -> void:
	_drip = 0.0
	var hit := _floor(point, FLOOR | 1)
	if hit.is_empty() or hit.normal.y < 0.5:
		return
	_pool = Node3D.new()
	_pool.name = "Puddle"
	add_child(_pool)
	_pool.position = hit.position + hit.normal * 0.003
	_pool.basis = Basis(Quaternion(Vector3.UP, hit.normal))
	_spot(_pool, Vector3.ZERO, 0.19, DARK)
	for i in 7:
		var offset := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 7.0) * _rng.randf_range(0.08, 0.16)
		_spot(_pool, offset, _rng.randf_range(0.05, 0.105), DARK)
	_pool.scale = Vector3(0.03, 1, 0.03)


func _physics_process(delta: float) -> void:
	if _pending.is_finite():
		_spread(_pending)
		_pending = Vector3.INF
		if not _pool:
			queue_free()
			return
	if _spray:
		_elapsed += delta
		while _pulse < JET_BURSTS and _elapsed >= JET_DURATION * _pulse / JET_BURSTS and is_instance_valid(_neck):
			_emit_pulse()
		_spray.update(get_tree())
	if _drip > 0:
		if not is_instance_valid(_source):
			# The imp freezes its final pose and retires its physics bodies.
			_spread(_last * _cut)
		else:
			var now := _source.global_transform
			var point := now * _cut
			if _last.origin.distance_to(now.origin) > 0.012 or _last.basis.x.distance_to(now.basis.x) > 0.09:
				_quiet = 0.0
				_last = now
			else:
				_quiet += delta
			_drip -= delta
			if _drip <= 0.0:
				_drop(point, Vector3.DOWN * 0.35, 0.014)
				_drip = 0.14
			if _source.sleeping or (_quiet > 0.36 and _source.linear_velocity.length() < 0.08):
				_spread(point)
	if _pool and _growth < _volume:
		_growth = minf(_volume, _growth + delta * 0.74)
		var size := maxf(0.03, _growth)
		_pool.scale = Vector3(size, 1, size)
	for i in range(_droplets.size() - 1, -1, -1):
		var data := _droplets[i]
		var drop: MeshInstance3D = data.node
		var v: Vector3 = data.velocity + Vector3.DOWN * 12.0 * delta
		data.velocity = v
		var next := drop.position + v * delta
		if _spray and _spray.intercept(drop.position, next):
			drop.queue_free()
			_droplets.remove_at(i)
			continue
		drop.position = next
		var r: float = data.radius
		var axis := Vector3.RIGHT if absf(v.normalized().y) > 0.98 else Vector3.UP
		drop.basis = Basis.looking_at(v.normalized(), axis).scaled_local(Vector3(r, r, r * (1.0 + v.length())))
		if drop.position.y <= 0.008:
			var hit := _floor(drop.position)
			if not hit.is_empty():
				_spot(self, hit.position, r * 2.2, WET if i % 3 else DARK)
			drop.queue_free()
			_droplets.remove_at(i)
	if _drip == 0.0 and _droplets.is_empty() and (not _pool or _growth >= _volume):
		set_physics_process(false)
