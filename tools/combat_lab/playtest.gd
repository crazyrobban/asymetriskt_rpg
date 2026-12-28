extends Node3D
## Interactive 60 Hz rehearsal. No changes to the game's input map, player or AI.
const Knight := preload("res://tools/combat_lab/knight.gd")
const Tuning := preload("res://tools/combat_lab/tuning.gd")
var tuning := Tuning.new()
var defence := Tuning.BASE.duplicate()
var _cut_settings := Tuning.BASE.duplicate()
var embedded := false
var demonstration := false
var seeking := false
var _windup_end := 0
var _profile := -1
var _base_shape: CapsuleShape3D
const Melee := preload("res://player/melee.gd")
const G := Melee.Gear.ITEMS
const Model := preload("res://player/class_model.gd")
const Swing := preload("res://tools/combat_lab/play_swing.gd")
const Guard := preload("res://tools/combat_lab/play_guard.gd")
const Preview := preload("res://tools/combat_lab/combat_lab.gd")
const SteppingBash := preload("res://tools/combat_lab/stepping_bash.gd")
const Bash := preload("res://tools/combat_lab/shaft_bash.gd")
const Dodge := preload("res://player/dodge.gd")
const KICK_WINDOW := 16
const KICK_DURATION := 56
const DODGE_TICKS := 24
const STEP := 1.0 / 60.0
const MOVE := Melee.Blade.Move.OVERHEAD
const LIMIT := 8.0
const TURN_END := 0.19
const SIDES := ["Right", "Left"]
const TIP := Vector3.UP * 1.216
enum Action { IDLE, LIGHT, HEAVY, OVERHEAD, BASH, PARRY, DRAW, RISE, JUMP, RETURN, FINISH, KICK, DODGE }
const MOVE_KEYS := {Action.LIGHT: "move_light", Action.RETURN: "move_heavy",
	Action.RISE: "move_rise", Action.OVERHEAD: "move_overhead", Action.FINISH: "move_overhead",
	Action.KICK: "move_kick", Action.BASH: "move_bash"}
enum Target { STILL, RETREAT, SPAR, ACTIVE }
const Sparring := preload("res://tools/combat_lab/sparring.gd")
var duel: Sparring
var cpu := false
var steering := Vector2.ZERO
var fighting: bool:
	get: return cpu or (drill == Target.ACTIVE and not demonstration)
const NAMES := ["Combat idle", "Light cut", "Diagonal heavy", "Overhead", "Shaft bash",
		"Parry", "Underhand draw", "Underhand", "Jumping overhead", "Low left guard", "Grounded overhead", "Front kick", "Dodge"]
const DRILLS := ["Stationary", "Retreat", "Parry drill", "Active sparring"]
const DIRECTIONS := [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]
const KEYS := ["D", "A", "W", "S"]

@onready var actor = $Actor
@onready var target = $Target
@onready var camera: Camera3D = $Camera
@onready var hud = $HUD
@onready var attack := LabMelee.new("Warrior", actor)


# Both fighters share the regular weapon sweep and impact windows. During
# sparring test each segment against the opponent's current upright capsule.
# The physics world can still hold its previous pose during a multi-tick step.
class LabMelee extends Melee:
	var opponent: CollisionShape3D

	func _weapon_trace(space: PhysicsDirectSpaceState3D, query: PhysicsRayQueryParameters3D) -> Dictionary:
		if opponent == null:
			return super._weapon_trace(space, query)
		var shape: CapsuleShape3D = opponent.shape
		var half := Vector3.UP * (shape.height * 0.5 - shape.radius)
		var points := Geometry3D.get_closest_points_between_segments(query.from, query.to,
				opponent.global_position - half, opponent.global_position + half)
		if points[0].distance_squared_to(points[1]) > shape.radius * shape.radius:
			return {}
		return {"collider": opponent.get_parent(), "position": points[0]}
# The stance belongs to the fighter, independent of the current clip,
# last swing direction and the temporary handoff in the legacy studies.
var grip := Tuning.Grip.RIGHT
var grip_space := Node3D.new()
var model := Model.new("Warrior")
var swing := Swing.new(preload("res://tools/combat_lab/offset.glb"))
var guard := Guard.new()
var action := Action.IDLE
var knight: Knight
var sparring: bool:
	get: return drill == Target.SPAR or has_knight()
var drill := Target.STILL
var frame := 0
var queued := false
var follow := Action.IDLE
const Rules := Tuning.Rules
const CANCEL_TARGETS := {Action.PARRY: "parry", Action.DODGE: "dodge", Action.LIGHT: "light",
		Action.BASH: "bash", Action.HEAVY: "heavy"}
var cancel_count := 0
var _linked_move := false
var committed_chain: bool:
	get: return _linked_move or cancel_count >= Rules.cap(tuning.values)
	set(value): _linked_move = value
var refined := false
var dodge_wait := 0
var _switch_from := 0.0
var buffered := Action.IDLE
var _buffer_axis := Vector2.ZERO
var _recovery_velocity := Vector3.ZERO
var _walking_out := false
var hit := false
var parried := false
var locked := true
var _join := 0
var _open_frame := 0
var _close_frame := 0
var _delay := 0
var handoff_end := 0
var _linked_at := 0
# A late light input is valid only after the actual sweep has resolved.
var reacting := false
var outcome_tick := -1
var extra_ticks := 0.0
var _drift_start := 0
var _drift_rate := 1.0
var _hold := 0
var _start := Vector3.ZERO
var _jump_scale := 1.0
var jump_preview := false
var low_finish := false
var high_finish := false
var recoil_finish := false
var miss_finish := false
var overhead_finish := false
var extended_overhead := true
var pull_overhead := true
var study_openers := false
var dodge := Dodge.new()
var _evade := Vector3.ZERO
var _overhead_clock := Melee.Timing.new(Swing.Grounded.TIMES)
var _dummy_start := Vector3.ZERO
var _push := Vector3.ZERO
var _yaw := 0.0
var _pitch := 0.24
var _zoom := 4.5
var _spar := 0
var _threat := 0
var first_threat := 0
var _stagger := 0
var _recoil := 0
var _clock := 0
var _paused := false
var _result := ""
var _message_time := 0


func _ready() -> void:
	get_window().title = "Combat Lab | Great axe | Playtest"
	actor.model = model
	actor.add_child(grip_space)
	grip_space.add_child(model)
	if cpu:
		model.human.wear(G.Greataxe | G.IronChain | G.ChainHelm | G.ChainPants | G.ChainBoots | G.ChainGloves)
		target.collision_layer = 0
	else:
		model.human.wear(G.Greataxe | G.Shirt | G.Pants | G.Shoes | G.Gloves)
	target.set_physics_process(false)
	_base_shape = target.get_node("Collision").shape
	target.get_node("Collision").shape = _base_shape.duplicate()
	target.contact.connect(_contact)
	guard.style = Guard.Style.SIMPLE
	if cpu:
		hud.hide()
		set_process_input(false)
		set_physics_process(false)
		return
	_arena()
	reset()
	if embedded:
		for item in hud.get_children():
			if item != hud.cue and item != hud.indicators:
				item.hide()
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_window().focus_exited.connect(_release)


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _release() -> void:
	_paused = true
	hud.cue.hide()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.request.text = "Click to resume     ·     F2   Animation preview"


func _arena() -> void:
	var floor_mesh := $Studio/Floor as MeshInstance3D
	floor_mesh.mesh = floor_mesh.mesh.duplicate()
	floor_mesh.mesh.top_radius = LIMIT + 0.6
	floor_mesh.mesh.bottom_radius = LIMIT + 0.6
	floor_mesh.position.z = 0.0
	var lines := ImmediateMesh.new()
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.vertex_color_use_as_albedo = true
	lines.surface_begin(Mesh.PRIMITIVE_LINES, ink)
	for radius in range(1, int(LIMIT) + 1):
		lines.surface_set_color(Color("cbac76") if radius == LIMIT else Color("50616c"))
		for i in 128:
			for n in [i, i + 1]:
				var a: float = TAU * n / 128.0
				lines.surface_add_vertex(Vector3(radius * cos(a), 0.002, radius * sin(a)))
	lines.surface_end()
	var rings := MeshInstance3D.new()
	rings.mesh = lines
	add_child(rings)


func has_knight() -> bool:
	return knight != null and knight.visible


func opponent_name() -> String:
	return Knight.WEAPONS[knight.weapon] if has_knight() else DRILLS[drill]


# Map between player-relative controls and the authored right-handed pose.
# This reflection is its own inverse. Movement and camera stay in actor space.
func grip_axis(axis: Vector2) -> Vector2:
	return Vector2(-axis.x, axis.y) if grip == Tuning.Grip.LEFT else axis


