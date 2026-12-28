extends SceneTree
## Exercise the same 60 Hz Playtest requests as the live workbench.
const Lab := preload("res://tools/combat_lab/playtest.gd")
const A := Lab.Action
var lab: Lab
var failures := 0
var checks := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)


func advance(n := 1) -> void:
	for i in n:
		lab._physics_process(Lab.STEP)


func stage(side: int, distance := 2.0) -> void:
	lab.tuning.reset()
	lab.tuning.values.grip = side
	lab.tuning.values.hitstop = 0
	lab.tuning.values.range = distance
	lab.drill = Lab.Target.STILL
	lab.reset()
	lab._paused = false


func finish() -> void:
	for i in 270:
		if lab.action == A.IDLE:
			return
		advance()
	check(false, "Did not return to guard")


func exchange(side: int, cut: int, fraction: float, length: int, direction: Vector2) -> void:
	stage(side, 3.5)
	var axis := Vector2.LEFT if side == 0 else Vector2.RIGHT
	if length < 0:
		lab.tuning.values.merge({"dodge_start": 1, "dodge_active": 2, "dodge_land": 2}, true)
	elif length > 0:
		lab.tuning.values.merge({"dodge_start": 12, "dodge_active": 30, "dodge_land": 24}, true)
	lab.request(cut, axis)
	advance(floori(fraction * lab.swing.transfer.duration))
	for move in [A.PARRY, A.LIGHT, A.BASH, A.HEAVY]:
		lab.request(move, axis)
		check(lab.action == cut and not lab.queued and lab.buffered == A.IDLE, "Interrupted handoff")
	var start: Vector3 = lab.actor.position
	lab.request(A.DODGE, direction)
	check(lab.action == A.DODGE and lab.swing.evade_open != null, "Missing switch dodge")
	if lab.action != A.DODGE:
		return
	var human = lab.model.human
	var old: Vector3 = human.weapon.global_transform * Lab.TIP
	var peak := 0.0
	for tick in lab.defence_total():
		advance()
		var mount: Transform3D = human.weapon.global_transform
		var point := mount * Lab.TIP
		check(point.is_finite() and human.weapon.visible and not lab.hit, "Lost axe or phantom hit")
		if lab.action == A.DODGE:
			var palm: Vector3 = human._hold(true, human.left_target).origin
			check((palm - mount.origin).cross(mount.basis.y).length() < 0.003, "Supporting hand released")
		peak = maxf(peak, point.distance_to(old))
		old = point
	if length == 0:
		check(peak < 0.55, "Switch discontinuity %.3f at %.2f of %d" % [peak, fraction, cut])
	var travel: Vector3 = lab.actor.position - start
	var goal := Vector3(direction.x, 0, direction.y) * 1.65
	check(travel.distance_to(goal) < 0.001, "Dodge steered by mirrored attack")
	check(lab.action == A.IDLE and lab.grip == 1 - side, "Did not land in new grip")
	check(lab.dodge_wait == 30, "Wrong dodge cost")
	lab.request(A.DODGE, direction)
	check(lab.action == A.IDLE, "Chained cooldown dodge")
	lab.request(A.LIGHT)
	check(lab.action == A.LIGHT and not lab.swing.transfer, "Wrong grip after landing")


