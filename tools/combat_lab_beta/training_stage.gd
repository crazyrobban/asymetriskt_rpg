extends "res://tools/combat_lab_beta/preview.gd"
## A private live rig. The player runs the existing 60 Hz combat controller.
## The knight runs the lab's directional timing drill on its own clock.
const Trial := preload("res://tools/combat_lab_beta/trial.gd")
const Body := preload("res://tools/combat_lab_beta/gameplay_body.gd")
const BodyScene := preload("res://tools/combat_lab_beta/gameplay_body.tscn")
const Match := preload("res://tools/combat_lab_beta/knight_match.gd")
const Sword := preload("res://tools/combat_lab_beta/sword_study.gd")
var lab_profile
var body: Body
var match_options := {}
var fighter_setup := {}
var duelling: bool:
	get: return not match_options.is_empty()
var sword: bool:
	get: return bool(fighter_setup.get("player_weapon", 0))
var resetting := false
const Study := preload("res://tools/combat_lab_beta/npc_study.gd")
const Encounter := preload("res://tools/combat_lab_beta/encounter.gd")
var encounter: Encounter
var study: Study
var trial := Trial.new()
var opts: Dictionary = trial.options
var world_credit := 0.0
var actor_credit := 0.0
var dummy_credit := 0.0
var waiting := 0
var attacking := false
var command := false
var orbit := -1.14
var tilt := 0.23
var zoom := 5.3
var camera_mode := 0
var rng := RandomNumberGenerator.new()
var marker := MeshInstance3D.new()
var rings: MeshInstance3D
var stride := Vector3.ZERO
var push_ticks := 0
var move_id := -1
var paid := 0
var required := 0
var connected := false
var miss_charged := false
var _turns := 0


func _ready() -> void:
	super._ready()
	demonstration = false
	camera.current = true
	# Existing studio rings show one-metre intervals.
	for child in get_children():
		if child is MeshInstance3D and child.mesh is ImmediateMesh:
			rings = child
	var mesh := CylinderMesh.new()
	mesh.top_radius = 1.0
	mesh.bottom_radius = 1.0
	mesh.height = 0.006
	var ink := StandardMaterial3D.new()
	ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.albedo_color = Color(0.94, 0.49, 0.2, 0.2)
	marker.mesh = mesh
	marker.material_override = ink
	add_child(marker)
	body = BodyScene.instantiate()
	body.stage = self
	body.get_node("TargetLock").set_script(Body.ArenaLock)
	add_child(body)
	camera.current = true


func setup(data: Dictionary) -> void:
	restore(data)
	restart()


func set_camera(index: int) -> void:
	camera_mode = index
	body.select_view(index == 1)
	update_view()


func set_match(options: Dictionary) -> void:
	if study: set_study({})
	fighter_setup = options
	match_options = options
	if duel == null: duel = Match.new(self)
	restart()


func leave_match() -> void:
	if not duelling: return
	match_options = {}
	Sword.equip(self, false, 0)
	drill = Target.STILL
	duel.reset(self)


func set_study(options: Dictionary) -> void:
	if not options.is_empty():
		if not study:
			study = Study.new()
			add_child(study)
			study.mount(self, options)
		opts.dummy_endless = options.endless
	elif study:
		study.free()
		study = null
		target.show()
		target.collision_layer = 1
		target.get_node("Collision").shape = _base_shape.duplicate()
	restart()


func set_encounter(options: Dictionary) -> void:
	if study: set_study({})
	var blade: TrimmedMelee = attack
	if options.is_empty():
		body.target_lock.clear()
		trial.group_effect = Callable()
		encounter.free()
		encounter = null
		target.show()
		target.collision_layer = 1
		target.get_node("Collision").shape = _base_shape.duplicate()
	else:
		encounter = Encounter.new()
		add_child(encounter)
		encounter.setup = options
	blade.group = encounter
	restart()


