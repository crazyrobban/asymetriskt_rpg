extends "res://tools/combat_lab/playtest.gd"
const Sword := preload("res://tools/combat_lab_beta/sword_study.gd")
var sword := false
var credit := 0.0
var trial


func _translate(axis: Vector2) -> Vector3:
	return super._translate(axis * trial.movement(1))


func request(next: Action, axis := Vector2.ZERO, switch_grip := false) -> void:
	if sword and next in [Action.LIGHT, Action.HEAVY, Action.OVERHEAD]:
		Sword.begin(self, next, axis)
	else:
		super.request(next, axis, switch_grip)


func can_cancel(next: Action, axis := Vector2.ZERO) -> bool:
	if sword and action in [Action.LIGHT, Action.OVERHEAD]: return false
	return super.can_cancel(next, axis)


func _pose(pose: float) -> void:
	if sword and action in [Action.PARRY, Action.KICK]:
		Sword.guard_pose(self)
	else:
		super._pose(pose)


func recovery_span() -> Vector2i:
	if sword and action in [Action.LIGHT, Action.OVERHEAD]: return Vector2i.ZERO
	return super.recovery_span()


func _cut() -> void:
	if sword: Sword.tick(self)
	else: super._cut()


func _walk(axis: Vector2) -> void:
	if not sword:
		super._walk(axis)
		return
	actor.rotation.y = _heading()
	var motion := _translate(axis)
	model.animate_motion(motion.length(), STEP, false, false, 1, false, MOVE, motion)


func _step() -> void:
	if trial.factor(1, 5) == 0: return
	credit += trial.attack_rate(1) if action not in [Action.IDLE, Action.DODGE] else 1.0
	while credit >= 1:
		credit -= 1
		super._step()