func reset() -> void:
	dodge_wait = 0
	attack.cancel()
	grip = Tuning.Grip.RIGHT if cpu else int(tuning.values.grip) as Tuning.Grip
	grip_space.basis = Basis.FLIP_X if grip == Tuning.Grip.LEFT else Basis.IDENTITY
	buffered = Action.IDLE
	_recovery_velocity = Vector3.ZERO
	for child in get_children():
		if child is Preview.Blood:
			child.queue_free()
	target.position = Vector3.ZERO
	target.rotation.y = PI
	target.health = target.max_health
	target.model.position = Vector3.ZERO
	actor.position = Vector3.BACK * tuning.values.range
	var height: float = tuning.values.height * 0.01
	var width: float = tuning.values.width * 0.01
	if fighting:
		height = 1.0
		width = 1.0
	target.model.scale = Vector3(width, height, width)
	var collision: CollisionShape3D = target.get_node("Collision")
	collision.shape.radius = _base_shape.radius * width
	collision.shape.height = _base_shape.height * height
	collision.position.y = collision.shape.height * 0.5
	attack.opponent = collision if fighting else null
	actor.rotation.y = 0
	locked = true
	_yaw = 0
	_spar = 0
	_threat = first_threat
	guard.right_angle = -1.0
	guard.aim(Vector3(-0.6, 1.6, -0.5), Vector3(-0.19, 1.22, -0.5), Vector3(0, 1, -0.5))
	target.model.visible = tuning.values.knight == 0
	if fighting:
		target.model.hide()
		if knight != null:
			knight.hide()
	elif not target.model.visible:
		if knight == null:
			knight = Knight.new()
			target.add_child(knight)
		knight.show()
		knight.configure(tuning.values, target.model.scale)
		knight.aim_guard(guard, grip_space.global_transform, tuning.values.right_parry == 0)
		_threat = knight.threat
	elif knight != null:
		knight.hide()
	_recoil = 0
	_stagger = 0
	_hold = 0
	_result = ""
	_message_time = 0
	_idle()
	if not cpu:
		if fighting and duel == null:
			duel = Sparring.new(self)
		if duel != null:
			duel.reset(self)
	_walk(Vector2.ZERO)
	_view()


func _idle() -> void:
	parried = false
	follow = Action.IDLE
	cancel_count = 0
	committed_chain = false
	swing.entry_blend = null
	guard.entry_blend = null
	if swing.evade_open:
		swing.evade_open.cancel(model.human)
	if swing.evade_return:
		swing.evade_return._relax(model.human, 0.0)
	swing.evade_open = null
	swing.evade_return = null
	swing.exchange_draw = null
	swing.walk_joints.clear()
	if swing.regrip:
		swing.regrip._relax(model.human, 0.0)
		swing.regrip = null
	if swing.transfer:
		swing.transfer.cancel(model.human)
		swing.transfer = null
	_walking_out = false
	action = Action.IDLE
	frame = 0
	queued = false
	model.overhead = swing
	swing.configure(null, 0)
	swing.style = Swing.Style.LIGHT
	swing.direct = false
	swing.draw_entry = false
	swing.miss_carry = 0.0
	guard.kick.frame = -1
	model.position.x = 0.0
	model.position.z = 0.0
	dodge.move = 0
	swing.gather = 0.0
	swing.grounded = null
	swing.light.low_guard = true
	swing.light.explosive_heavy = false
	swing.extend_arm = false
	swing.idle_tick = _clock


func _axis() -> Vector2:
	if cpu:
		return steering
	if demonstration:
		return Vector2.ZERO
	return Input.get_vector("move_left", "move_right", "move_forward", "move_back")


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F2:
			get_tree().change_scene_to_file("res://tools/combat_lab/preview_stage.tscn")
			return
		if event.keycode == KEY_ESCAPE:
			_release()
			return
	if _paused:
		if event is InputEventMouseButton and event.pressed:
			_paused = false
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	if event is InputEventMouseMotion:
		if not locked:
			_yaw -= event.screen_relative.x * 0.003
		_pitch = clampf(_pitch + event.screen_relative.y * 0.003, -0.06, 0.95)
	elif event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT:
				var axis := _axis()
				request(mouse_action(axis, event.button_index), axis)
			MOUSE_BUTTON_MIDDLE: locked = false
			MOUSE_BUTTON_WHEEL_UP: _zoom = maxf(2.6, _zoom - 0.35)
			MOUSE_BUTTON_WHEEL_DOWN: _zoom = minf(6.5, _zoom + 0.35)
	elif event is InputEventKey and event.pressed and not event.echo:
		var axis := _axis()
		match event.keycode:
			KEY_TAB: locked = not locked
			KEY_H: hud.keys.visible = not hud.keys.visible
			KEY_C: hud.guide_enabled = not hud.guide_enabled
			KEY_R: reset()
			KEY_T:
				drill = (drill + 1) % DRILLS.size() as Target
				reset()
			KEY_Q: request(Action.DRAW)
			KEY_E:
				if can_kick():
					request(Action.KICK)
				elif not axis.is_zero_approx():
					request(Action.PARRY, axis)
			KEY_SPACE:
				if not axis.is_zero_approx():
					request(Action.DODGE, axis)


static func mouse_action(axis: Vector2, button: MouseButton) -> Action:
	if axis.y < 0:
		return Action.OVERHEAD
	if axis.y > 0:
		return Action.BASH
	return Action.LIGHT if button == MOUSE_BUTTON_LEFT else Action.HEAVY


# Both the countdown and input acceptance use these same 60 Hz ticks.
func _set_window(profile: int, delay := 0) -> void:
	_profile = profile
	if profile == 0 and reacting:
		_open_frame = 0
		_close_frame = 0
		_windup_end = 0
		return
	_windup_end = tuning.end_tick(profile, attack.timing)
	var ticks := tuning.bounds(profile, attack.timing, delay)
	_open_frame = ticks.x
	_close_frame = ticks.y


func _resolve_light() -> void:
	outcome_tick = frame
	if not reacting:
		return
	_open_frame = frame
	_close_frame = frame + Tuning.frames(_cut_settings.hit_ms if hit else _cut_settings.miss_ms)
	# Preserve the cut through contact. Spread just the first part of the
	# recoil or low return over any time still needed for a late input.
	var timing = attack.timing
	var brake := 0.48 if hit else Melee.Blade.FOLLOW
	_drift_start = maxi(frame, _delay + Tuning.frames(Swing.time_at(timing, brake)))
	var span := _close_frame - _drift_start
	if span > 0:
		var from_pose := timing.pose_at((_drift_start - _delay) / (timing.total_ms * 0.06))
		var end := _delay + Swing.time_at(timing, from_pose + 0.04) * 0.06
		_drift_rate = clampf((end - _drift_start) / span, 0.001, 1.0)
		extra_ticks = span * (1.0 - _drift_rate)


# Use the actual reaction deadline, including any opener delay. Short
# windows still leave room to brake before releasing the lower hand.
func _switch_after_attack(forced: bool) -> bool:
	# Sample the held side only at the recovery boundary. A queued
	# follow-up always has priority and never changes the active grip.
	if forced:
		return true
	return refined and tuning.values.auto_return and not demonstration and not queued \
			and _attack_side(_axis()) != grip


func light_switch_start() -> int:
	if action != Action.LIGHT or queued or outcome_tick < 0:
		return -1
	if swing.regrip:
		return _join
	if not hit:
		var release := maxi(outcome_tick, _close_frame)
		if _walking_out or frame > release:
			return -1
		return release if _switch_after_attack(miss_finish) else -1
	if not _switch_after_attack(recoil_finish) or _walking_out:
		return -1
	var brake := _delay + Tuning.frames(Swing.time_at(attack.timing, 0.48))
	var start := maxi(maxi(outcome_tick + 1, brake), _close_frame)
	return start if frame <= start else -1


func overhead_switch_start() -> int:
	if not swing.grounded or action not in [Action.OVERHEAD, Action.FINISH]:
		return -1
	if swing.regrip:
		return _join
	if not _switch_after_attack(overhead_finish) or _walking_out:
		return -1
	var timing = attack.timing
	var start := Tuning.frames(timing.total_ms - timing.durations[-1])
	return start if frame <= start else -1


func _light_move() -> String:
	if outcome_tick < 0:
		return "Heavy / underhand"
	if follow == Action.LIGHT:
		return "Light cut"
	return "Diagonal heavy" if hit else "Rising underhand"


func _window() -> bool:
	return not parried and not swing.regrip and action in [Action.LIGHT, Action.HEAVY, Action.RISE] \
			and frame >= _open_frame and frame < _close_frame


# All windows run on combat ticks. The end is exclusive. A heavy becomes
# RETURN at the low guard. A high transfer also has its own recovery clock.
func recovery_span() -> Vector2i:
	match action:
		Action.LIGHT, Action.RISE, Action.OVERHEAD, Action.FINISH:
			if queued or (action == Action.LIGHT and reacting and outcome_tick < 0):
				return Vector2i.ZERO
			var change := light_switch_start() if action == Action.LIGHT else overhead_switch_start()
			if change >= 0:
				return Vector2i(change, change + Tuning.frames(_return_ms()))
			var timing = attack.timing
			var extra := extra_ticks + _delay if action == Action.LIGHT else 0.0
			var end := ceili(timing.total_ms * 0.06 + extra - 0.0001)
			var start := ceili((timing.total_ms - timing.durations[-1]) * 0.06 + extra - 0.0001)
			if action in [Action.LIGHT, Action.RISE]:
				start = maxi(start, _close_frame)
			return Vector2i(start, end)
		Action.RETURN:
			return Vector2i(0, Tuning.frames(_return_ms()))
		Action.KICK:
			return Vector2i(26, KICK_DURATION)
		Action.BASH:
			return Vector2i(34, swing.bash.duration())
	return Vector2i.ZERO


