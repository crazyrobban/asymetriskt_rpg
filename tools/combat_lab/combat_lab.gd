extends Node3D
## F6 preview. Run the same rig and weapon sweep as Player, on a private 60 Hz clock.
const LoadedSwing := preload("res://tools/combat_lab/loaded_swing.gd")
const Bash := preload("res://tools/combat_lab/shaft_bash.gd")
const Blood := preload("res://enemies/gore/blood.gd")
const Actor := preload("res://tools/combat_lab/actor.gd")
const Model := preload("res://player/class_model.gd")
const Melee := preload("res://player/melee.gd")
const G := Melee.Gear.ITEMS
const STEP := 1.0 / 60.0
const MISS_RETURN_MS := 300
const TIP := Vector3.UP * 1.216

@onready var actor: Actor = $Actor
@onready var attack := Melee.new("Warrior", actor)
@onready var target = $Target
@onready var _collision: CollisionShape3D = $Target/Collision
@onready var _base_shape: CapsuleShape3D = _collision.shape
@onready var hud = $HUD
@onready var camera: Camera3D = $Camera
var model := Model.new("Warrior")
var _standard := model.overhead
var _offset := LoadedSwing.new(preload("res://tools/combat_lab/offset.glb"))
var _bash := _offset.bash
var playing := true
var tick := 0
var contact_tick := -1
var opening_hit := -1
var _join_tick := 0
var _return_tick := 0
var _return_progress := 0.0
var _finish_tick := 0
var rising_hit := -1
var _total_ms := 0
var _hold := 0.0
var _credit := 0.0
var _step_requested := false
var _study := false
var _light := false
var _guard_heavy := false
var _idle_frames := 0
var _guard_start := 0
var _heavy_queued := false
var _idle := false
var _body_only := false
var _yaw := -0.54
var _saved_view := Vector2.ZERO
var _pitch := 0.23
var _zoom := 8.6
var _trail := ImmediateMesh.new()
var _points := PackedVector3Array()
var _trail_node := MeshInstance3D.new()
var _ink := StandardMaterial3D.new()
var _direction := Vector3.ZERO


func _ready() -> void:
	get_window().title = "Combat Lab | Greataxe | Heavy into underhand"
	actor.model = model
	actor.add_child(model)
	model.human.wear(G.Greataxe | G.Shirt | G.Pants | G.Shoes | G.Gloves)
	target.set_physics_process(false)
	_collision.shape = _base_shape.duplicate()
	hud.resistance.value_changed.connect(_adjust_resistance)
	target.contact.connect(_contact)
	_ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ink.vertex_color_use_as_albedo = true
	_trail_node.mesh = _trail
	add_child(_trail_node)
	_draw_rings()
	hud.restart.connect(restart)
	hud.toggle.connect(toggle)
	hud.step.connect(step)
	hud.swing.connect(_swing_light)
	hud.heavy.connect(_swing_heavy)
	hud.swap_grip.connect(_swap_grip)
	hud.shaft_bash.connect(_shaft_bash)
	hud.trace.toggled.connect(func(on): _trail_node.visible = on)
	hud.trace.button_pressed = false
	hud.front.toggled.connect(_front_view)
	restart()


