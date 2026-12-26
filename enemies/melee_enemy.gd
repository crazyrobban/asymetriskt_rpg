@abstract
extends CharacterBody3D
## Shared melee timing. The visual rig and attack animation belong to each enemy.

signal strike(result: String)
signal defeated
signal bleed_tick_due
signal contact(move: int, token: int, hit_velocity: Vector3, weapon: int, head: bool)

const Gear := preload("res://inventory/gear.gd")
const Blade := preload("res://player/one_handed_blade.gd")
const Melee := preload("res://player/melee.gd")
const Reaction := preload("res://enemies/reaction.gd")
const Bleeding := preload("res://enemies/bleeding.tscn")
const BLEED_TICKS := 6
const BLEED_DAMAGE := 5
const WINDOW := 2.0
const RISE := 0.45

enum State { IDLE, CHASE, SWING, RECOVER, PRONE, RISING }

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
var window_id := 0
var consumed := false
var elapsed := 0.0
var indicator: Control
var bleed_ticks := 0
var _bleed_elapsed := 0.0
var _bleed_start_frame := 0
var _bleeding: Node3D
@onready var _height: float = $Collision.shape.height
@onready var _radius: float = $Collision.shape.radius
@onready var health := max_health


@abstract func _animate(delta: float) -> void
@abstract func _react_to_hit() -> void


func opening() -> int:
	return window_id if state == State.PRONE and not consumed and health > 0 else 0


func touches_head(_start: Vector3, _end: Vector3) -> bool:
	return false


func receive_hit(move: int, token: int, hit_velocity: Vector3, weapon := Gear.ITEMS.Sword,
		head := false) -> void:
	if move == Blade.Move.SWEEP and state in [State.PRONE, State.RISING]:
		return
	# Stabs qualify at contact, unlike overheads which lock in at windup.
	if Blade.is_stab(move):
		token = opening()
	if contact.has_connections():
		contact.emit(move, token, hit_velocity, weapon, head)
	else:
		apply_hit(move, token, hit_velocity, weapon, head)


func apply_hit(move: int, token: int, hit_velocity: Vector3, weapon := Gear.ITEMS.Sword,
		_head := false) -> void:
	if health <= 0:
		return
	if move == Blade.Move.SWEEP:
		# The host may have recovered a frame before a replica.
		if state == State.PRONE:
			_close_window()
		window_id += 1
		consumed = false
		state = State.PRONE
		elapsed = 0.0
		velocity = Vector3.ZERO
		_react_to_hit()
		indicator = Reaction.new()
		add_child(indicator)
		return
	if move == Melee.PUNCH:
		take_damage(Melee.DAMAGE, hit_velocity, Melee.EFFECTIVE_MASS)
		return
	var critical := move == Blade.Move.OVERHEAD and token > 0 and token == window_id and not consumed
	if critical:
		consumed = true
		Reaction.flash(self)
		if state == State.PRONE:
			_close_window()
	take_damage(Blade.DAMAGE * (2 if critical else 1), hit_velocity, Blade.EFFECTIVE_MASS)
	if health > 0 and weapon != Gear.ITEMS.Mace and Blade.is_stab(move) and token > 0 and token == window_id:
		bleed_ticks = BLEED_TICKS
		_bleed_elapsed = 0.0
		_bleed_start_frame = Engine.get_physics_frames()
		if not _bleeding:
			_bleeding = Bleeding.instantiate()
			# Gore is local. Keep the replicated damage and status timer for every player.
			var drops: CPUParticles3D = _bleeding.get_node("Drops")
			drops.emitting = get_node("/root/Preferences").values.gore
			drops.visible = drops.emitting
			add_child(_bleeding)
		_update_bleed_visuals()


func _update_bleed_visuals() -> void:
	_bleeding.get_node("Drops").position.y = $Collision.position.y + _radius * 0.65
	var label: Label3D = _bleeding.get_node("Status")
	label.position.y = 2.65 if state == State.PRONE else _height + 0.36
	if consumed:
		label.position.y = _height * 0.8
	label.text = "BLEEDING  %ds" % bleed_ticks


func _stop_bleed() -> void:
	bleed_ticks = 0
	if _bleeding:
		_bleeding.queue_free()
		_bleeding = null


func apply_bleed_tick() -> void:
	if bleed_ticks == 0:
		return
	bleed_ticks -= 1
	_lose_health(BLEED_DAMAGE, Vector3.ZERO)
	if bleed_ticks == 0:
		_stop_bleed()


func _close_window() -> void:
	indicator.queue_free()
	state = State.RISING
	elapsed = 0.0


func _fall(amount: float) -> void:
	# Rotate around the body's centre, keeping the hit capsule over the torso.
	var angle := -PI * 0.5 * amount
	var centre := lerpf(_height * 0.5, _radius, amount)
	$Model.rotation.x = angle
	$Model.position = Vector3.UP * centre - $Model.basis.y * _height * 0.5
	$Collision.rotation.x = angle
	$Collision.position.y = centre
	$Impact.position.y = lerpf(_height * 0.75, _radius, amount)


# Pass the world velocity of the striking surface at contact. A sweeping
# weapon can travel across the attacker’s facing direction.
func take_damage(amount: int, hit_velocity := Vector3.ZERO, effective_mass := 1.0) -> void:
	if amount <= 0 or health == 0:
		return
	$Impact.restart()
	_lose_health(amount, hit_velocity * effective_mass)
	if health > 0:
		_react_to_hit()


func _lose_health(amount: int, impulse: Vector3) -> void:
	health = maxi(0, health - amount)
	if health == 0:
		if state == State.PRONE:
			_close_window()
		set_physics_process(false)
		$Collision.set_deferred("disabled", true)
		_stop_bleed()
		_die(impulse)
		defeated.emit()


func _die(_impulse: Vector3) -> void:
	hide()


func _physics_process(delta: float) -> void:
	if bleed_ticks > 0:
		# Do not count the contact frame when the player processes before the enemy.
		if multiplayer.is_server() and Engine.get_physics_frames() > _bleed_start_frame:
			_bleed_elapsed += delta
			while bleed_ticks > 0 and _bleed_elapsed >= 1.0 - 0.00001:
				_bleed_elapsed -= 1.0
				if bleed_tick_due.has_connections():
					bleed_tick_due.emit()
				else:
					apply_bleed_tick()
		if health == 0:
			return
		if bleed_ticks > 0:
			_update_bleed_visuals()
	if state in [State.PRONE, State.RISING]:
		elapsed += delta
		_animate(delta)
		if state == State.PRONE:
			_fall(smoothstep(0.0, 0.23, elapsed))
			if elapsed >= WINDOW - 0.00001:
				_close_window()
		else:
			_fall(1.0 - smoothstep(0.0, RISE, elapsed))
			if elapsed >= RISE:
				state = State.IDLE
				elapsed = 0.0
		return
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
