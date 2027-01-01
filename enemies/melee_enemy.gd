@abstract
extends CharacterBody3D
## Shared melee timing. The visual rig and attack animation belong to each enemy.

signal strike(result: String)
signal defeated
signal bleed_tick_due
signal trauma_expired
signal contact(move: int, token: int, hit_velocity: Vector3, weapon: int, head: bool, point: Vector3, axis: Vector3)

const Gore := preload("res://enemies/gore/contact.gd")
var severed := ""
var jugular_cut := false

const Gear := preload("res://inventory/gear.gd")
const Blade := preload("res://player/one_handed_blade.gd")
const Melee := preload("res://player/melee.gd")
const Reaction := preload("res://enemies/reaction.gd")
const Bleeding := preload("res://enemies/bleeding.tscn")
const BLEED_TICKS := 6
const BLEED_DAMAGE := 2
const STASIS_MAX_HEIGHT := 2.1
const TRAUMA_SECONDS := 5
const TRAUMA_PERCENT := 65
const WINDOW := 2.0
const RISE := 0.45

enum State { IDLE, CHASE, SWING, RECOVER, PRONE, RISING, GUARD, BACKSTEP, CAST, RECLAIM }

@export var target: CharacterBody3D
@export var display_name := "Raider"
@export var max_health := 100
@export var xp_reward := 0
@export var damage := 10
@export var chase_speed := 2.8
@export var attack_distance := 1.3
@export var reach := 1.65
@export var windup := 0.85
@export var recovery := 1.15

# Multiple Mages can maintain the same hold independently.
var _casters: Array[Node3D] = []
var _seal: MeshInstance3D
var _model_mode: ProcessMode
var in_stasis: bool:
	get: return not _casters.is_empty()

var state := State.IDLE
var window_id := 0
var consumed := false
var elapsed := 0.0
var indicator: Control
var hit_feedback: Label3D
# Store hundredths so equality with the lethal threshold is exact.
var trauma_units := 0
var trauma_remaining := 0.0
var _trauma_start_frame := 0
var trauma_active := false
var bleed_ticks := 0
var _bleed_elapsed := 0.0
var _bleed_start_frame := 0
var _bleeding: Node3D
@onready var _height: float = $Collision.shape.height
@onready var _radius: float = $Collision.shape.radius
@onready var health := max_health


@abstract func _animate(delta: float) -> void
@abstract func _react_to_hit() -> void


func can_be_held() -> bool:
	# Use standing size, even when knocked down. Bosses exceed this limit.
	return is_inside_tree() and is_visible_in_tree() and not is_queued_for_deletion() \
			and health > 0 and _height <= STASIS_MAX_HEIGHT and is_in_group("enemies")


func hold_stasis(caster: Node3D, active: bool) -> void:
	if active == _casters.has(caster):
		return
	var release := hold_stasis.bind(caster, false)
	if active:
		if not can_be_held() or caster.model.base_class != "Mage":
			return
		_casters.append(caster)
		caster.model.casting_stasis = true
		caster.tree_exiting.connect(release)
		if _casters.size() > 1:
			return
		velocity = Vector3.ZERO
		# Freeze independent AnimationPlayers and skeleton modifiers too.
		# Keep the body collidable, and keep health and bleed ticks running.
		_model_mode = $Model.process_mode
		$Model.process_mode = PROCESS_MODE_DISABLED
		_seal = preload("res://spells/stasis_field.gd").new($Collision.transform, _height, _radius)
		add_child(_seal)
	else:
		caster.tree_exiting.disconnect(release)
		_casters.erase(caster)
		caster.model.casting_stasis = false
		if not in_stasis:
			$Model.process_mode = _model_mode
			_seal.queue_free()
			_seal = null


func clear_stasis() -> void:
	for caster in _casters.duplicate():
		hold_stasis(caster, false)


func combat_hint() -> String:
	return ""


func opening() -> int:
	return window_id if state == State.PRONE and not consumed and health > 0 else 0


func touches_head(_start: Vector3, _end: Vector3) -> bool:
	return false


func receive_hit(move: int, token: int, hit_velocity: Vector3, weapon := Gear.ITEMS.Sword,
		head := false, point := Vector3.INF, axis := Vector3.ZERO, blade: Node3D = null,
		grade := Gear.Tailoring.NORMAL) -> bool:
	if move == Blade.Move.SWEEP and state in [State.PRONE, State.RISING, State.RECLAIM]:
		return false
	# Stabs qualify at contact, unlike overheads which lock in at windup.
	if Blade.is_stab(move):
		token = opening()
	if contact.has_connections():
		# Combat Lab and party practice own their results. A reported contact
		# does not spend the player's durability until the host confirms it.
		contact.emit(move, token, hit_velocity, weapon, head, point, axis)
		return false
	var before := health
	apply_hit(move, token, hit_velocity, weapon, head, point, axis, blade, "", grade)
	return health < before