func restart() -> void:
	resetting = true
	trial.restart(fighter_setup.get("player_stamina", balance.capacity))
	if not fighter_setup.is_empty():
		Sword.equip(self, sword, fighter_setup.player_armour)
		trial.hp_cap[0] = fighter_setup.player_hp
		trial.hp[0] = trial.hp_cap[0]
	world_credit = 0
	actor_credit = 0
	dummy_credit = 0
	rng.seed = 131
	_turns = 0
	waiting = roundi(opts.delay * 60)
	attacking = false
	command = false
	push_ticks = 0
	move_id = -1
	connected = false
	paid = 0
	hit = false
	selected = Action.HEAVY
	drill = Target.ACTIVE if duelling else Target.STILL
	_clock = 0
	model._breath_phase = 0
	tuning.values.range = opts.gap
	tuning.values.knight = 1
	tuning.values.knight_weapon = opts.weapon
	tuning.values.knight_attack = opts.move
	tuning.values.knight_side = opts.side
	reset()
	if study: study.restart()
	if encounter: encounter.restart(self, encounter.setup)
	attack.opponent = target.get_node("Collision")
	resetting = false
	if lab_profile: lab_profile.reset(self)
	if body: body.reset_view()
	update_view()


func update_view() -> void:
	if rings: rings.visible = opts.grid
	if study: study.draw_ranges()
	marker.visible = opts.volumes and not encounter and not study and not duelling
	marker.position = target.position + Vector3.UP * 0.009
	var reach := dummy_range()
	marker.scale = Vector3(reach, 1, reach)
	var centre: Vector3 = (actor.position + target.position) * 0.5 + Vector3.UP * 1.02
	var yaw := orbit
	var pitch := tilt
	var distance := zoom
	if camera_mode == 1:
		body.follow_actor()
		body.eye.current = true
		return
	camera.current = true
	if camera_mode == 2:
		pitch = 1.48
		yaw = 0
		distance = maxf(distance, 7.5)
		if study: distance = maxf(distance, 3.5 + actor.position.distance_to(target.position) * 1.65)
	else:
		distance = maxf(zoom, actor.position.distance_to(target.position) * (1.42 if study else 1.22))
	if encounter:
		var bounds := AABB(actor.position, Vector3.ZERO)
		for npc in encounter.members:
			if not npc.dead: bounds = bounds.expand(npc.enemy.position)
		centre = bounds.get_center() + Vector3.UP
		var radius := bounds.size.length() * 0.5
		distance = maxf(distance, (radius + 1.65) * 3.2)
	camera.fov = 43
	camera.position = centre + distance * Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	camera.look_at(centre)


func _opponent() -> void:
	# The inherited player tick may happen zero or several times per world tick.
	pass


func _heading() -> float:
	if camera_mode == 1 and body and not resetting: return body._aim_heading()
	return super._heading()


func _walk(axis: Vector2) -> void:
	if camera_mode == 1 and body and not resetting:
		body.travel()
	elif sword:
		actor.rotation.y = _heading()
		var motion := _translate(axis)
		model.animate_motion(motion.length(), STEP, false, false, 1, false, MOVE, motion)
	else:
		super._walk(axis)


func _pose(pose: float) -> void:
	if sword and action in [Action.PARRY, Action.KICK]:
		Sword.guard_pose(self)
	else:
		super._pose(pose)


func recovery_span() -> Vector2i:
	if sword and action in [Action.LIGHT, Action.OVERHEAD]: return Vector2i.ZERO
	return super.recovery_span()


func _cut() -> void:
	if sword: Sword.tick(self)
	else: super._cut()


func _translate(axis: Vector2) -> Vector3:
	return super._translate(axis * trial.movement(0))


func _dodge() -> void:
	var stock: float = defence.dodge_distance
	defence.dodge_distance = stock * trial.factor(0, 3) * opts.player_move * 0.01 * (1.0 - 0.3 * trial.load_ratio())
	super._dodge()
	defence.dodge_distance = stock