func restart(guard_tick := 0) -> void:
	# A replay or a switch to the front view should not inherit the last hit.
	for child in get_children():
		if child is Blood:
			child.hide()
			child.queue_free()
	tick = 0
	contact_tick = -1
	opening_hit = -1
	rising_hit = -1
	_hold = 0.0
	_credit = 0.0
	_step_requested = false
	_direction = Vector3.ZERO
	actor.position = Vector3.ZERO
	target.position.z = -hud.distance.value
	target.health = target.max_health
	target.model.position = Vector3.ZERO
	target.model.rotation = Vector3.ZERO
	target.model.animate_motion(0, 0, false, false)
	model.overhead = _offset if hud.offset_swing.button_pressed else _standard
	attack.start(G.Greataxe, hud.move, false, hud.times())
	_offset.style = hud.style
	_study = model.overhead == _offset and hud.move == Melee.Blade.Move.OVERHEAD \
			and hud.style in [LoadedSwing.Style.BODY, LoadedSwing.Style.AXE, LoadedSwing.Style.SLASH,
					LoadedSwing.Style.END_GRIP, LoadedSwing.Style.COMBO, LoadedSwing.Style.TRIPLE, LoadedSwing.Style.LEAP,
					LoadedSwing.Style.DRIVE, LoadedSwing.Style.LIGHT, LoadedSwing.Style.GUARD_HEAVY]
	_light = _study and hud.style == LoadedSwing.Style.LIGHT
	_guard_heavy = _study and hud.style == LoadedSwing.Style.GUARD_HEAVY
	_idle = _light or _guard_heavy
	_idle_frames = 0
	_guard_start = guard_tick
	_heavy_queued = false
	_size_target()
	model.human.fixed_grip_roll = Vector2.ZERO
	_body_only = _study and hud.style == LoadedSwing.Style.BODY
	model.human.weapon.visible = not _body_only
	target.visible = not _body_only and not hud.front.button_pressed
	hud.set_study(_body_only)
	_offset.configure(attack.timing, hud.hold_ms())
	hud.show_bash(false)
	_offset.light.low_guard = _idle and hud.low_guard.button_pressed
	_offset.idle_tick = guard_tick
	_join_tick = 0
	_return_tick = 0
	_finish_tick = 0
	_total_ms = attack.timing.total_ms + _offset.duration_ms
	if _study and (hud.style == LoadedSwing.Style.COMBO or _offset.triple or _guard_heavy):
		var join_ms := LoadedSwing.time_at(attack.timing, LoadedSwing.Underhand.JOIN) + _offset.duration_ms
		_join_tick = ceili(join_ms / (STEP * 1000))
		_total_ms = roundi(_join_tick * STEP * 1000) + Melee.Timing.new(LoadedSwing.Underhand.TIMES).total_ms
	if _guard_heavy and not hud.heavy_rise.button_pressed:
		_return_tick = _join_tick
		_join_tick = 0
		_set_return_duration(false)
	else:
		hud.show_combo(roundi(_join_tick * STEP * 1000), roundi(_finish_tick * STEP * 1000))
	# Replaying to the same tick must also reproduce idle chest motion.
	model._breath_phase = fmod(guard_tick * STEP * TAU / 3.6, TAU)
	model.animate_motion(0, 0, false, false, 0.0, false, hud.move)
	_points.clear()
	_trail.clear_surfaces()
	if not _body_only:
		_points.append(model.human.weapon.global_transform * TIP)
	_camera_pose(0.0)
	_update_readout()


func _size_target() -> void:
	var height: float = hud.enemy_height.value * 0.01 if _light else 1.0
	var width: float = hud.enemy_width.value * 0.01 if _light else 1.0
	target.model.scale = Vector3(width, height, width)
	var capsule: CapsuleShape3D = _collision.shape
	capsule.radius = _base_shape.radius * width
	capsule.height = _base_shape.height * height
	_collision.position.y = capsule.height * 0.5
	# Angle the practice mace away from the fighter at shoving distance.
	var close := 1.0 - smoothstep(1.40, 1.75, hud.distance.value)
	target.model.right_forearm.rotation.y = -1.15 * close if _light else 0.0


func _adjust_resistance(value: float) -> void:
	if not _light or _offset.light_rise or contact_tick < 0:
		return
	if _offset.light.heavy_tick:
		# A different resistance moves the start of the heavy windup.
		restart()
		return
	# Resample the affected trail while scrubbing without replaying damage,
	# hit sounds or the hitstop timer.
	_offset.light.resistance = value * 0.01
	for frame in range(contact_tick, tick + 1):
		var pose := attack.timing.pose_at(minf(1.0, frame * STEP / attack.cooldown))
		actor.position = Vector3.FORWARD * hud.travel.value * smoothstep(0.16, 0.42, pose)
		model.animate_motion(0, 0, false, false, minf(pose, Melee.Blade.READY - 0.0001), false, hud.move)
		_points[frame] = model.human.weapon.global_transform * TIP
	_draw_trail()
	_update_readout()


# Leave the landing visible in guard until the next trial. Re-stage
# without restarting the guard animation or changing hands.
func _reset_spacing() -> void:
	if actor.position.z > 0.0:
		actor.position = Vector3.ZERO
		target.position.z = -hud.distance.value
		_pose_idle(0.0)


func _shaft_bash() -> void:
	if not _light or not _idle or _offset.grip_change.frame:
		return
	_idle = false
	playing = true
	_reset_spacing()
	_bash.start(hud.power.button_pressed, hud.push_off.button_pressed)
	_points[0] = Bash.midpoint(model.human.weapon.global_transform)
	hud.show_bash(true)


