extends CharacterBody3D

signal strike(result: String)

const ClassModel := preload("res://player/class_model.gd")
const REACH := 1.65
const WINDUP := 0.85
const RECOVERY := 1.15
const DAMAGE := 10
const MAX_HEALTH := 100

enum State { IDLE, CHASE, SWING, RECOVER }

@export var target: CharacterBody3D
var health := MAX_HEALTH
var _recoil := 0.0
var state := State.IDLE
var elapsed := 0.0
var model := ClassModel.new("Rogue", {}, true)


func _ready() -> void:
	add_child(model)
	$Mace.reparent(model.right_forearm, false)


func take_damage(amount: int) -> void:
	if amount <= 0 or health == 0:
		return
	health = maxi(0, health - amount)
	_recoil = 1.0
	$Impact.restart()
	if health == 0:
		set_physics_process(false)
		$Collision.set_deferred("disabled", true)
		hide()


func _physics_process(delta: float) -> void:
	if not target or target.health <= 0:
		return
	var offset := target.global_position - global_position
	var distance := offset.length()
	offset.y = 0.0
	velocity = Vector3.ZERO
	elapsed += delta
	if distance > 14.0 or target.global_position.y < -1.0:
		state = State.IDLE
	match state:
		State.IDLE:
			if $Detection.in_detection_range(target) and target.global_position.y >= -1.0:
				state = State.CHASE
		State.CHASE:
			rotation.y = atan2(-offset.x, -offset.z)
			if distance <= 1.3:
				state = State.SWING
				elapsed = 0.0
			else:
				velocity = offset.normalized() * 2.8
		State.SWING:
			if elapsed >= WINDUP:
				state = State.RECOVER
				elapsed = 0.0
				# Check reach and facing at impact so stepping away can dodge a blow.
				if distance > REACH or -basis.z.dot(offset.normalized()) < 0.5:
					strike.emit("Miss")
				else:
					target.take_damage(DAMAGE)
					strike.emit("Blocked" if target.is_blocking else "-%d HP" % DAMAGE)
		State.RECOVER:
			if elapsed >= RECOVERY:
				state = State.CHASE
	move_and_slide()
	model.animate_motion(velocity.length(), delta, false, false)
	_animate_attack()
	model.torso.rotation.x += 0.34 * _recoil * (1.0 - smoothstep(0.55, 1.0, _recoil))
	_recoil = move_toward(_recoil, 0.0, delta * 4.5)


func _animate_attack() -> void:
	var lift := 0.0
	var hit := 0.0
	if state == State.SWING:
		hit = smoothstep(WINDUP - 0.19, WINDUP, elapsed)
		lift = smoothstep(0.0, 0.48, elapsed) * (1.0 - hit)
	elif state == State.RECOVER:
		hit = 1.0 - smoothstep(0.12, 0.6, elapsed)
	model.right_arm.rotation.x += 2.25 * lift + 0.62 * hit
	model.right_forearm.rotation.x += 0.48 * lift + 0.18 * hit
	model.torso.rotation.x += 0.12 * lift - 0.26 * hit
	model.torso.rotation.y += -0.5 * lift + 0.36 * hit
	model.left_arm.rotation.x += 0.75 * lift - 0.4 * hit
