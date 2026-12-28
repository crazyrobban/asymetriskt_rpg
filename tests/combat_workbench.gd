extends SceneTree

const Lab := preload("res://tools/combat_lab/playtest.gd")
const A := Lab.Action
var b
var failures := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func send(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	b._input(event)


func advance(count: int) -> void:
	for i in count:
		b._physics_process(Lab.STEP)


func click(button: MouseButton) -> void:
	var e := InputEventMouseButton.new()
	e.pressed = true
	e.button_index = button
	b._input(e)


func check_moveset() -> void:
	check(not b.studies.visible and not b.parries.visible and not b.heavy_style.visible, "Studies in default library")
	check(b.picker.item_count == 4, "Duplicate underhand tuning")
	for i in b.library.size():
		check(b.library[i].visible == (i in b.MOVE_ORDER), "Unexpected moveset button %d" % i)
	b.choose(2)
	b.follow.button_pressed = true
	check(b.finish_chain.is_visible_in_tree(), "Missing finisher switch")
	b.finish_chain.button_pressed = true
	advance(150)
	check(b.demo.action == A.FINISH, "Heavy preview lost grounded combo")
	b.choose(3)
	advance(38)
	check(b.demo.swing.grounded != null and b.demo.hit, "Overhead preview")
	b.choose(6)
	advance(17)
	check(b.parry_side.is_visible_in_tree() and b.demo.guard.weapon_side and b.demo.can_kick(), "Right parry preview")
	b.select_parry_side(1)
	advance(17)
	check(b.demo.guard.direction == Vector2.RIGHT and b.demo.can_kick(), "Left parry preview")
	b.select_parry_side(0)
	b.target_changed(Lab.Target.SPAR)
	b.mode(true)
	check(b.live._threat == 1 and not b.parry_side.visible, "Playtest should start from the selected side")
	b.mode(false)
	b.target_changed(Lab.Target.STILL)
	b.choose(b.KICK_PREVIEW)
	advance(50)
	check(b.demo.action == A.KICK and b.demo.hit, "No parry kick preview")
	b.choose(b.DODGE_PREVIEW)
	advance(12)
	check(b.demo.action == A.DODGE and b.demo._result == "Dodged", "No dodge preview")
	b.choose(b.JUMP_PREVIEW)
	advance(88)
	check(b.demo.action == A.JUMP, "No jumping preview")
	b.mode(true)
	check(not b.live.jump_preview and b.live.drill == Lab.Target.STILL, "Playback override leaked into playtest")
	b.mode(false)
	b.preset(2)


func check_right_guard() -> void:
	var human = b.demo.model.human
	var rig: Skeleton3D = human.skeleton
	var load: Array[float] = []
	var twist: Array[float] = []
	var transfer: Array[float] = []
	b.choose(6)
	b.rivals.knight.item_selected.emit(1)
	for sample in [[0, 0, 51.0], [0, 2, 26.8], [1, 0, 7.0]]:
		b.rivals.knight_weapon.item_selected.emit(sample[0])
		b.rivals.knight_attack.item_selected.emit(sample[1])
		b.seek(71)
		var hips: Node3D = human.get_node("Hips")
		load.append(rig.to_global(rig.get_bone_global_pose(rig.find_bone("Hips")).origin).y)
		var start: float = human.position.x
		for i in range(72, 94):
			b.step()
			var bar: Transform3D = human.weapon.global_transform
			check((bar * Lab.TIP).y > 0.05, "Adaptive parry clipped the ground")
			if i == 78:
				var tilt := rad_to_deg(atan2(bar.basis.y.x, -bar.basis.y.y))
				check(absf(tilt - sample[2]) < 1 and bar.basis.y.z > 0.4, "Wrong right guard tilt")
			if i == 86:
				twist.append((hips.basis * b.demo.model.torso.basis).get_euler().y)
				transfer.append(human.position.x - start)
	check(load[0] + 0.05 < load[2], "Descending cut needs more compression")
	check(twist[2] < twist[0] - 0.18 and transfer[2] > transfer[0] + 0.08, "Missing lateral drive")
	b.seek(78)
	b.rivals.right_parry.item_selected.emit(1)
	var old: Vector3 = human.weapon.global_basis.y
	check(b.timeline.cursor == 78 and absf(rad_to_deg(atan2(old.x, -old.y)) - 35.1) < 1, "Fixed comparison")
	b.rivals.knight_weapon.item_selected.emit(0)
	check(old.is_equal_approx(human.weapon.global_basis.y), "Fixed parry changed with weapon")
	b.rivals.right_parry.item_selected.emit(0)
	b.choose(b.KICK_PREVIEW)
	advance(116)
	check(b.demo.action == A.KICK and b.demo.hit, "Adaptive parry lost its kick")
	b.preset(2)
	check(b.demo.guard.right_angle < 0 and b.rivals.right_parry.disabled, "Dummy inherited knight guard")


func check_recovery_panel() -> void:
	b.choose(3)
	b.tabs[4].pressed.emit()
	b.seek(96)
	check(b.pages[4].visible and b.timeline.leads == Vector2i(11, 8), "Recovery defaults")
	b.knobs.buffer_ms[0].value = 250
	b.knobs.move_overhead[0].value = 50
	check(b.timeline.cursor == 96 and b.timeline.leads == Vector2i(15, 3), "Paused recovery adjustment")
	b.mode(true)
	b.speed.value = 0.5
	b.live.request(A.OVERHEAD)
	advance(184)
	check(b.live.can_buffer() and b.timeline.leads == Vector2i(15, 3), "Half-speed recovery")
	click(MOUSE_BUTTON_LEFT)
	check(b.live.buffered == A.LIGHT, "Live buffer not shared")
	advance(28)
	check(b.live.action == A.LIGHT, "Queued attack did not execute")
	b.mode(false)
	b.preset(2)


func check_knight() -> void:
	b.choose(6)
	b.rivals.knight.item_selected.emit(1)
	check(b.demo.has_knight() and not b.demo.target.model.visible and not b.parry_side.visible, "Knight swap")
	advance(40)
	check(b.demo.action == A.IDLE and b.timeline.cursor == 40, "Missing knight windup")
	b.seek(78)
	for weapon in 2:
		b.rivals.knight_weapon.item_selected.emit(weapon)
		for attack in Lab.Knight.ATTACKS[weapon].size():
			b.rivals.knight_attack.item_selected.emit(attack)
			var overhead: bool = attack == Lab.Knight.OVERHEAD
			check(b.rivals.knight_side.disabled == overhead, "Overhead direction")
			for side in (1 if overhead else 2):
				if not overhead:
					b.rivals.knight_side.item_selected.emit(side)
				var k = b.demo.knight
				var expected := 2 if overhead else side
				check(b.timeline.cursor == 78 and b.demo.can_kick() and k.deflected == 0, "Scrubbed interception")
				check(b.demo.guard.direction == Lab.DIRECTIONS[expected], "Knight parry side")
				check(k.model.human.weapon_id == (Lab.G.Greatsword if weapon else Lab.G.Greataxe), "Knight weapon")
				var bar: Transform3D = b.demo.model.human.weapon.global_transform
				var blade: Transform3D = k.model.human.weapon.global_transform
				var mid := Lab.Guard.CENTRE
				var nearest := Geometry3D.get_closest_points_between_segments(
						bar * (Vector3.UP * (mid - 0.24)), bar * (Vector3.UP * (mid + 0.24)),
						blade * (Vector3.UP * 0.18 if weapon else Vector3(-0.317, 0.91, 0)),
						blade * (Vector3.UP * 1.57 if weapon else Vector3(0.317, 0.91, 0)))
				check(nearest[0].distance_to(nearest[1]) <= 0.055, "Stock guard gap %d %d %d" % [weapon, attack, side])
				b.step()
				check(k.deflected == 1, "Knight stagger")
				b.seek(78)
	b.choose(b.KICK_PREVIEW)
	advance(116)
	check(b.demo.action == A.KICK and b.demo.hit, "Knight kick")
	b.choose(b.DODGE_PREVIEW)
	advance(78)
	check(b.demo._result == "Dodged", "Knight dodge")
	b.choose(6)
	send(KEY_F2)
	check(b.live.has_knight() and b.live._threat == 2, "Shared knight attack")
	send(KEY_ESCAPE)
	b.rivals.knight_attack.item_selected.emit(0)
	b.rivals.knight_side.item_selected.emit(1)
	check(b.live._threat == 1 and not b.running, "Paused knight settings")
	b.capture()
	advance(61)
	b.live.request(A.PARRY, Vector2.LEFT)
	advance(17)
	check(b.live.can_kick() and b.live.knight.deflected == 0, "Manual knight parry")
	check(absf(rad_to_deg(b.live.guard.right_angle) - 7.0) < 1.0, "Live sword parry angle")
	advance(180)
	check(b.live._threat == 1 and b.live._result == "Incoming hit", "Repeat the selected attack")
	send(KEY_F2)
	check(b.demo.knight.weapon == 1 and b.demo._threat == 1, "Live settings lost in playback")
	b.tuning.path = "user://test_knight_%d.cfg" % Time.get_ticks_usec()
	b.preset(0)
	b.preset(2)
	check(b.demo.target.model.visible and not b.demo.has_knight(), "Restore training dummy")
	b.preset(1)
	check(b.demo.has_knight() and b.demo.knight.weapon == 1 and b.demo._threat == 1, "Knight preset")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(b.tuning.path))
	b.preset(2)