func _begin(next: Action, times: Array, extra := 0) -> void:
	selected = _move(next) as Action
	var blade: TrimmedMelee = attack
	blade.start_pose = 0.23 if next == Action.LIGHT else 0.34
	blade.trim = cuts.get(selected, Vector2(0, 100))
	super._begin(next, times, extra)


func _move(current: int) -> int:
	match current:
		Action.RISE: return Action.DRAW
		Action.FINISH: return Action.OVERHEAD
	return current


func _amount(id: int) -> int:
	var cost := Balance.Stamina.cost(balance, 0, id)
	if sword and id in [Action.LIGHT, Action.OVERHEAD]:
		cost = Balance.Stamina.cost(balance, 2, "Sweeping cut" if id == Action.LIGHT else "Heavy attack")
	var amount: float = lab_profile.live_cost(self,id,cost.hit) if lab_profile else cost.hit
	return roundi(amount * (1.0 + 0.25 * trial.load_ratio()))


func request(next: Action, axis := Vector2.ZERO, switch_grip := false) -> void:
	if trial.finished or trial.factor(0, 5) == 0: return
	if lab_profile and not sword:
		var required_move := next
		if next == Action.HEAVY and action in [Action.HEAVY, Action.RISE] and _window():
			required_move = Action.DRAW if action == Action.HEAVY else Action.OVERHEAD
		if required_move in lab_profile.IDS and not lab_profile.by_id.has(required_move):
			trial.say("Unavailable in this moveset")
			return
		if not lab_profile.eligible(self,required_move):
			trial.say("Skill requirements unmet")
			return
	if sword and next in [Action.HEAVY, Action.DRAW, Action.BASH]:
		next = Action.OVERHEAD if next == Action.HEAVY else Action.LIGHT
	if next in Balance.DAMAGE and not opts.unlimited and trial.stamina < _amount(next):
		trial.say("Not enough stamina")
		return
	if sword:
		if action in [Action.LIGHT, Action.OVERHEAD]: return
		if next in [Action.LIGHT, Action.OVERHEAD]:
			Sword.begin(self, next, axis)
			_sync_move()
			return
	super.request(next, axis, switch_grip)
	_sync_move()


func _redirect(next: Action, axis: Vector2) -> void:
	if follow == Action.IDLE and move_id >= 0:
		trial.cancels += 1
		trial.spend(balance[Balance.Stamina.keys(0, move_id)[2]], balance.rest_ms)
		move_id = -1
	super._redirect(next, axis)


func impact(id: int) -> Dictionary:
	var outcome := super.impact(id)
	if lab_profile and not sword: outcome.damage = lab_profile.live_damage(self,id,outcome.damage)
	return outcome


func _sync_move() -> void:
	var id := _move(action)
	if id == Action.RETURN:
		_miss()
		return
	if not id in Balance.DAMAGE:
		_miss()
		move_id = -1
		return
	if id != move_id:
		_miss()
		move_id = id
		selected = id as Action
		connected = false
		miss_charged = false
		trial.attempts += 1
		if lab_profile: lab_profile.event(self, "On attack", id)
		if study: study.player_swing(id)
		if encounter: encounter.player_swing(id)
		required = _amount(id)
		paid = 0
	var phase := 0
	if action == Action.KICK:
		phase = int(frame >= 8) + int(frame >= 16)
	elif action == Action.BASH:
		phase = int(frame >= Bash.DRIVE / 2) + int(frame >= Bash.DRIVE)
	elif sword:
		phase = int(frame >= 24) + int(frame >= 54) + 2 * int(frame >= 101)
	elif action != Action.DRAW:
		phase = attack.timing.phase_at(attack.progress)
	var due := required if phase >= 2 else roundi(required / (6.0 if phase == 0 else 2.0))
	if due > paid:
		trial.spend(due - paid, balance.rest_ms)
		paid = due
	if hit and not connected:
		connected = true
		var outcome := impact(move_id)
		if duelling:
			if lab_profile:
				lab_profile.event(self, "On hit", move_id)
				if trial.hp[1] <= 0: lab_profile.event(self, "On kill", move_id)
			trial.rest = balance.rest_ms
			return
		if not study or not study.resident:
			var amount: float = outcome.damage
			if sword and move_id in [Action.LIGHT, Action.OVERHEAD]:
				amount = 12 if move_id == Action.LIGHT else 32
			if encounter: encounter.contact(amount)
			else: trial.strike(0, amount)
		if study: study.contact()
		if lab_profile:
			lab_profile.event(self, "On hit", move_id)
			if trial.hp[1]<=0: lab_profile.event(self, "On kill", move_id)
		_hold = roundi(outcome.pause * 0.06)
		trial.rest = balance.rest_ms
		stride = (target.position - actor.position).normalized() * outcome.push * 0.01
		push_ticks = 0 if study or encounter else 14
		_stagger = maxi(_stagger, roundi(outcome.stagger * 0.06))
	elif (action == Action.KICK and frame > 25) or (action == Action.BASH and frame > Bash.EXTEND) or phase >= 4:
		_miss()


