extends "res://enemies/imp_actor.gd"

signal weapon_deflected

const STRIKES := [Blade.Move.LEFT, Blade.Move.RIGHT, Blade.Move.OVERHEAD, Blade.Move.STAB]
const NOTICE_TIME := 0.15
const DEFENSE_COOLDOWN := 2.2
const GUARD_UP := 0.08
const GUARD_DOWN := 0.50

@export var dodge_next := false

var _watched: CharacterBody3D
var _cooldown := 0.0
var _retreat := Vector3.ZERO


func _ready() -> void:
	preload("res://game_data/game_rules.gd").apply_npc(self, "imp")
	super._ready()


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
	if in_stasis or _cooldown > 0.0 or not is_physics_processing() or not target or _watched != target:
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


func _light_weapon(weapon: int) -> bool:
	return Gear.WEAPON_DAMAGE.has(weapon) and not (weapon & Gear.HEAVY)


func _damage_hit(move: int, token: int, hit_velocity: Vector3, weapon: int, head: bool) -> void:
	# Decide at contact. A backstep never disables collision or grants immunity.
	if not in_stasis and state == State.GUARD and elapsed >= GUARD_UP and elapsed <= GUARD_DOWN \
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
	super._react_to_hit()