func stance_points() -> Array[Vector3]:
	var human = b.demo.model.human
	var rig: Skeleton3D = human.skeleton
	var points: Array[Vector3] = [human.weapon.global_transform * Lab.TIP]
	for bone in ["LeftHand", "RightHand", "LeftFoot", "RightFoot", "Hips", "Head"]:
		points.append(rig.to_global(rig.get_bone_global_pose(rig.find_bone(bone)).origin))
	return points


func check_stances() -> void:
	b.choose(0)
	check(b.demo.grip == Lab.Tuning.Grip.RIGHT and not b.demo.target.visible, "Default solo stance")
	for tick in [0, 105, 311]:
		b.select_grip(Lab.Tuning.Grip.RIGHT)
		b.seek(tick)
		var right := stance_points()
		b.grip_picker.item_selected.emit(Lab.Tuning.Grip.LEFT)
		var left := stance_points()
		check(b.timeline.cursor == tick and not b.running, "Grip comparison changed the idle clock")
		for i in right.size():
			check(left[i].distance_to(Basis.FLIP_X * right[i]) < 0.001, "Idle mirror %d at %d" % [i, tick])
	b.running = true
	advance(b.demo.swing.light.idle_ticks - 311 + 2)
	check(b.timeline.cursor == 2 and b.running, "Idle paused between loops")
	b.solo_idle.button_pressed = false
	check(b.demo.target.visible, "Unable to inspect idle with target")
	b.solo_idle.button_pressed = true
	b.mode(true)
	check(b.live.grip == Lab.Tuning.Grip.LEFT and b.live.target.visible, "Live stance or target lost")
	for move in [A.LIGHT, A.HEAVY, A.DRAW, A.OVERHEAD, A.BASH]:
		b.live.reset()
		b.live.request(move)
		advance(165)
		check(b.live.action == A.IDLE and b.live.grip == Lab.Tuning.Grip.LEFT, "Lost grip after %d" % move)
		check((b.live.model.human.weapon.global_transform * Lab.TIP).x < -1, "Returned to wrong guard")
	b.live.reset()
	b.live.request(A.HEAVY)
	var sequence := []
	for i in 320:
		if b.live.action not in sequence:
			sequence.append(b.live.action)
		if b.live._window() and not b.live.queued:
			b.live.request(A.HEAVY)
		advance(1)
	check(sequence == [A.HEAVY, A.RISE, A.FINISH, A.IDLE] and b.live.grip == Lab.Tuning.Grip.LEFT, "Lost left grip combo")
	b.live.reset()
	Input.action_press("move_right")
	advance(8)
	Input.action_release("move_right")
	check(b.live.actor.position.x > 0.2, "Left grip reversed movement")
	send(KEY_R)
	check(b.live.grip == Lab.Tuning.Grip.LEFT, "Restart cleared stance")
	send(KEY_F2)
	b.choose(6)
	b.select_opponent(1, "knight")
	for side in 2:
		b.select_opponent(side, "knight_side")
		b.seek(78)
		check(b.demo.can_kick() and b.demo._threat == side, "Parry changed incoming side")
		check(b.demo.guard.weapon_side == (side == 0), "Wrong weapon side in left stance")
		check(b.demo.grip_axis(b.demo.guard.direction) == Lab.DIRECTIONS[side], "Reversed parry prompt")
	b.tuning.path = "user://test_grip_%d.cfg" % Time.get_ticks_usec()
	b.preset(0)
	b.preset(2)
	check(b.grip_picker.selected == 0 and b.demo.grip == Lab.Tuning.Grip.RIGHT, "Grip default")
	b.preset(1)
	check(b.grip_picker.selected == 1 and b.demo.grip == Lab.Tuning.Grip.LEFT, "Grip preset")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(b.tuning.path))
	b.preset(2)


func check_transfer() -> void:
	b.choose(0)
	var guard := stance_points()
	b.library[b.TRANSFER_PREVIEW].pressed.emit()
	var d = b.demo
	var start := stance_points()
	# The destination rig is reflected. Match the same anatomical hands
	# and ankles in world space before and after the change of basis.
	for i in [0, 1, 2, 3, 4, 5, 6]:
		var source: int = [0, 2, 1, 4, 3, 5, 6][i]
		check(start[i].distance_to(guard[source]) < 0.002, "Grip transfer snapped at entry %d" % i)
	check(d._delay == 18 and b.transfer_timing.is_visible_in_tree(), "Heavy overlap or tuning missing")
	var h = d.model.human
	var last := start[0]
	for tick in range(1, 35):
		advance(1)
		var points := stance_points()
		var weapon: Transform3D = h.weapon.global_transform
		var support: Vector3 = h._hold(true, h.left_target).origin
		check((support - weapon.origin).cross(weapon.basis.y).length() < 0.003, "Support hand lost shaft")
		check(points[4].distance_to(start[4]) < 0.002, "Support ankle slid")
		check(last.distance_to(points[0]) < 0.26, "Axe jumped during transfer")
		last = points[0]
		if tick == 16:
			var free: Vector3 = h._hold(false, h.main_target).origin
			check((free - weapon.origin).cross(weapon.basis.y).length() > 0.12, "Palm crossed through shaft")
			check(points[3].y > start[3].y + 0.06, "Passing foot never lifted")
		if tick == 22:
			check(d.swing.transfer != null and d.attack.progress > 0.0, "Windup waited for transfer")
	check(d.grip == Lab.Tuning.Grip.LEFT and d.swing.transfer == null, "Left grip never settled")
	check(is_equal_approx(d.actor.position.z, 1.6), "Wrong transfer travel")
	b.seek(34)
	check(last.distance_to(stance_points()[0]) < 0.001, "Transfer seek is inconsistent")
	b.seek(150)
	check(d.action == A.IDLE and d.hit and d.grip == Lab.Tuning.Grip.LEFT, "Failed left hit and recovery")
	check(stance_points()[0].x < -1, "Wrong post-transfer guard")
	b.seek(16)
	b.knobs.overlap_ms[0].value = 100
	check(d.frame == 16 and d._delay == 27 and not b.running, "Paused overlap edit")
	b.select_grip(Lab.Tuning.Grip.LEFT)
	b.adjust("hold", 0)
	b.adjust("range", 3.5)
	b.seek(170)
	check(d.action == A.IDLE and not d.hit and d.grip == Lab.Tuning.Grip.RIGHT, "Reverse miss recovery")
	b.choose(2)
	check(d.grip == Lab.Tuning.Grip.LEFT and d._delay == 0 and d.swing.transfer == null, "Regular heavy changed")
	b.preset(2)