func _advance_bash(draw_trail: bool) -> void:
	var previous := model.human.weapon.global_transform
	_bash.frame += 1
	_bash.compression = 0.0
	if _bash.hopping():
		actor.position = _bash.retreat()
	_offset.idle_tick = (_offset.idle_tick + 1) % _offset.light.idle_ticks
	_pose_idle(STEP)
	var current := model.human.weapon.global_transform
	if target.visible and _bash.touches(previous, current, _collision):
		_bash.contact = _bash.frame
		_bash.resistance = hud.resistance.value * 0.01
		_hold = hud.hitstop.value * 0.001
	if _bash.contact >= 0:
		_bash_feedback(current)
	_points.append(Bash.midpoint(model.human.weapon.global_transform))
	if draw_trail:
		_draw_trail()
	if _bash.frame == Bash.TOTAL:
		_bash.frame = -1
		_idle = true
		_points.clear()
		_points.append(current * TIP)
		_trail.clear_surfaces()
		_camera_pose(0.0)
		hud.show_bash(false)


func _bash_feedback(weapon: Transform3D) -> void:
	var age := _bash.frame - _bash.contact
	var push := 1.0 - pow(1.0 - clampf(age / 10.0, 0.0, 1.0), 3)
	push *= 1.0 - smoothstep(27, Bash.TOTAL, _bash.frame)
	var travel: float = hud.stagger.value * (1.75 - _bash.resistance) * push
	var stagger := push * (1.0 - smoothstep(7, 23, age))
	var catch_step := 0.0
	if _bash.power:
		# The chest recoils first, then a short stumbling step arrests the push.
		var impulse := 1.0 - pow(1.0 - clampf(age / 17.0, 0.0, 1.0), 2)
		travel = minf(1.0, hud.stagger.value * (4.5 - 2.0 * _bash.resistance)) * impulse
		stagger = smoothstep(0, 5, age) * (1.0 - smoothstep(9, 24, age))
		catch_step = smoothstep(5, 13, age) * (1.0 - smoothstep(13, 24, age))
	target.position.z = -hud.distance.value - travel
	target.model.torso.rotation.x = 0.22 * stagger
	target.model.left_thigh.rotation.x = -0.36 * stagger
	target.model.right_thigh.rotation.x = 0.27 * stagger
	target.model.right_shin.rotation.x = -0.32 * stagger
	target.model.left_thigh.rotation.x += 0.52 * catch_step
	target.model.left_shin.rotation.x = -0.29 * catch_step
	target.model.right_thigh.rotation.x -= 0.44 * catch_step
	target.model.left_arm.rotation.z = 0.24 * stagger
	target.model.right_arm.rotation.z = -0.24 * stagger
	_camera_pose(hud.kick.value * 0.01 * exp(-age * 0.35) * cos(age * 0.7))

	# Limit extension to the travel of the target instead of letting the
	# shaft pass through the torso when contact occurs early in the push.
	_bash.compression = maxf(0.0, -Bash.midpoint(weapon).z - _bash.depth - travel)
	_bash.compression *= 1.0 - smoothstep(Bash.RESET, Bash.TOTAL, _bash.frame)
	if _bash.compression > 0.0:
		_pose_idle(0.0)


func _swap_grip() -> void:
	if not _light or not _idle or _offset.grip_change.frame:
		return
	_offset.grip_change.frame = 1
	_pose_idle(0.0)
	playing = true


func _swing_heavy() -> void:
	if not hud.offset_swing.button_pressed or hud.move != Melee.Blade.Move.OVERHEAD:
		return
	if _light and _idle:
		var change := _offset.grip_change
		if change.frame or change.left:
			hud.select_style(LoadedSwing.Style.LIGHT)
			if not change.frame:
				_heavy_queued = true
				_swap_grip()
			return
	if not _guard_heavy:
		var from_idle := _idle
		hud.select_style(LoadedSwing.Style.GUARD_HEAVY)
		restart(_offset.idle_tick if from_idle else 0)
		if not from_idle:
			playing = true
			return
	if _idle:
		_guard_start = _offset.idle_tick
		_idle = false
		playing = true
		_points[0] = model.human.weapon.global_transform * TIP


func _swing_light() -> void:
	if not _light or not _idle or _offset.grip_change.frame:
		return
	_reset_spacing()
	# Existing strikes open from the right. Complete the return handoff
	# before starting their clock, never during an attack or a follow-up.
	if _offset.grip_change.left:
		_offset.grip_change.queued = true
		_swap_grip()
		return
	_idle = false
	playing = true
	_points[0] = model.human.weapon.global_transform * TIP


func _pose_idle(delta: float) -> void:
	model.animate_motion(0, delta, false, false, 0.0, false, hud.move)
	_offset.grip_change.finish(model.human)
	_bash.roll_feet(model.human)


