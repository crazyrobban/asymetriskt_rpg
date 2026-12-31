extends Camera3D
## Show the same rig and the same attack clock as the encounter, without
## a target, a hit check or a projectile. Keep inspection out of Tab cycling.

signal speed_changed

const Enemy := preload("res://enemies/road/road_enemy.gd")
const Roster := preload("res://levels/road_practice/roster.gd")

enum Pose { IDLE, RUN, ATTACK, ALTERNATE, HIT, FALL }
const CLIPS := [&"Idle", &"Run", &"Attack", &"Alternate", &"Hit", &"Fall"]
# Screen limits relative to the centre, in units of viewport height.
# Leave room for the guide on the left and the rotation hint below.
const LEFT := -0.183
const RIGHT := 0.838
const BOTTOM := -0.383
const TOP := 0.455

var slow := false
var actor: Enemy
var pose := Pose.IDLE
var framing: Vector3
var detail: Vector3
var _time := 0.0
var _zoom := 0.0
var _close := 0.0
var _angle := 0.0
var _rise := 0.0
var _page: Dictionary
var _shot := Vector3.ZERO
var _drop := 0.0


func _ready() -> void:
	# Leave alpha-to-coverage grass and fine gravel out of the out-of-focus
	# background. They render normally in the encounter.
	cull_mask &= ~preload("res://levels/world/river_reflection.gd").DETAIL_MASK


func present(index: int) -> void:
	if actor:
		actor.free()
	_page = Roster.FOES[index]
	actor = _page.scene.instantiate()
	framing = _page.frame
	detail = _page.detail
	actor.position = Vector3(0, 0, -2.0)
	actor.collision_layer = 0
	actor.collision_mask = 0
	get_parent().add_child(actor)
	actor.remove_from_group("enemies")
	actor.motion.rig.get_node("Skin").set_layer_mask_value(12, true)
	actor.set_physics_process(false)
	actor.choose_strike(pose == Pose.ALTERNATE)
	_angle = framing.z
	_drop = 0.0
	_rise = 0.0
	_shot = Vector3.ZERO
	_time = 0.0
	actor.rotation.y = PI - _angle
	actor.reset_physics_interpolation()
	make_current()
	_frame(0.0)


func turn(by: Vector2) -> void:
	_angle += by.x * 0.009
	_rise = clampf(_rise + by.y * 0.006, -0.17, 0.81)


func zoom(by: float) -> void:
	_zoom = clampf(_zoom + by * 0.2, 0.0, 1.0)


func play(which: Pose) -> void:
	pose = which
	_time = 0.0
	if actor:
		actor.choose_strike(pose == Pose.ALTERNATE)
		actor.motion.settle()
		actor.motion.idle(0.0)


func dismiss() -> void:
	if actor:
		actor.free()
		actor = null
	hide()


func _physics_process(delta: float) -> void:
	if not actor:
		return
	actor.rotation.y = PI - _angle
	var motion := actor.motion
	# Slow only the preview clock. Camera input stays responsive, and
	# neither duels nor the rest of the game inherit a time scale.
	var held := Input.is_action_pressed("sprint")
	if slow != held:
		slow = held
		speed_changed.emit()
	var step := delta * (0.25 if slow else 1.0)
	motion.expression(step)
	match pose:
		Pose.IDLE:
			motion.idle(step)
		Pose.RUN:
			actor.stride(step, 1.0)
		Pose.ATTACK, Pose.ALTERNATE:
			_time = fmod(_time + step, motion.swing_length + 0.68)
			if _time >= motion.swing_length:
				motion.idle(step)
			else:
				actor.swing(_time)
		Pose.HIT:
			motion.idle(step)
			if _time == 0.0:
				actor.recoil()
			_time += step
			if _time >= 1.56:
				_time = 0.0
		Pose.FALL:
			# Show the same landing and get-up sequence as a Sweep, without
			# creating a damage window or changing the character collision.
			_time = fmod(_time + step, 2.71)
			var progress := minf(1.0, _time / 0.52) * (1.0 - smoothstep(1.58, 2.03, _time))
			if _time < 2.03:
				actor.fall_pose(progress * motion.fall_length)
			else:
				motion.idle(step)
	_frame(delta)


func _frame(delta: float) -> void:
	# A fixed camera at combat distance avoids chasing head bob during
	# movement. On close inspection ease the lens toward the skull.
	var blend := 1.0 - exp(-10.0 * delta)
	_close = lerpf(_close, _zoom, blend)
	var span := Vector2(1, 0)
	if pose == Pose.ATTACK:
		span = _page.get("attack", Vector2(1.14, 0.072))
	elif pose == Pose.ALTERNATE:
		span = _page.get("alternate", Vector2(1.14, 0.072))
	elif pose == Pose.HIT and _page.has("tail"):
		span.x = 1.08
	var low := smoothstep(0.1, 0.5, _time) * (1.0 - smoothstep(1.53, 2.0, _time)) if pose == Pose.FALL else 0.0
	_drop = lerpf(_drop, low, blend)
	var rig := actor.motion.rig
	var head := rig.to_global(rig.get_bone_global_pose(rig.find_bone(&"Head")).origin)
	var centre := actor.position + Vector3.UP * (framing.y + span.y)
	centre.y = lerpf(centre.y, actor.body_radius + 0.05, _drop)
	var focus := head + actor.basis * Vector3(0, detail.y, -detail.z)
	var at := centre.lerp(focus, _close)
	var pitch := 0.108 + _rise + 0.32 * _drop
	var lens := 2.0 * tan(deg_to_rad(fov * 0.5))
	var fit := _fit(centre - actor.position, pitch, lens, framing.x * span.x)
	_shot = _shot.lerp(fit, blend) if delta else fit
	var extent := lerpf(_shot.x, detail.x, _close)
	look_at_from_position(at + Vector3.BACK.rotated(Vector3.LEFT, pitch) * (extent / lens), at)
	h_offset = lerpf(_shot.y, -0.355 * detail.x, _close)
	v_offset = lerpf(_shot.z, 0.0, _close)
	$Focus.material_override.set_shader_parameter("far_edge", position.distance_to(at) + extent * 0.56)


func _fit(centre: Vector3, pitch: float, lens: float, minimum: float) -> Vector3:
	# Solve the four edges of the camera frustum using the outside points
	# of the entire action, baked in tools/road_enemies/silhouette.py.
	# At depth z the visible height is extent - lens * z.
	var outline: PackedVector3Array = _page.outline.get_meta(CLIPS[pose])
	var view := Basis(Vector3.RIGHT, pitch)
	var left := INF
	var right := -INF
	var bottom := INF
	var top := -INF
	for point in outline:
		var p := view * (actor.basis * point - centre)
		var depth := lens * p.z
		left = minf(left, p.x + LEFT * depth)
		right = maxf(right, p.x + RIGHT * depth)
		bottom = minf(bottom, p.y + BOTTOM * depth)
		top = maxf(top, p.y + TOP * depth)
	var width := (right - left) / (RIGHT - LEFT)
	var height := (top - bottom) / (TOP - BOTTOM)
	var size := maxf(minimum, maxf(width, height) + 0.04)
	var bias: float = _page.get("tail", 0.0) * sin(_angle)
	var x := clampf(-0.355 * size + bias, right - RIGHT * size, left - LEFT * size)
	var y := clampf(0.0, top - TOP * size, bottom - BOTTOM * size)
	return Vector3(size, x, y)
