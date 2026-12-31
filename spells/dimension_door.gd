extends Node3D
## A Mage owns one pair. Door positions are world-space points at floor level.
## A replica only displays the pair and accepts local travelers.

const Aperture := preload("res://spells/aperture.gd")
const MIN_RANGE := 2.0
const MAX_RANGE := 20.0
const SEPARATION := 1.9
const DRAIN := 4.0
const RECOVERY := 5.0
const HEIGHT := 2.55
const HALF_HEIGHT := Vector3.UP * HEIGHT * 0.5
const CLEARANCE := 0.04

var entrance := Aperture.new()
var exit := Aperture.new()
var armed := false
var channeling := false
var linked := false
var distance := 5.0
var blocked := false
var _volume := PhysicsShapeQueryParameters3D.new()
var _spent := 0.0
var _recovered := 0.0
var _rest := 0.0
var _press := false
var _last := Vector3.INF


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	name = "DimensionDoor"
	add_child(entrance)
	add_child(exit)
	exit.phase_shift(7.43)
	entrance.hide()
	exit.hide()
	var shape := CylinderShape3D.new()
	shape.radius = 0.81
	shape.height = HEIGHT
	_volume.shape = shape
	_volume.collision_mask = 1
	if get_parent() is CharacterBody3D:
		# Match the caster, including arena rails that the camera can pass through.
		_volume.collision_mask = get_parent().collision_mask
		_volume.exclude = [get_parent().get_rid()]


func can_prepare(player: CharacterBody3D) -> bool:
	return player.health > 0 and player.mana > 0 and not player.dodge.active and player.attack.progress >= 1.0


func prepare(player: CharacterBody3D) -> void:
	if not can_prepare(player):
		return
	player.target_lock.clear()
	player.dodge.clear_taps()
	armed = true


func handle(event: InputEvent, player: CharacterBody3D) -> bool:
	if event.is_action_pressed("dimension_door"):
		if armed:
			cancel()
		else:
			prepare(player)
		return true
	if not armed:
		return false
	if event.is_action_pressed("attack"):
		_press = true
		return true
	if event.is_action_released("attack"):
		if channeling or _press:
			cancel()
		return true
	if event is InputEventMouseButton and event.pressed:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var step := 0.75 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -0.75
			distance = clampf(distance + step * event.factor, MIN_RANGE, MAX_RANGE)
			return true
		if event.button_index == MOUSE_BUTTON_RIGHT:
			cancel()
			return true
	return false


func cancel() -> void:
	armed = false
	_press = false
	_last = Vector3.INF
	blocked = false
	channeling = false
	linked = false
	entrance.hide()
	exit.hide()
	if is_in_group("dimension_doors"):
		remove_from_group("dimension_doors")


func _clear(point: Vector3) -> bool:
	_volume.transform = Transform3D(Basis.IDENTITY, point + HALF_HEIGHT)
	_volume.motion = Vector3.ZERO
	return get_world_3d().direct_space_state.intersect_shape(_volume, 1).is_empty()


func _sweep(start: Vector3, end: Vector3) -> Vector3:
	# A cylinder encloses the arch at every yaw. Check its full path, even
	# when the mouse skips across a thin obstacle in a single frame.
	var motion := end - start
	if motion.is_zero_approx():
		return start
	_volume.transform = Transform3D(Basis.IDENTITY, start + HALF_HEIGHT)
	_volume.motion = motion
	var safe := get_world_3d().direct_space_state.cast_motion(_volume)[0]
	if safe < 1.0:
		blocked = true
		return start + motion.normalized() * maxf(0.0, safe * motion.length() - CLEARANCE)
	return end