func _return_ms() -> float:
	if swing.grounded:
		return _cut_settings.overhead_switch_ms
	if action == Action.LIGHT:
		return _cut_settings.recoil_ms if hit else _cut_settings.miss_switch_ms
	if swing.regrip and swing.regrip.high:
		return _cut_settings.high_ms + (0.0 if hit else _cut_settings.high_miss)
	var duration: float = _cut_settings.low_ms if swing.regrip else attack.timing.durations[-1]
	return duration + (_cut_settings.miss if swing.missed_heavy else 0.0)


# X is the number of frames accepting a fresh action, Y the frames in which
# footwork can resume. Never cut into a strike, a chain or a planted step.
func recovery_leads(span: Vector2i) -> Vector2i:
	var available := maxi(0, span.y - span.x)
	if not available:
		return Vector2i.ZERO
	var key: String = MOVE_KEYS[action]
	var move_ticks := Tuning.frames(tuning.values[key])
	if swing.regrip:
		# The passing step owns both feet until the new stance is planted.
		move_ticks = 0
	elif action == Action.KICK:
		move_ticks = mini(move_ticks, KICK_DURATION - 44)
	elif action == Action.BASH:
		var landed := SteppingBash.FRONT_LAND if swing.bash is SteppingBash else Bash.LAND
		move_ticks = mini(move_ticks, span.y - landed)
	return Vector2i(mini(available, Tuning.frames(tuning.values.buffer_ms)), mini(available, move_ticks))


func can_buffer() -> bool:
	var span := recovery_span()
	return frame < span.y and frame >= span.y - recovery_leads(span).x


func _recover_move() -> void:
	_recovery_velocity = Vector3.ZERO
	if demonstration:
		return
	var span := recovery_span()
	var lead := recovery_leads(span).y
	var remaining := span.y - frame
	if remaining <= 0 or remaining > lead:
		return
	var axis := _axis()
	if axis.is_zero_approx():
		return
	# Rebase the authored step on the moving actor. Otherwise a late
	# strafe would snap back to the original path on the following tick.
	var weight := smoothstep(0, lead, lead - remaining + 1)
	var offset: Vector3 = actor.basis.inverse() * (actor.position - _start)
	_recovery_velocity = _translate(axis * weight)
	if not _recovery_velocity.is_zero_approx():
		if not _walking_out:
			# Seed the walk from the wide armed stance before the first step.
			model.stride.pose(model, 0.0, 0.0, Vector3.ZERO, 1.0, Vector3.UP, 1.0)
			_walking_out = true
		actor.rotation.y = rotate_toward(actor.rotation.y, _heading(), 0.05)
	_start = actor.position - actor.basis * offset


func _attack_side(axis: Vector2) -> Tuning.Grip:
	if axis.x == 0.0:
		return opposite_grip() if swing.regrip else grip
	return Tuning.Grip.LEFT if axis.x < 0 else Tuning.Grip.RIGHT


func opposite_grip() -> Tuning.Grip:
	return Tuning.Grip.RIGHT if grip == Tuning.Grip.LEFT else Tuning.Grip.LEFT


func strike_side() -> Tuning.Grip:
	return opposite_grip() if swing.transfer else grip


func _change_grip() -> void:
	grip = opposite_grip()
	grip_space.basis = Basis.FLIP_X if grip == Tuning.Grip.LEFT else Basis.IDENTITY
	if not demonstration and has_knight():
		# Refresh the intercept in the new grip without restarting the drill.
		guard.right_angle = -1.0
		knight.aim_guard(guard, grip_space.global_transform, tuning.values.right_parry == 0)


const WINDUP_NAMES := {Action.LIGHT: "light", Action.HEAVY: "heavy", Action.RISE: "rise",
		Action.OVERHEAD: "overhead", Action.BASH: "bash"}


func _opener() -> bool:
	return refined and not demonstration and not committed_chain and not queued and not hit \
			and not swing.regrip and not swing.transfer


func preparing() -> bool:
	if not _opener():
		return false
	match action:
		Action.DRAW:
			return swing.direct
		Action.BASH:
			return frame < Bash.DRIVE
		Action.LIGHT, Action.HEAVY, Action.OVERHEAD, Action.RISE:
			return attack.timing.phase_at(attack.progress) == 0
	return false


# Use the animation clock, including the heavy's slow pull and the
# overlap with a handoff. Never restart windup when the second hand closes.
func windup_depth() -> float:
	if not _opener() or not WINDUP_NAMES.has(action):
		return -1.0
	if action == Action.BASH:
		# The shove has a short drive to the planted foot instead of a
		# separate backswing. Contact immediately locks the action.
		if frame < Bash.DRIVE or frame >= SteppingBash.PLANT or swing.bash.contact >= 0:
			return -1.0
		return inverse_lerp(Bash.DRIVE, SteppingBash.PLANT, frame)
	var clock := attack.timing
	if clock.phase_at(attack.progress) != 1:
		return -1.0
	return (attack.progress * clock.total_ms - clock.durations[0]) / clock.durations[1]


func cancel_source() -> String:
	match action:
		Action.DRAW: return "rise"
		Action.RETURN: return "rise" if swing.regrip and swing.regrip.high else "heavy"
		Action.FINISH: return "overhead"
	return WINDUP_NAMES.get(action, "")


func preparation_depth() -> float:
	if not preparing():
		return -1.0
	if action == Action.BASH:
		return float(frame) / Bash.DRIVE
	if action == Action.DRAW:
		return frame / (Swing.LIGHT_LOAD + tuning.profiles[3][0] * 0.06)
	var lead := Swing.LIGHT_LOAD if action == Action.RISE else 0
	return (lead + attack.progress * attack.timing.total_ms * 0.06) / (lead + attack.timing.durations[0] * 0.06)


func recovery_cancel_start(span: Vector2i) -> int:
	if not tuning.values.cancel_recovery or swing.regrip or span.y <= span.x:
		return -1
	var start := span.x + ceili((span.y - span.x) * tuning.values.recovery_pct / 100.0)
	if action == Action.BASH and swing.bash.contact >= 0:
		start = maxi(start, SteppingBash.FRONT_LAND if swing.bash is SteppingBash else Bash.LAND)
	return start


func _in_cancel_recovery() -> bool:
	if not tuning.values.cancel_recovery or action == Action.KICK:
		return false
	var span := recovery_span()
	var start := recovery_cancel_start(span)
	return start >= 0 and frame >= start and frame < span.y


func _redirect_delay() -> int:
	return roundi(maxf(0.0, windup_depth()) * tuning.values.parry_delay)


func _exchanging() -> bool:
	if not refined or demonstration or committed_chain or action == Action.DODGE:
		return false
	if swing.transfer:
		return true
	# Keep the carry after contact committed. Only the hand exchange
	# itself permits an escape, never the low or high follow-through.
	return swing.regrip != null and swing.recovery >= 0.22 and swing.recovery < 0.76


func can_cancel(next: Action, axis := Vector2.ZERO) -> bool:
	if parried or not refined or demonstration or queued or cancel_count >= Rules.cap(tuning.values):
		return false
	var source := cancel_source()
	if source.is_empty() or not CANCEL_TARGETS.has(next):
		return false
	var target: String = CANCEL_TARGETS[next]
	var v := tuning.values
	if not Rules.enabled(v, source, target):
		return false
	if next in [Action.DODGE, Action.PARRY] and axis.is_zero_approx():
		return false
	if fighting and duel != null and duel.finished:
		return false
	if next == Action.DODGE and dodge_wait > 0:
		return false
	if next in [Action.LIGHT, Action.HEAVY] and _attack_side(axis) != grip:
		return false
	if swing.transfer or swing.regrip:
		return next == Action.DODGE and v.cancel_grip and _exchanging()
	if _in_cancel_recovery():
		return true
	var depth := preparation_depth()
	var field := "prep"
	if depth < 0.0:
		depth = windup_depth()
		field = "wind"
	if depth < 0.0:
		return false
	# Reserve a valid heavy follow-up for the combo once its window opens.
	if next == Action.HEAVY and _window():
		return false
	return depth * 100.0 < v[Rules.key(source, target, field)] - 0.00001


func _dodge_switch(axis: Vector2) -> void:
	var used := cancel_count + 1
	var opening := swing.transfer
	var returning := swing.regrip
	var partial_draw := swing.exchange_draw
	var start := opening.t if opening else swing.recovery
	attack.cancel()
	buffered = Action.IDLE
	_idle()
	request(Action.DODGE, axis)
	cancel_count = used
	swing.exchange_draw = partial_draw
	swing.evade_open = opening
	swing.evade_return = returning
	_switch_from = start
	if opening:
		# The rig is already reflected into the destination grip.
		dodge.move = -dodge.move if axis.x != 0.0 else dodge.move


