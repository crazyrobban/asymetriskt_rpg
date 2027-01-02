extends RefCounted
## One cycle covers wind-up, contact and recovery. Replicas play the animation and sound without resolving damage.

const Timing := preload("res://player/attack_timing.gd")
const SwingSound := preload("res://player/swing_sound.tscn")
const Blade := preload("res://player/one_handed_blade.gd")
const Gear := preload("res://inventory/gear.gd")
const Stamina := preload("res://player/stamina.gd")
const PUNCH := -1
const IMPACT := 0.30
const RECOVERED := 0.8
const DAMAGE := 5
const REACH := 1.5
const CONTACT_SPEED := 5.0
const EFFECTIVE_MASS := 2.5

var armed: bool:
	get:
		return weapon_id != 0
var weapon_id := 0
var use_left := false
var casting := false
var _next_offhand := 0
var move := Blade.Move.LEFT
var _swing: AudioStreamPlayer3D = SwingSound.instantiate()
var _hit := false
var _openings: Dictionary[int, int] = {}
var _miss_pending := false
var _cancelled := false
var _deflected_at := -1.0
var _rogue: bool
var cooldown: float
var progress := 1.0
var timing: Timing


func _init(base_class: String, actor: Node3D) -> void:
	actor.add_child(_swing)
	_rogue = base_class == "Rogue"
	cooldown = attack_cooldown(0, _rogue)


static func attack_cooldown(weapon: int, rogue: bool) -> float:
	match weapon:
		Gear.ITEMS.Dagger, Gear.ITEMS.SecondDagger:
			return 0.53
		Gear.ITEMS.Staff, Gear.ITEMS.FireboltStaff:
			return 0.92
		Gear.ITEMS.Greatsword:
			return 1.10
		Gear.ITEMS.Greataxe:
			return 1.20
		Gear.ITEMS.Mace:
			return 0.96
		Gear.ITEMS.Sword, Gear.ITEMS.Axe:
			return 0.70 if rogue else 0.88
	return 0.40 if rogue else 0.65


static func stamina_cost(weapon: int) -> int:
	match weapon:
		Gear.ITEMS.Dagger, Gear.ITEMS.SecondDagger: return 6
		Gear.ITEMS.Sword: return 10
		Gear.ITEMS.Axe, Gear.ITEMS.Mace: return 12
		Gear.ITEMS.Staff, Gear.ITEMS.FireboltStaff: return 14
		Gear.ITEMS.Greatsword: return 20
		Gear.ITEMS.Greataxe: return 24
	return 4 # Unarmed


func begin(human, direction: int, stamina: Stamina, cast: bool) -> bool:
	var off: int = human.off_id if human.drawn_id else 0
	var paired := off in [Gear.ITEMS.SecondDagger, Gear.ITEMS.Staff]
	var alternate := paired and direction <= Blade.Move.STAB
	var left := alternate and _next_offhand == off
	var weapon: int = Gear.ITEMS.Staff if left and off == Gear.ITEMS.Staff else human.drawn_id
	# Charge only the actual striking hand. A rejected input must not switch
	# hands, reset recovery or broadcast a windup to the rest of the party.
	if not cast and not stamina.spend(stamina_cost(weapon)):
		return false
	_next_offhand = off if alternate and not left else 0
	start(weapon, direction, left)
	casting = cast
	return true


func start(weapon: int, direction := Blade.Move.LEFT, left := false,
		preview_times: Array = []) -> void:
	use_left = left
	casting = false
	weapon_id = weapon
	# Snapshot each enemy's opening at windup. A late impact can still qualify,
	# but another knockdown or another player's critical cannot reuse it.
	_openings.clear()
	if armed and direction == Blade.Move.OVERHEAD:
		for enemy in _swing.get_tree().get_nodes_in_group("enemies"):
			if enemy.opening() > 0:
				_openings[enemy.get_instance_id()] = enemy.opening()
	move = direction
	_hit = false
	_miss_pending = true
	_cancelled = false
	_deflected_at = -1.0
	var times := Timing.profile(weapon, move) if preview_times.is_empty() else preview_times
	timing = Timing.new(times) if not times.is_empty() else null
	cooldown = timing.total_ms / 1000.0 if timing else attack_cooldown(weapon_id, _rogue)
	progress = 0.0


func cancel() -> void:
	# Changing weapons cancels the strike but keeps the remaining cooldown.
	_cancelled = true


func phase_progress() -> float:
	return timing.pose_at(progress) if timing else progress


func deflect() -> void:
	var pose := phase_progress()
	if armed and not _cancelled and not _hit and pose >= Blade.WINDUP and pose <= Blade.FOLLOW:
		_deflected_at = pose


func pose_progress(has_weapon: bool) -> float:
	if _cancelled or armed != has_weapon:
		return 1.0
	if _deflected_at < 0.0:
		return phase_progress()
	# Recoil along the incoming arc, easing back to the ready pose. Only the
	# visual clock reverses. Keep the hit, cooldown and movement lock intact.
	var pose := phase_progress()
	if pose >= RECOVERED:
		return 1.0
	var remaining := (RECOVERED - pose) / (RECOVERED - _deflected_at)
	return _deflected_at * remaining * remaining


func locks_movement() -> bool:
	return armed and not _cancelled and phase_progress() < Blade.READY


