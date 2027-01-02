extends Control
## Only the local player owns a target. Peers already receive position and facing.

const ACQUIRE := 14.0
const RELEASE := 18.0
const GOLD := Color("ffce66")
const INK := Color("191422")

var target: CharacterBody3D
var side_angle := 0.0
var release_delay := 0.0
var _stride := Vector2.ZERO
var _turn_offset := 0.0
@onready var player: CharacterBody3D = get_parent()


func clear() -> void:
	if is_instance_valid(target):
		target.defeated.disconnect(clear)
		target.tree_exiting.disconnect(clear)
	target = null
	_stride = Vector2.ZERO
	hide()


func _available(enemy: CharacterBody3D, radius: float) -> bool:
	return is_instance_valid(enemy) and enemy.is_inside_tree() and not enemy.is_queued_for_deletion() \
			and enemy.health > 0 and enemy.is_visible_in_tree() \
			and player.global_position.distance_squared_to(enemy.global_position) <= radius * radius


func has_candidate() -> bool:
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if _available(enemy, ACQUIRE):
			return true
	return false


func aim_targets() -> Array:
	return [target] if target else get_tree().get_nodes_in_group("enemies")


func low_aim_weight(forward: Vector3) -> float:
	# Choose at windup. A creature that dodges during a cut should escape it.
	var nearest := 2.45
	var height := INF
	for enemy in aim_targets():
		var offset: Vector3 = enemy.global_position - player.global_position
		var distance := offset.length()
		if enemy.health <= 0 or distance > nearest or absf(offset.y) > 0.85:
			continue
		offset.y = 0.0
		if forward.dot(offset.normalized()) < 0.72:
			continue
		nearest = distance
		# A knocked-down creature presents a lower target for a follow-up.
		height = enemy.melee_height if "melee_height" in enemy else INF
	# A tall character has to dip farther to make the same contact.
	var chest: float = player.model.human.scale.y * 1.29
	return clampf((chest - height) / 0.62, 0.0, 1.14)


func cycle() -> void:
	var candidates: Array[CharacterBody3D] = []
	var camera := get_viewport().get_camera_3d()
	var best := INF
	var first: CharacterBody3D
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not _available(enemy, ACQUIRE):
			continue
		candidates.append(enemy)
		var score := player.global_position.distance_to(enemy.global_position)
		if not camera.is_position_in_frustum(enemy.get_node("Collision").global_position):
			score += ACQUIRE
		if score < best:
			best = score
			first = enemy
	if candidates.is_empty():
		return
	# Keep tree order when cycling. Sorting by camera angle again after each
	# turn would make Tab bounce between the same two enemies.
	var index := candidates.find(target)
	var next := first if index < 0 else candidates[(index + 1) % candidates.size()]
	if next == target:
		return
	clear()
	target = next
	release_delay = 0.0
	# A kill can free the enemy before the next physics tick. Release it
	# immediately so HUD updates and Tab never see a freed instance.
	target.defeated.connect(clear)
	target.tree_exiting.connect(clear)
	_turn_offset = angle_difference(heading(), player.orbit.rotation.y)


func validate() -> void:
	if target == null:
		return
	if not _available(target, RELEASE) or player.health <= 0:
		clear()


func heading() -> float:
	var offset := target.global_position - player.global_position
	return atan2(-offset.x, -offset.z)


func track(delta: float) -> void:
	var blend := 1.0 - exp(-12.0 * delta)
	if not target:
		if release_delay > 0.0:
			release_delay = maxf(0.0, release_delay - delta)
			return
		player.shoulder.rotation.y = lerp_angle(player.shoulder.rotation.y, 0.0, blend)
		return
	# Ease into a new lock, then follow turns exactly even at melee range.
	_turn_offset *= exp(-16.0 * delta)
	player.orbit.rotation.y = heading() + _turn_offset
	var aim: Vector3 = target.get_node("Collision").global_position
	var offset: Vector3 = aim - player.orbit.global_position
	var distance := Vector2(offset.x, offset.z).length()
	# Pivot the spring arm toward the enemy so the player's shoulder doesn't
	# cover the target up close. Movement still uses the true radial heading.
	var yaw := atan2(player.shoulder.position.x, maxf(1.0, distance)) + side_angle
	var pitch := atan2(offset.y - 0.65, distance + player.shoulder.spring_length)
	player.shoulder.rotation.y = lerp_angle(player.shoulder.rotation.y, yaw, blend)
	player.shoulder.rotation.x = lerp_angle(player.shoulder.rotation.x, clampf(pitch, -0.55, 0.25), blend)


func walk(axis: Vector2, speed: float, delta: float) -> Vector3:
	_stride = _stride.move_toward(axis * speed, player.acceleration * delta)
	var radial := player.global_position - target.global_position
	radial.y = 0.0
	var radius := radial.length()
	if radius < 0.001:
		return Vector3.ZERO
	# A tangent step drifts outwards. Move along the chord of the desired
	# arc instead, leaving collisions and gravity to move_and_slide().
	var turn := _stride.x * delta / radius
	var next := radial.rotated(Vector3.UP, turn) * (1.0 + _stride.y * delta / radius)
	return (next - radial) / delta


func stop() -> void:
	_stride = Vector2.ZERO


func _process(_delta: float) -> void:
	if not is_instance_valid(target) or target.health <= 0:
		hide()
		return
	var camera := get_viewport().get_camera_3d()
	var body: CollisionShape3D = target.get_node("Collision")
	var point := body.global_position + Vector3.UP * body.position.y
	visible = camera != null and not camera.is_position_behind(point)
	if visible:
		position = camera.unproject_position(point).round() - Vector2(0, 24) * scale
		# Leave room for floating hits and status text above a standing enemy.
		if body.position.y > 0.55 and (is_instance_valid(target.hit_feedback) or target.bleed_ticks > 0):
			var edge: Vector3 = point + camera.global_basis.x * body.shape.radius
			position = camera.unproject_position(edge).round() + Vector2(22, 16) * scale


func _draw() -> void:
	var diamond := PackedVector2Array([Vector2(0, -10), Vector2(9, 0), Vector2(0, 11),
			Vector2(-9, 0), Vector2(0, -10)])
	draw_polyline(diamond, INK, 6, true)
	draw_polyline(diamond, GOLD, 3, true)
	draw_circle(Vector2.ZERO, 3, Color.WHITE, true, -1.0, true)
	for side in [-1, 1]:
		var start := Vector2(14 * side, 0)
		var end := Vector2(21 * side, -3)
		draw_line(start, end, INK, 5, true)
		draw_line(start, end, GOLD, 2, true)