func _miss() -> void:
	if move_id < 0 or connected or miss_charged: return
	miss_charged = true
	var keys := Balance.Stamina.keys(0, move_id)
	if sword and move_id in [Action.LIGHT, Action.OVERHEAD]:
		keys = Balance.Stamina.keys(2, "Sweeping cut" if move_id == Action.LIGHT else "Heavy attack")
	trial.spend(balance[keys[1]], balance.rest_ms)
	trial.say("Miss")
	if lab_profile: lab_profile.event(self, "On miss", move_id)
	if study: study.note("Player missed")
	if encounter: encounter.note("Player missed")
	if duelling and not parried: duel.note("Player missed")


func simulate(delta: float) -> void:
	world_credit += minf(delta, 0.25) * 60.0 * opts.speed * 0.01
	while world_credit >= 1.0 and not trial.finished:
		world_credit -= 1.0
		tick_world()
	update_view()


func _step() -> void:
	if not duelling:
		super._step()
		return
	actor_credit += (trial.attack_rate(0) if action not in [Action.IDLE, Action.DODGE] else 1.0) * trial.factor(0, 5)
	while actor_credit >= 1.0:
		actor_credit -= 1.0
		super._step()
		_sync_move()


func tick_world() -> void:
	if trial.finished: return
	trial.tick(balance.regen)
	if lab_profile: lab_profile.tick(self)
	if duelling:
		duel.tick(self)
		return
	if study: study.before_player()
	if encounter: encounter.before_player()
	if trial.finished: return
	actor_credit += (trial.attack_rate(0) if action not in [Action.IDLE, Action.DODGE] else 1.0) * trial.factor(0, 5)
	while actor_credit >= 1.0:
		actor_credit -= 1.0
		var before: Vector3 = target.position
		_step()
		# Kick and bash have a built-in push. All six moves use Config here.
		target.position = before
		_sync_move()
		if trial.finished: return
		if action == Action.IDLE and actor_credit >= 1: actor_credit = 0
	if encounter:
		encounter.advance()
		return
	if study:
		study.advance()
		return
	if push_ticks > 0:
		target.position = (target.position + stride * (2.0 * push_ticks - 1.0) / 196.0).limit_length(LIMIT - 0.5)
		push_ticks -= 1
	if opts.face:
		var delta: Vector3 = actor.position - target.position
		target.rotation.y = atan2(-delta.x, -delta.z)
	if trial.factor(1, 5) == 0: return
	if _stagger > 0:
		_stagger -= 1
		return
	if not attacking:
		_move_dummy()
		waiting = maxi(0, waiting - 1)
		if command or (opts.behavior in [1, 2] and waiting == 0):
			_start_attack()
		else:
			return
	dummy_credit += trial.attack_rate(1)
	while dummy_credit >= 1.0 and attacking:
		dummy_credit -= 1.0
		_spar += 1
		knight.pose(_spar)
		if _spar == Knight.CONTACT:
			_resolve_blow()
		if _spar >= Knight.TOTAL:
			_spar = 0
			attacking = false
			knight.pose(0)
			waiting = roundi(opts.delay * 60)


