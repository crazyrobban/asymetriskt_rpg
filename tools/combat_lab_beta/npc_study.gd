extends Node3D
## Run the shipped melee scenes or world routines inside the lab viewport.
## Only the lab advances these nodes, so pause, stepping and slow motion agree.
const Data := preload("res://tools/combat_lab_beta/npc_catalog.gd")
const Civilian := preload("res://tools/combat_lab_beta/civilian_study.gd")
const Enemy := preload("res://enemies/melee_enemy.gd")
const State := Enemy.State
const A := preload("res://tools/combat_lab_beta/preview.gd").Action
const DEFAULTS := {"id": "imp", "fixed": false, "gap": 4.0, "alert": false,
	"sneak": false, "attack": 0, "ranges": true, "endless": false}
const STATES := ["Idle", "Chasing", "Winding up", "Recovering", "Prone", "Rising", "Guarding", "Backstepping"]
const LIMIT := 160
signal recorded(message: String)
var grouped := false
var rig
var trial
var setup: Dictionary
var id: String
var title: String
var stats: Dictionary
var enemy: Enemy
var resident: Civilian
var visitor: Visitor
var subject: Node3D
var state := ""
var previous := ""
var events := PackedStringArray()
var sequence := 0
var sensed := false
var stopped := false
var range_mesh := MeshInstance3D.new()
var last_radii := Vector3.ZERO
var last_effects := {}
var last_result := ""
var dead := false
var action_name: String:
	get: return "Mace swing" if id == "raider" else "Hatchet swing"


# The game AI reads the player's health, sneaking and dodge state and listens
# for a weapon starting a swing. Forward those calls to the existing lab rig.
class Visitor extends CharacterBody3D:
	signal attack_started(weapon: int, move: int, origin: Vector3, left: bool)
	var health := 150
	var sneaking := false
	var dodge := {"evading": false}
	var study

	func strike_direction() -> Vector3:
		return -global_basis.z

	func take_damage(amount: int) -> void:
		var live = study.rig
		if live.action == A.PARRY and live._parrying() and global_basis.z.dot(global_position.direction_to(study.enemy.global_position)) < -0.45:
			live.guard.recoil = 0
			live.trial.parries += 1
			study.last_result = "Parried"
			return
		live.trial.strike(1, amount)
		var loss: int = roundi(live.trial.last_amount[0])
		health = maxi(0, health - loss)
		study.last_result = "Player hit  −%d HP" % loss


func mount(stage, options: Dictionary, in_group := false, ground := true) -> void:
	rig = stage
	trial = stage.trial
	grouped = in_group
	if not grouped: trial.damage_tick.connect(_on_tick)
	setup = options
	add_child(range_mesh)
	if not ground: return
	# The Imp checks for solid ground before committing to a backstep.
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 3
	var collision := CollisionShape3D.new()
	collision.shape = CylinderShape3D.new()
	collision.shape.radius = 8.6
	collision.shape.height = 0.2
	collision.position.y = -0.1
	floor_body.add_child(collision)
	add_child(floor_body)


func restart(whole := true) -> void:
	if subject: subject.free()
	if whole:
		events.clear()
		sequence += 1
		rig.actor.position = Vector3.BACK * setup.gap * 0.5
		rig.actor.rotation.y = 0
	else:
		for key in trial.active.keys():
			if key >= 10: trial.active.erase(key)
		trial.flash[1] = 0
		note("NPC reset")
	rig.push_ticks = 0
	rig._stagger = 0
	trial.feedback_ticks = 0
	rig.target.hide()
	rig.target.collision_layer = 0
	prepare()
	var start: Vector3 = Vector3.FORWARD * setup.gap * 0.5
	if not whole:
		start = rig.actor.position - rig.actor.basis.z * setup.gap
		if start.length() > 7.9:
			start = rig.actor.position + rig.actor.position.direction_to(Vector3.ZERO) * setup.gap
		start = start.limit_length(7.9)
		rig.actor.rotation.y = atan2(rig.actor.position.x - start.x, rig.actor.position.z - start.z)
	var proxy: CollisionShape3D = rig.target.get_node("Collision")
	if id in Data.ENEMIES:
		spawn_enemy(start, rig.actor.rotation.y + PI)
		var shape: CollisionShape3D = enemy.get_node("Collision")
		proxy.shape = shape.shape.duplicate()
		proxy.position = shape.position
		trial.hp_cap[1] = float(enemy.max_health)
	else:
		resident = Civilian.new()
		resident.position = start
		subject.add_child(resident)
		resident.prepare(id, rig.actor, not setup.fixed)
		proxy.shape = CapsuleShape3D.new()
		proxy.shape.radius = 0.18 if id == "crow" else 0.32
		proxy.shape.height = 0.38 if id == "crow" else 1.8
		proxy.position = Vector3.UP * proxy.shape.height * 0.5
		trial.hp_cap[1] = 1.0
	trial.hp[1] = trial.hp_cap[1]
	note(title + " ready")
	_observe()
	draw_ranges()