func advance(delta: float) -> bool:
	# The previous tick has resolved punch contact. For a sword, allow the
	# full blade sweep near targets before deciding whether it missed.
	if _miss_pending and not _cancelled and not _hit and phase_progress() >= IMPACT:
		if not armed or phase_progress() >= Blade.FOLLOW or not _target_in_reach():
			_swing.play()
			_miss_pending = false
	var previous := progress
	progress = minf(1.0, progress + delta / cooldown)
	if is_equal_approx(progress, 1.0):
		progress = 1.0
	return not _cancelled and not armed and previous < IMPACT and progress >= IMPACT


func _target_in_reach() -> bool:
	# Leave room for both actors to move during the rest of the swing.
	for enemy in _swing.get_tree().get_nodes_in_group("enemies"):
		if enemy.health > 0 and _swing.global_position.distance_squared_to(enemy.global_position) < 16.0:
			return true
	return false


func punch(player: CharacterBody3D, forward: Vector3) -> void:
	# Resolve just one target at contact, not when the button was pressed.
	var closest: CharacterBody3D
	var distance := REACH
	for enemy in player.target_lock.aim_targets():
		var offset: Vector3 = enemy.global_position - player.global_position
		var separation := offset.length()
		if enemy.health <= 0 or separation > distance or absf(offset.y) > 0.85:
			continue
		offset.y = 0.0
		if forward.dot(offset.normalized()) < 0.72:
			continue
		var chest := minf(1.0, enemy.melee_height * 0.75) if "melee_height" in enemy else 1.0
		var ray := PhysicsRayQueryParameters3D.create(player.global_position + Vector3.UP,
			enemy.global_position + Vector3.UP * chest, 1, [player.get_rid()])
		var hit := player.get_world_3d().direct_space_state.intersect_ray(ray)
		if hit.get("collider") == enemy:
			closest = enemy
			distance = separation
	if closest:
		_hit = true
		closest.receive_hit(PUNCH, 0, forward * CONTACT_SPEED)


func in_contact_window() -> bool:
	# Wait for the point to accelerate out of the chamber before a thrust can hit.
	var contact := Blade.THRUST_CONTACT if Blade.is_stab(move) or move == Blade.Move.LOW_TRAUMA else Blade.WINDUP
	var pose := phase_progress()
	return armed and not _cancelled and not _hit and pose >= contact and pose <= Blade.FOLLOW


func _weapon_trace(space: PhysicsDirectSpaceState3D, query: PhysicsRayQueryParameters3D) -> Dictionary:
	return space.intersect_ray(query)


func strike_with_weapon(player: CharacterBody3D, previous: Transform3D, current: Transform3D, delta: float) -> void:
	if not in_contact_window():
		return
	if casting:
		# Use the animated crystal's position at the start of the thrust.
		# A cast cannot also strike the enemy for a second melee hit.
		_hit = true
		player.firebolts.cast()
		return
	# Trace only the striking surface through the space between frames.
	var space := player.get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.new()
	query.exclude = [player.get_rid()]
	query.collision_mask = 1
	query.hit_from_inside = true
	if previous.origin.distance_to(current.origin) > 2.0:
		# A respawn must not sweep the weapon across the map.
		return
	# Only the flanged head strikes. Keep the dagger trace inside its short blade.
	var start_distance := Blade.GUARD
	var end_distance := Blade.TIP
	var edge := Vector3.ZERO
	if weapon_id == Gear.ITEMS.Axe:
		start_distance = 0.40
		end_distance = 0.70
		edge = Vector3(0.256, 0.54, 0)
	elif weapon_id & Gear.STAVES:
		# Let the visible shaft hit at close range. Leave the grip and
		# lower haft out of the trace in either hand.
		start_distance = 0.28 - player.model.human.grip_slide
		end_distance = 1.161
	elif weapon_id == Gear.ITEMS.Greatsword:
		start_distance = 0.18
		end_distance = 1.57
	elif weapon_id == Gear.ITEMS.Greataxe:
		start_distance = 0.69
		end_distance = 1.216
		edge = Vector3(0.317, 0.91, 0)
	elif weapon_id == Gear.ITEMS.Mace:
		start_distance = 0.546
		end_distance = 0.816
	elif weapon_id == Gear.ITEMS.Dagger:
		start_distance = 0.15
		end_distance = 0.492
	var tip := Vector3.UP * end_distance
	var distance := (current * tip).distance_to(previous * tip)
	var samples := maxi(1, ceili(distance / 0.1))
	for i in samples:
		var pose := previous.interpolate_with(current, float(i + 1) / samples)
		query.from = pose * (Vector3.UP * start_distance)
		query.to = pose * tip
		var hit := _weapon_trace(space, query)
		if hit.is_empty() and edge != Vector3.ZERO:
			query.from = pose * (Vector3(-edge.x if weapon_id == Gear.ITEMS.Greataxe else 0.0, edge.y, 0))
			query.to = pose * edge
			hit = _weapon_trace(space, query)
		if hit.is_empty() or not hit.collider.is_in_group("enemies"):
			continue
		var point: Vector3 = pose.affine_inverse() * hit.position
		var velocity := (current * point - previous * point) / delta
		var token: int = _openings.get(hit.collider.get_instance_id(), 0)
		var head: bool = hit.collider.touches_head(query.from, query.to)
		var blade: Node3D = player.model.human.off_weapon if use_left else player.model.human.weapon
		hit.collider.receive_hit(move, token, velocity, weapon_id, head, hit.position,
				(query.to - query.from).normalized(), blade)
		_hit = true
		return
