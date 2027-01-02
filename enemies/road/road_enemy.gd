extends "res://enemies/melee_enemy.gd"
## Shared pursuit, combat windows and knockdown rules with a skinned model.
## The contact frame marks the bite, blade pass or release at 30 fps.

signal landed(point: Vector3, weight: float)
signal hurt

const Motion := preload("res://enemies/road/motion.gd")
const Blood := preload("res://enemies/gore/blood.gd")
const CLANG := preload("res://assets/audio/combat/hit_armor.ogg")
const FLESH := preload("res://assets/audio/combat/hit_flesh.ogg")
const SWISH := preload("res://assets/audio/combat/attack_woosh_in_air_05.ogg")

@export var contact_frame := 17
@export var alternate_frame := 21
@export var attack_name := "Slash"
@export var alternate_name := "Chop"
@export var body_height := 1.24
@export var body_radius := 0.27
@export var blade_tip := Vector3.ZERO
@export var muzzle_length := 0.0
# Radius of the swept edge around the authored contact pose, in metres.
# A lateral cut travels farther in a frame than a thrust or bite.
@export var strike_radius := Vector2(0.39, 0.11)
@export var action_sound: AudioStream = SWISH
@export var action_pitch := 1.0
@export var sound_lead := 0.08
@export var release_sound: AudioStream

var melee_height: float:
	get:
		return 2.0 * body_radius if state == State.PRONE else body_height

var motion: Motion
# The North Road adds a home position, a leash and replicated movement.
var patrol: Callable
var wetness := 0.0
var _fall_time := 0.0
var _last_swing := -1.0
var _next_alternate := false
var _feet := preload("res://player/footsteps.gd").new()
var _foot_bones: Array[int] = []
var _lift := Vector2.ZERO
var _hit_direction := Vector3.ZERO
var _drift := Vector3.ZERO


func _enter_tree() -> void:
	# The inherited controller measures this shape in its onready fields.
	$Collision.shape.height = body_height
	$Collision.shape.radius = body_radius
	$Collision.position.y = body_height * 0.5
	$Action.position.y = body_height * 0.71
	$Release.position.y = body_height * 0.8
	$Impact.position = Vector3(0, body_height * 0.65, -body_radius)


func _ready() -> void:
	motion = Motion.new($Model, blade_tip)
	motion.rig.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_PHYSICS
	motion.rig.add_child(motion)
	$Action.stream = action_sound
	$Release.stream = release_sound
	if muzzle_length > 0.0 or not blade_tip.is_zero_approx():
		strike.connect(_contact_sound)
	add_child(_feet)
	# The rat bounds in pairs. A wolf lands on opposite diagonals.
	var feet := ["Foot.L", "Foot.R"]
	if has_node("Flank"):
		feet = ["Paw.L", "Foot.L"] if body_height < 1.0 else ["Paw.L", "Paw.R"]
	for bone: String in feet:
		_foot_bones.append(motion.rig.find_bone(bone))
	choose_strike(false)


func rainfall(strength: float, delta: float) -> void:
	wetness = move_toward(wetness, strength, delta * (0.25 if strength > wetness else 0.085))
	var skin: MeshInstance3D = motion.rig.get_node("Skin")
	skin.set_instance_shader_parameter(&"rain_wetness", snappedf(wetness, 0.02))


func choose_strike(alternate: bool) -> void:
	motion.swing = Motion.ALTERNATE if alternate else Motion.ATTACK
	windup = (alternate_frame if alternate else contact_frame) / Motion.FPS
	$Action.pitch_scale = action_pitch * (0.92 if alternate else 1.0)
	_last_swing = -1.0
	recovery = motion.swing_length - windup + 0.29


func combat_hint() -> String:
	if state == State.SWING:
		return alternate_name if motion.swing == Motion.ALTERNATE else attack_name
	if state == State.RECOVER:
		return "Recovering"
	return ""


func _physics_process(delta: float) -> void:
	if health > 0:
		if not is_instance_valid(target):
			target = null
		super(delta)
		return
	# Death disables combat immediately. Only finish the fall, then let
	# the encounter own this static body until the player retries.
	fall_pose(minf(_fall_time + delta, motion.fall_length))
	motion.expression(delta, true)
	$Model.position = _drift * smoothstep(0.0, 0.45, _fall_time)
	if _fall_time >= motion.fall_length:
		set_physics_process(false)


