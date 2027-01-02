extends "res://enemies/road/road_enemy.gd"
## Draw while tracking, commit to a point, then let the arrow fly.
## A missed shot must still be able to hit a wall after release.

signal fired(arrow: MeshInstance3D)

const Bolt := preload("res://enemies/warband/bolt.gd")
const AIM_LOCK := 0.32
const RETREAT := 0.86

var _aim := Vector3.ZERO
var _retreat_left := RETREAT
var _side := 1.0


func combat_hint() -> String:
	if state == State.SWING:
		if elapsed >= windup - AIM_LOCK:
			return "Aim locked"
		return "Low draw" if motion.swing == Motion.ALTERNATE else "Drawing"
	if state == State.RECOVER:
		return "Reloading"
	return ""


func _fight(delta: float, offset: Vector3, distance: float) -> void:
	var direction := offset.normalized()
	match state:
		State.CHASE:
			rotation.y = atan2(-offset.x, -offset.z)
			if distance > attack_distance:
				velocity = direction * chase_speed
			elif distance < 3.6 and _retreat_left > 0.0 and _can_step(-direction):
				velocity = -direction * chase_speed * 0.68
				_retreat_left -= delta
			elif not _line_clear():
				var step := global_basis.x * _side
				if _can_step(step):
					velocity = step * chase_speed
					rotation.y = atan2(-step.x, -step.z)
				else:
					_side *= -1.0
			else:
				state = State.SWING
				elapsed = 0.0
				_aim = target.global_position + Vector3.UP
		State.SWING:
			if elapsed < windup - AIM_LOCK:
				rotation.y = atan2(-offset.x, -offset.z)
				_aim = target.global_position + Vector3.UP
			if elapsed >= windup - 0.00001:
				swing(windup)
				_release()
				state = State.RECOVER
				elapsed = 0.0
				_retreat_left = RETREAT
		_:
			super(delta, offset, distance)


func _can_step(direction: Vector3) -> bool:
	if test_move(global_transform, direction * 0.92):
		return false
	var foot := global_position + direction * 1.18
	var ground := PhysicsRayQueryParameters3D.create(foot + Vector3.UP * 0.25,
			foot - Vector3.UP * 0.25, 1 if patrol.is_valid() else 2, [get_rid(), target.get_rid()])
	return not get_world_3d().direct_space_state.intersect_ray(ground).is_empty()


func _release() -> void:
	# Use the animated point, not the archer's origin. The first physics
	# segment still sweeps from the hand through the entire length of the shaft.
	var tip := motion.rig.find_bone(&"Arrow")
	var muzzle := motion.rig.global_transform * motion.rig.get_bone_global_pose(tip).origin
	var projectile := Bolt.new()
	projectile.name = "Arrow"
	add_child(projectile)
	var height := 1.24 if motion.swing == Motion.ALTERNATE else 1.58
	projectile.launch(self, muzzle, _aim, height)
	projectile.scale = Vector3(0.78, 0.821 / 0.435, 0.78)
	projectile.strike.connect(strike.emit)
	fired.emit(projectile)