func request(next: Action, axis := Vector2.ZERO, switch_grip := false) -> void:
	if fighting and duel != null and duel.finished:
		return
	if next == Action.DODGE and dodge_wait > 0 and not demonstration and tuning.values.refined:
		_note("Dodge cooling down")
		return
	if next == Action.KICK:
		if can_kick():
			queued = true
		return
	if action != Action.IDLE:
		if can_cancel(next, axis):
			if _exchanging():
				_dodge_switch(axis)
			else:
				_redirect(next, axis)
			return
		if refined and swing.transfer and not demonstration:
			return
		if refined and not demonstration and not queued:
			var repeat_light := action == Action.LIGHT and hit and next == Action.LIGHT and _window()
			var counter := can_kick() and next in [Action.LIGHT, Action.HEAVY]
			if repeat_light or counter:
				follow = next
				queued = true
				return
		var underhand := next == Action.DRAW and (action == Action.HEAVY or (action == Action.LIGHT and outcome_tick >= 0 and not hit))
		if _window() and (next == Action.HEAVY or underhand or (action == Action.RISE and next == Action.OVERHEAD)):
			queued = true
		elif can_buffer() and not demonstration and next in [Action.LIGHT, Action.HEAVY, Action.DRAW,
				Action.OVERHEAD, Action.BASH, Action.PARRY, Action.DODGE]:
			buffered = next
			_buffer_axis = axis
			_view()
		return
	refined = bool(tuning.values.refined) and not study_openers
	swing.light.refined = refined
	_start = actor.position
	_delay = 0
	handoff_end = 0
	hit = false
	actor.rotation.y = _heading()
	# Only an opener can change hands. A buffered request carries the axis
	# from the click, and a chain has already been handled above.
	var change := switch_grip if demonstration else _attack_side(axis) != grip
	if not demonstration and next in [Action.LIGHT, Action.HEAVY] and model.gait > 0.0:
		swing.leave_stride(model, change)
	if change and next in [Action.LIGHT, Action.HEAVY]:
		swing.transfer = Swing.Transfer.new(tuning.values, next == Action.LIGHT)
		if not demonstration:
			swing.transfer.from_walk(model, grip_space)
			var gap: float = actor.position.distance_to(target.position)
			swing.transfer.distance = minf(swing.transfer.distance, maxf(0.0, gap - 0.86))
		grip_space.basis = Basis.IDENTITY if grip == Tuning.Grip.LEFT else Basis.FLIP_X
	match next:
		Action.LIGHT:
			swing.light.style = int(tuning.values.cut_style) as Swing.Light.Cut
			reacting = tuning.values.early == 0
			outcome_tick = -1
			extra_ticks = 0.0
			_drift_rate = 1.0
			_begin(next, tuning.profiles[0])
			_set_window(0, _delay)
		Action.HEAVY:
			_heavy(false)
		Action.OVERHEAD:
			if demonstration and study_openers:
				swing.style = Swing.Style.AXE
				_begin(next, Tuning.PanelData.LAB_OVERHEAD, int(tuning.values.hold))
			else:
				_grounded(next)
		Action.DODGE:
			defence = tuning.values.duplicate()
			action = next
			dodge.phase = 0.0
			dodge.move = -Dodge.Kind.HOP if grip_axis(axis).x < 0 else Dodge.Kind.HOP
			_evade = actor.basis * Vector3(axis.x, 0, axis.y).normalized()
		Action.BASH:
			action = next
			if tuning.values.bash_style == Tuning.Bash.STEP:
				swing.bash = SteppingBash.new(actor.position.distance_to(target.position))
			else:
				swing.bash = Bash.new()
			swing.bash.start(true, true)
		Action.PARRY:
			defence = tuning.values.duplicate()
			action = next
			model.overhead = guard
			axis = grip_axis(axis)
			guard.direction = Vector2(signf(axis.x), 0) if absf(axis.x) >= absf(axis.y) else Vector2(0, signf(axis.y))
			guard.recoil = -1
		Action.DRAW: _draw(true)


# Keep the active grip. Only actual cancels consume the sequence limit.
# A parry counter keeps six ticks of sweep and a repeat cut keeps the recoil.
func _redirect(next: Action, axis: Vector2) -> void:
	var chain := follow != Action.IDLE
	var used := cancel_count + (0 if chain else 1)
	var ticks := 10
	if not chain:
		var field := Rules.key(cancel_source(), CANCEL_TARGETS[next], "blend")
		ticks = tuning.values[field]
	var delay := 0
	if next == Action.PARRY:
		delay = _redirect_delay()
		ticks = mini(ticks, tuning.values.parry_start) + delay
	elif next in [Action.LIGHT, Action.HEAVY]:
		var times: Array = tuning.profiles[0 if next == Action.LIGHT else 1]
		ticks = mini(ticks, Tuning.frames(times[0] + times[1]))
	elif next == Action.BASH:
		ticks = mini(ticks, Bash.DRIVE)
	elif next == Action.DODGE:
		ticks = mini(ticks, tuning.values.dodge_start + tuning.values.dodge_active)
	var blend := Swing.Blend.new(model, ticks) if ticks > 0 else null
	if blend and (action == Action.PARRY or next == Action.PARRY):
		blend.capture_feet(model)
	attack.cancel()
	buffered = Action.IDLE
	_idle()
	request(next, axis)
	cancel_count = used
	committed_chain = chain
	if next == Action.PARRY:
		defence.parry_start += delay
		guard.entry_blend = blend
	else:
		swing.entry_blend = blend


func _grounded(next: Action) -> void:
	_start = actor.position
	var idle := next == Action.OVERHEAD
	if not idle:
		committed_chain = true
	swing.grounded = Swing.Grounded.new(model, _start.distance_to(target.position), idle or swing.two_step, idle)
	swing.grounded.carry_rise = refined
	swing.grounded.extended = extended_overhead
	swing.grounded.pull_back = pull_overhead and extended_overhead
	_begin(next, tuning.profiles[2])


func _begin(next: Action, times: Array, extra := 0) -> void:
	action = next
	frame = 0
	queued = false
	hit = false
	_cut_settings = tuning.values.duplicate()
	attack.start(G.Greataxe, MOVE, false, times)
	swing.prepare_pull(attack.timing, extra)
	handoff_end = swing.transfer.duration if swing.transfer else 0
	if swing.transfer:
		var limit := Melee.Blade.WINDUP if next == Action.LIGHT else 0.105
		_delay = swing.transfer.delay(Swing.time_at(attack.timing, limit))
		_pose(0.0)


func _heavy(linked: bool) -> void:
	swing.light.explosive_heavy = tuning.values.heavy_style != Tuning.Heavy.PREVIOUS
	swing.extend_arm = tuning.values.heavy_style == Tuning.Heavy.EXTENDED
	if linked:
		committed_chain = true
		_linked_at = roundi(attack.progress * attack.timing.total_ms * 0.06)
		swing.light.chain_heavy(_linked_at, _linked_at, attack.timing)
		_delay = swing.light.heavy_tick - _linked_at
	else:
		swing.style = Swing.Style.GUARD_HEAVY
	_begin(Action.HEAVY, tuning.profiles[1], int(tuning.values.hold))
	_set_window(1, _delay)
	_join = _windup_end


func _draw(direct: bool) -> void:
	committed_chain = not direct
	var frame_at_input := frame
	action = Action.DRAW
	frame = 0
	queued = false
	swing.direct = direct
	swing.draw_source = Melee.Blade.FOLLOW
	if not direct and reacting and frame_at_input > outcome_tick and swing.miss_carry == 0.0:
		swing.draw_source = attack.phase_progress()
	swing.rise_frame = -Swing.LIGHT_LOAD
	if demonstration and study_openers:
		swing.light_rise = true
		swing.deep_draw = true
		swing.steep_cut = true
		return
	swing.style = Swing.Style.GUARD_HEAVY
	swing.rising = true
	swing.draw_entry = true
	swing.light.contact_pose = -1.0
	swing.rise_style = tuning.values.rise_style


func _rise(missed_heavy: bool) -> void:
	if action != Action.DRAW:
		committed_chain = true
	swing.miss_carry = 0.0
	swing.missed_heavy = missed_heavy
	swing.rising = true
	swing.rise_frame = 0
	_start = actor.position
	var profile := 4 if swing.light_rise else 3
	var times: Array = tuning.profiles[profile].duplicate()
	swing.rise_style = Tuning.Rise.PREVIOUS if swing.light_rise else tuning.values.rise_style
	if swing.two_step:
		# Leave room for the target. Commit to one heading for both steps.
		var clearance := 1.10 if swing.long_step else 1.40
		var distance := Swing.Underhand.LONG_ADVANCE if swing.long_step else Swing.Underhand.ADVANCE
		var gap: float = actor.position.distance_to(target.position)
		swing.stride_length = clampf(gap - clearance, 0.0, distance)
		if swing.long_step:
			# Hold the weight slightly farther back until the edge clears a close target.
			swing.weight_delay = clampf(1.28 - (gap - swing.stride_length), 0.0, 0.18)
	if missed_heavy:
		times[0] += 100
		times[1] += 100
	_begin(Action.RISE, times)
	_set_window(profile)
	_join = _windup_end