func prepare() -> void:
	subject = Node3D.new()
	add_child(subject)
	dead = false
	state = ""
	previous = ""
	last_result = ""
	last_effects.clear()
	sensed = false
	stopped = false
	enemy = null
	resident = null
	id = setup.id
	stats = Data.catalog()[id].stock.duplicate()
	stats.merge(rig.npc_edits.get(id, {}), true)
	title = stats.title


func spawn_enemy(start: Vector3, yaw: float) -> void:
	visitor = Visitor.new()
	visitor.study = self
	subject.add_child(visitor)
	_sync_player()
	enemy = Data.ENEMIES[id].instantiate()
	for key in Data.STATS + ["chase_speed"]:
		enemy.set(key, stats[key])
	var sensor := enemy.get_node("Detection")
	sensor.sight_range = stats.sight_range
	sensor.sneak_multiplier = stats.sneak_multiplier
	enemy.target = visitor
	enemy.position = start
	enemy.rotation.y = yaw
	subject.add_child(enemy)
	enemy.set_physics_process(false)
	enemy.strike.connect(_strike)
	enemy.defeated.connect(_defeated)
	if id == "imp":
		enemy.animation.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	if setup.alert and not setup.fixed: enemy.state = State.CHASE
	enemy._animate(0.0)


func _sync_player() -> void:
	visitor.global_transform = rig.actor.global_transform
	visitor.health = ceili(trial.hp[0])
	visitor.dodge.evading = rig.action == A.DODGE and rig.dodge.evading
	visitor.sneaking = setup.sneak


func note(message: String) -> void:
	recorded.emit(message)
	var tick: int = trial.elapsed
	events.append("%02d:%02d.%d   %s" % [tick / 3600, tick / 60 % 60, tick / 6 % 10, message])
	if events.size() > LIMIT: events.remove_at(0)
	sequence += 1


func _state(next: String) -> void:
	if next == state: return
	previous = state
	state = next
	note(next if next != "Winding up" else action_name + " started")


func _observe() -> void:
	if dead: return
	if resident:
		rig.target.position = resident.point()
		_state(resident.routine)
		return
	if not grouped: rig.target.position = enemy.position
	var inside: bool = enemy.get_node("Detection").in_detection_range(visitor)
	if inside != sensed:
		sensed = inside
		note("Inside detection range" if inside else "Outside detection range")
	var next: String = STATES[enemy.state]
	if enemy.state == State.CHASE and setup.fixed: next = "Holding position"
	if enemy.state == State.CHASE and state == "Idle": note("Player detected")
	if setup.fixed and setup.attack != 0 and enemy.state == State.IDLE:
		next = "Waiting for trigger" if setup.attack == 1 else "Attacks disabled"
	_state(next)


func _strike(result: String) -> void:
	if result == "Dodged": trial.dodges += 1
	var line := action_name + " missed" if result == "Miss" else result
	if last_result != "": line = last_result
	note(line)
	trial.say(line)
	last_result = ""


func _defeated() -> void:
	dead = true
	_state("Defeated")
	# The game parents the ragdoll at the scene root. Keep it with this test.
	if id == "imp" and enemy.remains:
		enemy.remains.reparent(subject)


func player_swing(move: int) -> void:
	if not grouped: note("Player  ·  " + ("Sweeping cut" if rig.sword and move == A.LIGHT else rig.action_title(move)))
	if id != "imp" or setup.fixed or stopped or dead or move in [A.KICK, A.BASH]: return
	_sync_player()
	# The Imp ignores replicated actors with physics processing disabled.
	# Restore its local-authority flag just for the synchronous attack signal.
	enemy.set_physics_process(true)
	visitor.attack_started.emit(rig.G.Greatsword if rig.sword else rig.G.Greataxe, rig.attack.move if rig.sword else rig.MOVE, rig.actor.position, false)
	enemy.set_physics_process(false)
	_observe()


func contact() -> void:
	if resident:
		note("Contact  ·  No hit response")
		trial.say("Contact   ·   No damage response in this NPC")
		return
	_damage(trial.last_amount[1], "Hit")


func _damage(amount: float, source: String) -> void:
	if dead: return
	note("%s  −%s HP" % [source, String.num(amount, 2)])
	var loss := roundi(amount)
	if trial.options.dummy_endless: enemy.health = ceili(trial.hp[1]) + loss
	# Keep fractional damage in the test meter until a full point is lost.
	else: loss = maxi(0, enemy.health - ceili(trial.hp[1]))
	if loss > 0:
		enemy.take_damage(loss, rig.actor.position.direction_to(enemy.position) * 2.0)
	_observe()