func cancellation(side: int) -> void:
	var axis := Vector2.LEFT if side == 0 else Vector2.RIGHT
	for opener in [A.HEAVY, A.LIGHT, A.OVERHEAD, A.DRAW, A.BASH]:
		for move in [A.PARRY, A.LIGHT, A.BASH, A.DODGE]:
			if opener == move:
				continue
			stage(side)
			lab.request(opener)
			advance(3)
			lab.request(move, Vector2.ZERO if move == A.LIGHT else axis)
			check(lab.action == move and lab.grip == side, "Missing %d to %d" % [opener, move])
			advance()
			lab.request(A.DODGE if move != A.DODGE else A.BASH, axis)
			check(lab.action == move and lab.committed_chain, "Cancelled replacement")
			finish()
			check(not lab.committed_chain and lab.grip == side, "Lock leaked after recovery")
		stage(side)
		lab.request(opener)
		for i in 80:
			if not lab.can_cancel(A.DODGE, axis):
				break
			advance()
		var current := lab.action
		lab.request(A.DODGE, axis)
		check(lab.action == current, "Dodge after commitment")
	stage(side)
	lab.request(A.HEAVY)
	lab.request(A.LIGHT, axis)
	check(lab.action == A.HEAVY and not lab.swing.transfer, "Opposite-grip cancel")
	lab.request(A.LIGHT)
	for i in 80:
		if lab._window():
			break
		advance()
	lab.request(A.HEAVY)
	advance()
	check(lab.action == A.HEAVY and lab.committed_chain, "Replacement lost normal chain")
	lab.request(A.DODGE, axis)
	check(lab.action == A.HEAVY, "Cancelled a linked attack")
	stage(side)
	lab.request(A.DODGE, axis)
	finish()
	check(lab.dodge_wait == 21, "Normal cooldown")
	advance(20)
	lab.request(A.DODGE, axis)
	check(lab.action == A.IDLE, "Dodge one tick early")
	advance()
	lab.request(A.DODGE, -axis)
	check(lab.action == A.DODGE, "Dodge late")
	stage(side)
	lab.request(A.HEAVY, axis)
	advance(9)
	lab.request(A.DODGE, axis)
	advance(3)
	lab.reset()
	advance(40)
	check(lab.action == A.IDLE and lab.grip == side and not lab.swing.evade_open and lab.dodge_wait == 0, "Reset kept transfer")


func windup(side: int) -> void:
	var axis := Vector2.LEFT if side == 0 else Vector2.RIGHT
	# A 60-tick windup makes the exact 25% and 40% cutoffs observable.
	for row in [[A.LIGHT, 0], [A.HEAVY, 1], [A.OVERHEAD, 2], [A.DRAW, 3]]:
		stage(side, 3.5)
		lab.tuning.values.hold = 0
		lab.tuning.profiles[row[1]][0] = 200
		lab.tuning.profiles[row[1]][1] = 1000
		lab.request(row[0])
		advance(12 + (Lab.Swing.LIGHT_LOAD if row[0] == A.DRAW else 0))
		for tick in 61:
			check(lab.can_cancel(A.DODGE, axis) == (tick < 15), "Dodge cutoff %d at %d" % [row[0], tick])
			check(lab.can_cancel(A.PARRY, axis) == (tick < 24), "Parry cutoff %d at %d" % [row[0], tick])
			check(not lab.can_cancel(A.BASH) and not lab.can_cancel(A.LIGHT), "Offensive cancel leaked into windup")
			if tick == 30:
				var name_key: String = Lab.WINDUP_NAMES[lab.action]
				var values := lab.tuning.values
				values["parry_%s_pct" % name_key] = 0
				values["dodge_%s_pct" % name_key] = 100
				check(lab.can_cancel(A.DODGE, axis) and not lab.can_cancel(A.PARRY, axis), "Live override")
				values["dodge_%s_pct" % name_key] = 25
				values["parry_%s_pct" % name_key] = 40
			advance()
	stage(side, 3.5)
	lab.request(A.BASH)
	advance(12)
	check(lab.can_cancel(A.PARRY, axis) and lab.can_cancel(A.DODGE, axis), "Bash drive closed early")
	advance()
	check(not lab.can_cancel(A.PARRY, axis) and not lab.can_cancel(A.DODGE, axis), "Bash drive closed late")
	stage(side)
	lab.request(A.HEAVY, axis)
	advance(lab.swing.transfer.duration - 1)
	check(not lab.can_cancel(A.PARRY, axis), "Parry during transfer")
	advance()
	check(lab.can_cancel(A.PARRY, axis) and lab.grip == 1 - side, "Missing parry after catch")
	lab.request(A.PARRY, axis)
	check(lab.action == A.PARRY and not lab.swing.transfer, "Post-switch parry")
	# The normal heavy has a 180 ms draw and 460 ms of keyed windup.
	# Intercept the same incoming blow before and after the late penalty.
	for tick in [7, 16, 21]:
		for offset in [-1, 0]:
			stage(side)
			lab.request(A.HEAVY)
			advance(tick)
			var delay: int = {7: 0, 16: 3, 21: 6}[tick]
			var start: int = lab.tuning.values.parry_start + delay
			lab.drill = Lab.Target.SPAR
			lab._threat = Lab.DIRECTIONS.find(axis)
			lab._spar = Lab.Knight.CONTACT - start - offset
			lab.request(A.PARRY, axis)
			check(lab.action == A.PARRY and lab.defence.parry_start == start, "Incorrect late parry delay")
			check(lab.guard.entry_blend.duration == 7 + delay, "Parry motion ignored windup depth")
			check(lab.defence.parry_active == 12 and lab.tuning.values.parry_start == 11, "Changed base parry")
			lab.request(A.DODGE, axis)
			check(lab.action == A.PARRY, "Replaced a cancelled parry")
			advance(start + offset)
			check(lab.can_kick() == (offset == 0), "Interception out of sync")
	stage(side)
	lab.request(A.HEAVY)
	advance(16)
	lab.request(A.DODGE, axis)
	check(lab.action == A.DODGE and lab.committed_chain, "Windup dodge not accepted")
	finish()
	check(lab.dodge_wait == 30 and not lab.hit, "Windup dodge missed cooldown or dealt damage")


