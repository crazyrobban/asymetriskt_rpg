extends "res://tools/combat_lab/playtest.gd"
## Rehearse the same action twice. Measure its actual frames once per edit,
## then advance the visible rig on demand. A hit can change the entire return.
const Npcs := preload("res://tools/combat_lab_beta/npc_catalog.gd")
var npc_edits := {}
var excluded_actions := []
var edit_title := ""
var edit_scope := ""
var working_filter: Callable
const Balance := preload("res://tools/combat_lab_beta/balance.gd")
var balance := Balance.defaults()
var stamina := []
var simulate_impact := true
var impact_tick := -1
var result := {}
const PROFILES := {Action.LIGHT: 0, Action.HEAVY: 1, Action.OVERHEAD: 2, Action.DRAW: 3}
const SOURCES := {Action.LIGHT: "light", Action.HEAVY: "heavy", Action.OVERHEAD: "overhead",
	Action.DRAW: "rise", Action.BASH: "bash"}
const PRESET := "user://combat_lab_beta_actions.cfg"
var selected := Action.HEAVY
var profile: int:
	get: return PROFILES.get(selected, -1)
var cuts := {}
var cancel_defaults := Rules.preset(Rules.Mode.BALANCED)
var phases: Array[String] = []
var tracks := {}
var cancel_actions := {}
# One entry per measured frame. The draw belongs to preparation, while
# the bash uses its own drive and plant ticks instead of the blade clock.
var cancel_parts := PackedStringArray()
const WORKING := 3
var split_at := 525
var contact := -1
var cursor := 0
var length: int:
	get: return phases.size()
var tips := PackedVector3Array()


# Narrow the shared sweep inside its authored contact arc, never outside it.
class TrimmedMelee extends LabMelee:
	var trim := Vector2(0, 100)
	var start_pose := 0.34
	var group

	func _weapon_trace(space: PhysicsDirectSpaceState3D, query: PhysicsRayQueryParameters3D) -> Dictionary:
		if not group: return super._weapon_trace(space, query)
		# Preserve the lab's first-contact rule, testing each real capsule.
		var proxy := opponent
		var nearest := INF
		var result := {}
		for npc in group.members:
			if npc.dead: continue
			opponent = npc.enemy.get_node("Collision")
			var contact := super._weapon_trace(space, query)
			if contact.is_empty(): continue
			var distance := query.from.distance_squared_to(contact.position)
			if distance < nearest:
				nearest = distance
				group.struck = npc
				result = {"collider": group.rig.target, "position": contact.position}
		opponent = proxy
		return result

	func inside_arc() -> bool:
		var percent := inverse_lerp(start_pose, Blade.FOLLOW, phase_progress()) * 100.0
		return percent >= trim.x and percent <= trim.y

	func in_contact_window() -> bool:
		return super.in_contact_window() and inside_arc()


func _ready() -> void:
	embedded = true
	demonstration = true
	seeking = true
	attack._swing.queue_free()
	attack = TrimmedMelee.new("Warrior", actor)
	attack._swing.volume_db = -80
	super._ready()
	hud.hide()
	set_physics_process(false)
	set_process_input(false)
	tuning.path = PRESET


func _view() -> void:
	# The beta owns the camera and readout, including during scrubbing.
	pass


func snapshot() -> Dictionary:
	return {"settings": tuning.values, "profiles": tuning.profiles,
		"windows": tuning.windows, "cuts": cuts, "balance": balance, "npcs": npc_edits}.duplicate(true)


func restore(data: Dictionary) -> void:
	var copy := data.duplicate(true)
	tuning.values = copy.settings
	tuning.profiles = copy.profiles
	tuning.windows = copy.windows
	cuts = copy.cuts
	balance = copy.balance
	npc_edits = copy.npcs