func _combat_idle() -> void:
	var change := _offset.grip_change
	change.advance()
	_offset.idle_tick = (_offset.idle_tick + 1) % _offset.light.idle_ticks
	_pose_idle(STEP)
	if _guard_heavy:
		_idle_frames += 1
		if hud.loop.button_pressed and _idle_frames >= 75:
			_swing_heavy()
		return
	if _heavy_queued and not change.frame:
		_swing_heavy()
		return
	if not change.frame and (change.queued or (hud.loop.button_pressed and not _offset.idle_tick)):
		change.queued = false
		_swing_light()


func _front_view(enabled: bool) -> void:
	if enabled:
		_saved_view = Vector2(_yaw, _pitch)
		_yaw = PI
		_pitch = 0.13
	else:
		_yaw = _saved_view.x
		_pitch = _saved_view.y
	# Keep the current hand and pose when orbiting the guard or shove.
	if _idle or _bash.frame >= 0:
		target.visible = not enabled
		_camera_pose(0.0)
		return
	# Match this pose with or without the target's collision history.
	_compare_style(true)


func _compare_style(keep_frame := false) -> void:
	var frame := tick if keep_frame or not playing else 0
	var idle_tick := _offset.idle_tick
	var was_idle := _idle
	var start := _guard_start if keep_frame and _guard_heavy else 0
	restart(start)
	if _guard_heavy and frame:
		_idle = false
	if _light and (keep_frame or frame):
		_idle = was_idle and frame == 0
		_offset.idle_tick = idle_tick
		model.animate_motion(0, 0, false, false, 0.0, false, hud.move)
		_points[0] = model.human.weapon.global_transform * TIP
	for i in frame:
		if attack.progress >= 1.0:
			break
		_hold = 0.0
		_advance(false)
	if frame and not _body_only:
		_draw_trail()


func toggle() -> void:
	if attack.progress >= 1.0:
		restart()
	playing = not playing
	_update_readout()


func step() -> void:
	playing = false
	if attack.progress >= 1.0:
		restart()
	_step_requested = true


func _physics_process(delta: float) -> void:
	if _offset.style != hud.style:
		_compare_style()
	if _step_requested:
		_step_requested = false
		_hold = 0.0 # Step to the next distinct animation frame even at impact.
		_credit = 0.0
		if _idle and (_offset.grip_change.frame or _offset.grip_change.left):
			_combat_idle()
			_update_readout()
			return
		if _idle:
			_guard_start = _offset.idle_tick
			_reset_spacing()
			_points[0] = model.human.weapon.global_transform * TIP
			_idle = false
		_advance()
	elif playing:
		_credit += delta * hud.speed.value
		while _credit + 0.000001 >= STEP:
			_credit -= STEP
			if _idle:
				_combat_idle()
				continue
			if attack.progress >= 1.0:
				if _guard_heavy:
					restart(_offset.idle_tick)
				elif _light or hud.loop.button_pressed:
					restart()
				else:
					playing = false
				break
			_advance()
	_update_readout()


func _set_return_duration(missed: bool) -> void:
	var start := roundi(_return_tick * STEP * 1000)
	var duration: int = attack.timing.durations[-1] + (MISS_RETURN_MS if missed else 0)
	_total_ms = start + duration
	hud.show_combo(start, 0, [duration])