func limits(side: int) -> void:
	var axis := Vector2.LEFT if side == 0 else Vector2.RIGHT
	stage(side)
	lab.tuning.profiles[1][0] = 550
	lab.tuning.values.overlap_ms = 50
	lab.request(A.HEAVY, axis)
	advance(lab.swing.transfer.duration)
	check(lab.grip == 1 - side and lab.preparing(), "Lock did not end at catch")
	lab.request(A.LIGHT, axis)
	check(lab.action == A.LIGHT and not lab.swing.transfer, "Post-catch replacement failed")
	finish()
	stage(side)
	for key in Lab.Tuning.CANCEL_KEYS:
		lab.tuning.values[key] = 0
	lab.request(A.HEAVY)
	advance(2)
	for move in [A.PARRY, A.LIGHT, A.BASH, A.DODGE]:
		lab.request(move, -axis)
		check(lab.action == A.HEAVY and not lab.queued, "Disabled replacement")
	stage(side)
	lab.tuning.values.auto_return = 0
	lab.request(A.OVERHEAD)
	var key := "move_left" if side == 0 else "move_right"
	Input.action_press(key)
	advance(105)
	Input.action_release(key)
	check(lab.action == A.IDLE and lab.grip == side, "Strafing changed grip with auto return disabled")
	stage(side)
	lab.request(A.PARRY, axis)
	advance(17)
	for move in [A.LIGHT, A.HEAVY, A.KICK]:
		lab.request(move)
		check(not lab.queued and lab.action == A.PARRY, "Failed parry granted a counter")
	stage(side)
	lab.tuning.values.refined = 0
	lab.request(A.HEAVY, axis)
	advance(8)
	lab.request(A.DODGE, axis)
	check(lab.action == A.HEAVY and lab.swing.transfer != null, "Previous version accepted a cancel")