func check_light_transfer() -> void:
	b.choose(b.TRANSFER_PREVIEW)
	b.seek(18)
	var heavy_peak := stance_points()[0].y
	b.library[b.LIGHT_TRANSFER_PREVIEW].pressed.emit()
	var d = b.demo
	check(d.action == A.LIGHT and d._delay == 8, "Unexpected light entry time")
	check(b.knobs.light_advance[0].is_visible_in_tree() and not b.knobs.advance[0].is_visible_in_tree(),
			"Light transfer shares heavy controls")
	var start := stance_points()
	var last := start[0]
	var peak := last.y
	for tick in range(1, 25):
		advance(1)
		var points := stance_points()
		var h = d.model.human
		var weapon: Transform3D = h.weapon.global_transform
		var palm: Vector3 = h._hold(true, h.left_target).origin
		check((palm - weapon.origin).cross(weapon.basis.y).length() < 0.003, "Light support hand lost shaft")
		check((points[6] - palm).cross(weapon.basis.y).length() > 0.23, "Light shaft crossed face")
		check(last.distance_to(points[0]) < 0.31, "Light axe jumped during transfer")
		peak = maxf(peak, points[0].y)
		last = points[0]
		if tick == 12:
			check(d.attack.progress > 0 and points[3].y > start[3].y + 0.025, "No overlap with light step")
			check(points[4].distance_to(start[4]) < 0.002, "Light support foot slid")
	check(peak < heavy_peak - 0.10, "Light transfer too high")
	check(d.swing.transfer == null and d.grip == Lab.Tuning.Grip.LEFT, "Light handoff incomplete")
	check(is_equal_approx(d.actor.position.z, 1.73) and d.attack.phase_progress() < Lab.Melee.Blade.WINDUP,
			"Light step or draw timing")
	b.seek(24)
	check(last.distance_to(stance_points()[0]) < 0.001, "Light transfer seek")
	b.seek(40)
	check(d.hit and d._window() and b.timeline.total == d.recovery_span().y, "Light hit timeline")
	b.seek(100)
	check(d.action == A.IDLE and stance_points()[0].x < -1, "Light hit returned to wrong guard")
	b.select_grip(Lab.Tuning.Grip.LEFT)
	b.adjust("range", 3.5)
	b.seek(12)
	b.knobs.light_overlap_ms[0].value = 150
	check(d.frame == 12 and d._delay == 15 and not b.running, "Light overlap seek")
	b.seek(55)
	check(not d.hit and d._window() and b.timeline.total == d.recovery_span().y, "Light miss timeline")
	b.seek(120)
	check(d.action == A.IDLE and d.grip == Lab.Tuning.Grip.RIGHT, "Reverse light miss recovery")
	b.choose(b.TRANSFER_PREVIEW)
	check(d._delay == 18, "Light timing changed heavy transfer")
	b.choose(1)
	check(d._delay == 0 and d.swing.transfer == null, "Regular light entry changed")
	b.preset(2)


func check_low_transfer() -> void:
	var d = b.demo
	var h = d.model.human
	var rig: Skeleton3D = h.skeleton
	b.choose(2)
	b.seek(70)
	var strike := stance_points()
	b.library[b.LOW_PREVIEW].pressed.emit()
	check(b.knobs.low_ms[0].is_visible_in_tree() and not b.live.low_finish, "Low transfer preview leaked")
	b.seek(70)
	check(strike[0].distance_to(stance_points()[0]) < 0.001, "Low transfer changed the heavy strike")
	for side in [0, 1]:
		b.select_grip(side)
		b.adjust("range", 2.0 if side == 0 else 3.5)
		b.seek(d._join)
		check(d.action == A.RETURN and d.hit == (side == 0), "Expected heavy join")
		var frames := 51 if d.hit else 69
		check(b.timeline.total == d._join + frames, "Low switch recovery timeline")
		var start := stance_points()
		var last := start[0]
		var released := false
		var caught_low := false
		var elbows := []
		for tick in range(1, frames):
			b.step()
			var points := stance_points()
			var weapon: Transform3D = h.weapon.global_transform
			var support: Vector3 = h._hold(false, h.main_target).origin
			var free: Vector3 = h._hold(true, h.left_target).origin
			var gap := (free - weapon.origin).cross(weapon.basis.y).length()
			check((support - weapon.origin).cross(weapon.basis.y).length() < 0.003, "Support hand left low grip")
			check(support.distance_to(free) > 0.15, "Hands met on shaft")
			check(points[0].distance_to(last) < 0.12, "Axe snapped during low switch")
			check(minf(points[3].y, points[4].y) < 0.102, "Both feet airborne during low switch")
			if tick == 6:
				check(absf(points[0].x) > absf(start[0].x) + 0.05, "Heavy did not carry through")
			if gap > 0.12:
				released = true
			if released and gap < 0.003 and points[0].y < 0.65:
				caught_low = true
			var next_elbows := []
			for bone in ["LeftHand", "RightHand"]:
				var elbow := rig.get_bone_parent(rig.find_bone(bone))
				var point := rig.to_global(rig.get_bone_global_pose(elbow).origin)
				if elbows:
					check(point.distance_to(elbows[next_elbows.size()]) < 0.14, "Elbow flipped during exchange")
				next_elbows.append(point)
			elbows = next_elbows
			last = points[0]
		check(caught_low, "Grip closed too late")
		b.step()
		check(d.action == A.IDLE and d.grip == 1 - side, "Opposite idle missing")
		check(last.distance_to(stance_points()[0]) < 0.02, "Guard snapped at mirroring")
	b.seek(104)
	b.knobs.low_ms[0].value = 950
	check(not b.running and b.timeline.cursor == 104, "Low timing edit lost frame")
	b.choose(2)
	b.seek(103)
	check(not d.swing.regrip, "Regular recovery replaced")
	b.choose(b.LOW_PREVIEW)
	b.preset(2)
	b.low_live.button_pressed = true
	b.mode(true)
	var live = b.live
	live.reset()
	click(MOUSE_BUTTON_RIGHT)
	advance(104)
	check(live.swing.regrip != null and live.hud.move_label.text == "Low grip change", "Live low option")
	advance(21)
	click(MOUSE_BUTTON_LEFT)
	check(live.buffered_label() == "Left light" and live.buffered == A.LIGHT, "Wrong post-switch buffer")
	advance(10)
	check(live.grip == Lab.Tuning.Grip.LEFT and live.action == A.LIGHT and not live.swing.transfer,
			"Buffered light repeated the transfer")
	live.reset()
	click(MOUSE_BUTTON_RIGHT)
	advance(70)
	click(MOUSE_BUTTON_RIGHT)
	advance(15)
	check(live.action == A.RISE and live.grip == Lab.Tuning.Grip.RIGHT and not live.swing.regrip,
			"Low transfer interrupted underhand")
	b.mode(false)
	b.preset(2)
	b.choose(2)


