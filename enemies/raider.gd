extends "res://enemies/melee_enemy.gd"

const ClassModel := preload("res://player/class_model.gd")

var _recoil := 0.0
var model := ClassModel.new("Rogue", {}, true)


func _ready() -> void:
	add_child(model)
	$Mace.reparent(model.right_forearm, false)


func take_damage(amount: int) -> void:
	if amount > 0 and health > 0:
		_recoil = 1.0
	super(amount)


func _animate(delta: float) -> void:
	model.animate_motion(velocity.length(), delta, false, false)
	_animate_attack()
	model.torso.rotation.x += 0.34 * _recoil * (1.0 - smoothstep(0.55, 1.0, _recoil))
	_recoil = move_toward(_recoil, 0.0, delta * 4.5)


func _animate_attack() -> void:
	var lift := 0.0
	var hit := 0.0
	if state == State.SWING:
		hit = smoothstep(windup - 0.19, windup, elapsed)
		lift = smoothstep(0.0, 0.48, elapsed) * (1.0 - hit)
	elif state == State.RECOVER:
		hit = 1.0 - smoothstep(0.12, 0.6, elapsed)
	model.right_arm.rotation.x += 2.25 * lift + 0.62 * hit
	model.right_forearm.rotation.x += 0.48 * lift + 0.18 * hit
	model.torso.rotation.x += 0.12 * lift - 0.26 * hit
	model.torso.rotation.y += -0.5 * lift + 0.36 * hit
	model.left_arm.rotation.x += 0.75 * lift - 0.4 * hit