func preset(save: bool, slot: int) -> bool:
	var file := ConfigFile.new()
	var load_error := file.load(tuning.path)
	var section := str(slot)
	if save:
		if load_error != OK and load_error != ERR_FILE_NOT_FOUND:
			return false
		var data := snapshot()
		if slot == WORKING and working_filter.is_valid(): working_filter.call(data)
		for key in data:
			file.set_value(section, key, data[key])
		if slot == WORKING:
			file.set_value(section, "action", selected)
			file.set_value(section, "split", split_at)
		return file.save(tuning.path) == OK
	if load_error != OK or not file.has_section(section):
		return false
	var saved = file.get_value(section, "cuts", {})
	if not saved is Dictionary:
		return false
	for key in saved:
		var v = saved[key]
		if key not in PROFILES or not v is Vector2 or not v.is_finite() or v.x < 0 or v.y > 100 or v.x >= v.y:
			return false
	var properties = file.get_value(section, "balance", {})
	var npcs = file.get_value(section, "npcs", {})
	if not Npcs.valid(npcs) or not Balance.valid(properties) or not tuning.load_slot(slot):
		return false
	cuts = saved
	npc_edits = npcs
	balance = Balance.defaults()
	balance.merge(properties, true)
	if slot == WORKING:
		var action_id = file.get_value(section, "action", Action.HEAVY)
		if action_id in SOURCES or action_id in [Action.PARRY, Action.DODGE, Action.IDLE, Action.KICK]:
			selected = action_id
		var split = file.get_value(section, "split", 525)
		if split is int:
			split_at = clampi(split, 370, 600)
	return true


# A saved preset is the cancel point. Reset uses the authored move instead.
func phase_defaults() -> Array:
	match profile:
		0: return Tuning.PanelData.Light.CUT_TIMES[tuning.values.cut_style]
		1: return Tuning.HEAVY_TIMES[tuning.values.heavy_style]
		3: return Tuning.RISE_TIMES[tuning.values.rise_style]
	return Tuning.DEFAULTS[profile]


func phase_names() -> Array:
	match profile:
		2: return Tuning.OVERHEAD.PHASES
		3: return Tuning.Underhand.PHASES
	return Tuning.Timing.PHASES


func impact(id: int) -> Dictionary:
	return Balance.impact(balance, id, tuning.values.hitstop)


func _begin(next: Action, times: Array, extra := 0) -> void:
	super._begin(next, Balance.times(balance, times), extra)


func _pose(pose: float) -> void:
	super._pose(pose)
	# The model supplies a fresh grip transform each tick. The mesh, trail and
	# blade trace all read this same transform after the hands have settled.
	if profile >= 0 and balance.reach != Balance.LENGTH:
		var axe: Node3D = model.human.weapon
		axe.basis = axe.basis.scaled_local(Vector3(1, balance.reach / Balance.LENGTH, 1))


func rewind() -> void:
	impact_tick = -1
	result = impact(selected) if simulate_impact and selected in Balance.DAMAGE else {}
	cursor = 0
	_clock = 0
	model._breath_phase = 0.0
	drill = Target.STILL
	reset()
	attack.opponent = target.get_node("Collision")
	var blade: TrimmedMelee = attack
	blade.start_pose = 0.23 if selected == Action.LIGHT else 0.34
	blade.trim = cuts.get(selected, Vector2(0, 100))
	if selected in [Action.PARRY, Action.KICK, Action.DODGE]:
		drill = Target.SPAR
		var v := tuning.values
		var lead: int = v.dodge_start + int(v.dodge_active / 2) if selected == Action.DODGE else v.parry_start + int(v.parry_active / 2)
		_spar = Knight.CONTACT - lead
	if selected != Action.IDLE:
		request(Action.PARRY if selected == Action.KICK else selected, Vector2.RIGHT)


func advance() -> void:
	_hold = 0
	if selected == Action.KICK and can_kick():
		request(Action.KICK)
	_step()
	cursor += 1
	if not result.is_empty() and hit:
		if impact_tick < 0:
			impact_tick = cursor
		var age := cursor - impact_tick
		# Apply one push, including for kick and bash which have built-in pushes.
		# Each replay starts at the origin. Scrubbing never adds a second hit.
		var fraction := clampf(age / 14.0, 0.0, 1.0)
		target.position = Vector3.FORWARD * (result.push / 100.0) * (1.0 - pow(1.0 - fraction, 3))
		var ticks := roundi(result.stagger * 0.06)
		var lean: float = 0.28 * sin(PI * age / ticks) if age < ticks else 0.0
		target.model.torso.rotation.x = lean


func seek(tick: int) -> void:
	var destination := clampi(tick, 0, length)
	if destination < cursor:
		rewind()
	while cursor < destination:
		advance()