func _advance_pursuit(delta: float) -> void:
	if patrol.is_valid():
		patrol.call(delta)
	else:
		super(delta)


func _fight(delta: float, offset: Vector3, distance: float) -> void:
	if state == State.SWING and elapsed >= windup - 0.00001:
		# Resolve contact on the same tick as the authored pose, including
		# a physics step that straddled the impact time.
		elapsed = windup
		swing(windup)
		if not _touches_player() or not _line_clear():
			state = State.RECOVER
			elapsed = 0.0
			strike.emit("Miss")
			return
		# Check the guard before the strike could break the shield.
		var worn: int = target.model.human.equipment
		var steel: int = worn & Gear.SLOT_MASKS.Shirt & ~Gear.ITEMS.Shirt
		var parry: bool = target.is_blocking and target.model.human.drawn_id != 0
		$Contact.stream = CLANG if steel or parry else FLESH
	super(delta, offset, distance)


func _touches_player() -> bool:
	var body: CollisionShape3D = target.get_node_or_null("Collision")
	if not body or not body.shape is CapsuleShape3D:
		return true # Other targets use the standard reach and facing checks.
	var capsule: CapsuleShape3D = body.shape
	var half := body.global_basis.y * (0.5 * capsule.height - capsule.radius)
	var line := motion.contact_line(muzzle_length)
	var centre := body.global_position
	var pair := Geometry3D.get_closest_points_between_segments(
			line[0], line[1], centre - half, centre + half)
	$Contact.global_position = pair[0]
	var width := strike_radius.y if motion.swing == Motion.ALTERNATE else strike_radius.x
	return pair[0].distance_squared_to(pair[1]) <= pow(capsule.radius + width, 2)


func _contact_sound(outcome: String) -> void:
	if outcome in ["Miss", "Dodged"]:
		return
	var sound := $Contact as AudioStreamPlayer3D
	if sound.stream == CLANG:
		$Contact/Sparks.restart()
	sound.play()