func routes(side: int) -> void:
	for next in [A.LIGHT, A.HEAVY, A.KICK]:
		stage(side)
		lab.drill = Lab.Target.SPAR
		lab._spar = 61
		lab._threat = 1
		lab.request(A.PARRY, Vector2.LEFT)
		advance(17)
		check(lab.can_kick(), "No catch")
		lab.request(next)
		advance(7)
		check(lab.action == next and lab.grip == side, "Wrong counter")
		finish()
	for distance in [2.0, 3.5]:
		stage(side, distance)
		lab.request(A.LIGHT)
		for i in 75:
			if lab._window():
				break
			advance()
		lab.request(A.LIGHT)
		check(lab.queued == (distance == 2.0), "Light repeat requires contact")
		advance(5)
		if distance == 2.0:
			check(lab.action == A.LIGHT and lab.frame <= 5 and not lab.hit, "Repeat kept previous hit")
			finish()
			check(lab.hit, "Repeat failed to connect")
		else:
			lab.request(A.DRAW)
			advance()
			check(lab.action == A.DRAW, "Miss lost underhand")
	for row in [[A.LIGHT, 2.0], [A.LIGHT, 3.5], [A.HEAVY, 2.0], [A.DRAW, 2.0], [A.OVERHEAD, 2.0]]:
		for escape in [false, true]:
			stage(side, row[1])
			var key := "move_left" if side == 0 else "move_right"
			lab.request(row[0])
			Input.action_press(key)
			for i in 180:
				if lab.swing.regrip:
					break
				advance()
			Input.action_release(key)
			check(lab.swing.regrip != null, "Missing recovery for %s" % str(row))
			if not lab.swing.regrip:
				continue
			if escape:
				advance(14)
				lab.request(A.DODGE, Vector2.DOWN)
				check(lab.action == A.DODGE, "Recovery switch refused dodge")
			else:
				for i in 100:
					if lab.can_buffer():
						break
					advance()
				lab.request(A.HEAVY, Vector2.LEFT if side == 0 else Vector2.RIGHT)
				advance(12)
				check(lab.action == A.HEAVY and not lab.swing.transfer, "Buffered twice")
			finish()
			check(lab.grip == 1 - side, "Lost automatic grip")