func cancel_targets() -> Array:
	var targets := []
	if selected in SOURCES:
		for target in Rules.TARGETS:
			if target != SOURCES[selected] and CANCEL_TARGETS.find_key(target) not in excluded_actions:
				targets.append(target)
	return targets


func cancel_available(target: String) -> bool:
	return permitted(SOURCES[selected], target)


func permitted(source: String, target: String) -> bool:
	# Leave individual disabled transitions selectable, but respect global rules.
	var v := tuning.values.duplicate()
	v[Rules.key(source, target, "allow")] = 1
	return v.refined and Rules.enabled(v, source, target)


static func action_title(id: int) -> String:
	match id:
		Action.LIGHT: return "Light attack"
		Action.HEAVY: return "Heavy attack"
		Action.DRAW: return "Underhand"
	return NAMES[id]


static func cancel_title(target: String) -> String:
	return action_title(CANCEL_TARGETS.find_key(target))


static func cancel_track(target: String) -> String:
	return cancel_title(target) + " cancel"


func measure() -> void:
	phases.clear()
	tracks.clear()
	cancel_parts.clear()
	tips.clear()
	contact = -1
	rewind()
	if profile >= 0 or selected in [Action.BASH, Action.KICK]:
		tracks["Hit"] = []
	if selected in [Action.LIGHT, Action.HEAVY, Action.DRAW]:
		tracks["Combo"] = []
	cancel_actions.clear()
	for target_name in cancel_targets():
		var track := cancel_track(target_name)
		cancel_actions[track] = CANCEL_TARGETS.find_key(target_name)
		tracks[track] = []
	if selected in [Action.KICK, Action.PARRY, Action.DODGE]:
		tracks["Evade" if selected == Action.DODGE else "Parry"] = []
	if selected == Action.PARRY:
		tracks["Counter"] = []
	if selected in SOURCES or selected == Action.KICK:
		tracks["Input buffer"] = []
		tracks["Movement"] = []
	# Allow for the slowest handling and swing speed at maximum phase times.
	while cursor < 960:
		phases.append(_phase())
		tips.append(model.human.weapon.global_transform * TIP)
		_sample()
		advance()
		if hit and contact < 0 and tracks.has("Hit"):
			contact = cursor
		if action == Action.IDLE and (selected != Action.IDLE or cursor >= swing.light.idle_ticks):
			break
	stamina = Balance.Stamina.sample(self)
	rewind()


func _phase() -> String:
	match action:
		Action.DRAW: return "Draw"
		Action.RETURN: return "Recovery"
		Action.BASH:
			return "Load" if frame < Bash.DRIVE else ("Drive" if frame <= Bash.EXTEND else "Return")
		Action.KICK: return "Kick" if frame < 26 else "Return"
		Action.PARRY, Action.DODGE:
			var p := defence_phases()
			return "Prepare" if frame < p.x else ("Active" if frame < p.x + p.y else "Recovery")
		Action.IDLE: return "Guard"
	return phase_names()[attack.timing.phase_at(attack.progress)]


func _sample() -> void:
	var active_hit := false
	if action in [Action.LIGHT, Action.HEAVY, Action.OVERHEAD, Action.RISE]:
		var blade: TrimmedMelee = attack
		active_hit = blade.inside_arc()
	elif action == Action.BASH:
		active_hit = frame >= Bash.DRIVE and frame <= Bash.EXTEND
	elif action == Action.KICK:
		active_hit = frame >= 17 and frame <= 25
	var span := recovery_span()
	var movement := recovery_leads(span).y
	# Query live cancel eligibility without accepting any live player input.
	demonstration = false
	cancel_parts.append("prep" if preparing() else ("wind" if windup_depth() >= 0 else ""))
	var states := {"Hit": active_hit, "Combo": _window(), "Input buffer": can_buffer(),
		"Movement": frame < span.y and frame >= span.y - movement,
		"Counter": can_kick(),
		"Parry": action == Action.PARRY and _parrying(), "Evade": dodge.evading}
	for key in cancel_actions:
		var next: Action = cancel_actions[key]
		# Neutral attacks preserve the current grip. Defenses require a direction.
		var axis := Vector2.RIGHT if next in [Action.PARRY, Action.DODGE] else Vector2.ZERO
		states[key] = can_cancel(next, axis)
	demonstration = true
	for key in tracks:
		tracks[key].append(states[key])