func check_high_transfer() -> void:
	var d = b.demo
	var h = d.model.human
	var rig: Skeleton3D = h.skeleton
	b.choose(4)
	b.seek(60)
	var original := stance_points()
	b.library[b.HIGH_PREVIEW].pressed.emit()
	check(b.knobs.high_ms[0].is_visible_in_tree() and not b.live.high_finish, "High transfer preview leaked")
	b.seek(60)
	check(original[0].distance_to(stance_points()[0]) < 0.001, "High transfer changed underhand")
	for side in [0, 1]:
		for missed in [false, true]:
			b.select_grip(side)
			b.adjust("range", 3.5 if missed else 2.0)
			b.restart()
			b.seek(Lab.Swing.LIGHT_LOAD + 50)
			check(d.action == A.RETURN and d.hit != missed and d.swing.regrip and d.swing.regrip.high,
					"Missing underhand recovery")
			var frames := 72 if missed else 57
			check(b.timeline.total == 50 + frames and b.timeline.cursor == 50, "High switch recovery timeline")
			var start := stance_points()[0]
			var last := start
			var peak := start.y
			var released := false
			var caught := false
			var elbows := []
			for tick in range(1, frames):
				b.step()
				var points := stance_points()
				var weapon: Transform3D = h.weapon.global_transform
				var support: Vector3 = h._hold(false, h.main_target).origin
				var free: Vector3 = h._hold(true, h.left_target).origin
				var gap := (free - weapon.origin).cross(weapon.basis.y).length()
				check((support - weapon.origin).cross(weapon.basis.y).length() < 0.003, "Lost high support")
				check(free.distance_to(support) > 0.15, "High hand collision")
				check(points[0].distance_to(last) < 0.125, "High switch snapped")
				check(minf(points[3].y, points[4].y) < 0.105, "Both feet airborne in high transfer")
				peak = maxf(peak, points[0].y)
				if tick == 10:
					check(points[0].z > start.z + (0.32 if missed else 0.13), "Lost momentum at crest")
				if gap > 0.12:
					check(points[0].y < last.y and support.y < 1.4, "Changed hands before lowering the axe")
					released = true
				if released and gap < 0.003:
					caught = true
				var next_elbows := []
				for bone in ["LeftHand", "RightHand"]:
					var elbow := rig.get_bone_parent(rig.find_bone(bone))
					var point := rig.to_global(rig.get_bone_global_pose(elbow).origin)
					if elbows:
						check(point.distance_to(elbows[next_elbows.size()]) < 0.12, "High switch elbow flip")
					next_elbows.append(point)
				elbows = next_elbows
				last = points[0]
			check(peak > start.y + 0.06 and caught, "Missing rise or catch")
			b.step()
			check(d.action == A.IDLE and d.grip == 1 - side, "Missing opposite guard after underhand")
			check(last.distance_to(stance_points()[0]) < 0.02, "Snap into mirrored guard")
	b.seek(82)
	b.knobs.high_miss[0].value = 350
	check(not b.running and b.timeline.cursor == 82 and b.timeline.total == 128, "High miss edit lost frame")
	b.choose(4)
	b.seek(90)
	check(d.action == A.RISE and not d.swing.regrip, "Lost original underhand recovery")
	b.preset(2)
	b.choose(b.HIGH_PREVIEW)
	b.high_live.button_pressed = true
	b.mode(true)
	var live = b.live
	live.reset()
	send(KEY_Q)
	advance(80)
	check(live.action == A.RETURN and live.hud.move_label.text == "High grip change", "High switch in Playtest")
	advance(38)
	click(MOUSE_BUTTON_LEFT)
	check(live.buffered_label() == "Left light" and live.buffered == A.LIGHT, "Wrong grip in high buffer")
	advance(10)
	check(live.grip == Lab.Tuning.Grip.LEFT and live.action == A.LIGHT and not live.swing.transfer,
			"Repeated switch after underhand")
	live.reset()
	send(KEY_Q)
	advance(48)
	click(MOUSE_BUTTON_RIGHT)
	advance(24)
	check(live.action == A.FINISH and not live.swing.regrip, "High transfer interrupted overhead")
	b.tuning.values.range = 3.5
	live.reset()
	send(KEY_Q)
	advance(48)
	click(MOUSE_BUTTON_RIGHT)
	advance(24)
	check(not live.hit and live.action == A.RETURN and live.swing.regrip and live.swing.regrip.high,
			"Overhead queue bypassed high recovery on miss")
	b.tuning.values.range = 2.0
	b.low_live.button_pressed = true
	live.reset()
	click(MOUSE_BUTTON_RIGHT)
	advance(70)
	click(MOUSE_BUTTON_RIGHT)
	advance(75)
	check(live.action == A.RETURN and live.swing.regrip and live.swing.regrip.high,
			"Heavy chain used the low recovery after the underhand")
	b.mode(false)
	b.preset(2)
	b.choose(2)