func apply_hit(move: int, token: int, hit_velocity: Vector3, weapon := Gear.ITEMS.Sword,
		head := false, point := Vector3.INF, axis := Vector3.ZERO, blade: Node3D = null, part := "",
		grade := Gear.Tailoring.NORMAL) -> void:
	if health <= 0:
		return
	var before := health
	_damage_hit(move, token, hit_velocity, weapon, head, grade)
	# Damage is authoritative. A miss, an armored deflection or a knockdown
	# never leaves a wound, stains the blade or dismembers a target.
	if health >= before or move == Melee.PUNCH or not Gore.EDGES.has(weapon):
		return
	if not point.is_finite():
		point = $Collision.global_position - global_basis.z * _radius
	var wound := Gore.new()
	wound.locate(self, point, head, part)
	var cut := move in [Blade.Move.LEFT, Blade.Move.RIGHT, Blade.Move.OVERHEAD]
	if health == 0 and cut:
		if wound.part == "Neck":
			jugular_cut = true
		elif not wound.part in Gore.TRUNK:
			severed = wound.part
	if get_node("/root/Preferences").values.gore:
		Gore.stain(blade, weapon)
		wound.show_hit(self, point, hit_velocity, axis, blade)


func _damage_hit(move: int, token: int, hit_velocity: Vector3, weapon: int, _head: bool,
		grade: int) -> void:
	if health <= 0:
		return
	if Blade.is_trauma(move):
		return # Only exposed raider heads accept this attack.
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
	take_damage(Blade.base_damage(weapon, grade) * (2 if critical else 1), hit_velocity, Blade.EFFECTIVE_MASS)
	if health > 0 and weapon != Gear.ITEMS.Mace and Blade.is_stab(move) and token > 0 and token == window_id:
		_start_bleed(BLEED_TICKS, 0.0)


func _start_bleed(ticks: int, partial: float) -> void:
	bleed_ticks = ticks
	_bleed_elapsed = partial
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
	$Model.position = Vector3.UP * centre - $Model.basis.y.normalized() * _height * 0.5
	$Collision.rotation.x = angle
	$Collision.position.y = centre
	$Impact.position.y = lerpf(_height * 0.75, _radius, amount)


func start_trauma() -> void:
	trauma_active = true
	trauma_remaining = TRAUMA_SECONDS
	_trauma_start_frame = Engine.get_physics_frames()


func end_trauma() -> void:
	trauma_active = false
	trauma_remaining = 0.0


# Pass the world velocity of the striking surface at contact. A sweeping
# weapon can travel across the attacker’s facing direction.
func take_damage(amount: int, hit_velocity := Vector3.ZERO, effective_mass := 1.0) -> void:
	if amount <= 0 or health == 0:
		return
	# Clients follow the host's ordered expiry event, even with frame drift.
	if trauma_active:
		trauma_units += amount * TRAUMA_PERCENT
	$Impact.restart()
	_lose_health(amount, hit_velocity * effective_mass)
	if health > 0:
		_react_to_hit()


func _lose_health(amount: int, impulse: Vector3) -> void:
	health = maxi(0, health - amount)
	# Damage over time also checks the threshold, but never builds Trauma.
	if health > 0 and health * 100 < trauma_units:
		health = 0
		Reaction.flash(self, "TRAUMA DEATH!", Reaction.PINK)
	if health == 0:
		end_trauma()
		if state == State.PRONE:
			_close_window()
		set_physics_process(false)
		$Collision.set_deferred("disabled", true)
		_stop_bleed()
		clear_stasis()
		_die(impulse)
		defeated.emit()


func _die(_impulse: Vector3) -> void:
	hide()


func _physics_process(delta: float) -> void:
	if trauma_active and Engine.get_physics_frames() > _trauma_start_frame:
		trauma_remaining = maxf(0.0, trauma_remaining - delta)
		if multiplayer.is_server() and trauma_remaining < 0.00001:
			if trauma_expired.has_connections():
				trauma_expired.emit()
			else:
				end_trauma()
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
	if in_stasis:
		return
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
	_fight(delta, offset, distance)
	move_and_slide()
	_animate(delta)


func _fight(_delta: float, offset: Vector3, distance: float) -> void:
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
				elif target.dodge.evading:
					strike.emit("Dodged")
				else:
					var before: int = target.health
					target.take_damage(damage)
					var lost: int = before - target.health
					strike.emit("Blocked" if lost == 0 else "-%d HP" % lost)
		State.RECOVER:
			if elapsed >= recovery:
				state = State.CHASE