func _aim(player: CharacterBody3D) -> Vector3:
	blocked = false
	var feet := player.global_position
	var start := feet + Vector3.UP * 0.22
	if not _clear(start):
		return Vector3.INF
	# Both default camera angles (sandbox and open world) aim level.
	var pitch: float = player.shoulder.rotation.x
	pitch -= clampf(pitch, -0.2, -0.125)
	var forward: Vector3 = -player.orbit.global_basis.z
	var target := feet + (forward * cos(pitch) + Vector3.UP * sin(pitch)) * distance
	if target.y <= feet.y + 0.4:
		var above := Vector3(target.x, feet.y + 0.5, target.z)
		var floor_ray := PhysicsRayQueryParameters3D.create(above, target - Vector3.UP * 0.1, 1, _volume.exclude)
		var hit := get_world_3d().direct_space_state.intersect_ray(floor_ray)
		if not hit.is_empty() and hit.normal.y > 0.7:
			target.y = hit.position.y
	target.y += CLEARANCE
	target = _sweep(start, target)
	if _last.is_finite():
		if not _clear(_last):
			return Vector3.INF
		target = _sweep(_last, target)
	if feet.distance_to(target) < MIN_RANGE - 0.1 or not _clear(target):
		return Vector3.INF
	return target


func advance(player: CharacterBody3D, delta: float) -> void:
	if not channeling:
		_rest = maxf(0.0, _rest - delta)
		if _rest == 0.0 and player.mana < player.MAX_MANA:
			_recovered += delta * RECOVERY
			if _recovered >= 1.0:
				player.mana = mini(player.MAX_MANA, player.mana + floori(_recovered))
				_recovered = fmod(_recovered, 1.0)
				if player.mana == player.MAX_MANA:
					_spent = 0.0
	if not armed:
		return
	if player.health <= 0 or player.mana <= 0 or not player._controls_enabled:
		cancel()
		return
	var point := _aim(player)
	var yaw: float = player.orbit.global_rotation.y
	if not channeling:
		entrance.visible = point.is_finite()
		if entrance.visible:
			entrance.place(point, yaw, true)
			_last = point
		if not _press:
			return
		_press = false
		if not entrance.visible or not player.is_on_floor():
			return
		player.dodge.clear_taps()
		_recovered = 0.0
		entrance.place(point, yaw, false)
		channeling = true
		add_to_group("dimension_doors")
	if not _clear(entrance.global_position):
		cancel()
		return
	_rest = 2.0
	_spent += delta * DRAIN
	if _spent >= 1.0:
		player.mana = maxi(0, player.mana - floori(_spent))
		_spent = fmod(_spent, 1.0)
	if player.mana == 0:
		cancel()
		return
	if point.is_finite():
		_last = point
	else:
		blocked = true
	_set_exit(point if point.is_finite() else entrance.global_position, yaw)


func _set_exit(point: Vector3, yaw: float) -> void:
	# Keep vertically stacked openings apart by their full height as well.
	var offset := point - entrance.global_position
	linked = Vector2(offset.x, offset.z).length() >= SEPARATION or absf(offset.y) >= HEIGHT + 0.1
	exit.place(point, yaw, false)
	exit.visible = linked


func replicate(first: Vector3, first_yaw: float, second: Vector3, second_yaw: float) -> void:
	if not channeling:
		add_to_group("dimension_doors")
	channeling = true
	entrance.place(first, first_yaw, false)
	entrance.show()
	_set_exit(second, second_yaw)


static func _inside(door: Node3D, feet: Vector3, padding: float) -> bool:
	var local := door.to_local(feet)
	return absf(local.x) <= 0.72 + padding and absf(local.z) <= 0.26 + padding \
			and local.y >= -0.35 - padding and local.y <= 0.68 + padding


static func travel(player: CharacterBody3D, previous: Vector3) -> void:
	# Each peer moves its own character. A moving aperture alone cannot
	# scoop up a stationary player. Leave both thresholds before re-entry.
	var moving := previous.distance_squared_to(player.global_position) > 0.000001
	var near := false
	for pair in player.get_tree().get_nodes_in_group("dimension_doors"):
		if pair.get_parent() == player:
			continue
		for source: Node3D in [pair.entrance, pair.exit]:
			if not _inside(source, player.global_position, 0.32):
				continue
			near = true
			if not pair.linked or player.in_door or not moving or not _inside(source, player.global_position, 0.0):
				continue
			var other: Node3D = pair.exit if source == pair.entrance else pair.entrance
			var destination := other.global_position
			if not pair._clear(destination):
				continue
			player.in_door = true
			player.global_position = destination
			player.velocity.y = 0.0
			player.jumping = false
			player.target_lock.clear()
			player.attack.cancel()
			player.reset_physics_interpolation()
			return
	if not near:
		player.in_door = false