func check_recoil_transfer() -> void:
	var d = b.demo
	var h = d.model.human
	var rig: Skeleton3D = h.skeleton
	b.choose(1)
	b.seek(43)
	var original := stance_points()
	b.library[b.RECOIL_PREVIEW].pressed.emit()
	check(b.knobs.recoil_ms[0].is_visible_in_tree() and not b.live.recoil_finish, "Recoil preview leaked")
	b.seek(43)
	check(d.hit and d._window() and not d.swing.regrip and original[0].distance_to(stance_points()[0]) < 0.001,
			"Recoil switch changed the strike or reaction window")
	for side in [0, 1]:
		b.select_grip(side)
		for resistance in [0, 25, 75, 100]:
			b.adjust("resistance", resistance)
			b.seek(44)
			check(d.swing.regrip != null and d.hit and b.timeline.total == 77, "Expected 550 ms recoil")
			var start := stance_points()[0]
			var last := start
			var released := false
			var caught := false
			var elbows := []
			for tick in range(1, 33):
				b.step()
				var points := stance_points()
				var axe: Transform3D = h.weapon.global_transform
				var support: Vector3 = h._hold(false, h.main_target).origin
				var free: Vector3 = h._hold(true, h.left_target).origin
				var gap := (free - axe.origin).cross(axe.basis.y).length()
				check((support - axe.origin).cross(axe.basis.y).length() < 0.003, "Lost supporting hand")
				check(free.distance_to(support) > 0.25, "Light hands crowded together")
				var wrist := rig.get_bone_pose_rotation(rig.find_bone("LeftHand"))
				check(wrist.angle_to(Quaternion.IDENTITY) < deg_to_rad(65), "Released wrist twisted")
				check(points[0].distance_to(last) < 0.17, "Recoil axe jump")
				check(minf(points[3].y, points[4].y) < 0.108, "Both feet airborne in recoil")
				if tick == 6:
					check(absf(free.distance_to(support) - (0.666 if d.refined else 0.64)) < 0.005, "Lost wide recoil")
				if tick == 12:
					check(points[0].z > start.z + 0.12, "Did not draw back from contact")
				if gap > 0.19:
					released = true
				if released and gap < 0.003 and (free - support).dot(axe.basis.y) > 0.63:
					caught = true
				var next_elbows := []
				for bone in ["LeftHand", "RightHand"]:
					var elbow := rig.get_bone_parent(rig.find_bone(bone))
					var point := rig.to_global(rig.get_bone_global_pose(elbow).origin)
					if elbows:
						check(point.distance_to(elbows[next_elbows.size()]) < 0.14, "Recoil elbow flip")
					next_elbows.append(point)
				elbows = next_elbows
				last = points[0]
			b.step()
			check(caught and d.action == A.IDLE and d.grip == 1 - side, "Missing wide catch")
			check(last.distance_to(stance_points()[0]) < 0.025, "Snap at end of recoil")
	b.seek(50)
	b.knobs.recoil_ms[0].value = 625
	check(b.timeline.cursor == 50 and b.timeline.total == 82, "Recoil slider lost playback time")
	b.adjust("range", 3.5)
	b.seek(60)
	check(not d.hit and d.grip == 1 and not d.swing.regrip, "Recoil fired on a miss")
	b.preset(2)
	b.choose(1)
	b.seek(55)
	check(not d.swing.regrip, "Original light recovery replaced")
	b.choose(b.RECOIL_PREVIEW)
	b.recoil_live.button_pressed = true
	b.mode(true)
	var live = b.live
	for ms in [50, 250, 600]:
		b.tuning.values.hit_ms = ms
		live.reset()
		click(MOUSE_BUTTON_LEFT)
		advance(29 + Lab.Tuning.frames(ms))
		check(live.hit and live._window() and not live.swing.regrip, "Lost final light input tick")
		click(MOUSE_BUTTON_RIGHT)
		advance(2)
		check(live.action == A.HEAVY and not live.swing.regrip, "Recoil interrupted linked heavy")
	b.tuning.values.hit_ms = 250
	b.tuning.values.early = 1
	live.reset()
	live.request(A.LIGHT, Vector2.LEFT)
	advance(60)
	check(live.grip == 1 and live.swing.regrip and not live.swing.transfer, "Side opener lost recoil")
	advance(40)
	check(live.action == A.IDLE and live.grip == 0, "Early input mode lost new guard")
	b.tuning.values.early = 0
	live.reset()
	click(MOUSE_BUTTON_LEFT)
	advance(70)
	check(live.swing.regrip != null and live.hud.move_label.text == "Recoil grip change", "Live recoil")
	click(MOUSE_BUTTON_LEFT)
	check(live.buffered_label() == "Left light" and live.buffered == A.LIGHT, "Wrong recoil buffer")
	advance(10)
	check(live.action == A.LIGHT and live.grip == 1 and not live.swing.transfer, "Repeated grip switch")
	b.tuning.values.range = 3.5
	live.reset()
	click(MOUSE_BUTTON_LEFT)
	advance(47)
	click(MOUSE_BUTTON_RIGHT)
	advance(2)
	check(live.action == A.DRAW and not live.swing.regrip, "Recoil interrupted miss into underhand")
	b.mode(false)
	b.preset(2)
	b.choose(2)


func check_missed_light_switch() -> void:
	var d = b.demo
	var h = d.model.human
	var rig: Skeleton3D = h.skeleton
	b.library[b.MISS_PREVIEW].pressed.emit()
	check(b.knobs.miss_switch_ms[0].is_visible_in_tree() and not b.live.miss_finish, "Miss switch preview leaked")
	for side in [0, 1]:
		b.select_grip(side)
		b.seek(39)
		var start := stance_points()[0]
		check(not d.hit and d._window() and b.timeline.total == 102, "Miss window or timing")
		var last := start
		var released := false
		var caught := false
		var elbows := []
		for tick in range(40, 102):
			b.step()
			var points := stance_points()
			var axe: Transform3D = h.weapon.global_transform
			var support: Vector3 = h._hold(false, h.main_target).origin
			var free: Vector3 = h._hold(true, h.left_target).origin
			var gap := (free - axe.origin).cross(axe.basis.y).length()
			check(points[0].distance_to(last) < 0.12, "Miss switch jumped")
			if tick <= 83:
				check(absf(points[0].x) > absf(last.x) and points[0].y <= last.y + 0.004,
						"Miss returned toward idle before the low pass")
			if tick < 60:
				check(d._window() and not d.swing.regrip and gap < 0.003, "Released during underhand window")
			elif tick == 60:
				check(d.swing.regrip != null and d.recovery_span() == Vector2i(60, 102), "Miss switch deadline")
			if tick == 82:
				check(absf(points[0].x) > absf(start.x) + 0.25 and points[0].y < start.y - 0.06,
						"Miss did not carry across and down")
			check((support - axe.origin).cross(axe.basis.y).length() < 0.003, "Lost supporting hand on miss")
			check(free.distance_to(support) > 0.20, "Hands collided during miss switch")
			check(minf(points[3].y, points[4].y) < 0.11, "Feet airborne during miss switch")
			if gap > 0.18:
				released = true
			if released and gap < 0.004 and points[0].y < 0.65 and (free - support).dot(axe.basis.y) > 0.63:
				caught = true
			var next_elbows := []
			for bone in ["LeftHand", "RightHand"]:
				var hand := rig.find_bone(bone)
				var elbow := rig.get_bone_parent(hand)
				var point := rig.to_global(rig.get_bone_global_pose(elbow).origin)
				if elbows:
					check(point.distance_to(elbows[next_elbows.size()]) < 0.13, "Miss elbow flip")
				check(rig.get_bone_pose_rotation(hand).angle_to(Quaternion.IDENTITY) < deg_to_rad(65), "Miss wrist twist")
				next_elbows.append(point)
			elbows = next_elbows
			last = points[0]
		b.step()
		check(caught and d.action == A.IDLE and d.grip == 1 - side, "Missing low catch or opposite guard")
		check(last.distance_to(stance_points()[0]) < 0.025, "Snap into opposite idle")
	b.seek(77)
	b.knobs.miss_switch_ms[0].value = 800
	check(b.timeline.cursor == 77 and b.timeline.total == 108, "Miss recovery slider lost frame")
	b.adjust("range", 2.0)
	b.seek(55)
	check(d.hit and not d.swing.regrip, "Miss recovery triggered on hit")
	b.preset(2)
	b.choose(b.MISS_PREVIEW)
	b.miss_live.button_pressed = true
	b.mode(true)
	var live = b.live
	for ms in [50, 350, 600]:
		b.tuning.values.miss_ms = ms
		live.reset()
		click(MOUSE_BUTTON_LEFT)
		advance(38 + Lab.Tuning.frames(ms))
		check(not live.hit and live._window() and not live.swing.regrip, "Lost last miss input tick")
		var blade: Transform3D = live.model.human.weapon.global_transform
		click(MOUSE_BUTTON_RIGHT)
		advance(1)
		check(live.action == A.DRAW and not live.swing.regrip, "Late underhand lost to grip change")
		check((blade * Lab.TIP).distance_to(live.model.human.weapon.global_transform * Lab.TIP) < 0.10,
				"Miss snapped into underhand")
		advance(18)
		check(live.action == A.RISE and live.grip == 0 and live.swing.miss_carry == 0.0, "Carry leaked into rise")
	b.tuning.values.miss_ms = 350
	live.reset()
	click(MOUSE_BUTTON_LEFT)
	advance(96)
	check(live.hud.move_label.text == "Miss grip change", "Missing Playtest miss switch")
	click(MOUSE_BUTTON_LEFT)
	check(live.buffered_label() == "Left light" and live.buffered == A.LIGHT, "Wrong miss buffer")
	advance(8)
	check(live.grip == 1 and live.action == A.LIGHT and not live.swing.transfer, "Miss switched twice")
	b.recoil_live.button_pressed = true
	b.tuning.values.range = 2.0
	live.reset()
	click(MOUSE_BUTTON_LEFT)
	advance(55)
	check(live.hit and live.hud.move_label.text == "Recoil grip change", "Miss switch replaced hit switch")
	b.mode(false)
	b.preset(2)
	b.choose(2)


