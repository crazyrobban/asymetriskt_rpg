extends Node3D
## Each slot runs one game NPC on the shared lab clock. Formations only set
## starting positions. Decisions and attack timing belong to the game AI.
const Study := preload("res://tools/combat_lab_beta/npc_study.gd")
const FORMATIONS := ["Front", "Spread", "Surround", "Flanking", "Random"]
const MAX_COUNT := 8
const LIMIT := Study.LIMIT
var rig
var trial
var setup: Dictionary
var members: Array[Study] = []
var health: Array[float] = []
var focus: Study
var struck: Study
var last_point := Vector3.ZERO
var events := PackedStringArray()
var sequence := 0
var generation := 0


static func positions(count: int, layout: int, gap: float, roll: int) -> Array[Vector3]:
	var points: Array[Vector3] = []
	var random := RandomNumberGenerator.new()
	random.seed = roll
	var start := random.randf_range(0, TAU)
	for i in count:
		var offset := i - (count - 1) * 0.5
		match layout:
			0:
				points.append(Vector3(offset * 1.24, 0, -gap))
			1:
				var arc := minf(PI, maxf(2.4, (count - 1) * 1.05 / gap))
				points.append(Vector3.FORWARD.rotated(Vector3.UP, arc * offset / maxi(1, count - 1)) * maxf(gap, 0.34 * (count - 1)))
			2:
				points.append(Vector3.FORWARD.rotated(Vector3.UP, TAU * i / count) * gap)
			3:
				var side := 1 if i % 2 else -1
				var n := floori((count + 1 - i % 2) * 0.5)
				points.append(Vector3(side * gap, 0, (floori(i * 0.5) - (n - 1) * 0.5) * 1.4))
			4:
				# Separate angular slots prevent overlaps even at the smallest gap.
				var a := start + TAU * (i + random.randf_range(-0.15, 0.15)) / count
				points.append(Vector3.FORWARD.rotated(Vector3.UP, a) * clampf(gap + random.randf_range(-0.8, 0.8), 2, 7.7))
	return points


func restart(stage, options: Dictionary) -> void:
	rig = stage
	trial = stage.trial
	setup = options
	trial.group_effect = apply_effect
	trial.options.dummy_endless = false
	for member in members: member.free()
	members.clear()
	health.clear()
	focus = null
	struck = null
	events.clear()
	generation += 1
	rig.actor.position = Vector3.ZERO
	rig.actor.rotation.y = 0
	rig.target.hide()
	rig.target.collision_layer = 0
	var count := 0
	for group in setup.groups: count += group.count
	var starts := positions(count, setup.formation, setup.gap, setup.roll)
	trial.hp_cap[1] = 0.0
	for group in setup.groups:
		for i in group.count:
			var slot := members.size()
			var npc := Study.new()
			add_child(npc)
			var values := Study.DEFAULTS.duplicate()
			values.id = group.id
			values.fixed = group.fixed
			npc.mount(rig, values, true, slot == 0)
			npc.prepare()
			npc.title = "#%d %s" % [slot + 1, npc.title]
			members.append(npc)
			var point := starts[slot]
			npc.spawn_enemy(point, atan2(point.x, point.z))
			health.append(float(npc.enemy.health))
			trial.hp_cap[1] += npc.enemy.health
			npc.recorded.connect(_record.bind(slot))
			npc._observe()
	trial.hp[1] = trial.hp_cap[1]
	note("%s  ·  %d ready" % [FORMATIONS[setup.formation], count])
	update_focus()


func _record(message: String, slot: int) -> void:
	if message != "Idle": note("#%d  %s" % [slot + 1, message])


func note(message: String) -> void:
	var tick: int = trial.elapsed
	events.append("%02d:%02d.%d   %s" % [tick / 3600, tick / 60 % 60, tick / 6 % 10, message])
	if events.size() > LIMIT: events.remove_at(0)
	sequence += 1


func update_focus() -> void:
	var lock = rig.body.target_lock.target
	var best := INF
	var choice: Study
	for npc in members:
		if npc.dead: continue
		var offset: Vector3 = npc.enemy.position - rig.actor.position
		var score := offset.length() + 2.0 * offset.normalized().dot(rig.actor.basis.z)
		if npc.enemy == lock or (rig.camera_mode != 1 and focus == npc):
			choice = npc
			break
		if score < best:
			best = score
			choice = npc
	focus = choice
	if not focus: return
	rig.target.position = focus.enemy.position
	var shape: CollisionShape3D = focus.enemy.get_node("Collision")
	var proxy: CollisionShape3D = rig.target.get_node("Collision")
	proxy.shape.radius = shape.shape.radius
	proxy.shape.height = shape.shape.height
	proxy.position = shape.position


func cycle() -> void:
	if trial.finished: return
	if rig.camera_mode == 1:
		rig.body.target_lock.cycle()
	else:
		var index := members.find(focus)
		for i in members.size():
			var npc := members[(index + i + 1) % members.size()]
			if not npc.dead:
				focus = npc
				break
	update_focus()


func before_player() -> void:
	update_focus()
	for npc in members:
		npc.setup.sneak = rig.body.sneaking
		npc.before_player()


func advance() -> void:
	for npc in members:
		if trial.finished: break
		npc.advance()
	update_focus()


func player_swing(move: int) -> void:
	struck = null
	note("Player  ·  " + ("Sweeping cut" if rig.sword and move == Study.A.LIGHT else rig.action_title(move)))
	for npc in members:
		if not npc.dead: npc.player_swing(move)


func contact(amount: float) -> void:
	var npc := struck if struck else focus
	if not npc or npc.dead: return
	var index := members.find(npc)
	trial.strike(0, amount, health[index], npc.title)
	_damage(index, trial.last_amount[1], "Hit")
	_sync_health()


func _damage(index: int, amount: float, source: String) -> void:
	var npc := members[index]
	last_point = npc.enemy.position
	health[index] = maxf(0, health[index] - amount)
	npc.note("%s  −%s HP" % [source, String.num(amount, 2)])
	var loss: int = npc.enemy.health - ceili(health[index])
	if loss > 0:
		npc.enemy.take_damage(loss, rig.actor.position.direction_to(npc.enemy.position) * 2.0)
	npc._observe()


func apply_effect(amount: float, heal: bool) -> void:
	for i in members.size():
		var npc := members[i]
		if npc.dead: continue
		if heal:
			var restored := minf(amount, npc.enemy.max_health - health[i])
			health[i] += restored
			npc.enemy.health = ceili(health[i])
		else:
			var loss := minf(amount, health[i])
			trial._harm(1, loss)
			_damage(i, loss, "Effect")
	_sync_health()


func _sync_health() -> void:
	trial.hp[1] = health.reduce(func(total, value): return total + value, 0.0)
	update_focus()


func hint() -> String:
	if trial.finished: return ("Player down" if trial.hp[0] <= 0 else "Group defeated") + "   ·   R to reset"
	if trial.feedback_ticks > 0: return trial.feedback
	if not focus: return ""
	return focus.title + "   ·   " + focus.state + "   ·   T  Next target"
