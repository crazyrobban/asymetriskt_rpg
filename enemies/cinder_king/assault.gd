extends Node3D
## A committed attack never turns after the warning appears. All frame
## numbers are in the Blender timeline, independent of the physics rate.

signal impact(point: Vector3, strength: float)

const Model := preload("res://enemies/cinder_king/model.gd")
const Sigil := preload("res://enemies/cinder_king/sigil.gd")
const Meteor := preload("res://enemies/cinder_king/falling_fire.gd")
const Eruption := preload("res://enemies/cinder_king/eruption.gd")
const Sound := preload("res://enemies/cinder_king/sound.gd")
const Ribbon := preload("res://enemies/warband/ribbon.gd")

const REAP := &"Reap"
const SUNDER := &"Sunder"
const ASHFALL := &"Ashfall"
const REACH := 6.0
const WIDTH := 1.15
const LENGTH := 16.0
const FIRST_BREAK := 6.05
const CUT := 35.0
const SLAM := 50.0
const CRACK := 20.0
const LAUNCH := [34.0, 57.0, 81.0]
const OPEN := {REAP: 51.0, SUNDER: 72.0, ASHFALL: 109.0}
const DAMAGE := {REAP: 36, SUNDER: 46, ASHFALL: 18}

var move: StringName
var frame := 0.0
var charge := 0.0
# Optional perimeter for the warning graphics, in world X, Z and radius.
var floor_circle := Vector3.ZERO
var _victim: CharacterBody3D
var _furious := false
var _mark: Sigil
var _blade: Transform3D
var _trail: Ribbon
var _spent := false
var _length := 0.0
var _broken := 0.0
var _next_spike := 1.28
var _rain: Array[Meteor] = []
var _hits := 0
var _result := ""

@onready var _king: CharacterBody3D = get_parent()
@onready var _rig: Model = $"../Model"
@onready var _sound: Sound = $"../Sound"


func begin(action: StringName, victim: CharacterBody3D, furious: bool) -> void:
	move = action
	_victim = victim
	_furious = furious
	frame = 0.0
	charge = 0.0
	_spent = false
	_hits = 0
	_broken = 0.0
	_next_spike = 1.28
	if move == ASHFALL:
		_sound.play(Sound.GROWL, global_position + Vector3.UP * 3.5, -7.0, 1.12)
		return
	if move == REAP:
		_mark = Sigil.new(Sigil.Form.ARC, REACH)
		_sound.play(Sound.RING, _rig.weapon_frame().origin, -8.0, 0.64)
	else:
		_length = _free_distance(-global_basis.z, LENGTH)
		_mark = Sigil.new(Sigil.Form.FISSURE, WIDTH, _length)
		_sound.play(Sound.GROWL, global_position + Vector3.UP * 3.5, -5.0, 0.76)
	add_child(_mark)
	_mark.pin(global_transform, floor_circle)
	_blade = _rig.weapon_frame()
	_trail = Ribbon.new(Color(1.0, 0.23, 0.016, 0.66))
	add_child(_trail)


func cancel() -> void:
	# Synchronous cancellation prevents delayed volleys after defeat or leash.
	for child in get_children():
		child.hide()
		child.queue_free()
	_rain.clear()
	_trail = null
	_mark = null
	_victim = null
	move = &""
	charge = 0.0


func tracking(hero: CharacterBody3D) -> bool:
	return _victim == hero


func advance(now: float) -> void:
	var before := frame
	frame = now
	_result = ""
	match move:
		REAP:
			_reap(before)
		SUNDER:
			_sunder(before)
		ASHFALL:
			_ashfall(before)
	# A listener can kill the attacker during a counter. Finish updating
	# the live projectile list before publishing any combat result.
	if _result and move:
		_king.strike.emit(_result)


func recovering() -> bool:
	return frame >= OPEN[move]


func windup() -> float:
	return minf(1.0, frame / (CUT if move == REAP else SLAM))