func check_overhead_pull() -> void:
	var d = b.demo
	var h = d.model.human
	for preview in [3, b.OVERHEAD_PREVIEW]:
		b.choose(preview)
		b.adjust("range", 2.0)
		b.seek(45)
		var impact := stance_points()
		b.previous_recovery.button_pressed = true
		check(b.previous_recovery.is_visible_in_tree() and d.swing.grounded.extended and not d.swing.grounded.pull_back,
				"Previous recovery replaced the extended chop")
		check(impact[0].distance_to(stance_points()[0]) < 0.001, "Recovery changed the chop")
		b.seek(62)
		var old := stance_points()
		b.previous_recovery.button_pressed = false
		var loaded := stance_points()
		check(b.timeline.cursor == 62 and d.swing.grounded.pull_back, "Lost recovery comparison frame")
		check(loaded[5].z > old[5].z + 0.11 and loaded[5].z > impact[5].z + 0.15,
				"Missing rearward weight transfer")
		check(loaded[4].y < 0.11 and loaded[4].z > impact[4].z - 0.01, "Rear foot stepped before taking weight")
		check(loaded[3].distance_to(impact[3]) < 0.005, "Lead foot shifted during draw")
		check(loaded[2].z - loaded[5].z > impact[2].z - impact[5].z + 0.20, "Arms stayed extended during draw")
		var axe: Transform3D = h.weapon.global_transform
		var free: Vector3 = h._hold(true, h.left_target).origin
		check((free - axe.origin).cross(axe.basis.y).length() < 0.004 and loaded[0].y < 0.55,
				"Lifted or released the haft before drawing back")
		b.seek(57)
		var last := stance_points()
		for tick in range(58, 91):
			b.step()
			var points := stance_points()
			check(points[0].distance_to(last[0]) < 0.11, "Overhead pull snapped")
			check(minf(points[3].y, points[4].y) < 0.11, "Overhead pull lost ground contact")
			last = points


func check_overhead_switch() -> void:
	var d = b.demo
	var h = d.model.human
	var rig: Skeleton3D = h.skeleton
	b.choose(3)
	b.seek(38)
	var extended := stance_points()
	b.previous_overhead.button_pressed = true
	check(b.timeline.cursor == 38 and not d.swing.grounded.extended, "Previous overhead comparison lost frame")
	check(extended[0].distance_to(stance_points()[0]) > 0.25, "Overhead still tucked at impact")
	b.previous_overhead.button_pressed = false
	check(extended[0].distance_to(stance_points()[0]) < 0.001, "Overhead comparison failed to reset")
	b.seek(57)
	var original := stance_points()
	b.library[b.OVERHEAD_PREVIEW].pressed.emit()
	check(b.knobs.overhead_switch_ms[0].is_visible_in_tree() and not b.live.overhead_finish,
			"Overhead switch preview leaked")
	b.seek(57)
	check(original[0].distance_to(stance_points()[0]) < 0.001, "Overhead strike changed")
	for side in [0, 1]:
		b.select_grip(side)
		var path: Array[Vector3] = []
		for missed in [false, true]:
			b.adjust("range", 3.5 if missed else 2.0)
			b.seek(57)
			check(d.hit != missed and d.swing.regrip != null, "Overhead switch contact")
			check(d.recovery_span() == Vector2i(57, 108) and b.timeline.total == 108,
					"Hit and miss must share the overhead recovery")
			var start := stance_points()
			var last := start[0]
			var released := false
			var caught := false
			var elbows := []
			for tick in range(1, 51):
				b.step()
				var points := stance_points()
				var local: Vector3 = points[0] - d.actor.position
				if missed:
					check(local.distance_to(path[tick - 1]) < 0.002, "Overhead hit and miss paths diverged")
				else:
					path.append(local)
				var axe: Transform3D = h.weapon.global_transform
				var support: Vector3 = h._hold(false, h.main_target).origin
				var free: Vector3 = h._hold(true, h.left_target).origin
				var gap := (free - axe.origin).cross(axe.basis.y).length()
				check(points[0].distance_to(last) < 0.11, "Overhead transfer snapped")
				check((support - axe.origin).cross(axe.basis.y).length() < 0.003, "Lost overhead support")
				check(free.distance_to(support) > 0.13, "Overhead fists crossed")
				check(minf(points[3].y, points[4].y) < 0.11, "Both feet airborne in overhead recovery")
				if tick == 16:
					check(points[0].z > start[0].z + 0.22 and points[0].y < 0.60, "Lifted before pulling in")
				if gap > 0.16:
					released = true
				if released and gap < 0.004 and points[0].y < 1.0 and (free - support).dot(axe.basis.y) > 0.34:
					caught = true
				var next_elbows := []
				for bone in ["LeftHand", "RightHand"]:
					var hand := rig.find_bone(bone)
					var elbow := rig.get_bone_parent(hand)
					var point := rig.to_global(rig.get_bone_global_pose(elbow).origin)
					if elbows:
						check(point.distance_to(elbows[next_elbows.size()]) < 0.10, "Overhead elbow flip")
					check(rig.get_bone_pose_rotation(hand).angle_to(Quaternion.IDENTITY) < deg_to_rad(65),
							"Overhead wrist twisted")
					next_elbows.append(point)
				elbows = next_elbows
				last = points[0]
			b.step()
			check(caught and d.action == A.IDLE and d.grip == 1 - side, "Missing opposite guard after overhead")
			check(last.distance_to(stance_points()[0]) < 0.02, "Overhead idle snap")
	b.seek(80)
	b.knobs.overhead_switch_ms[0].value = 950
	check(b.timeline.cursor == 80 and b.timeline.total == 114, "Overhead recovery slider lost time")
	b.choose(3)
	b.seek(75)
	check(not d.swing.regrip, "Original overhead recovery lost")
	b.preset(2)
	b.choose(b.OVERHEAD_PREVIEW)
	b.overhead_live.button_pressed = true
	b.mode(true)
	var live = b.live
	for side in [0, 1]:
		b.tuning.values.grip = side
		live.reset()
		live.request(A.OVERHEAD)
		advance(101)
		check(live.swing.regrip != null and live.hud.move_label.text == "Overhead grip change",
				"Overhead switch missing in Playtest")
		click(MOUSE_BUTTON_LEFT)
		check(live.buffered == A.LIGHT and live.buffered_label() == ("Left light" if side == 0 else "Right light"),
				"Wrong buffered side after overhead")
		advance(10)
		check(live.action == A.LIGHT and live.grip == 1 - side and not live.swing.transfer, "Repeated overhead switch")
		live.reset()
		send(KEY_Q)
		advance(48)
		click(MOUSE_BUTTON_RIGHT)
		advance(90)
		check(live.action == A.FINISH and live.swing.regrip != null and live.grip == side, "Chained overhead recovery")
		advance(45)
		check(live.action == A.IDLE and live.grip == 1 - side, "Chained overhead did not switch")
	b.mode(false)
	b.preset(2)
	b.choose(2)