func _advance(draw_trail := true) -> void:
	if _hold > 0.0:
		_hold = maxf(0.0, _hold - STEP)
		return
	if _bash.frame >= 0:
		_advance_bash(draw_trail)
		return
	var previous := model.human.weapon.global_transform
	var previous_pose := attack.pose_progress(true) if _light else 0.0
	tick += 1
	if _guard_heavy:
		_offset.idle_tick = (_guard_start + tick) % _offset.light.idle_ticks
	var delta := STEP
	# Start a fresh hit window without resetting the actor, target or trail.
	if _join_tick and tick == _join_tick + 1:
		_offset.rising = true
		opening_hit = contact_tick
		_offset.missed_heavy = _guard_heavy and opening_hit < 0
		var times := LoadedSwing.Underhand.MISS_TIMES if _offset.missed_heavy else LoadedSwing.Underhand.TIMES
		attack.start(G.Greataxe, hud.move, false, times)
		if _offset.missed_heavy:
			var join_ms := roundi(_join_tick * STEP * 1000)
			_total_ms = join_ms + attack.timing.total_ms
			hud.show_combo(join_ms, 0, times)
	if _finish_tick and tick > _finish_tick:
		_offset.finish_frame = tick - _finish_tick
		if _offset.finish_frame == 1:
			rising_hit = contact_tick if contact_tick > _join_tick else -1
			attack.start(G.Greataxe, hud.move, false, _offset.finish_times)
	if _offset.light_rise:
		_offset.rise_frame = tick - _join_tick
		if not _offset.rising:
			delta = 0.0
	var heavy_tick := _offset.light.heavy_tick
	if heavy_tick:
		_offset.light.frame = tick
	if _return_tick and tick > _return_tick:
		if tick == _return_tick + 1:
			_return_progress = attack.progress
			_offset.missed_heavy = contact_tick < 0
			_set_return_duration(_offset.missed_heavy)
		# Stretch only the remaining cooldown. Never open a second damage window.
		var duration := _total_ms - roundi(_return_tick * STEP * 1000)
		_offset.recovery = minf(1.0, (tick - _return_tick) * STEP * 1000 / duration)
		var progress := lerpf(_return_progress, 1.0, _offset.recovery)
		delta = maxf(0.0, progress - attack.progress) * attack.cooldown
	elif _offset.duration_ms and not _offset.rising:
		var elapsed := _offset.swing_time_ms(maxi(0, tick - heavy_tick) * STEP * 1000.0)
		delta = maxf(0.0, elapsed / 1000.0 - attack.progress * attack.cooldown)
	attack.advance(delta)
	var pose := attack.pose_progress(true)
	var travel := 1.0 if _offset.rising else smoothstep(0.16, 0.42, pose)
	if heavy_tick:
		travel = smoothstep(0.16, 0.42, _offset.light.source_pose())
	actor.position = Vector3.FORWARD * hud.travel.value * travel
	if _offset.finish_frame:
		actor.position += LoadedSwing.Bound.bound(_offset.finish_frame, _offset.leap)
	# Stay in the study's resting pose through the final guard frames.
	var sample := minf(pose, Melee.Blade.READY - 0.0001) if _study else pose
	var missed: bool = _light and not heavy_tick and not _offset.light_rise \
			and (hud.miss_chain.button_pressed or hud.rise_chain.button_pressed) \
			and contact_tick < 0 and pose > Melee.Blade.FOLLOW
	if missed:
		# Finish the live sweep before redirecting the blade. Keep the low pose
		# even when a short timing profile steps past it.
		sample = Melee.Blade.FOLLOW
	if not _offset.light_rise and (tick == _join_tick or tick == _return_tick):
		# A very short follow-through can skip past the low key in one tick.
		sample = minf(sample, LoadedSwing.Underhand.JOIN)
	model.animate_motion(0, STEP, false, false, sample, false, hud.move)
	if model.overhead == _offset and hud.move == Melee.Blade.Move.OVERHEAD:
		_offset.roll_rear_foot(model, pose)
	if _body_only:
		_camera_pose(0.0)
		return
	var current := model.human.weapon.global_transform
	if _offset.recovery == 0.0 and target.visible and _blade_forward() and attack.in_contact_window():
		if _light and not heavy_tick and not _offset.light_rise:
			_trace_light(previous, current, previous_pose, sample)
			current = model.human.weapon.global_transform
		else:
			attack.strike_with_weapon(actor, previous, current, STEP)
	if missed:
		if hud.rise_chain.button_pressed:
			_offset.light_rise = true
			_offset.deep_draw = hud.deep_draw.button_pressed
			_offset.steep_cut = hud.steep_cut.button_pressed
			_join_tick = tick + LoadedSwing.LIGHT_LOAD
			var join_ms := roundi(_join_tick * STEP * 1000)
			_total_ms = join_ms + Melee.Timing.new(LoadedSwing.Underhand.TIMES).total_ms
			hud.show_combo(join_ms, 0)
		else:
			_start_chain()
	_points.append(current * TIP)
	if draw_trail:
		_draw_trail()
	# Resolve feedback only on actual contact. Neither the camera nor the
	# simulated stagger changes the gameplay collision shape.
	var age := (tick - contact_tick) * STEP
	var impulse := 0.0
	if contact_tick >= 0:
		var recoil := sin(PI * clampf(age / 0.38, 0.0, 1.0))
		target.model.position = _direction * hud.stagger.value * recoil
		target.model.rotation.x = recoil * hud.stagger.value * 0.75
		impulse = hud.kick.value * 0.01 * exp(-age * 20.0) * cos(age * 42.0)
	_camera_pose(impulse)


func _trace_light(previous: Transform3D, current: Transform3D, start: float, end: float) -> void:
	# A fast edge can cover most of a torso in one tick. Resolve the first
	# contact along the sweep before drawing that frame or applying hitstop.
	var count := maxi(1, ceili((previous * TIP).distance_to(current * TIP) / 0.05))
	var from := previous
	for i in count:
		var t := float(i + 1) / count
		var to := previous.interpolate_with(current, t)
		attack.strike_with_weapon(actor, from, to, STEP / count)
		if contact_tick == tick:
			_offset.light.contact_pose = lerpf(start, end, t)
			_offset.light.resistance = hud.resistance.value * 0.01
			model.animate_motion(0, 0, false, false, end, false, hud.move)
			if hud.chain.button_pressed:
				_start_chain()
			return
		from = to