func _line_clear() -> bool:
	var start := global_position + Vector3.UP * (_height * 0.68)
	var end := target.global_position + Vector3.UP
	var ray := PhysicsRayQueryParameters3D.create(start, end, collision_mask, [get_rid(), target.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _animate(delta: float) -> void:
	motion.expression(delta)
	if state in [State.PRONE, State.RISING]:
		return
	_fall_time = 0.0
	if state == State.SWING:
		if is_zero_approx(elapsed) and motion.swing != Motion.POUNCE:
			choose_strike(_next_alternate)
			_next_alternate = not _next_alternate
		swing(elapsed)
	elif state == State.RECOVER and elapsed + windup < motion.swing_length:
		swing(windup + elapsed)
	elif state == State.CHASE and velocity.length_squared() > 0.01:
		var forward := -global_basis.z.dot(velocity)
		stride(delta, forward / chase_speed)
	else:
		motion.idle(delta)


func stride(delta: float, pace: float) -> void:
	# Two planted beats per loop in either direction. A change of pace
	# cannot double-trigger a foot that's still on the ground.
	var anim := motion.player
	var previous := -1
	if anim.current_animation == Motion.RUN:
		previous = floori(anim.current_animation_position * 2.0 / anim.current_animation_length)
	motion.move(delta, pace)
	var foot := floori(anim.current_animation_position * 2.0 / anim.current_animation_length) % 2
	if previous != foot:
		var point := motion.rig.get_bone_global_pose(_foot_bones[foot]).origin
		_feet.voices[foot].pitch_scale = clampf(1.38 / body_height, 0.93, 1.42)
		_feet.plant(foot, motion.rig.to_global(point), -global_basis.z, -16.0 if body_height < 1.0 else -12.0)


func swing(seconds: float) -> void:
	# Use the same cues in the guide. Never fire a projectile from a preview.
	if motion.player.current_animation != motion.swing or seconds < _last_swing:
		_last_swing = -1.0
		_lift = Vector2.ZERO
	var lead := maxf(windup - sound_lead, 0.0)
	if _last_swing < lead and seconds >= lead:
		$Action.play()
	if release_sound and _last_swing < windup and seconds >= windup:
		$Release.play()
	_last_swing = seconds
	motion.attack(seconds, windup)
	if seconds > 0.10:
		_land_steps()


func _land_steps() -> void:
	# Follow the feet through a pounce, forward lunge and recovery. Each
	# lifted foot can only land once, even if the contact pose is held.
	var rig := motion.rig
	for i in _foot_bones.size():
		var bone := _foot_bones[i]
		var point := rig.get_bone_global_pose(bone).origin
		var high := point.y - rig.get_bone_global_rest(bone).origin.y
		_lift[i] = maxf(high, _lift[i])
		if high > 0.012 or _lift[i] < 0.063:
			continue
		var force := smoothstep(0.06, 0.32, _lift[i])
		_lift[i] = 0.0
		var foot := rig.to_global(point)
		_feet.voices[i].pitch_scale = clampf(1.33 / body_height, 0.84, 1.42)
		_feet.plant(i, foot, -global_basis.z, lerpf(-16.0, -9.0, force))
		if force > 0.28:
			landed.emit(Vector3(foot.x, global_position.y, foot.z), force * 0.37)


func apply_hit(move: int, token: int, hit_velocity: Vector3, weapon := Gear.ITEMS.Sword,
		head := false, point := Vector3.INF, _axis := Vector3.ZERO, blade: Node3D = null,
		_part := "") -> void:
	if health <= 0:
		return
	if not point.is_finite():
		point = $Collision.global_position - global_basis.z * _radius
	$Impact.global_position = point
	_hit_direction = global_basis.inverse() * hit_velocity.normalized()
	var before := health
	_damage_hit(move, token, hit_velocity, weapon, head)
	# These rigs have no severable imp or raider parts. Keep the shared
	# blade stain and blood effect only for a damaging cut.
	if health >= before or move == Melee.PUNCH or not Gore.EDGES.has(weapon):
		return
	if get_node("/root/Preferences").values.gore:
		Gore.stain(blade, weapon)
		Blood.spray(get_tree().current_scene, point, hit_velocity.normalized(), hit_velocity.length())


func _react_to_hit() -> void:
	recoil(_hit_direction.x)
	hurt.emit()


func recoil(side := 0.0) -> void:
	$Hit.position = $Impact.position
	$Hit.play()
	if state == State.PRONE:
		$Action.stop()
	elif state != State.RISING:
		motion.flinch(side)


func _fall(amount: float) -> void:
	var progress := minf(elapsed / 0.52, 1.0) if state == State.PRONE else amount
	fall_pose(progress * motion.fall_length)
	$Collision.rotation.x = -PI * 0.5 * progress
	$Collision.position.y = lerpf(_height * 0.5, _radius, progress)
	$Impact.position.y = lerpf(_height * 0.65, _radius, progress)
	if has_node("Flank"):
		$Flank.position.y = lerpf(0.61 * _height, $Flank.shape.radius, progress)


func fall_pose(at: float) -> void:
	# The body lands just before the bounce in each Fall action. Sample
	# this event once, including a sweep followed by a finishing blow.
	var touchdown := motion.fall_length * 0.59
	var contact := _fall_time < touchdown and at >= touchdown
	_fall_time = at
	motion.fall(at)
	if contact:
		var chest := motion.rig.find_bone(&"Chest")
		var point := motion.rig.to_global(motion.rig.get_bone_global_pose(chest).origin)
		var weight := clampf((body_height - 0.65) * 0.8 + (body_radius - 0.3) * 4.2, 0.15, 1.0)
		_feet.voices[0].pitch_scale = lerpf(0.81, 0.49, weight)
		_feet.plant(0, point, -global_basis.z, lerpf(-9.0, -3.0, weight))
		landed.emit(Vector3(point.x, global_position.y, point.z), weight)


func _stop_fighting() -> void:
	remove_from_group("enemies")
	$Action.stop()
	$Hit.position = $Impact.position
	$Hit.play()
	if has_node("Flank"):
		$Flank.set_deferred("disabled", true)
	motion.expression(0.0, true)


func _die(impulse: Vector3) -> void:
	_stop_fighting()
	if is_zero_approx(_fall_time):
		_drift = (global_basis.inverse() * impulse * 0.004).limit_length(0.42)
		_drift.y = 0.0
	velocity = Vector3.ZERO
	motion.fall(_fall_time)
	set_physics_process(true)
