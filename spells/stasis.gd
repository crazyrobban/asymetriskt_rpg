extends Node
## Aiming is local. Once the cast starts, looking away never retargets it.

const Enemy := preload("res://enemies/melee_enemy.gd")
const RANGE := 14.0
const DRAIN := 20.0

var armed := false
var channeling := false
var target: Enemy
var _press := false
@onready var player: CharacterBody3D = get_parent()


func prepare() -> void:
	if not player.can_prepare_spell():
		return
	player.door.cancel()
	player.dodge.clear_taps()
	armed = true


func handle(event: InputEvent) -> bool:
	if event.is_action_pressed("stasis"):
		if armed:
			cancel()
		else:
			prepare()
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
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		cancel()
		return true
	return false


func cancel() -> void:
	if channeling and is_instance_valid(target):
		target.defeated.disconnect(cancel)
		target.tree_exiting.disconnect(cancel)
		target.hold_stasis(player, false)
	armed = false
	channeling = false
	_press = false
	target = null


func _exit_tree() -> void:
	cancel()


func _reachable(enemy: Enemy) -> bool:
	if not is_instance_valid(enemy) or not enemy.can_be_held():
		return false
	if player.global_position.distance_squared_to(enemy.global_position) > RANGE * RANGE:
		return false
	var ray := PhysicsRayQueryParameters3D.create(player.global_position + Vector3.UP * 1.35,
			enemy.get_node("Collision").global_position, player.collision_mask, [player.get_rid(), enemy.get_rid()])
	return player.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _aim() -> Enemy:
	var lock: Enemy = player.target_lock.target
	if lock:
		return lock if _reachable(lock) else null
	var camera := get_viewport().get_camera_3d()
	if not camera:
		return null
	var best: Enemy
	var score := cos(deg_to_rad(20.0))
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not enemy is Enemy:
			continue
		var point: Vector3 = enemy.get_node("Collision").global_position
		var alignment := -camera.global_basis.z.dot(camera.global_position.direction_to(point))
		if alignment > score and camera.is_position_in_frustum(point) and _reachable(enemy):
			score = alignment
			best = enemy
	return best


func advance() -> void:
	if not armed:
		return
	if not player.can_prepare_spell() or not player._controls_enabled:
		cancel()
		return
	if channeling:
		if not _reachable(target) or not player.is_on_floor():
			cancel()
		return
	target = _aim()
	if not _press:
		return
	_press = false
	if not target or not player.is_on_floor():
		return
	player.dodge.clear_taps()
	player.target_lock.stop()
	channeling = true
	target.hold_stasis(player, true)
	target.defeated.connect(cancel)
	target.tree_exiting.connect(cancel)


func hint() -> String:
	if not player.is_on_floor():
		return "Stand on solid ground"
	if not is_instance_valid(target):
		return "Aim at a nearby enemy"
	return ("Held   ·   " if channeling else "") + target.display_name