func _heading() -> float:
	if not locked:
		return _yaw
	var to_target: Vector3 = target.position - actor.position
	return atan2(-to_target.x, -to_target.z)


func _translate(axis: Vector2) -> Vector3:
	var velocity: Vector3 = actor.basis * Vector3(axis.x, 0, axis.y) * 2.65
	var next: Vector3 = (actor.position + velocity * STEP).limit_length(LIMIT)
	var away: Vector3 = next - target.position
	if away.length() < 0.86:
		next = target.position + away.normalized() * 0.86
	velocity = (next - actor.position) / STEP
	actor.position = next
	return velocity


func _walk(axis: Vector2) -> void:
	actor.rotation.y = _heading()
	var velocity := _translate(axis)
	if locked:
		actor.rotation.y = _heading()
	if velocity.length() > 0.02 or model.gait > 0.01:
		_stride_with_grip(velocity, swing.light.cut(model, 0.0, _clock))
	else:
		swing.idle_tick = _clock
		_pose(0.0)


# Use one armed stride solver throughout the transition to idle movement.
# Carry the sampled recovery grip over the walk instead of snapping to guard.
func _stride_with_grip(velocity: Vector3, step: Vector3) -> void:
	var human = model.human
	var palms: Transform3D = human.main_target
	var spacing: float = human.spacing
	var slide: float = human.grip_slide
	var roll: Vector2 = human.fixed_grip_roll
	model.animate_motion(velocity.length(), STEP, false, false, 1.0, false, MOVE, velocity)
	palms.origin.y -= step.x * (1.0 - 0.55 * model.gait)
	human.main_target = palms
	human.spacing = spacing
	human.grip_slide = slide
	human.fixed_grip_roll = roll
	human.Grip.fit(human, palms, false, spacing)
	human.fit_weapon()


func _pose(pose: float) -> void:
	pose = minf(pose, Melee.Blade.READY - 0.0001)
	if _walking_out:
		_stride_with_grip(_recovery_velocity, model.overhead.apply(model, pose))
		return
	model.animate_motion(0, STEP, false, false, pose, false, MOVE)
	if swing.regrip:
		swing.regrip.settle(model)
	elif swing.transfer:
		swing.transfer.settle(model)
		if swing.transfer.t >= 1.0:
			# Restore the joined-palm representation before an immediate
			# redirect on the very tick both hands are secured.
			if swing.exchange_draw:
				var human = model.human
				human.spacing = (human.main_target.origin - human.left_target.origin).length() * human.scale.x
				human.main_target.origin = (human.main_target.origin + human.left_target.origin) * 0.5
				swing.exchange_draw = null
			_change_grip()
			swing.transfer = null
	elif action in [Action.PARRY, Action.KICK]:
		if guard.direction == Vector2.RIGHT:
			guard.plant_right(model.human.skeleton)
		elif guard.weapon_side:
			guard.plant_side(model.human.skeleton, "Left", -1.0)
		if guard.entry_blend:
			guard.entry_blend.settle(model)
	elif swing.grounded:
		swing.grounded.rear_foot(model.human)
	elif action == Action.BASH:
		swing.bash.roll_feet(model.human)
	else:
		swing.roll_rear_foot(model, pose)
	if swing.entry_blend:
		swing.entry_blend.settle(model)


func _physics_process(_delta: float) -> void:
	if _paused:
		return
	if fighting:
		duel.tick(self)
	else:
		_step()


func _step() -> void:
	if _hold > 0:
		_hold -= 1
		return
	dodge_wait = maxi(0, dodge_wait - 1)
	_recover_move()
	_clock = (_clock + 1) % swing.light.idle_ticks
	swing.idle_tick = _clock
	_message_time = maxi(0, _message_time - 1)
	if action == Action.IDLE:
		_walk(_axis())
	elif action == Action.BASH and swing.bash is SteppingBash and frame == 0 and model.gait > 0.0:
		# Let the walk solver finish its last stride before the bash takes
		# over both feet. Keep the attack clock at the start of the load.
		model.gait = move_toward(model.gait, 0.0, 0.10)
		_walk(Vector2.ZERO)
		_start = actor.position
	else:
		# Start the follow-up on this tick, without replaying the last light pose.
		if follow != Action.IDLE:
			if (action == Action.PARRY and guard.recoil >= 6) or (action == Action.LIGHT and frame >= outcome_tick + 3):
				_redirect(follow, Vector2.ZERO)
		elif action == Action.LIGHT and reacting and queued:
			if hit:
				_heavy(true)
			else:
				_draw(false)
		if action == Action.PARRY and queued and follow == Action.IDLE and guard.recoil >= 6:
			action = Action.KICK
			queued = false
			_start = actor.position
			guard.kick.reset(clampf(_start.distance_to(target.position), guard.kick.GAP, 2.32))
			frame = 0
		frame += 1
		var blend := guard.entry_blend if action == Action.PARRY else swing.entry_blend
		if blend:
			blend.tick = frame
			if frame >= blend.duration:
				swing.entry_blend = null
				guard.entry_blend = null
		match action:
			Action.KICK: _kick()
			Action.DODGE: _dodge()
			Action.PARRY:
				guard.clock = _clock
				guard.age = roundi(_pose_tick(Guard.ACTIVE, Guard.END + 1, 60))
				if guard.recoil >= 0:
					guard.recoil += 1
				_pose(0.0)
				if frame >= defence_total():
					_idle()
			Action.BASH: _bash()
			Action.RETURN: _return_to_guard(frame)
			Action.DRAW:
				swing.rise_frame = frame - Swing.LIGHT_LOAD
				_pose(0.0)
				if swing.rise_frame == 0:
					_rise(false)
			_: _cut()
	if action == Action.IDLE and buffered != Action.IDLE:
		var next := buffered
		buffered = Action.IDLE
		request(next, _buffer_axis)
	if not fighting:
		if target.visible:
			_opponent()
		_view()


func _return_to_guard(ticks: int) -> void:
	swing.recovery = minf(1.0, ticks * STEP * 1000 / _return_ms())
	_pose(lerpf(Swing.Underhand.JOIN, 0.915, swing.recovery))
	if swing.recovery >= 1.0:
		if swing.regrip:
			_change_grip()
			_idle()
			_pose(0.0)
		else:
			_idle()


