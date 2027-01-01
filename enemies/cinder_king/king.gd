extends "res://enemies/melee_enemy.gd"
## Hand-place this actor on a flat arena and assign its target. It owns
## neither a spawn timer nor a link to the imp warband's resurrection pool.

signal awakened
signal action_started(action: StringName)
signal burned_out(point: Vector3)

const Model := preload("res://enemies/cinder_king/model.gd")
const Assault := preload("res://enemies/cinder_king/assault.gd")
const Sound := preload("res://enemies/cinder_king/sound.gd")
const Eruption := preload("res://enemies/cinder_king/eruption.gd")
const Cinders := preload("res://enemies/cinder_king/cinders.gd")
const Footfalls := preload("res://enemies/cinder_king/footfalls.gd")
const ORDER := [Assault.REAP, Assault.SUNDER, Assault.ASHFALL]
const SLEEP := &"Dormant"
const INTRO := &"Wake"
const IDLE := &"Idle"
const WALK := &"Walk"
const PIVOT_LEFT := &"PivotL"
const PIVOT_RIGHT := &"PivotR"
const FURY := &"Fury"
const GLOAT := &"Gloat"
const FALL := &"Fall"

@export var wake_radius := 12.0
@export var leash_radius := 32.0

var action: StringName = SLEEP
var furious := false
var _next := 0
var _heat := 0.0
var _pace := 1.0
var _duration := 0.0
var _stride := 0.0
var _home: Transform3D
var _victorious := false
var _embers: Cinders
var _recoil := Vector3.ZERO

@onready var model: Model = $Model
@onready var assault: Assault = $Assault
@onready var sound: Sound = $Sound
@onready var footprints: Footfalls = $Footfalls
@onready var _light: OmniLight3D = $Furnace


func _ready() -> void:
	_home = global_transform
	Eruption.prepare()
	if DisplayServer.get_name() != "headless":
		_embers = Cinders.new(model.rig)
		add_child(_embers)
	_glow(0.0, 0.0)


func _present() -> bool:
	if not is_instance_valid(target) or not target.is_inside_tree() or target.is_queued_for_deletion():
		return false
	var offset := target.global_position - _home.origin
	return target.health > 0 and absf(offset.y) < 3.0 and offset.length_squared() <= leash_radius * leash_radius