func run() -> void:
	change_scene_to_file("res://tools/combat_lab/combat_lab.tscn")
	await scene_changed
	b = current_scene
	b.set_physics_process(false)
	await physics_frame
	await physics_frame
	check(b.active == b.demo and not b.testing, "Default mode")
	if b.comparisons:
		b.choose(6)
		b.select_parry_side(2)
		advance(17)
		check(b.demo.guard.previous_right and b.demo.can_kick() and b.demo.model.human.weapon.global_basis.y.y > 0.8, "Previous right parry")
		b.select_parry_side(0)
	else:
		check_stances()
		check_transfer()
		check_light_transfer()
		check_low_transfer()
		check_high_transfer()
		check_recoil_transfer()
		check_missed_light_switch()
		check_overhead_pull()
		check_overhead_switch()
		check_recovery_panel()
		check_moveset()
		check_knight()
		check_right_guard()
		# Exercise the preserved style controls separately.
		b.comparisons = true
	b.choose(2)
	check(b.heavy_style.is_visible_in_tree() and b.demo.swing.light.explosive_heavy, "Heavy selector")
	check(b.heavy_style.selected == Lab.Tuning.Heavy.EXTENDED and b.demo.swing.extend_arm, "Extended finish default")
	check(b.tuning.profiles[1] == [180, 460, 175, 175, 210, 620], "Explosive heavy timings")
	b.heavy_style.item_selected.emit(0)
	check(not b.demo.swing.light.explosive_heavy and b.tuning.profiles[1] == [180, 400, 195, 215, 210, 620], "Previous diagonal")
	b.heavy_style.item_selected.emit(1)
	check(b.demo.swing.light.explosive_heavy and not b.demo.swing.extend_arm, "Original explosive diagonal")
	b.speed.value = 0.5
	advance(40)
	check(b.demo.frame == 20, "Playback rate")
	b.toggle()
	b.step()
	check(b.demo.frame == 21, "Single step")
	b.seek(14)
	check(b.demo.frame == 14 and not b.running, "Scrub")
	b.knobs.phase1[0].value = 495
	check(b.demo.attack.timing.durations[1] == 495, "Playback windup not applied")
	b.select_heavy(0)
	b.select_heavy(1)
	b.select_heavy(Lab.Tuning.Heavy.EXTENDED)
	check(b.tuning.profiles[1][1] == 495, "Heavy comparison erased custom windup")
	b.show_tab(1)
	b.knobs.open[0].value = 32
	b.knobs.close[0].value = 79
	var open: int = b.demo._open_frame
	var close: int = b.demo._close_frame
	check(open > 10 and close < b.demo._join, "Window did not narrow")
	b.seek(12)
	send(KEY_F2)
	check(b.active == b.live and b.testing and b._captured, "No live stage")
	check(not b.follow.visible and not b.finish_chain.visible, "Playback chain toggles in live stage")
	click(MOUSE_BUTTON_RIGHT)
	check(b.live.swing.extend_arm and b.live.swing.light.explosive_heavy and b.live.attack.timing.durations[1] == 495, "Lost shared heavy style or windup")
	check(b.live._open_frame == open and b.live._close_frame == close, "Lost window")
	advance((open - 1) * 2)
	click(MOUSE_BUTTON_RIGHT)
	check(not b.live.queued and b.live.hud.key_hint.text == "WAIT", "Accepted early input")
	advance(2)
	check(b.live.hud.key_hint.text == "RMB NOW", "Prompt not aligned")
	click(MOUSE_BUTTON_RIGHT)
	check(b.live.queued, "Rejected first legal input")
	send(KEY_ESCAPE)
	var frozen: int = b.live.frame
	advance(10)
	check(not b._captured and b.live.frame == frozen, "Cannot tune while paused")
	send(KEY_F2)
	check(b.demo.frame == 12 and not b.running, "Lost paused playback position")
	send(KEY_F2)
	check(b.live.frame == frozen and b.live.queued, "Lost queued action")
	b.restart()
	click(MOUSE_BUTTON_RIGHT)
	advance(2 * close)
	click(MOUSE_BUTTON_RIGHT)
	check(not b.live.queued, "Accepted expired input")
	send(KEY_ESCAPE)
	b.tuning.path = "user://test_lab_%d.cfg" % Time.get_ticks_usec()
	b.knobs.hit_ms[0].value = 150
	b.knobs.miss_ms[0].value = 550
	b.knobs.buffer_ms[0].value = 225
	b.knobs.move_kick[0].value = 75
	b.select_light(1)
	b.preset(0)
	b.preset(2)
	check(b.speed.value == 1 and not b.tuning.windows, "Reset")
	b.preset(1)
	check(b.speed.value == 0.5 and b.tuning.profiles[1][1] == 495 and b.tuning.windows.has(1), "Preset round trip")
	check(b.tuning.values.hit_ms == 150 and b.tuning.values.miss_ms == 550, "Lost reaction presets")
	check(b.tuning.values.buffer_ms == 225 and b.tuning.values.move_kick == 75, "Lost recovery preset")
	check(b.tuning.values.cut_style == 1, "Saved light style did not load")
	var file := ConfigFile.new()
	file.load(b.tuning.path)
	var old: Dictionary = file.get_value("0", "settings")
	for key in Lab.Tuning.OPPONENT + Lab.Tuning.RECOVERY + ["grip"]:
		old.erase(key)
	old.erase("cut_style")
	old.erase("heavy_style")
	old.erase("rise_style")
	old.erase("bash_style")
	old.erase("finisher")
	old.weighted = 1.0
	file.set_value("0", "settings", old)
	var curves: Array = file.get_value("0", "profiles")
	curves.resize(4)
	curves[3] = Lab.Swing.Underhand.TIMES
	curves[0] = Lab.Swing.Light.WEIGHTED_TIMES
	file.set_value("0", "profiles", curves)
	file.save(b.tuning.path)
	check(b.tuning.load_slot(0) and b.tuning.values.cut_style == 1, "Previous weighted preset changed")
	check(b.tuning.values.bash_style == Lab.Tuning.Bash.HOP, "Old presets must retain the hop")
	check(b.tuning.values.finisher == Lab.Tuning.Finisher.JUMP, "Old presets must retain the jump")
	check(b.tuning.values.heavy_style == 0, "Old presets must retain previous heavy style")
	check(b.tuning.values.rise_style == 0 and b.tuning.profiles[4] == Lab.Swing.Underhand.TIMES, "Lost old rise preset")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(b.tuning.path))
	b.preset(2)
	b.mode(false)
	b.choose(1)
	b.show_tab(0)
	check(b.light_style.is_visible_in_tree() and b.demo.swing.light.style == Lab.Swing.Light.Cut.EXPLOSIVE, "Missing explosive cut")
	check(b.demo.attack.timing.total_ms == 950 and b.tuning.profiles[0] == [75, 245, 95, 125, 100, 310], "Explosive timing")
	b.light_style.item_selected.emit(0)
	check(not b.demo.swing.light.weighted and b.demo.attack.timing.total_ms == 900, "Previous light unavailable")
	b.seek(26)
	check(b.demo.outcome_tick == 26, "Previous contact timing")
	b.light_style.item_selected.emit(1)
	check(b.demo.swing.light.style == Lab.Swing.Light.Cut.WEIGHTED and b.tuning.profiles[0] == [75, 205, 110, 150, 100, 310], "Lost weighted timing")
	b.knobs.phase1[0].value = 255
	b.select_light(0)
	b.select_light(1)
	check(b.tuning.profiles[0][1] == 255, "Comparison erased custom windup")
	b.knobs.phase1[0].value = 205
	b.select_light(2)
	b.show_tab(1)
	check(b.knobs.hit_ms[0].is_visible_in_tree() and not b.knobs.open[0].is_visible_in_tree(), "Missing reaction controls")
	b.knobs.hit_ms[0].value = 100
	b.knobs.miss_ms[0].value = 500
	b.seek(31)
	check(b.demo.hit and b.demo._close_frame - b.demo._open_frame == 6, "Hit slider")
	check(b.timeline.reaction == "Diagonal heavy", "Hit marker")
	b.knobs.range[0].value = 2.5
	b.seek(40)
	check(not b.demo.hit and b.demo._close_frame - b.demo._open_frame == 30, "Miss slider")
	check(b.timeline.reaction == "Rising underhand", "Miss marker")
	b.mode(true)
	b.speed.value = 0.5
	click(MOUSE_BUTTON_LEFT)
	advance(80)
	check(b.live.frame == 40 and b.live._window() and b.live._close_frame == b.demo._close_frame, "Live miss at half speed")
	advance(2 * (b.live._close_frame - b.live.frame - 1))
	click(MOUSE_BUTTON_RIGHT)
	check(b.live.queued, "Last live reaction at half speed")
	advance(4)
	check(b.live.action == A.DRAW, "Half-speed miss to draw")
	b.mode(false)
	b.speed.value = 1
	b.restore_window()
	check(b.tuning.values.hit_ms == 250 and b.tuning.values.miss_ms == 350, "Reset reaction windows")
	b.queue_mode.item_selected.emit(1)
	b.timeline.edited.emit(Vector2i(12, 31))
	check(b.demo._open_frame == 12 and b.demo._close_frame == 31, "Drag boundaries")
	b.restore_window()
	check(b.demo._open_frame == 5 and b.demo._close_frame == 39, "Restore light window")
	b.queue_mode.item_selected.emit(0)
	b.select_light(0)
	check(b.demo._close_frame == 0 and not b.demo.swing.light.weighted, "Previous version should wait for contact")
	b.select_light(2)
	b.choose(9)
	advance(41)
	check(b.demo.action == A.DRAW, "Miss preview did not enter the draw")
	b.seek(6)
	check(b.demo.action == A.DRAW and b.demo.frame == 6, "Scrub offset after late reaction")
	b.knobs.range[0].value = 2.6
	b.choose(10)
	check(b.rise_style.is_visible_in_tree() and b.rise_style.selected == Lab.Tuning.Rise.WEIGHTED, "Missing underhand selector")
	b.select_rise(0)
	advance(115)
	check(b.tuning.profiles[3] == Lab.Swing.Underhand.TIMES and is_equal_approx(b.demo.actor.position.z, 2.6), "Previous rise changed")
	b.select_rise(Lab.Tuning.Rise.TWO_STEP)
	advance(150)
	check(is_equal_approx(b.demo.actor.position.z, 2.2), "Lost 40 cm comparison")
	b.select_rise(Lab.Tuning.Rise.GROUNDED)
	advance(150)
	check(b.demo.swing.rise_style == Lab.Tuning.Rise.GROUNDED and is_equal_approx(b.demo.actor.position.z, 1.72), "Lost 88 cm comparison")
	b.select_rise(Lab.Tuning.Rise.WEIGHTED)
	check(b.finisher.is_visible_in_tree() and b.finisher.selected == Lab.Tuning.Finisher.GROUNDED, "Grounded finisher selector")
	b.finish_chain.button_pressed = true
	advance(150)
	check(b.demo.action == A.FINISH, "Grounded playback chain")
	advance(50)
	check(b.demo.action == A.FINISH and b.demo.hit, "Grounded playback missed the target")
	b.finisher.item_selected.emit(Lab.Tuning.Finisher.JUMP)
	advance(150)
	check(b.demo.action == A.JUMP, "Playback failed to chain on the underhand hit")
	advance(50)
	check(b.demo.action == A.JUMP and b.demo.hit, "Finisher overstepped the target")
	b.finish_chain.button_pressed = false
	b.finisher.item_selected.emit(Lab.Tuning.Finisher.GROUNDED)
	b.restart()
	advance(86)
	check(b.demo.action == A.RISE and b.demo.swing.missed_heavy and b.demo._join == 62, "Miss into rise")
	b.knobs.phase1[0].value = 290
	check(b.tuning.profiles[3][1] == 290 and b.tuning.profiles[4] == Lab.Swing.Underhand.TIMES, "Independent underhand timing")
	b.mode(true)
	check(is_equal_approx(b.live.actor.position.z, 2.6), "Lost target settings")
	b.target_changed(1)
	b.speed.value = 0.25
	advance(40)
	check(absf(b.live.target.position.z + 0.85 / 6) < 0.005, "Retreat clock")
	send(KEY_F11)
	check(b.screen.size.x >= 1279, "Clean view")
	send(KEY_F11)
	b.mode(false)
	b.target_changed(0)
	b.preset(2)
	b.choose(5)
	check(b.bash_style.is_visible_in_tree() and b.demo.swing.bash is Lab.SteppingBash, "Bash comparison selector")
	b.seek(38)
	check(b.demo.swing.bash.contact == 19 and b.timeline.total == 60 and b.timeline.names.has("Front step"), "Bash timeline")
	b.select_bash(Lab.Tuning.Bash.HOP)
	b.seek(32)
	check(b.demo.actor.position.y > 0 and b.timeline.total == 48, "Previous bash hop")
	b.select_bash(Lab.Tuning.Bash.STEP)
	b.knobs.range[0].value = 2.0
	b.seek(38)
	check(b.timeline.names.has("Overextended") and b.demo.swing.bash.contact < 0, "Missed bash preview")
	b.mode(true)
	check(not b.bash_style.visible and b.picker.visible, "Bash preview controls leaked into playtest")
	b.mode(false)
	b.preset(2)
	for i in b.MOVES.size():
		b.choose(i)
		advance(10)
		check(b.active != null and b._elapsed >= 10, "Library selection %d" % i)
	for i in b.STUDIES.size():
		b.select_study(i + 1)
		advance(8)
		check(b.active == b.legacy and not b._finished, "Study %d" % i)
	for i in b.PARRIES.size():
		b.select_parry(i + 1)
		advance(9)
		check(b.pair.tick == 9 and b.pair.guard.style == i, "Parry %d" % i)
	change_scene_to_file("res://tools/combat_lab/playtest.tscn")
	await scene_changed
	check(current_scene.testing, "Playtest launch scene")
	if failures == 0:
		print("PASS: integrated modes, pause, clock, shared tuning, drag, input gates, presets, library and parries")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit(1 if failures else 0)