func _cut() -> void:
	if swing.regrip:
		_return_to_guard(frame - _join)
		return
	swing.walk_tick = frame
	var previous: Transform3D = model.human.weapon.global_transform
	var delta := STEP
	var local_frame := frame - _delay if action in [Action.LIGHT, Action.HEAVY] else frame
	if swing.transfer:
		if local_frame <= 0:
			delta = 0.0
		actor.position = (_start - actor.basis.z * swing.transfer.advance_step(frame)).limit_length(LIMIT)
		if frame == swing.transfer.duration:
			_start = actor.position
	elif _delay and action == Action.HEAVY and swing.style == Swing.Style.LIGHT:
		swing.light.frame = _linked_at + frame
	if action == Action.LIGHT and reacting and outcome_tick >= 0 and frame > _drift_start and frame <= _close_frame:
		delta *= _drift_rate
	if swing.duration_ms:
		var elapsed := swing.swing_time_ms(maxi(0, local_frame) * STEP * 1000)
		delta = maxf(0.0, elapsed * 0.001 - attack.progress * attack.cooldown)
	attack.advance(delta)
	var pose := attack.phase_progress()
	if _can_turn():
		# Facing is committed before the edge starts moving quickly.
		var turn := 0.10 * (1.0 - smoothstep(0.08, TURN_END, pose))
		actor.rotation.y = rotate_toward(actor.rotation.y, _heading(), turn)
	if not swing.transfer and action in [Action.LIGHT, Action.HEAVY] and tuning.values.step > 0.0:
		var drive := smoothstep(0.16, 0.42, pose)
		if _delay and action == Action.HEAVY and swing.style == Swing.Style.LIGHT:
			drive = 1.0
		actor.position = (_start - actor.basis.z * tuning.values.step * drive).limit_length(LIMIT)
	if action == Action.HEAVY and local_frame >= _join:
		pose = Swing.Underhand.JOIN
	if action == Action.LIGHT and not hit and (queued or (reacting and outcome_tick < 0)):
		pose = minf(pose, Melee.Blade.FOLLOW)
	if action == Action.LIGHT and not parried and _switch_after_attack(miss_finish) and not hit and (outcome_tick < 0 or frame <= _close_frame):
		# The original cut turns back a few frames before FOLLOW. Ease out
		# through that turn and keep both fists planted until the deadline.
		if outcome_tick < 0:
			swing.miss_carry = 0.30 * clampf(inverse_lerp(0.55, Melee.Blade.FOLLOW, pose), 0.0, 1.0)
		else:
			pose = Melee.Blade.FOLLOW
			swing.miss_carry = 1.0 - 0.70 * exp(-float(frame - outcome_tick) / 18.0)
	elif swing.miss_carry > 0.0:
		swing.miss_carry = move_toward(swing.miss_carry, 0.0, 0.06)
	if action == Action.RISE:
		swing.rise_frame = frame
		if swing.two_step:
			swing.stride_progress = smoothstep(0.0 if swing.long_step else 0.045, 0.43, pose)
			actor.position = (_start - actor.basis.z * swing.travelled).limit_length(LIMIT)
		swing.confirmed = queued and hit
		if swing.confirmed and demonstration and jump_preview:
			var gather := smoothstep(0.45, 0.59, pose)
			swing.gather = minf(gather, swing.gather + 0.12) if swing.two_step else gather
	elif swing.grounded:
		# Map adjusted phase durations back to the authored 60 Hz keys.
		var tick := Swing.time_at(_overhead_clock, pose) * 0.06
		var step: float = swing.grounded.advance(tick)
		actor.position = (_start - actor.basis.z * step).limit_length(LIMIT)
	elif action == Action.JUMP:
		swing.finish_frame = frame
		var jump := Swing.Bound.bound(frame, true)
		if swing.long_step:
			jump.z *= _jump_scale
		elif swing.two_step:
			jump.z = maxf(jump.z, -maxf(0, _start.distance_to(target.position) - 0.86))
		var travel: Vector3 = _start + actor.basis * jump
		actor.position = Vector3(travel.x, 0, travel.z).limit_length(LIMIT) + Vector3.UP * travel.y
	_pose(pose)
	var resolved := action == Action.LIGHT and outcome_tick >= 0
	if not resolved and attack.in_contact_window() and pose >= (0.23 if action == Action.LIGHT else 0.34):
		attack.strike_with_weapon(actor, previous, model.human.weapon.global_transform, STEP)
	if action == Action.LIGHT and not parried and outcome_tick < 0 and (hit or pose >= Melee.Blade.FOLLOW):
		_resolve_light()
	if action == Action.LIGHT and queued and not reacting and follow == Action.IDLE:
		if hit:
			_heavy(true)
			return
		if pose >= Melee.Blade.FOLLOW:
			_draw(false)
			return
	var overhead_change := overhead_switch_start()
	if overhead_change >= 0 and frame >= overhead_change:
		_join = frame
		swing.regrip = Swing.RecoveryTransfer.new(model, false, Swing.RecoveryTransfer.Entry.OVERHEAD)
		swing.regrip.pull_back = swing.grounded.pull_back
		return
	var change := light_switch_start()
	if change >= 0 and frame >= change and not swing.transfer:
		_join = frame
		var source := Swing.RecoveryTransfer.Entry.RECOIL if hit else Swing.RecoveryTransfer.Entry.LIGHT_MISS
		swing.regrip = Swing.RecoveryTransfer.new(model, not hit, source)
		return
	if action == Action.HEAVY and local_frame >= _join:
		swing.style = Swing.Style.GUARD_HEAVY
		swing.light.heavy_tick = 0
		swing.light.contact_pose = -1.0
		if queued:
			_rise(not hit)
		else:
			swing.missed_heavy = not hit
			if _switch_after_attack(low_finish):
				swing.regrip = Swing.RecoveryTransfer.new(model, not hit, Swing.RecoveryTransfer.Entry.LOW)
			action = Action.RETURN
			frame = 0
		return
	if action == Action.RISE and frame == _join:
		if hit and queued:
			if not (demonstration and jump_preview):
				_grounded(Action.FINISH)
				return
			swing.style = Swing.Style.DRIVE
			swing.light_rise = true
			_start = actor.position
			if swing.long_step:
				# Commit to the available space at takeoff. Shorten the entire
				# arc instead of abruptly stopping forward motion in the air.
				var room := _start.distance_to(target.position) - 1.46
				_jump_scale = clampf(room / Swing.Bound.Leap.DISTANCE, 0.0, 1.0)
			_begin(Action.JUMP, swing.finish_times)
			return
		queued = false
		if _switch_after_attack(high_finish):
			swing.regrip = Swing.RecoveryTransfer.new(model, not hit, Swing.RecoveryTransfer.Entry.HIGH)
			_delay = 0
			action = Action.RETURN
			frame = 0
			return
	if attack.progress >= 1.0:
		_idle()


func _contact(move: int, token: int, velocity: Vector3, weapon: int, head: bool,
		point: Vector3, axis: Vector3) -> void:
	if fighting and not duel.contact(self):
		return
	hit = true
	_hold = roundi(tuning.values.hitstop * 0.06)
	_recoil = 18
	target.health = target.max_health
	if not seeking and not fighting:
		target.apply_hit(move, token, velocity, weapon, head, point, axis)
	if action == Action.LIGHT:
		swing.light.contact_pose = attack.phase_progress()
		swing.light.resistance = tuning.values.resistance * 0.01
	_note(NAMES[action] + " hit")


func can_kick() -> bool:
	return action == Action.PARRY and not queued and guard.recoil >= 0 and guard.recoil < defence.kick_window


func _kick() -> void:
	var kick := guard.kick
	kick.frame = frame
	guard.age += 1
	guard.clock = _clock
	guard.recoil += 1
	# Solve the step relative to the parry, then transfer travel to the actor.
	actor.position = _start
	model.position.x = 0.0
	_pose(0.0)
	if not _walking_out:
		kick.step_in(model, grip_space.global_transform, guard.weapon_side)
		actor.position = (_start + actor.basis.z * model.position.z).limit_length(LIMIT)
	else:
		actor.position = (_start - actor.basis.z * kick.advance).limit_length(LIMIT)
	model.position.z = 0.0
	if frame >= 17 and frame <= 25 and kick.impact < 0:
		var shape: CollisionShape3D = target.get_node("Collision")
		var capsule: CapsuleShape3D = shape.shape
		var half := Vector3.UP * (capsule.height * 0.5 - capsule.radius)
		var points := Geometry3D.get_closest_points_between_segments(
				kick.joint(model, "LeftFoot"), kick.joint(model, "LeftToes"),
				shape.global_position - half, shape.global_position + half)
		if points[0].distance_to(points[1]) <= capsule.radius + 0.05:
			if fighting and not duel.contact(self):
				return
			kick.impact = frame
			hit = true
			_dummy_start = target.position
			_push = -actor.basis.z * kick.PUSH
			_recoil = 20
			_hold = roundi(tuning.values.hitstop * 0.06)
			_note("Kick connected")
	if kick.impact >= 0:
		var t := smoothstep(0, 28, frame - kick.impact)
		target.position = (_dummy_start + _push * t).limit_length(LIMIT - 1.0)
	elif frame == 26:
		_note("Kick missed")
	if frame >= KICK_DURATION:
		_idle()


# Map each tuned phase onto the original clip. The snapshot keeps a
# paused defence stable when sliders change partway through the action.
func defence_phases() -> Vector3i:
	if action == Action.DODGE:
		return Vector3i(defence.dodge_start, defence.dodge_active, defence.dodge_land)
	return Vector3i(defence.parry_start, defence.parry_active,
			defence.parry_success if guard.recoil >= 0 else defence.parry_fail)


func defence_total() -> int:
	var p := defence_phases()
	return p.x + p.y + p.z


func _pose_tick(start: int, end: int, total: int) -> float:
	var p := defence_phases()
	if frame < p.x:
		return float(frame) * start / p.x
	if frame < p.x + p.y:
		return start + float(frame - p.x) * (end - start) / p.y
	return end + float(frame - p.x - p.y) * (total - end) / p.z


func _parrying() -> bool:
	return frame >= defence.parry_start and frame < defence.parry_start + defence.parry_active


func _parry_cue() -> Vector2i:
	var v := tuning.values
	var last: int = Knight.CONTACT - v.parry_start - _redirect_delay() + 1
	return Vector2i(last - v.parry_active, last)


func _dodge() -> void:
	var pose := _pose_tick(2, 18, DODGE_TICKS)
	dodge.phase = pose / DODGE_TICKS
	var transfer := lerpf(_switch_from, 1.0, smoothstep(0.0, 0.88, dodge.phase))
	if swing.evade_open:
		swing.evade_open.t = transfer
		if swing.exchange_draw:
			swing.exchange_draw.tick = mini(8, ceili(pose))
	elif swing.evade_return:
		swing.recovery = transfer
	var travel: float = dodge._distance(dodge.phase) * defence.dodge_distance / Dodge.DISTANCE[Dodge.Kind.HOP]
	var next := (_start + _evade * travel).limit_length(LIMIT)
	var away: Vector3 = next - target.position
	if away.length() < 0.86:
		next = target.position + away.normalized() * 0.86
	actor.position = next
	# Borrow the Warrior hop's legs, retaining the great axe guard and
	# easing the feet out of the wide stance at takeoff and back on landing.
	model.animate_motion(0, STEP, false, false, 0.0, false, MOVE, Vector3.ZERO, dodge)
	var plant := 1.0 - smoothstep(0, 5, pose) + smoothstep(18, DODGE_TICKS, pose)
	if plant > 0.0:
		var step := swing.evade_step
		var drop: float = model.human.plant_feet(plant, plant, 0.0, step)
		model.position.y = lerpf(model.position.y, drop, plant)
		model.human.shape_knees()
	if swing.evade_open:
		swing.evade_open.finish(model.human)
	elif swing.evade_return:
		swing.evade_return.settle(model, false)
	if frame >= defence_total():
		if refined and not demonstration:
			dodge_wait = defence.dodge_cooldown + (defence.cancel_penalty if cancel_count > 0 else 0)
		var switched := swing.evade_open != null or swing.evade_return != null
		if switched:
			_change_grip()
		_idle()
		if switched:
			_pose(0.0)