func _on_tick(side: int, amount: float) -> void:
	if side == 0: note("Player effect  −%s HP" % String.num(amount, 2))
	elif not resident: _damage(amount, "Effect")


func before_player() -> void:
	if dead: return
	for key in trial.active:
		var entry: Dictionary = trial.active[key]
		if not last_effects.has(key) or entry.remaining > last_effects[key]:
			note(("Player  ·  " if entry.side == 0 else "NPC  ·  ") + trial.EFFECTS[entry.kind])
		last_effects[key] = entry.remaining
	for key in last_effects.keys():
		if not trial.active.has(key):
			note(trial.EFFECTS[key % 10] + " ended")
			last_effects.erase(key)
	if resident or grouped: return
	if not dead and enemy.health != ceili(trial.hp[1]):
		enemy.health = ceili(trial.hp[1])


func nearby() -> bool:
	return rig.actor.position.distance_to(resident.subject.global_position) < 3.0


func _move_visitor() -> void:
	# Leave the NPC and its timers alone. Only move the player.
	var away := nearby()
	var origin: Vector3 = resident.subject.global_position
	var front: Vector3 = -resident.subject.global_basis.z if id != "crow" else Vector3.BACK
	var destination := origin + front * 2.0
	if away:
		var outward := -origin.normalized() if origin.length() > 0.1 else Vector3.BACK
		destination = origin + outward * 7.9
	rig.actor.position = destination.limit_length(7.95)
	rig.actor.rotation.y = rig._heading()
	note("Player backed away" if away else "Player approached")


func remaining() -> String:
	var pace: float = trial.attack_rate(1)
	if pace <= 0 or stopped: return "Paused"
	var duration := enemy.windup if enemy.state == State.SWING else enemy.recovery
	return "%.2f s" % (maxf(0, duration - enemy.elapsed) / pace)


func trigger() -> void:
	if dead: return
	if resident:
		_move_visitor()
		return
	if setup.fixed:
		if setup.attack == 2 or enemy.state in [State.SWING, State.RECOVER]: return
		enemy.state = State.SWING
		enemy.elapsed = 0.0
		note("Triggered by tester")
	else:
		if enemy.state != State.IDLE: return
		enemy.state = State.CHASE
		_state("Chasing")
		note("Alerted by tester")
	_observe()


func advance() -> void:
	if dead: return
	var frozen: bool = trial.factor(1, 5) == 0
	if frozen != stopped:
		stopped = frozen
		note("Stunned" if frozen else "Stun ended")
	if stopped: return
	if resident:
		resident.advance(trial.movement(1) / 60.0)
		_observe()
		return
	_sync_player()
	var rate: float = trial.attack_rate(1) if enemy.state in [State.SWING, State.RECOVER] else 1.0
	if rate == 0.0: return
	var dt := rate / 60.0
	var origin := enemy.position
	enemy.chase_speed = 0.0 if setup.fixed else stats.chase_speed * trial.movement(1)
	if setup.fixed and setup.attack != 0 and enemy.state not in [State.SWING, State.RECOVER]:
		enemy.state = State.IDLE
		enemy.velocity = Vector3.ZERO
		enemy._animate(dt)
	else:
		enemy._physics_process(dt)
	if setup.fixed: enemy.position = origin
	else: enemy.position = enemy.position.limit_length(7.9)
	if id == "imp": enemy.animation.advance(dt)
	_observe()


func draw_ranges() -> void:
	range_mesh.visible = setup.ranges and not resident and not dead
	if not range_mesh.visible: return
	var radii := Vector3(stats.sight_range * (stats.sneak_multiplier if setup.sneak else 1.0), stats.attack_distance, stats.reach)
	range_mesh.position = rig.target.position + Vector3.UP * 0.015
	if radii == last_radii: return
	last_radii = radii
	var mesh := ImmediateMesh.new()
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.vertex_color_use_as_albedo = true
	mesh.surface_begin(Mesh.PRIMITIVE_LINES, ink)
	for i in 3:
		mesh.surface_set_color([Color("67e7cc"), Color("ffd481"), Color("ff7765")][i])
		for j in 128:
			for side in 2:
				var a := TAU * (j + side) / 128.0
				mesh.surface_add_vertex(Vector3(sin(a), 0.0, cos(a)) * radii[i])
	mesh.surface_end()
	range_mesh.mesh = mesh


func hint() -> String:
	if dead: return title + " down   ·   Reset NPC or restart the round"
	if trial.finished: return "Player down   ·   Reset to retry"
	if trial.feedback_ticks > 0: return trial.feedback
	if resident: return state + "   ·   WASD to approach or move away"
	if stopped: return "Stunned"
	if enemy.state == State.SWING:
		return action_name + "   ·   " + remaining() + "   ·   Space + direction to dodge"
	return state + "   ·   " + ("T to trigger" if setup.fixed and setup.attack != 2 else "Watch the behaviour monitor")
