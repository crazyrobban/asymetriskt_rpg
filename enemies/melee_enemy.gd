@abstract
extends CharacterBody3D
## Shared melee timing. The visual rig and attack animation belong to each enemy.

signal strike(result: String)
signal defeated

enum State { IDLE, CHASE, SWING, RECOVER }

@export var target: CharacterBody3D
@export var display_name := "Raider"
@export var max_health := 100
@export var damage := 10
@export var chase_speed := 2.8
@export var attack_distance := 1.3
@export var reach := 1.65
@export var windup := 0.85
@export var recovery := 1.15

var state := State.IDLE
var elapsed := 0.0
@onready var health := max_health


@abstract func _animate(delta: float) -> void
@abstract func _react_to_hit() -> void


# Pass the world velocity of the striking surface at contact. A sweeping
# weapon can travel across the attacker’s facing direction.
func take_damage(amount: int, hit_velocity := Vector3.ZERO, effective_mass := 1.0) -> void:
	if amount <= 0 or health == 0:
		return
	health = maxi(0, health - amount)
	$Impact.restart()
	if health == 0:
		set_physics_process(false)
		$Collision.set_deferred("disabled", true)
		_die(hit_velocity * effective_mass)
		defeated.emit()
	else:
		_react_to_hit()


func _die(_impulse: Vector3) -> void:
	hide()


func _physics_process(delta: float) -> void:
	if not target or target.health <= 0:
		state = State.IDLE
		velocity = Vector3.ZERO
		_animate(delta)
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
			if distance <= attack_distance:
				state = State.SWING
				elapsed = 0.0
			else:
				velocity = offset.normalized() * chase_speed
		State.SWING:
			if elapsed >= windup:
				state = State.RECOVER
				elapsed = 0.0
				# Check reach and facing at impact so stepping away can dodge a blow.
				if distance > reach or -basis.z.dot(offset.normalized()) < 0.5:
					strike.emit("Miss")
				else:
					target.take_damage(damage)
					strike.emit("Blocked" if target.is_blocking else "-%d HP" % damage)
		State.RECOVER:
			if elapsed >= recovery:
				state = State.CHASE
	move_and_slide()
	_animate(delta)