func _free_distance(direction: Vector3, length: float, origin := global_position) -> float:
	var from := origin + Vector3.UP
	var ray := PhysicsRayQueryParameters3D.create(from, from + direction * length, _king.collision_mask,
			[_king.get_rid(), _victim.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	return from.distance_to(hit.position) if hit else length


func _clear_path(a: Vector3, b: Vector3) -> bool:
	var offset := b - a
	offset.y = 0.0
	var distance := offset.length()
	return distance < 0.01 or _free_distance(offset / distance, distance, a) >= distance - 0.01


func _hit() -> void:
	_spent = true
	if _victim.dodge.evading:
		_result = "Dodged"
		return
	var before: int = _victim.health
	var guarding: bool = _victim.is_blocking
	var point := _victim.global_position + Vector3.UP
	var deflected: bool = guarding and _victim.model.human.drawn_id != 0
	if deflected:
		var guard: Node3D = _victim.model.human.weapon
		if not _victim.drawn_shield.is_empty():
			guard = _victim.model.human.off_weapon
		point = guard.global_position
		var sparks := Eruption.sparks(24, 4.0, -12.0)
		sparks.position = to_local(point)
		sparks.lifetime = 0.41
		add_child(sparks)
	_victim.take_damage(DAMAGE[move])
	var lost: int = before - _victim.health
	_result = "Blocked" if lost == 0 else "-%d HP" % lost
	_sound.play(Sound.CLANG if deflected else Sound.HIT, point, -6.5, 0.79)


func _trace(first: float, last: float) -> void:
	if not _trail or frame < first:
		return
	if frame > last:
		_trail.fade()
		_trail = null
		return
	var blade := _rig.weapon_frame()
	_trail.trace(blade * (Vector3.UP * Model.GUARD), blade * (Vector3.UP * Model.TIP))


func _crosses_player(blade: Transform3D) -> bool:
	var collision: CollisionShape3D = _victim.get_node("Collision")
	var capsule: CapsuleShape3D = collision.shape
	var axis := collision.global_basis.y * (0.5 * capsule.height - capsule.radius)
	var top := collision.global_position + axis
	var bottom := collision.global_position - axis
	var tip := Vector3.UP * Model.TIP
	var travel := (_blade * tip).distance_to(blade * tip)
	var count := maxi(1, ceili(travel / 0.21))
	for i in count:
		var pose := _blade.interpolate_with(blade, float(i + 1) / count)
		# Include the pommel and gauntlets so standing against his belly
		# cannot put a player inside the entire arc of a close-range swing.
		var nearest := Geometry3D.get_closest_points_between_segments(
				pose * (Vector3.DOWN * 0.27), pose * tip, bottom, top)
		if nearest[0].distance_to(nearest[1]) <= capsule.radius + 0.29:
			return true
	return false


func _reap(before: float) -> void:
	charge = smoothstep(0.0, 34.0, frame) * (1.0 - smoothstep(45.0, 61.0, frame))
	_trace(34.0, 50.0)
	if before < 34.0 and frame >= 34.0:
		_sound.play(Sound.SWISH, _blade.origin, -2.0, 0.63)
	if _mark:
		_mark.advance(windup(), (frame - CUT) / 13.0)
		if frame >= 49.0:
			_mark.queue_free()
			_mark = null
	var blade := _rig.weapon_frame()
	if not _spent and frame >= CUT and before < 50.0:
		var p := to_local(_victim.global_position)
		var d := Vector2(p.x, p.z).length()
		# A taller or airborne hero must also be safe beyond the marked arc.
		if -p.z >= maxf(0.0, p.x) * Sigil.LEAD_SLOPE and d <= REACH and _crosses_player(blade):
			if _clear_path(global_position, _victim.global_position):
				_hit()
	_blade = blade
	if before < 51.0 and frame >= 51.0 and not _spent:
		_result = "Miss"


func _sunder(before: float) -> void:
	charge = smoothstep(4.0, 45.0, frame) * (1.0 - smoothstep(50.0, 76.0, frame))
	_trace(42.0, 51.0)
	if before < 43.0 and frame >= 43.0:
		_sound.play(Sound.SWISH, _rig.weapon_frame().origin, -4.0, 0.76)
	if _mark:
		_mark.advance(windup(), _broken / maxf(0.01, _length))
	if frame < SLAM or before >= SLAM + CRACK:
		return
	# A closing gate can cut off the advancing wave. Never erase a spent
	# segment or extend the lane beyond its original warning.
	_length = maxf(_broken, _free_distance(-global_basis.z, _length))
	if before < SLAM:
		var point := to_global(Vector3.FORWARD * minf(FIRST_BREAK, _length))
		_sound.play(Sound.RUPTURE, point, -3.0, 0.94)
		impact.emit(point, 1.0)
		if move != SUNDER:
			return
	var front := minf(_length, lerpf(FIRST_BREAK, LENGTH, (frame - SLAM) / CRACK))
	while _next_spike <= front:
		var at := to_global(Vector3(sin(_next_spike * 3.7) * 0.12, 0.0, -_next_spike))
		erupt(at, WIDTH, 1.75 + 0.53 * sin(_next_spike * 12.0), true)
		_next_spike += 0.94
	if not _spent:
		var point := to_local(_victim.global_position)
		if absf(point.x) <= WIDTH and absf(point.y) <= 1.45 and -point.z >= _broken and -point.z <= front \
				and _clear_path(global_position, _victim.global_position):
			_hit()
	_broken = front
	if front >= _length and _mark:
		_mark.queue_free()
		_mark = null
		if not _spent:
			_result = "Miss"
			_spent = true


func _ashfall(before: float) -> void:
	charge = 0.0
	for wave in LAUNCH.size():
		var beat: float = LAUNCH[wave]
		charge = maxf(charge, smoothstep(beat - 19, beat, frame) * (1.0 - smoothstep(beat, beat + 5, frame)))
		if before < beat and frame >= beat:
			_launch(wave)
	for i in range(_rain.size() - 1, -1, -1):
		var ball := _rain[i]
		if not ball.advance(frame):
			continue
		var point := ball.landing
		erupt(point, Meteor.RADIUS, 3.6)
		if _hits & (1 << ball.wave) == 0:
			var p := _victim.global_position - point
			if absf(p.y) < 1.65 and Vector2(p.x, p.z).length() <= Meteor.RADIUS \
					and _clear_path(point, _victim.global_position):
				_hits |= 1 << ball.wave
				_hit()
		# Each wing beat can only hit once, even with multiple landing points.
		if i == 0 or _rain[i - 1].wave != ball.wave:
			_sound.play(Sound.FLARE, point, -4.0, 0.92 + 0.07 * ball.wave)
			impact.emit(point, 0.58)
			if move != ASHFALL:
				return
			if _hits & (1 << ball.wave) == 0:
				_result = "Miss"
		_rain.remove_at(i)
		ball.queue_free()


func _launch(wave: int) -> void:
	var point := _victim.global_position
	point.y = global_position.y
	var side := (point - global_position).cross(Vector3.UP).normalized()
	var right := wave != 1
	_sound.play(Sound.WINGS, _rig.claw(right), -2.0, 0.78 + 0.07 * wave)
	# Flank the primary mark with alternating wing strikes. In fury both
	# flanks ignite. The gaps and the forward/back routes stay navigable.
	for slot: int in [0, 1, -1] if _furious else [0, 1]:
		var aim := point + side * (4.4 if right else -4.4) * slot
		if not _clear_path(global_position, aim):
			continue
		var origin := _rig.claw(right if slot == 0 else not right)
		var ball := Meteor.new(origin, aim, LAUNCH[wave], wave)
		ball.floor_circle = floor_circle
		add_child(ball)
		_rain.append(ball)


func erupt(point: Vector3, radius: float, height: float, shards := false) -> void:
	var burst := Eruption.new(radius, height, shards)
	burst.position = point
	add_child(burst)
