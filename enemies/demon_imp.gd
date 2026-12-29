extends "res://enemies/melee_enemy.gd"

signal weapon_deflected

const Ragdoll := preload("res://enemies/imp_ragdoll.gd")
const Recoil := preload("res://enemies/imp_recoil.gd")
const FLESH := preload("res://assets/audio/combat/hit_flesh.ogg")
const CLANG := preload("res://assets/audio/combat/hit_armor_2.ogg")
# Two 0.70 m steps in 12 frames at 30 fps.
const STRIDE_SPEED := 3.5
const RETREAT_DISTANCE := 1.35
const STRIKES := [Blade.Move.LEFT, Blade.Move.RIGHT, Blade.Move.OVERHEAD, Blade.Move.STAB]
const NOTICE_TIME := 0.15
const DEFENSE_COOLDOWN := 2.2
const GUARD_UP := 0.08
const GUARD_DOWN := 0.50

@export var dodge_next := false

var remains: Ragdoll
var _watched: CharacterBody3D
var _cooldown := 0.0
var _retreat := Vector3.ZERO

@onready var hit_sound: AudioStreamPlayer3D = $Model/HitFlesh
@onready var animation: AnimationPlayer = $Model/AnimationPlayer
@onready var rig: Skeleton3D = $Model/ImpRig/Skeleton3D
@onready var recoil := Recoil.new(rig, animation.get_animation(&"Hit"))


func _ready() -> void:
	preload("res://game_data/game_rules.gd").apply_npc(self, "imp")
	var body := rig.get_node("Cinder") as MeshInstance3D
	body.material_override = preload("res://enemies/imp_finish.tres")
	# Keep detail up close and use the imported mesh LODs earlier in a pack.
	body.lod_bias = 0.13
	rig.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_PHYSICS
	rig.add_child(recoil)
	animation.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	animation.play(&"Idle")


func _fight(delta: float, offset: Vector3, distance: float) -> void:
	if _watched != target:
		_watch_target()
	# Leave a surprise opening when acquiring a player or returning from idle.
	_cooldown = maxf(NOTICE_TIME if state == State.IDLE else 0.0, _cooldown - delta)
	if state != State.GUARD and state != State.BACKSTEP:
		super._fight(delta, offset, distance)
		return
	if state == State.BACKSTEP:
		# The feet leave the ground after anticipation and land on frame 9.
		var step := smoothstep(0.025, 0.30, elapsed) - smoothstep(0.025, 0.30, elapsed - delta)
		velocity = _retreat * (step / delta)
	if not animation.is_playing():
		state = State.CHASE
		elapsed = 0.0


func _watch_target() -> void:
	if _watched and _watched.has_signal("attack_started") and _watched.attack_started.is_connected(_on_attack):
		_watched.attack_started.disconnect(_on_attack)
	_watched = target
	if target.has_signal("attack_started") and target.has_method("strike_direction"):
		target.attack_started.connect(_on_attack)


func _on_attack(weapon: int, move: int, _origin: Vector3, _left: bool) -> void:
	# Only the beginning of a windup can be cancelled. Sweeps pass under the guard.
	if _cooldown > 0.0 or not is_physics_processing() or not target or _watched != target:
		return
	if state != State.CHASE and not (state == State.SWING and elapsed < windup / 3.0):
		return
	if move not in STRIKES:
		return
	var away := global_position - target.global_position
	var reach_limit := 1.55 if weapon in [0, Gear.ITEMS.Dagger, Gear.ITEMS.SecondDagger] else 2.2
	if absf(away.y) > 0.85 or away.length_squared() > reach_limit * reach_limit:
		return
	away.y = 0.0
	away = away.normalized()
	if global_basis.z.dot(away) < 0.5 or target.strike_direction().dot(away) < 0.5:
		return
	var sight := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.95,
			target.global_position + Vector3.UP, collision_mask, [get_rid(), target.get_rid()])
	if not get_world_3d().direct_space_state.intersect_ray(sight).is_empty():
		return

	var can_guard := _light_weapon(weapon)
	if (dodge_next or not can_guard) and _can_retreat(away):
		state = State.BACKSTEP
		_retreat = away * RETREAT_DISTANCE
		animation.play(&"Backstep", 0.05)
	elif can_guard:
		state = State.GUARD
		animation.play(&"Guard", 0.05)
	else:
		return
	rotation.y = atan2(away.x, away.z)
	dodge_next = state == State.GUARD
	_cooldown = DEFENSE_COOLDOWN
	elapsed = 0.0


func _can_retreat(away: Vector3) -> bool:
	# Sweep the actual body and check the floor under the path and rear foot.
	if test_move(global_transform, away * RETREAT_DISTANCE):
		return false
	var space := get_world_3d().direct_space_state
	for distance in [RETREAT_DISTANCE * 0.5, RETREAT_DISTANCE + _radius]:
		var foot: Vector3 = global_position + away * distance
		var floor_ray := PhysicsRayQueryParameters3D.create(foot + Vector3.UP * 0.2,
				foot + Vector3.DOWN * 0.2, collision_mask, [get_rid()])
		var surface := space.intersect_ray(floor_ray)
		if surface.is_empty() or surface.normal.y < 0.75:
			return false
	return true


func _light_weapon(weapon: int) -> bool:
	return Gear.WEAPON_DAMAGE.has(weapon) and not (weapon & Gear.HEAVY)


func _damage_hit(move: int, token: int, hit_velocity: Vector3, weapon: int, head: bool) -> void:
	# Decide at contact. A backstep never disables collision or grants immunity.
	if state == State.GUARD and elapsed >= GUARD_UP and elapsed <= GUARD_DOWN \
			and move in STRIKES and _light_weapon(weapon) \
			and target and global_basis.z.dot(target.global_position.direction_to(global_position)) >= 0.5:
		animation.play(&"Deflect", 0.018)
		$Impact.restart()
		weapon_deflected.emit()
		hit_sound.stream = CLANG
		hit_sound.play()
		strike.emit("Imp blocked")
		return
	super._damage_hit(move, token, hit_velocity, weapon, head)


func _react_to_hit() -> void:
	if state in [State.GUARD, State.BACKSTEP]:
		state = State.CHASE
		elapsed = 0.0
		velocity = Vector3.ZERO
	hit_sound.stream = FLESH
	hit_sound.play()
	recoil.play()


func _die(impulse: Vector3) -> void:
	remove_from_group("enemies")
	animation.pause()
	recoil.active = false
	remains = Ragdoll.new()
	remains.name = "FallenImp"
	get_tree().current_scene.add_child(remains)
	$Model.reparent(remains)
	# Play on the reparented model so removing the enemy cannot cut off the impact.
	hit_sound.stream = FLESH
	hit_sound.play()
	remains.start(rig, impulse, velocity)
	queue_free()


func _animate(_delta: float) -> void:
	if state in [State.GUARD, State.BACKSTEP]:
		return
	# Continue the same chop through impact and the start of recovery.
	if state == State.SWING:
		if animation.current_animation != &"Attack":
			animation.play(&"Attack", 0.08)
	elif state == State.RECOVER and animation.current_animation == &"Attack":
		return
	elif state == State.CHASE and velocity.length_squared() > 0.01:
		if animation.current_animation != &"Walk":
			animation.play(&"Walk", 0.1, chase_speed / STRIDE_SPEED)
			# Offset the run cycle so a pack doesn't march in lockstep.
			animation.seek(fmod(get_index() * 0.15, animation.current_animation_length))
	elif animation.current_animation != &"Idle":
		animation.play(&"Idle", 0.12)