func _bash() -> void:
	var bash := swing.bash
	var previous: Transform3D = model.human.weapon.global_transform
	bash.frame = frame
	var travel: Vector3 = _start + actor.basis * bash.travel()
	actor.position = Vector3(travel.x, 0, travel.z).limit_length(LIMIT) + Vector3.UP * travel.y
	_pose(0.0)
	if bash.touches(previous, model.human.weapon.global_transform, target.get_node("Collision")):
		if fighting and not duel.contact(self):
			return
		hit = true
		bash.contact = frame
		bash.resistance = tuning.values.resistance * 0.01
		_dummy_start = target.position
		_push = -actor.basis.z * bash.push_distance()
		_recoil = 20
		_hold = roundi(tuning.values.hitstop * 0.06)
		_note("Shaft contact")
	if bash.contact >= 0:
		var t := minf(1.0, (frame - bash.contact) / 17.0)
		target.position = (_dummy_start + _push * (1.0 - pow(1.0 - t, 3))).limit_length(LIMIT - 1.0)
	if frame == Bash.EXTEND and bash.contact < 0:
		_note("Bash missed")
	if frame >= bash.duration():
		_idle()


func _note(message: String) -> void:
	_result = message
	_message_time = 52


func _opponent() -> void:
	var offset: Vector3 = actor.position - target.position
	offset.y = 0
	target.rotation.y = atan2(-offset.x, -offset.z)
	var speed := 0.0
	if has_knight():
		_sparring(offset)
		_recoil = maxi(0, _recoil - 1)
		return
	if drill == Target.RETREAT and offset.length() < 3.2 and _recoil == 0 and action != Action.BASH:
		var last: Vector3 = target.position
		target.position = (last - offset.normalized() * 0.85 * STEP).limit_length(LIMIT - 1.0)
		speed = last.distance_to(target.position) / STEP
	target.model.animate_motion(speed, STEP, false, false)
	if drill == Target.SPAR:
		_sparring(offset)
	target.model.torso.rotation.x = 0.24 * sin(_recoil * PI / 20.0)
	_recoil = maxi(0, _recoil - 1)


func _sparring(offset: Vector3) -> void:
	# Cue a practice blow from each direction. This timing drill leaves
	# blade-on-shaft collision to the dedicated paired parry scene.
	if _stagger:
		_stagger -= 1
		if has_knight():
			knight.pose(_spar)
		return
	_spar += 1
	if has_knight():
		knight.pose(_spar)
	else:
		var raise := smoothstep(24, 66, _spar) * (1.0 - smoothstep(66, 83, _spar))
		target.model.right_arm.rotation.x += 2.45 * raise
		target.model.right_arm.rotation.z = [-0.75, 0.75, 0.0, -0.24][_threat] * raise
	if _spar == Knight.CONTACT and offset.length() <= 2.5:
		var facing: bool = actor.basis.z.dot(offset.normalized()) > 0.45
		if action == Action.DODGE and dodge.evading:
			_note("Dodged")
		elif action == Action.PARRY and grip_axis(guard.direction) == DIRECTIONS[_threat] and facing \
				and _parrying():
			guard.recoil = 0
			if has_knight():
				knight.catch_blow()
			_stagger = defence.stagger
			_recoil = 20
			_note("Parried")
		else:
			_note("Incoming hit")
	if has_knight():
		if _spar >= Knight.TOTAL:
			_spar = 0
			knight.pose(0)
	elif _spar >= 132:
		_spar = 0
		_threat = (_threat + 1) % DIRECTIONS.size()


func _view() -> void:
	if cpu:
		return
	if locked:
		_yaw = _heading()
	var orbit := Basis(Vector3.UP, _yaw + (0.32 if locked else 0.0))
	var centre: Vector3 = actor.position + orbit * Vector3(0.54, 1.13, -0.8)
	camera.position = centre + orbit * Vector3(0, sin(_pitch), cos(_pitch)) * _zoom
	camera.look_at(centre)
	hud.status.text = NAMES[action]
	hud.range_text.text = "%s   ·   %.2f m   ·   %s" % [opponent_name(),
			actor.position.distance_to(target.position), "Locked" if locked else "Free"]
	hud.feedback.text = _result if _message_time > 0 else ""
	var state := "Ready"
	var amount := 0.0
	match action:
		Action.IDLE: state = "Moving" if model.gait > 0.1 else "Ready"
		Action.PARRY:
			state = "%s + E    /    %s" % [KEYS[DIRECTIONS.find(grip_axis(guard.direction))],
					"Active" if _parrying() else "Parry"]
			amount = float(frame) / defence_total()
		Action.KICK:
			state = "Kick" if frame <= 25 else "Recover"
			amount = float(frame) / KICK_DURATION
		Action.DODGE:
			state = "Evading" if dodge.evading else "Dodge"
			amount = dodge.phase
		Action.DRAW:
			state = "Load"
			amount = float(frame) / Swing.LIGHT_LOAD
		Action.BASH:
			state = "Plant feet" if frame == 0 and model.gait > 0 else swing.bash.phase()
			amount = float(frame) / swing.bash.duration()
		Action.OVERHEAD, Action.FINISH when swing.regrip:
			state = "Overhead grip change"
			amount = swing.recovery
		Action.LIGHT when swing.regrip:
			state = "Recoil grip change" if hit else "Miss grip change"
			amount = swing.recovery
		Action.RETURN:
			var penalty: float = _cut_settings.high_miss if swing.regrip and swing.regrip.high else _cut_settings.miss
			state = "Hit recovery" if hit else "Miss recovery    +%d ms" % penalty
			amount = swing.recovery
		_:
			var stages := Swing.Underhand.PHASES if action == Action.RISE else Melee.Timing.PHASES
			if swing.grounded:
				stages = Swing.Grounded.PHASES
			state = stages[attack.timing.phase_at(attack.progress)]
			amount = attack.progress
			if parried:
				hud.feedback.text = "Parried by knight"
			elif not hit and attack.phase_progress() > Melee.Blade.FOLLOW:
				hud.feedback.text = "Miss"
	hud.phase.text = state
	hud.bar.value = amount
	var hint := "Committed"
	if preparing():
		hint = "Preparation"
	elif windup_depth() >= 0.0 and can_cancel(Action.PARRY, Vector2.LEFT):
		hint = "Direction + E   Parry"
	elif action == Action.RETURN or swing.regrip:
		hint = "Returning to guard"
	elif action == Action.IDLE:
		hint = "LMB   Light     /     RMB   Heavy     /     T   Change target"
	elif action == Action.PARRY:
		if queued:
			hint = (NAMES[follow] if follow != Action.IDLE else "Kick") + " queued"
		elif can_kick():
			hint = "E   Kick     /     Click   Counter" if refined else "E   Front kick"
		else:
			hint = "Parry"
	elif queued:
		hint = "Underhand queued"
		if action == Action.LIGHT:
			hint = _light_move() + " queued"
		elif action == Action.RISE:
			hint = "Overhead queued    /    Requires a hit"
	elif _window():
		hint = "RMB   " + _light_move() if action == Action.LIGHT else "RMB   Queue follow-up"
	if sparring and _spar >= 24 and _spar < Knight.CONTACT:
		hint = "%s + E    /    %s" % [KEYS[_threat], "Parry now" if _spar >= _parry_cue().x and _spar < _parry_cue().y else "Get ready"]
	hud.request.text = hint
	if not demonstration:
		_show_input()
	_guide()


func _move_label(move: Action, side: Tuning.Grip) -> String:
	if move in [Action.LIGHT, Action.HEAVY]:
		return SIDES[side] + (" light" if move == Action.LIGHT else " heavy")
	if move == Action.RETURN:
		return "Low right guard" if side == Tuning.Grip.LEFT else "Low left guard"
	return NAMES[move]


func buffered_label() -> String:
	return _move_label(buffered, _attack_side(_buffer_axis))


func _can_turn() -> bool:
	return action in [Action.LIGHT, Action.HEAVY, Action.OVERHEAD] and attack.phase_progress() < TURN_END


func _attack_options() -> PackedStringArray:
	var options := PackedStringArray()
	var axis := _axis()
	if axis.y == 0:
		if can_cancel(Action.LIGHT, axis):
			options.append("Light")
		if can_cancel(Action.HEAVY, axis):
			options.append("Heavy")
	if can_cancel(Action.BASH):
		options.append("Bash")
	return options