func _start_chain() -> void:
	opening_hit = contact_tick
	_offset.light.chain_heavy(tick, opening_hit, attack.timing)
	attack.start(G.Greataxe, hud.move, false, hud.LAB_END_GRIP)
	_offset.prepare_pull(attack.timing, hud.DEFAULT_HOLD)
	var start_ms := roundi(_offset.light.heavy_tick * STEP * 1000.0)
	_total_ms = start_ms + attack.timing.total_ms + _offset.duration_ms
	hud.show_chain(start_ms, hud.LAB_END_GRIP)


func _blade_forward() -> bool:
	# The longer backswing is still behind the shoulder when the base
	# contact window opens. Only trace once the axe starts descending.
	return attack.move != Melee.Blade.Move.OVERHEAD or model.overhead != _offset \
			or attack.phase_progress() >= 0.34


func _contact(move: int, token: int, velocity: Vector3, weapon: int, head: bool,
		point: Vector3, axis: Vector3) -> void:
	contact_tick = tick
	# A first hit cannot unlock a jump. Only the underhand's own sweep
	# may schedule the finisher while the axe is still rising.
	if _offset.rising and _offset.triple and not _offset.finish_frame \
			and tick <= _join_tick + LoadedSwing.Bound.RISE_TICKS:
		_offset.confirmed = true
		_finish_tick = _join_tick + LoadedSwing.Bound.RISE_TICKS
		var finish_ms := roundi(_finish_tick * STEP * 1000)
		_total_ms = finish_ms + Melee.Timing.new(_offset.finish_times).total_ms
		hud.show_combo(roundi(_join_tick * STEP * 1000), finish_ms)
	_hold = hud.hitstop.value / 1000.0
	_direction = Vector3(velocity.x, 0, minf(-1.0, velocity.z)).normalized()
	target.apply_hit(move, token, velocity, weapon, head, point, axis)


