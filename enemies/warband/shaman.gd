extends "res://enemies/imp_actor.gd"
## Reserve one ally for the entire wind-up. Check it again at contact so a
## second shaman, an interrupt or a disappearing corpse cannot duplicate it.

signal restored(ally: CharacterBody3D)

const Imp := preload("res://enemies/imp_actor.gd")
const Rite := preload("res://enemies/warband/rite.gd")
const KNELL := preload("res://assets/audio/havens/knell.ogg")
const SWISH := preload("res://assets/audio/combat/attack_woosh_in_air_04.ogg")
const RADIUS := 9.0
const MEND := 18
const MEND_TIME := 32.0 / 30.0
const RAISE_TIME := 75.0 / 30.0
const MEND_COOLDOWN := 6.0
const RAISE_COOLDOWN := 15.0
const SEARCH_INTERVAL := 0.18

var _mend_left := 0.0
var _raise_left := 0.0
var _scan := 0.0
var _supporting := false
var _patient: Imp
var _fallen: Ragdoll
var _rite: Rite


func _init() -> void:
	weapon_type = Ragdoll.Weapon.STAFF


func _ready() -> void:
	super()
	if reclaim:
		_raise_left = RAISE_COOLDOWN


func combat_hint() -> String:
	if state == State.CAST:
		return "Resurrecting" if _fallen else "Mending"
	return super()


func _physics_process(delta: float) -> void:
	if in_stasis:
		super(delta)
		return
	_mend_left = maxf(0.0, _mend_left - delta)
	_raise_left = maxf(0.0, _raise_left - delta)
	_scan = maxf(0.0, _scan - delta)
	if state == State.CAST and (not target or target.health <= 0 or target.global_position.y < -1.0
			or global_position.distance_to(target.global_position) > 14.0):
		_cancel()
	super(delta)


func _fight(delta: float, offset: Vector3, distance: float) -> void:
	if state == State.CAST:
		_channel()
		return
	if state == State.CHASE:
		if _scan <= 0.0:
			_scan = SEARCH_INTERVAL
			if _choose_ally():
				_begin()
				return
		# Stand behind other imps. An isolated or cornered shaman still fights.
		if _supporting and distance > 2.4:
			rotation.y = atan2(-offset.x, -offset.z)
			if distance > 5.2:
				velocity = offset.normalized() * chase_speed
			return
		strike_clip = &"Attack"
	if state == State.SWING and elapsed >= windup - 0.16 and elapsed - delta < windup - 0.16:
		$Action.stream = SWISH
		$Action.volume_db = -4.0
		$Action.pitch_scale = 1.0
		$Action.play()
	super(delta, offset, distance)


func _choose_ally() -> bool:
	_supporting = false
	var nearest := RADIUS * RADIUS
	if _raise_left <= 0.0:
		for body: Ragdoll in get_tree().get_nodes_in_group("fallen_imps"):
			if body.is_queued_for_deletion() or is_instance_valid(body.claimed_by):
				continue
			var distance := global_position.distance_squared_to(body.resting_place())
			if distance <= nearest and _in_sight(body.resting_place()):
				nearest = distance
				_fallen = body
		if _fallen:
			_fallen.claimed_by = self
			return true
	var lowest := 1.0
	for ally: Imp in get_tree().get_nodes_in_group("imps"):
		if ally == self or ally.health <= 0 or ally.is_queued_for_deletion():
			continue
		if global_position.distance_squared_to(ally.global_position) > RADIUS * RADIUS:
			continue
		# Two surviving shamans must not wait on each other forever.
		_supporting = _supporting or ally.weapon_type != Ragdoll.Weapon.STAFF
		if _mend_left > 0.0 or ally.mend_delay > 0.0 or ally.reclaim or is_instance_valid(ally.healer):
			continue
		var fraction := float(ally.health) / ally.max_health
		if fraction < lowest and _in_sight(ally.get_node("Collision").global_position, ally):
			lowest = fraction
			_patient = ally
	if _patient:
		_patient.healer = self
		return true
	return false


func _in_sight(point: Vector3, ally: Imp = null) -> bool:
	return _clear_line(global_position + Vector3.UP * stature, point, ally)


func _begin() -> void:
	state = State.CAST
	elapsed = 0.0
	strike_clip = &"Raise" if _fallen else &"Mend"
	$Action.stream = KNELL
	$Action.pitch_scale = 1.48 if _fallen else 2.05
	$Action.volume_db = -11.0
	$Action.play()
	_rite = Rite.new(_fallen != null)
	get_tree().current_scene.add_child(_rite)
	_channel()


func _channel() -> void:
	var point: Vector3
	if _fallen and _fallen.claimed_by == self and not _fallen.is_queued_for_deletion():
		point = _fallen.resting_place()
	elif _patient and _patient.healer == self and _patient.health > 0 and _patient.health < _patient.max_health:
		point = _patient.get_node("Collision").global_position
	else:
		_cancel()
		return
	if global_position.distance_to(point) > RADIUS + 0.5 or not _in_sight(point, _patient):
		_cancel()
		return
	var offset := point - global_position
	rotation.y = atan2(-offset.x, -offset.z)
	var duration := RAISE_TIME if _fallen else MEND_TIME
	var crystal := weapon_frame() * (Vector3.UP * 0.862)
	_rite.charge(crystal, point, minf(elapsed / duration, 1.0))
	if elapsed >= duration - 0.00001:
		_rite.release()
		_rite = null
		if _fallen:
			_raise_ally()
		else:
			var gain := mini(MEND, _patient.max_health - _patient.health)
			_patient.health += gain
			_patient.mend_delay = 4.0
			_patient.healer = null
			_patient = null
			_mend_left = MEND_COOLDOWN
			strike.emit("Imp healed   +%d" % gain)
		state = State.RECOVER
		elapsed = 0.0


func _raise_ally() -> void:
	var scene := load(_fallen.actor_scene) as PackedScene
	var ally := scene.instantiate() as Imp
	var point := _fallen.resting_place()
	point.y = global_position.y
	ally.position = get_parent().to_local(point)
	ally.target = target
	ally.restore(_fallen)
	_fallen = null
	get_parent().add_child(ally)
	restored.emit(ally)
	_raise_left = RAISE_COOLDOWN
	strike.emit(ally.display_name + " raised")


func _cancel() -> void:
	if _fallen and _fallen.claimed_by == self:
		_fallen.claimed_by = null
	if _patient and _patient.healer == self:
		_patient.healer = null
	_fallen = null
	_patient = null
	if _rite:
		_rite.queue_free()
		_rite = null
		$Action.stop()
	_scan = 1.75
	if state == State.CAST:
		state = State.CHASE
		elapsed = 0.0


func _react_to_hit() -> void:
	if _rite:
		_cancel()
		strike.emit("Spell interrupted")
	super()


func _die(impulse: Vector3) -> void:
	_cancel()
	super(impulse)


func _exit_tree() -> void:
	if _rite:
		_cancel()