func _sees_target() -> bool:
	var ray := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 1.6,
			target.global_position + Vector3.UP, collision_mask, [get_rid(), target.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


## A room may also trigger the awakening explicitly during a physics tick.
func awaken() -> bool:
	if action != SLEEP or not _present() or not _sees_target():
		return false
	_begin(INTRO)
	awakened.emit()
	return true


func _physics_process(delta: float) -> void:
	model.fade_hit(delta)
	model.gaze.focus = Vector3.INF
	if health <= 0:
		_animate(delta)
		return
	if is_instance_valid(target) and target.health <= 0:
		if not _victorious and action != SLEEP:
			_stand_down()
		if action == GLOAT:
			_celebrate(delta)
		else:
			model.advance(delta)
		return
	if _victorious:
		_reset_encounter()
	if not _present():
		if action != SLEEP:
			_reset_encounter()
		model.advance(delta)
		return
	if action in ORDER and not assault.tracking(target):
		# A room may replace a departing target with another living player.
		# The newcomer gets a fresh warning and inherits the same boss HP.
		assault.cancel()
		sound.silence()
		_begin(IDLE)
		_glow(0.0, 0.0)
	var offset := target.global_position - global_position
	offset.y = 0.0
	if state in [State.CHASE, State.RECOVER] or (state == State.SWING and action != Assault.SUNDER):
		model.gaze.focus = target.global_position + Vector3.UP * 1.42
	if action == SLEEP:
		if offset.length_squared() > wake_radius * wake_radius or not awaken():
			model.advance(delta)
			return
	if state == State.CHASE:
		_pursue(offset, delta)
	else:
		if action == INTRO:
			_turn(offset, delta)
		_animate(delta)


func _reset_encounter() -> void:
	assault.cancel()
	footprints.clear()
	sound.silence()
	_victorious = false
	health = max_health
	_next = 0
	_stride = 0.0
	_heat = 0.0
	furious = false
	global_transform = _home
	reset_physics_interpolation()
	_begin(SLEEP)
	model.summon(0.0)
	_glow(0.0, 0.0)


func _stand_down() -> void:
	# Don't teleport back onto the plinth during the defeat screen.
	_victorious = true
	assault.cancel()
	$Collision.position.y = _height * 0.5
	velocity = Vector3.ZERO
	state = State.IDLE
	action = GLOAT
	elapsed = 0.0
	model.play(GLOAT, 0.55)
	_duration = model.player.current_animation_length
	_glow(0.0, 0.0)
	sound.play(Sound.GROWL, global_position + Vector3.UP * 3.5, -6.0, 0.73)
	action_started.emit(GLOAT)


func _celebrate(delta: float) -> void:
	# Face the fallen player, even if a wing caught them from behind.
	# This gesture never starts another blade trace or volley.
	_turn(target.global_position - global_position, delta * 0.57)
	var before := elapsed
	elapsed += delta
	model.advance(delta)
	if before < 0.99 and elapsed >= 0.99:
		sound.play(Sound.WINGS, model.mouth(), -4.0, 0.72)
	_glow(smoothstep(0.73, 1.24, elapsed) * (1.0 - smoothstep(2.07, 3.0, elapsed)), 0.0)
	if elapsed >= _duration:
		action = IDLE
		model.play(IDLE)


func _turn(offset: Vector3, delta: float) -> float:
	var heading := atan2(-offset.x, -offset.z)
	global_rotation.y = rotate_toward(global_rotation.y, heading, delta * 3.7)
	return absf(angle_difference(global_rotation.y, heading))


func _pursue(offset: Vector3, delta: float) -> void:
	if not furious and health * 2 <= max_health:
		_begin(FURY)
		return
	elapsed += delta
	var distance := offset.length()
	var heading := global_rotation.y
	var ready := elapsed >= (0.32 if furious else 0.54)
	var choice: StringName = ORDER[_next]
	var close := distance <= attack_distance
	# Brace for a cut after a prolonged pivot. Let a circling player
	# come back into the arc instead of turning indefinitely.
	var braced := close and choice == Assault.REAP and elapsed > 0.86
	var turn := _turn(offset, 0.0 if braced else delta)
	# Pursue a retreating player before trading a short-range cut for
	# a fissure. Alternating these two ranged moves keeps kiting viable.
	if choice == Assault.REAP and not close and elapsed > 2.4:
		choice = Assault.SUNDER
	if distance >= Assault.LENGTH and elapsed > 3.2:
		choice = Assault.ASHFALL
	# He can reach over his shoulder with the wings. The sword needs
	# a forward angle and the narrow fissure needs precise alignment.
	var facing := turn < (0.78 if choice == Assault.REAP else 0.13)
	if close and not facing and elapsed > (2.16 if braced else 1.36):
		choice = Assault.ASHFALL if turn > 1.16 or choice == Assault.ASHFALL else Assault.REAP
		facing = true
	if choice == Assault.ASHFALL and elapsed > 0.84:
		facing = true
	var in_range := close or choice == Assault.ASHFALL or (choice == Assault.SUNDER and distance < Assault.LENGTH)
	if ready and in_range and facing and _sees_target():
		_next = (ORDER.find(choice) + 1) % ORDER.size()
		_begin(choice)
		return
	if not close and turn < 0.8:
		velocity = -global_basis.z * chase_speed * (1.24 if furious else 1.0)
		var before := global_position
		move_and_slide()
		var travel := global_position.distance_to(before)
		if travel > 0.001:
			_step(WALK, travel / (Model.STRIDE * model.scale.z))
			return
	velocity = Vector3.ZERO
	var angle := angle_difference(heading, global_rotation.y)
	if absf(angle) > delta * 0.85:
		_step(PIVOT_LEFT if angle > 0.0 else PIVOT_RIGHT, absf(angle) / Model.PIVOT)
		return
	if action != IDLE:
		action = IDLE
		model.play(IDLE)
	model.advance(delta)


func _step(clip: StringName, cycles: float) -> void:
	# Both walk and pivot are distance driven. Sound and scorch marks
	# sample the landing ankle once at each half cycle.
	if action != clip:
		action = clip
		model.play(clip)
		_stride = 0.0
	var previous := floori(_stride * 2.0)
	_stride += cycles
	model.advance(cycles * model.player.current_animation_length)
	var contact := floori(_stride * 2.0)
	if contact > previous:
		footprints.plant((contact + int(clip == PIVOT_LEFT)) % 2)


func _begin(clip: StringName) -> void:
	action = clip
	$Collision.position.y = _height * 0.5
	velocity = Vector3.ZERO
	elapsed = 0.0
	_pace = 1.12 if furious and clip in ORDER else 1.0
	model.play(clip, 0.22 if clip == FALL else 0.15)
	_duration = model.player.current_animation_length
	match clip:
		SLEEP:
			state = State.IDLE
		IDLE:
			state = State.CHASE
		INTRO, FURY:
			state = State.CAST
			sound.play(Sound.GROWL, global_position + Vector3.UP * 3.7, -5.0, 0.68 if clip == INTRO else 0.89)
		FALL:
			state = State.IDLE
			sound.play(Sound.LAMENT, global_position + Vector3.UP * 3.7, -3.0, 0.76)
		_:
			state = State.SWING
			assault.begin(clip, target, furious)
	action_started.emit(clip)


func _animate(delta: float) -> void:
	var before := snappedf(elapsed * Model.FPS, 0.00001)
	var step := minf(_duration - elapsed, delta * _pace)
	elapsed += step
	model.advance(step)
	var frame := snappedf(elapsed * Model.FPS, 0.00001)
	if action == FALL:
		_fall_apart(before, frame)
		return
	if action == INTRO or action == FURY:
		_roar(before, frame)
	else:
		if action == Assault.ASHFALL:
			# Raise the flat underside with his feet. Low swings miss
			# the empty air, while overheads can still clip a talon.
			$Collision.position.y = _height * 0.5 + model.flight_height()
		assault.advance(frame)
		if health <= 0:
			return
		if action == Assault.ASHFALL and before < 102.0 and frame >= 102.0:
			footprints.plant(0, true)
			footprints.plant(1, true)
			assault.impact.emit(global_position, 0.58)
			if health <= 0:
				return
		if assault.recovering():
			state = State.RECOVER
		_glow(assault.charge, 0.0)
	if elapsed >= _duration - 0.00001:
		_begin(IDLE)


func exposure_remaining() -> float:
	if state != State.RECOVER:
		return 0.0
	var window := _duration - float(Assault.OPEN[action]) / Model.FPS
	return clampf((_duration - elapsed) / window, 0.0, 1.0)


func _roar(before: float, frame: float) -> void:
	var peak := 36.0 if action == FURY else 44.0
	if before < peak - 9.0 and frame >= peak - 9.0:
		if action == FURY:
			furious = true
		sound.play(Sound.LAMENT, global_position + Vector3.UP * 3.7, -5.0, 0.83 if furious else 0.93)
	if before < peak and frame >= peak:
		sound.play(Sound.WINGS, global_position + Vector3.UP * 4.0, -3.0, 0.6)
		assault.impact.emit(global_position, 0.64)
		if health <= 0:
			return
		for right in [true, false]:
			var sparks := Eruption.sparks(54, 4.7, 0.9)
			sparks.position = assault.to_local(model.claw(right))
			assault.add_child(sparks)
		var breath := Eruption.sparks(42, 3.2, 1.1)
		breath.position = assault.to_local(model.mouth())
		breath.direction = Vector3(0, 0.42, -1).normalized()
		breath.spread = 27.0
		breath.scale_amount_max = 0.75
		breath.explosiveness = 0.82
		assault.add_child(breath)
	_heat = smoothstep(peak - 9.0, peak + 6.0, frame) if action == FURY else 0.0
	_glow(smoothstep(peak - 18.0, peak, frame) * (1.0 - smoothstep(peak + 6.0, peak + 30.0, frame)), 0.0)


func _glow(charge: float, ash: float) -> void:
	var awake := 0.0 if action == SLEEP else 1.0
	if action == INTRO:
		awake = smoothstep(6.0, 26.0, elapsed * Model.FPS)
	model.heat(charge, _heat, ash, awake)
	footprints.opacity = 1.0 - smoothstep(0.13, 0.62, ash)
	if _embers:
		_embers.emitting = awake > 0.75 and ash < 0.1
	_light.light_energy = (0.13 + 0.42 * awake + 1.15 * charge + 0.72 * _heat) * (1.0 - ash)


func apply_hit(move: int, _token: int, hit_velocity: Vector3, weapon := Gear.ITEMS.Sword,
		_head := false, point := Vector3.INF, _axis := Vector3.ZERO, _blade: Node3D = null, _part := "",
		grade := Gear.Tailoring.NORMAL) -> void:
	if health <= 0 or not _present():
		return
	# The king can't be toppled or dismembered like a raider. His recovery
	# invites a counterattack from any weapon, including bare fists.
	var amount := Melee.DAMAGE if move == Melee.PUNCH else Blade.base_damage(weapon, grade)
	if Blade.is_trauma(move):
		amount = Blade.TRAUMA_DAMAGE
	if amount <= 0:
		return
	if not point.is_finite():
		point = global_position + Vector3.UP * 1.28 - global_basis.z * _radius
	$Impact.global_position = point
	var open := state == State.RECOVER
	model.gaze.flinch(global_basis.inverse() * hit_velocity.normalized(), open)
	sound.play(Sound.HIT if open else Sound.CLANG, point, -7.0, 0.86)
	take_damage(amount * (2 if open else 1), hit_velocity)


func _react_to_hit() -> void:
	model.hurt($Impact.global_position)


func _die(_impulse: Vector3) -> void:
	# The shared enemy base disables collision and AI immediately. Advance
	# only this final clip until the last embers leave the arena.
	assault.cancel()
	sound.silence()
	if is_instance_valid(target):
		# Make room for the falling horns after a point-blank kill.
		var away := -to_local(target.global_position)
		away.y = 0.0
		_recoil = away.normalized() * clampf(2.48 - away.length(), 0.0, 1.18)
	_begin(FALL)
	set_physics_process(true)


func _fall_apart(before: float, frame: float) -> void:
	model.position = _recoil * smoothstep(0.0, 40.0, frame)
	if before < 43.0 and frame >= 43.0:
		sound.play(Sound.TREAD, global_position, -1.0, 0.57)
		assault.impact.emit(global_position, 0.66)
		var tip := model.weapon_frame() * (Vector3.UP * Model.TIP)
		sound.play(Sound.CLANG, tip, -5.0, 0.46)
		var scrape := Eruption.sparks(43, 5.7, -13.1)
		scrape.position = assault.to_local(tip)
		assault.add_child(scrape)
	if before < 81.0 and frame >= 81.0:
		sound.play(Sound.FLARE, global_position, -4.0, 0.82)
		for right in [true, false]:
			var sparks := Eruption.sparks(146, 6.4, 1.6)
			sparks.position = assault.to_local(model.claw(right))
			sparks.lifetime = 1.4
			sparks.spread = 104.0
			assault.add_child(sparks)
	if before < 105.0 and frame >= 105.0:
		var last := Eruption.sparks(106, 3.9, 2.5)
		last.position = assault.to_local(model.mouth())
		last.explosiveness = 0.62
		last.lifetime = 1.02
		assault.add_child(last)
	_glow(smoothstep(60.0, 83.0, frame), smoothstep(82.0, 126.0, frame))
	if elapsed >= _duration - 0.00001:
		set_physics_process(false)
		# Hidden one-shot emitters can stop ticking before they signal finished.
		assault.cancel()
		footprints.set_process(false)
		if _embers:
			_embers.set_process(false)
		hide()
		burned_out.emit(global_position)