func _update_readout() -> void:
	var change := _offset.grip_change
	hud.light_button.disabled = not _idle or change.frame > 0
	hud.grip_button.disabled = hud.light_button.disabled
	hud.bash_button.disabled = hud.light_button.disabled
	hud.power.disabled = _bash.frame >= 0
	hud.push_off.disabled = hud.power.disabled or not hud.power.button_pressed
	if _bash.frame >= 0:
		var result := "Shaft between hands" if target.visible else "No target"
		if _bash.contact >= 0:
			result = "Push   /   Frame %d" % _bash.contact
		elif target.visible and _bash.frame >= Bash.EXTEND:
			result = "Miss   /   Move closer"
		hud.display(playing, _bash.frame, "Hitstop" if _hold > 0 else _bash.phase(), result,
				float(_bash.frame) / Bash.TOTAL, roundi(Bash.TOTAL * STEP * 1000))
		return
	if _idle and _guard_heavy:
		var prompt := "E   Heavy now" if hud.loop.button_pressed else "E   Start heavy"
		hud.display(playing, 0, "Low guard" if _offset.light.low_guard else "Combat idle",
				prompt + ("   /   Underhand queued" if _join_tick else "   /   Low left recovery"), 0.0, _total_ms)
		return
	if _idle and change.frame:
		var action := "Left to right" if change.left else "Right to left"
		if _heavy_queued:
			action += "   /   Heavy queued"
		elif change.queued:
			action += "   /   Light queued"
		hud.display(playing, change.frame, "Grip change", action,
				float(change.frame) / change.TICKS, roundi(change.TICKS * STEP * 1000))
		return
	if _idle and actor.position.z > 0.0:
		var gain: float = actor.position.z - target.position.z - hud.distance.value
		hud.display(playing, 0, "Left grip" if change.left else "Right grip",
				"+%.2f m separation   /   Q repeat   /   R reset" % gain, 0.0, _total_ms)
		return
	if _idle and change.left:
		hud.display(playing, 0, "Left grip", "G   Swap back     /     F   Light     /     E   Heavy", 0.0, _total_ms)
		return
	if _idle:
		var action := "Auto swing   /   F to strike now" if hud.loop.button_pressed else "F to strike"
		if hud.rise_chain.button_pressed:
			action = "F   Light   /   Underhand after a miss"
		elif hud.chain.button_pressed and hud.miss_chain.button_pressed:
			action = "F   Light   /   Heavy on hit or miss"
		elif hud.chain.button_pressed:
			action = "F   Light   /   Heavy follows a hit"
		elif hud.miss_chain.button_pressed:
			action = "F   Light   /   Heavy follows a miss"
		hud.display(playing, 0, "Low guard" if _offset.light.low_guard else "Combat idle", action, 0.0, _total_ms)
		return
	var result := "No contact yet"
	if _body_only:
		var hips: Node3D = model.human.get_node("Hips")
		var rig: Skeleton3D = model.human.skeleton
		var foot := rig.find_bone("LeftFoot")
		var height := rig.to_global(rig.get_bone_global_pose(foot).origin).y
		height -= rig.get_bone_global_rest(foot).origin.y * model.human.scale.y
		hud.show_motion(hips.rotation.y, (hips.basis * model.torso.basis).get_euler().y, height)
		result = "Body only"
	elif hud.front.button_pressed:
		result = "No target"
	elif contact_tick >= 0:
		result = "Hit at %d ms" % roundi(contact_tick * STEP * 1000)
		if _light:
			result += "   /   %d%% resistance" % roundi(_offset.light.resistance * 100)
	elif attack.progress >= 1.0:
		result = "Miss"
	elif _blade_forward() and attack.in_contact_window():
		result = "Damage window open"
	var phases := LoadedSwing.Underhand.PHASES if _offset.rising else Melee.Timing.PHASES
	if _offset.finish_frame:
		phases = LoadedSwing.Bound.FINISH_PHASES
	var phase := phases[attack.timing.phase_at(attack.progress)] as String
	if _offset.light.heavy_tick:
		var heavy := "miss" if attack.phase_progress() > Melee.Blade.FOLLOW else "..."
		if contact_tick > opening_hit:
			heavy = "hit"
		result = "Light %s   /   Heavy %s" % ["hit" if opening_hit >= 0 else "miss", heavy]
		if opening_hit < 0 and tick <= _offset.light.heavy_tick:
			phase = "Gather" if tick < _offset.light.heavy_tick - 11 else "Grip slide"
		elif tick <= _offset.light.heavy_tick:
			phase = "Recoil" if tick <= opening_hit + 3 else "Grip slide"
		else:
			phase = "Heavy " + phase
	if _offset.light_rise and not _offset.rising:
		phase = "Load underhand"
		result = "Light miss   /   Grip slide"
	if _offset.rising and target.visible:
		var first := "hit" if opening_hit >= 0 else "miss"
		var second := "miss" if attack.phase_progress() > Melee.Blade.FOLLOW else "..."
		if contact_tick > _join_tick:
			second = "hit"
		if _offset.finish_frame:
			var third := "miss" if attack.phase_progress() > Melee.Blade.FOLLOW else "..."
			if contact_tick > _finish_tick:
				third = "hit"
			second = "hit" if rising_hit >= 0 else "miss"
			result = "Cut %s   /   Rise %s   /   Chop %s" % [first, second, third]
		else:
			result = "Cut %s   /   Rise %s" % [first, second]
			if _offset.missed_heavy:
				result += "   /   +200 ms windup"
				if attack.phase_progress() < 0.08:
					phase = "Brake miss"
			if _offset.triple:
				if _offset.confirmed:
					result += "   /   Jump ready"
				elif tick >= _join_tick + LoadedSwing.Bound.RISE_TICKS:
					result += "   /   No jump"
	if _offset.recovery > 0.0:
		phase = "Brake" if _offset.recovery < 0.26 else "Low left guard"
		if _offset.recovery > 0.56:
			phase = "Return to idle"
		if _offset.missed_heavy:
			result = "Miss   /   +%d ms recovery" % MISS_RETURN_MS
	if _offset.holding:
		phase = "Slow pull"
	elif _hold > 0:
		phase = "Hitstop"
	elif attack.progress >= 1.0:
		phase = "Ready"
	hud.display(playing, tick, phase, result, minf(tick * STEP * 1000.0 / _total_ms, 1.0), _total_ms)