func _show_input() -> void:
	var hands: String = SIDES[grip]
	if swing.transfer or swing.regrip or swing.evade_open or swing.evade_return:
		hands += " → " + SIDES[opposite_grip()]
	var title := "ATTACK"
	var move := _move_label(action, strike_side())
	if swing.regrip:
		move = "High grip change" if swing.regrip.high else "Low grip change"
		if swing.grounded:
			move = "Overhead grip change"
		elif action == Action.LIGHT:
			move = "Recoil grip change" if hit else "Miss grip change"
	var state := "Committed"
	if action == Action.IDLE:
		var axis := _axis()
		title = "INPUT"
		move = SIDES[_attack_side(axis)] + " side" if axis.y == 0 else NAMES[mouse_action(axis, MOUSE_BUTTON_LEFT)]
		state = "Ready"
	elif _can_turn():
		state = "Can turn"
	else:
		var span := recovery_span()
		if span.y > frame and frame >= span.x:
			state = "Recovery"
	if preparing():
		state = "Preparation"
	elif windup_depth() >= 0.0 or _in_cancel_recovery():
		var parry := can_cancel(Action.PARRY, Vector2.RIGHT)
		var evade := can_cancel(Action.DODGE, Vector2.RIGHT)
		if not _attack_options().is_empty():
			state = "Can cancel"
		elif parry or evade:
			state = "Parry / Dodge" if parry and evade else ("Parry only" if parry else "Dodge only")
	elif _exchanging():
		state = "Dodge only" if can_cancel(Action.DODGE, Vector2.LEFT) else "Grip locked"
	if cancel_count and tuning.values.cancel_multiple and not _linked_move:
		state += "   %d/%d" % [cancel_count, Rules.cap(tuning.values)]
	if dodge_wait > 0 and tuning.values.refined:
		state += "   ·   Dodge %.1fs" % (dodge_wait / 60.0)
	if buffered != Action.IDLE:
		title = "NEXT"
		move = buffered_label()
	elif queued:
		title = "CHAIN"
		match action:
			Action.LIGHT: move = _light_move() if outcome_tick >= 0 else "Hit / miss"
			Action.HEAVY: move = "Underhand"
			Action.RISE: move = "Overhead on hit"
			Action.PARRY: move = NAMES[follow] if follow != Action.IDLE else "Front kick"
	hud.show_input(hands, title, move, state)


func _follow_key() -> String:
	# A held W or S changes both mouse buttons. Offer an input that
	# actually works with the current movement, even mid-chain.
	if _axis().y != 0:
		if action == Action.HEAVY or (action == Action.LIGHT and outcome_tick >= 0 and not hit):
			return "Q"
		if action == Action.RISE and _axis().y < 0:
			return "W + L/R"
		return "RMB only"
	return "RMB" if action == Action.LIGHT and reacting else "RMB NOW"


func _guide() -> void:
	var aim: Vector3 = target.position + Vector3.UP * 1.98 * target.model.scale.y
	hud.cue.hide()
	if not hud.guide_enabled or _paused or camera.is_position_behind(aim):
		return
	var point := camera.unproject_position(aim)
	var screen := get_viewport().get_visible_rect().size
	if point.x < 0 or point.x > screen.x:
		return
	# Keep the cue clear of the two top panels during free aim.
	if not embedded and (point.x < 480 or (point.x > screen.x - 450 and hud.keys.visible)):
		point.x = screen.x * 0.5
	if parried:
		hud.guide(point, "PARRIED", "Recover", hud.GOLD)
		return
	if action == Action.IDLE:
		_opener_guide(point)
		return
	if _exchanging() and can_cancel(Action.DODGE, Vector2.LEFT):
		hud.guide(point, "DIR + SPACE", "Dodge + switch", hud.BLUE)
		return
	var windup := windup_depth() >= 0.0
	if preparing() or (windup and not _window()) or _in_cancel_recovery():
		var options := _attack_options()
		var parry := can_cancel(Action.PARRY, Vector2.RIGHT)
		var evade := can_cancel(Action.DODGE, Vector2.RIGHT)
		if options.is_empty() and windup and (parry or evade):
			var keys := "E / Space" if parry and evade else ("E" if parry else "Space")
			var label := "Parry / Dodge" if parry and evade else ("Parry" if parry else "Dodge")
			hud.guide(point, "DIR + " + keys, label, hud.BLUE)
			return
		if parry:
			options.append("Parry")
		if evade:
			options.append("Dodge")
		if not options.is_empty():
			hud.guide(point, "CANCEL", " / ".join(options), hud.BLUE)
			return
	var span := recovery_span()
	if span.y > frame and frame >= span.x:
		var leads := recovery_leads(span)
		var left := span.y - frame
		var moving := left <= leads.y
		if buffered != Action.IDLE:
			hud.guide(point, "NEXT", buffered_label(), hud.BLUE, float(left) / maxi(1, leads.x))
			return
		if left <= leads.x:
			hud.guide(point, "BUFFER", "Move + queue" if moving else "Queue next", hud.BLUE, float(left) / leads.x)
			return
		if moving:
			hud.guide(point, "WASD", "Move now", hud.MINT, float(left) / leads.y)
			return
		var first := maxi(leads.x, leads.y)
		var wait := left - first
		var label := "Ready" if first == 0 else ("Buffer" if leads.x >= leads.y else "Move")
		hud.guide(point, "RECOVERING", "%s in %d ms" % [label, roundi(wait / 0.06)],
				hud.GOLD, float(wait) / maxi(1, span.y - span.x - first))
		return
	if action == Action.PARRY:
		if queued:
			hud.guide(point, "QUEUED", NAMES[follow] if follow != Action.IDLE else "Front kick", hud.BLUE)
		elif can_kick():
			hud.guide(point, "E / L / R" if refined else "E", "Kick / Light / Heavy" if refined else "Front kick", hud.MINT, 1.0 - float(guard.recoil) / defence.kick_window)
		elif guard.recoil >= 0:
			hud.guide(point, "PARRIED", "Opening", hud.BLUE)
		elif _parrying():
			hud.guide(point, "PARRY", "Active", hud.MINT)
		return
	if action not in [Action.LIGHT, Action.HEAVY, Action.RISE]:
		return
	if swing.transfer and not _window() and not queued:
		hud.guide(point - Vector2(0, 38), "SWITCHING", _move_label(action, strike_side()), hud.BLUE, 1.0 - swing.transfer.t)
		return
	var move := "Underhand"
	if action == Action.LIGHT:
		if reacting and outcome_tick < 0:
			hud.guide(point, "AIM" if _can_turn() else "COMMITTED", _move_label(action, grip), hud.GOLD)
			return
		move = _light_move()
	elif action == Action.RISE:
		move = "Jump" if demonstration and jump_preview else "Overhead"
		if not hit:
			move += " on hit"
	if queued:
		hud.guide(point, "QUEUED", move, hud.BLUE)
	elif _window():
		var left := float(_close_frame - frame) / maxf(1, _close_frame - _open_frame)
		if refined and action == Action.LIGHT and hit and _axis().y == 0:
			hud.guide(point, "LMB / RMB", "Light / Heavy", hud.MINT, left)
		else:
			hud.guide(point, _follow_key(), move, hud.MINT, left)
	elif action == Action.LIGHT and reacting:
		hud.guide(point, "RECOVERING", "Return to guard", Color("bdc9d2"))
	elif frame < _open_frame:
		hud.guide(point, "WAIT", "Next   RMB", hud.GOLD, float(frame) / _open_frame)
	elif action == Action.RISE and not hit:
		hud.guide(point, "MISS", "No finisher", hud.RED)


func _opener_guide(point: Vector2) -> void:
	var distance: float = actor.position.distance_to(target.position)
	var facing: float = -actor.basis.z.dot(actor.position.direction_to(target.position))
	if facing < 0.98:
		hud.guide(point, "TAB", "Face target", hud.GOLD)
	elif sparring and _spar >= 24 and _spar < Knight.CONTACT:
		if distance > 2.5:
			hud.guide(point, "W", "Move closer", hud.GOLD)
			return
		var key: String = KEYS[_threat] + " + E"
		var cue := _parry_cue()
		if _spar < cue.x:
			hud.guide(point, key, "Get ready", hud.GOLD, float(_spar - 24) / maxi(1, cue.x - 24))
		elif _spar < cue.y:
			hud.guide(point, key, "Parry now", hud.MINT, float(cue.y - _spar) / (cue.y - cue.x))
		else:
			hud.guide(point, "LATE", "Wait for next", hud.RED)
	# Conservative ranges measured with a centred, stationary dummy.
	# A retreating target can still move away after the player commits.
	elif distance > 3.2:
		hud.guide(point, "W", "Move closer", hud.GOLD)
	elif _axis().y < 0 and distance <= 2.35:
		hud.guide(point, "W + L/R", "Overhead", hud.MINT)
	elif _axis().y > 0 and distance > 1.75:
		hud.guide(point, "Q", "Underhand", hud.MINT)
	elif distance < (1.75 if tuning.values.bash_style == Tuning.Bash.STEP else 1.35):
		hud.guide(point, "S + L/R", "Shaft bash", hud.MINT)
	elif distance > 2.5 or _axis().y < 0:
		hud.guide(point, "Q", "Underhand", hud.MINT)
	elif distance > 2.35:
		hud.guide(point, "RMB", "Heavy", hud.MINT)
	else:
		hud.guide(point, "LMB", "Light     /     RMB  Heavy", hud.MINT)