func rule_sets(side: int) -> void:
	var axis := Vector2.LEFT if side == 0 else Vector2.RIGHT
	var rules := lab.tuning
	for mode in Lab.Rules.NAMES.size():
		stage(side)
		rules.apply_rules(mode)
		check(rules.rule_mode() == mode, "Preset not recognized")
		lab.request(A.HEAVY)
		advance(4)
		check(lab.can_cancel(A.LIGHT) == (mode > 0), "Preparation gate")
		advance(12)
		check(lab.can_cancel(A.PARRY, axis) == (mode >= 2), "Windup gate")
		advance(6)
		check(lab.can_cancel(A.DODGE, axis) == (mode >= 3), "Late defensive gate")
		lab.request(A.HEAVY)
		finish()
		stage(side)
		rules.apply_rules(mode)
		lab.request(A.HEAVY, axis)
		advance(10)
		check(lab.can_cancel(A.DODGE, axis) == (mode >= 2), "Grip rule")
		check(not lab.can_cancel(A.PARRY, axis), "Unsafe parry with one hand")
	# Route switches override a preset, including after several changes.
	for opener in [A.HEAVY, A.LIGHT, A.BASH, A.DRAW, A.OVERHEAD]:
		for move in Lab.CANCEL_TARGETS:
			if move == opener:
				continue
			stage(side, 3.5)
			rules.apply_rules(Lab.Rules.Mode.FREE)
			lab.request(opener)
			advance(2)
			var input := axis if move in [A.PARRY, A.DODGE] else Vector2.ZERO
			var key := Lab.Rules.key(lab.cancel_source(), Lab.CANCEL_TARGETS[move], "allow")
			rules.values[key] = 0
			check(not lab.can_cancel(move, input), "Disabled transition allowed")
			rules.values[key] = 1
			lab.request(move, input)
			check(lab.action == move and lab.cancel_count == 1, "Missing replacement %d → %d" % [opener, move])
			advance(3)
			check(lab.model.human.weapon.global_transform.is_finite(), "Invalid replacement pose")
	stage(side)
	rules.apply_rules(Lab.Rules.Mode.FREE)
	rules.values.cancel_cap = 2
	lab.request(A.HEAVY)
	advance(2)
	lab.request(A.LIGHT)
	advance(2)
	lab.request(A.BASH)
	advance(2)
	lab.request(A.PARRY, axis)
	check(lab.action == A.BASH and lab.cancel_count == 2, "Repeat limit ignored")
	finish()
	check(lab.cancel_count == 0, "Repeat limit leaked past idle")
	stage(side)
	rules.values.prep_heavy_light = 20
	rules.values.light_heavy_pct = 50
	rules.values.blend_heavy_light = 3
	lab.request(A.HEAVY)
	advance(2)
	check(lab.can_cancel(A.LIGHT), "Short preparation closed too early")
	advance(1)
	check(not lab.can_cancel(A.LIGHT), "Short preparation closed too late")
	advance(11)
	lab.request(A.LIGHT)
	check(lab.action == A.LIGHT and lab.swing.entry_blend.duration == 3, "Custom blend")
	stage(side)
	rules.values.parry_delay = 0
	lab.request(A.HEAVY)
	advance(21)
	lab.request(A.PARRY, axis)
	check(lab.defence.parry_start == 11, "Zero parry delay ignored")
	stage(side)
	rules.apply_rules(Lab.Rules.Mode.RESPONSIVE)
	lab.request(A.HEAVY)
	for i in 140:
		if lab.action == A.RETURN:
			break
		advance()
	var start := lab.recovery_cancel_start(lab.recovery_span())
	check(start == 25, "Recovery cutoff")
	advance(start - 1)
	check(not lab.can_cancel(A.LIGHT), "Early recovery cancel")
	advance()
	lab.request(A.LIGHT)
	check(lab.action == A.LIGHT and lab.frame == 0 and lab.cancel_count == 1, "Recovery request buffered instead of cancelling")
	stage(side)
	rules.apply_rules(Lab.Rules.Mode.FREE)
	# At overlap, a normal early-queue combo must still win over feinting.
	rules.values.early = 1
	lab.request(A.LIGHT)
	advance(7)
	lab.request(A.HEAVY)
	check(lab.queued and lab.action == A.LIGHT and lab.cancel_count == 0, "Cancel stole a combo")
	stage(side)
	rules.apply_rules(Lab.Rules.Mode.COMMITTED)
	lab.request(A.HEAVY)
	advance(55)
	lab.request(A.DRAW)
	check(lab.queued and not lab.can_cancel(A.DODGE, axis), "Disabled cancels blocked ordinary combo")
	stage(side)
	rules.apply_rules(Lab.Rules.Mode.FREE)
	lab.request(A.HEAVY, axis)
	advance(12)
	rules.values.cancel_grip = 0
	lab.request(A.DODGE, axis)
	check(lab.action == A.HEAVY and lab.swing.transfer != null, "Grip override ignored")
	stage(side)
	rules.apply_rules(Lab.Rules.Mode.FREE)
	lab.request(A.HEAVY)
	advance(32)
	rules.values.cancel_attacks = 0
	check(not lab.can_cancel(A.LIGHT) and lab.can_cancel(A.PARRY, axis), "Attack switch blocked defence")
	rules.values.cancel_attacks = 1
	check(lab.can_cancel(A.LIGHT), "Free combat missed the heavy slow pull")


func run() -> void:
	change_scene_to_file("res://tools/combat_lab/play_stage.tscn")
	await scene_changed
	lab = current_scene
	lab.set_physics_process(false)
	await physics_frame
	await physics_frame
	for side in 2:
		rule_sets(side)
		windup(side)
		limits(side)
		cancellation(side)
		routes(side)
		for cut in [A.LIGHT, A.HEAVY]:
			for fraction in [0.0, 0.5, 0.95]:
				for direction in [Vector2.LEFT, Vector2.RIGHT, Vector2.DOWN]:
					exchange(side, cut, fraction, 0, direction)
			for length in [-1, 1]:
				exchange(side, cut, 0.35, length, Vector2.DOWN)
	print("Great axe transitions: %d checks, %d failures" % [checks, failures])
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit(int(failures > 0))