func _move_dummy() -> void:
	if push_ticks: return
	var destination: Vector3 = target.position
	if opts.follow:
		var offset: Vector3 = actor.position - target.position
		if offset.length() > opts.gap:
			destination = actor.position - offset.normalized() * opts.gap
	elif opts.return_home:
		destination = Vector3.ZERO
	var next: Vector3 = target.position.move_toward(destination, 1.6 * trial.movement(1) / 60)
	if next.distance_to(actor.position) >= 0.86:
		target.position = next


func _start_attack() -> void:
	command = false
	attacking = true
	_spar = 0
	dummy_credit = 0
	var v := tuning.values
	v.knight_attack = opts.move
	if opts.behavior == 2:
		var count: int = Trial.ATTACKS[opts.weapon].size()
		v.knight_attack = (knight.attack + rng.randi_range(1, count - 1)) % count
	knight.configure(v, target.model.scale)
	_threat = knight.threat
	knight.aim_guard(guard, grip_space.global_transform, v.right_parry == 0)
	_turns += 1


func dummy_range() -> float:
	return 2.5 if opts.weapon == 0 else 2.7


func _resolve_blow() -> void:
	var offset: Vector3 = actor.position - target.position
	if offset.length() > dummy_range() or -target.basis.z.dot(offset.normalized()) < 0.45:
		trial.say("Dummy missed")
	elif action == Action.DODGE and dodge.evading:
		trial.dodges += 1
		trial.say("Dodged")
	elif action == Action.PARRY and _parrying() and actor.basis.z.dot(offset.normalized()) > 0.45 \
			and grip_axis(guard.direction) == DIRECTIONS[_threat]:
		trial.parries += 1
		guard.recoil = 0
		knight.catch_blow()
		_stagger = defence.stagger
		trial.say("Parried")
	else:
		var power: int = [[28, 32, 12], [22, 30]][opts.weapon][knight.attack]
		trial.strike(1, power)


func parry_prompt() -> String:
	# Predict the player frames until contact, including fractional speed credits.
	var pace := trial.attack_rate(1)
	if pace <= 0.0: return "Dummy attack paused"
	if action == Action.PARRY: return "Parrying"
	var keys: String = KEYS[_threat] + " + right click"
	if action != Action.IDLE: return keys + " to parry"
	var ticks := ceili((Knight.CONTACT - _spar - dummy_credit) / pace)
	var frames := floori(actor_credit + ticks * trial.attack_rate(0))
	var first: int = tuning.values.parry_start
	if frames >= first + tuning.values.parry_active: return "Get ready   ·   " + keys
	if frames >= first: return "Parry now   ·   " + keys
	return "Too late to start a parry"


func cue_text() -> String:
	if duelling: return duel.hint()
	if study: return study.hint()
	if encounter: return encounter.hint()
	if trial.finished: return ("Player down" if trial.hp[0] <= 0 else "Dummy down") + "   ·   Reset to retry"
	if trial.factor(0, 5) == 0: return "Player stunned"
	if can_kick(): return "Parried   ·   Right click to kick"
	if trial.factor(1, 5) == 0: return "Dummy stunned"
	if attacking and _spar < Knight.CONTACT and opts.cue and _stagger <= 0:
		return "%s   ·   %s" % [Trial.ATTACKS[opts.weapon][knight.attack], parry_prompt()]
	if trial.feedback_ticks > 0: return trial.feedback
	if _stagger > 0: return "Dummy staggered"
	if attacking: return "Dummy recovering"
	if opts.behavior in [1, 2]: return "Next attack   %.1f s" % (waiting / 60.0)
	return "T   ·   Trigger dummy" if opts.behavior == 3 else "Free practice"