func _camera_pose(impulse: float) -> void:
	var centre := Vector3(0, 1.31, -0.8)
	var distance := _zoom
	if _body_only:
		centre = Vector3(0, 1.0, -0.05)
		distance *= 0.635
	elif _study:
		centre = Vector3(0, 1.35, -0.42)
		distance *= 0.88 if hud.front.button_pressed else 0.98
	camera.position = centre + Vector3(sin(_yaw) * cos(_pitch), sin(_pitch), cos(_yaw) * cos(_pitch)) * distance
	camera.h_offset = -0.176 * distance
	camera.look_at(centre)
	camera.v_offset = impulse


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
		_yaw -= event.relative.x * 0.008
		_pitch = clampf(_pitch + event.relative.y * 0.006, 0.03, 1.35)
		_camera_pose(0.0)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_zoom = clampf(_zoom + (-0.4 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 0.4), 3.0, 10.0)
			_camera_pose(0.0)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_F2: hud.open_playtest()
			KEY_Y: hud.open_parry()
			KEY_SPACE: toggle()
			KEY_V: hud.front.button_pressed = not hud.front.button_pressed
			KEY_RIGHT: step()
			KEY_R: restart()
			KEY_1: hud.select_style(LoadedSwing.Style.COMPACT)
			KEY_2: hud.select_style(LoadedSwing.Style.EXTENDED)
			KEY_3: hud.select_style(LoadedSwing.Style.ROTATIONAL)
			KEY_4: hud.select_style(LoadedSwing.Style.BODY)
			KEY_5: hud.select_style(LoadedSwing.Style.AXE)
			KEY_6: hud.select_style(LoadedSwing.Style.SLASH)
			KEY_7: hud.select_style(LoadedSwing.Style.END_GRIP)
			KEY_8: hud.select_style(LoadedSwing.Style.COMBO)
			KEY_9: hud.select_style(LoadedSwing.Style.TRIPLE)
			KEY_0: hud.select_style(LoadedSwing.Style.LEAP)
			KEY_J: hud.select_style(LoadedSwing.Style.DRIVE)
			KEY_L: hud.select_style(LoadedSwing.Style.LIGHT)
			KEY_E: _swing_heavy()
			KEY_F: _swing_light()
			KEY_Q: _shaft_bash()
			KEY_K:
				if _light and _bash.frame < 0 and hud.power.button_pressed:
					hud.push_off.button_pressed = not hud.push_off.button_pressed
			KEY_P:
				if _light and _bash.frame < 0:
					hud.power.button_pressed = not hud.power.button_pressed
			KEY_G: _swap_grip()
			KEY_I:
				if _light or _guard_heavy:
					hud.low_guard.button_pressed = not hud.low_guard.button_pressed
			KEY_T:
				if hud.steep_cut.visible:
					hud.steep_cut.button_pressed = not hud.steep_cut.button_pressed
			KEY_B:
				if _light and hud.rise_chain.button_pressed:
					hud.deep_draw.button_pressed = not hud.deep_draw.button_pressed
			KEY_U:
				if _guard_heavy:
					hud.heavy_rise.button_pressed = not hud.heavy_rise.button_pressed
				elif _light:
					hud.rise_chain.button_pressed = not hud.rise_chain.button_pressed
			KEY_M:
				if _guard_heavy:
					hud.switch_range()
				elif _light:
					hud.miss_chain.button_pressed = not hud.miss_chain.button_pressed
			KEY_H:
				if _light:
					hud.chain.button_pressed = not hud.chain.button_pressed
			KEY_A, KEY_D, KEY_W, KEY_S:
				hud.select_move([KEY_A, KEY_D, KEY_W, KEY_S].find(event.keycode))
				playing = true


func _draw_trail() -> void:
	_trail.clear_surfaces()
	_trail.surface_begin(Mesh.PRIMITIVE_LINE_STRIP, _ink)
	for i in _points.size():
		var hit := contact_tick >= 0 and i >= contact_tick
		if _bash.frame >= 0:
			hit = _bash.contact >= 0 and i >= _bash.contact
		elif _offset.light.heavy_tick:
			hit = opening_hit >= 0 and opening_hit <= i and i <= _offset.light.heavy_tick
			hit = hit or (contact_tick > opening_hit and i >= contact_tick)
		elif _offset.rising and i <= _join_tick:
			hit = opening_hit >= 0 and i >= opening_hit
		elif _offset.finish_frame and i <= _finish_tick:
			hit = rising_hit >= 0 and i >= rising_hit
		_trail.surface_set_color(Color("ffb25a") if hit else Color("58f3d4"))
		_trail.surface_add_vertex(_points[i])
	_trail.surface_end()


func _draw_rings() -> void:
	var rings := ImmediateMesh.new()
	var guide := MeshInstance3D.new()
	guide.mesh = rings
	add_child(guide)
	rings.surface_begin(Mesh.PRIMITIVE_LINES, _ink)
	for radius in [0.5, 1.0, 1.5, 2.0, 2.5, 3.0, 3.5, 4.0]:
		rings.surface_set_color(Color("57656c") if radius == floor(radius) else Color("414e55"))
		for i in 144:
			for j in [i, i + 1]:
				var angle: float = TAU * j / 144.0
				rings.surface_add_vertex(Vector3(sin(angle) * radius, 0.002, cos(angle) * radius - 0.8))
	rings.surface_end()
