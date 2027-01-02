extends MeshInstance3D
## The nocked quarrel becomes the projectile. Its tip travels in a straight
## line and sweeps the entire distance each tick, including the first muzzle gap.

signal strike(result: String)

const Ribbon := preload("res://enemies/warband/ribbon.gd")
const Gear := preload("res://inventory/gear.gd")
const METAL := preload("res://assets/audio/combat/hit_armor_2.ogg")
const FLESH := preload("res://assets/audio/combat/hit_flesh.ogg")
const SPEED := 12.5
const SHAFT := Color("bd783d")
const IRON := Color("e8dac0")
const VANES := Color("e34524")

static var _mesh: ArrayMesh
var _target: CharacterBody3D
var _visual_only := false
var _damage: int
var _direction: Vector3
var _previous: Vector3
var _remaining: float
var _ray: PhysicsRayQueryParameters3D
var _trail: Ribbon


func _init() -> void:
	name = "Quarrel"
	if not _mesh:
		_mesh = _make_mesh()
	mesh = _mesh


func _ready() -> void:
	set_physics_process(false)


func launch(shooter: CharacterBody3D, muzzle: Vector3, aim: Vector3, origin_height := 0.88, visual_only := false) -> void:
	_visual_only = visual_only
	_target = shooter.target
	_damage = shooter.damage
	_remaining = shooter.reach
	_previous = shooter.global_position + Vector3.UP * origin_height
	_direction = muzzle.direction_to(aim)
	# If the player crowds the stock, trace forward from the body instead
	# of letting the muzzle start inside or beyond their collision capsule.
	if not _visual_only and (aim - muzzle).dot(-shooter.global_basis.z) <= 0.01:
		_direction = -shooter.global_basis.z
	_ray = PhysicsRayQueryParameters3D.create(_previous, muzzle, shooter.collision_mask, [shooter.get_rid()])
	_ray.hit_from_inside = true
	# Outlive the shooter, but leave with its arena or journey. A co-op
	# lobby stays the current scene even when the party leaves the road.
	reparent(shooter.get_parent())
	add_to_group("flying_bolts")
	var right := _direction.cross(Vector3.UP).normalized()
	global_transform = Transform3D(Basis(right, _direction, right.cross(_direction)), muzzle)
	_trail = Ribbon.new(Color(1.0, 0.54, 0.17, 0.82))
	add_child(_trail)
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	if not _visual_only and (not is_instance_valid(_target) or _target.health <= 0):
		queue_free()
		return
	var step := minf(SPEED * delta, _remaining)
	_remaining -= step
	_ray.from = _previous
	_ray.to = global_position + _direction * step
	var hit := get_world_3d().direct_space_state.intersect_ray(_ray)
	global_position = hit.position if hit else _ray.to
	_previous = global_position
	_trail.trace(global_position - global_basis.z * 0.026, global_position + global_basis.z * 0.026)
	if hit or _remaining <= 0.0:
		_finish(hit.get("collider"))


func _finish(collider: Object) -> void:
	set_physics_process(false)
	remove_from_group("flying_bolts")
	_trail.fade()
	var outcome := "Miss"
	var linger := 0.55 if collider is StaticBody3D else 0.14
	if not _visual_only and collider == _target:
		if _target.dodge.evading:
			outcome = "Dodged"
		else:
			# Check the shield before the hit can break it.
			var armored: bool = (_target.is_blocking and not _target.drawn_shield.is_empty()) \
					or Gear.armor_rating(_target.model.human.equipment) > 0
			var before: int = _target.health
			_target.take_damage(_damage)
			var lost: int = before - _target.health
			outcome = "Blocked" if lost == 0 else "-%d HP" % lost
			linger = _impact(armored)
	# A shot can outlive its shooter. The arena also listens directly.
	strike.emit(outcome)
	if not collider or collider is CharacterBody3D:
		layers = 0
	get_tree().create_timer(linger, false).timeout.connect(queue_free)


func _impact(armored: bool) -> float:
	var sound := AudioStreamPlayer3D.new()
	sound.bus = &"SFX"
	sound.stream = METAL if armored else FLESH
	sound.unit_size = 5.0
	sound.volume_db = -6.0
	add_child(sound)
	sound.play()
	if armored:
		var sparks := preload("res://enemies/impact.tscn").instantiate()
		add_child(sparks)
		sparks.restart()
	return sound.stream.get_length() + 0.08


# A single shared surface, +Y along the shaft, origin at the iron point.
static func _make_mesh() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := [Vector2(-0.435, 0.011), Vector2(-0.084, 0.011), Vector2(-0.067, 0.027),
			Vector2(-0.041, 0.023), Vector2(0, 0)]
	for i in 6:
		var a := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 6.0)
		var b := Vector3.RIGHT.rotated(Vector3.UP, (i + 1) * TAU / 6.0)
		for j in rings.size() - 1:
			var p: Vector2 = rings[j]
			var q: Vector2 = rings[j + 1]
			var v := [Vector3.UP * p.x + a * p.y, Vector3.UP * p.x + b * p.y,
					Vector3.UP * q.x + b * q.y, Vector3.UP * q.x + a * q.y]
			surface.set_color(SHAFT if j == 0 else IRON)
			for k in [0, 1, 2, 0, 2, 3]:
				surface.add_vertex(v[k])
		if i % 2 == 0:
			surface.set_color(VANES)
			for point in [Vector3.DOWN * 0.308, Vector3.DOWN * 0.431, Vector3.DOWN * 0.425 + a * 0.037]:
				surface.add_vertex(point)
	surface.generate_normals()
	var finish := StandardMaterial3D.new()
	finish.vertex_color_use_as_albedo = true
	finish.cull_mode = BaseMaterial3D.CULL_DISABLED
	surface.set_material(finish)
	return surface.commit()
