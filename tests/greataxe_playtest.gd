extends SceneTree

const Lab := preload("res://tools/combat_lab/playtest.gd")
const A := Lab.Action
var lab
var failures := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	lab._input(event)


func click(button: MouseButton, pressed := true) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = pressed
	lab._input(event)


func advance(count: int) -> void:
	for i in count:
		lab._physics_process(Lab.STEP)


func stage(distance: float) -> void:
	lab.reset()
	lab.actor.position.z = distance
	lab._paused = false
	await physics_frame
	await physics_frame


func check_diagonals() -> void:
	var finish := Transform3D.IDENTITY
	var old_peak := 0.0
	var previous_load := 0.0
	for style in [Lab.Tuning.Heavy.PREVIOUS, Lab.Tuning.Heavy.EXPLOSIVE]:
		var explosive: bool = style == Lab.Tuning.Heavy.EXPLOSIVE
		lab.tuning.profiles[1] = lab.tuning.heavy_times_for(style)
		lab.tuning.values.heavy_style = style
		lab.tuning.values.hitstop = 0.0
		await stage(2.0)
		key(KEY_F)
		var human = lab.model.human
		var rig: Skeleton3D = human.skeleton
		var hips: Node3D = human.get_node("Hips")
		var toe := rig.find_bone("RightToes")
		var rear := rig.to_global(rig.get_bone_global_pose(toe).origin)
		var front := Vector3.ZERO
		var previous := Vector3.ZERO
		var speed := 0.0
		var wrists := {}
		var contact := 0
		check(lab._join == 80, "Changed the low handoff timing")
		for tick in range(1, 81):
			advance(1)
			var weapon: Transform3D = human.weapon.global_transform
			var edge := weapon * Vector3(0.317, 0.91, 0)
			var travel := edge.distance_to(previous)
			if lab.hit and contact == 0:
				contact = tick
			if not explosive:
				if tick == 30:
					previous_load = rig.to_global(rig.get_bone_global_pose(rig.find_bone("Hips")).origin).y
				if tick > 60:
					old_peak = maxf(old_peak, travel)
			else:
				if tick == 32:
					var load := rig.to_global(rig.get_bone_global_pose(rig.find_bone("Hips")).origin).y
					check(previous_load - load > 0.03, "Missing leg compression")
				if tick == 60:
					check(hips.rotation.y > 0.18 and (hips.basis * lab.model.torso.basis).get_euler().y < -0.65,
							"Hips failed to lead the loaded shoulders")
					check(edge.z - lab.actor.position.z > 1.0, "Axe accelerated too soon")
				if tick >= 58 and tick <= 69:
					check(travel > speed, "Blade speed dipped at %d" % tick)
				if tick == 69:
					check(travel > old_peak * 1.15, "Missing acceleration through contact")
				if tick >= 64:
					var foot := rig.to_global(rig.get_bone_global_pose(rig.find_bone("LeftFoot")).origin)
					if tick == 64:
						front = foot
					check(front.distance_to(foot) < 0.003, "Front foot slid through the cut")
					check(rear.distance_to(rig.to_global(rig.get_bone_global_pose(toe).origin)) < 0.003, "Rear toe slide")
				if tick in range(66, 73):
					check(edge.x < previous.x and edge.y < previous.y and weapon.basis.x.dot((edge - previous).normalized()) > 0.96,
							"Lost braced diagonal through contact")
				if tick >= 35:
					for side in ["Left", "Right"]:
						var n := rig.find_bone(side + "Hand")
						var wrist := rig.get_bone_pose_rotation(n)
						check(wrist.angle_to(wrists.get(side, wrist)) < deg_to_rad(15), "Heavy wrist snap")
						wrists[side] = wrist
			speed = travel
			previous = edge
		check(contact == (69 if explosive else 68), "Unexpected heavy impact timing")
		if explosive:
			check(finish.is_equal_approx(human.weapon.global_transform), "Lost the shared underhand entry")
		else:
			finish = human.weapon.global_transform
	lab.tuning.reset()


func check_heavy_extension() -> void:
	lab.tuning.reset()
	lab.tuning.values.hitstop = 0.0
	for chain in [false, true]:
		for distance in [2.0, 2.8]:
			var original: Array[Transform3D] = []
			for style in [Lab.Tuning.Heavy.EXPLOSIVE, Lab.Tuning.Heavy.EXTENDED]:
				lab.tuning.values.heavy_style = style
				# Match guard sway and breathing on both passes.
				lab._clock = 0
				lab.model._breath_phase = 0.0
				await stage(distance)
				key(KEY_F)
				var human = lab.model.human
				var rig: Skeleton3D = human.skeleton
				var last := 0.0
				for tick in range(1, 115):
					if chain and tick == 61:
						key(KEY_F)
					advance(1)
					if tick < 65:
						continue
					var weapon: Transform3D = human.weapon.global_transform
					if style == Lab.Tuning.Heavy.EXPLOSIVE:
						original.append(weapon)
						continue
					var reference := original[tick - 65]
					check(reference.origin.distance_to(weapon.origin) < 0.001 and reference.basis.is_equal_approx(weapon.basis),
							"Right arm changed the axe path at %d" % tick)
					var reach := bone_position(rig, "RightHand").distance_to(bone_position(rig, "RightArm"))
					if tick == 69:
						check(reach < 0.30 and lab.hit == (distance == 2.0), "Brace changed before impact")
					if tick > 69 and tick <= 80:
						check(reach > last, "Right arm failed to open through the low finish")
					if tick == 80:
						check(reach > 0.56 and reach < 0.59, "Expected a soft elbow at full reach")
						check(lab.action == (A.RISE if chain else A.RETURN), "Lost heavy handoff")
					if tick > 65:
						check(absf(reach - last) < 0.065, "Right hand jumped at %d" % tick)
					last = reach
	lab.tuning.reset()


func bone_position(rig: Skeleton3D, bone: String) -> Vector3:
	return rig.to_global(rig.get_bone_global_pose(rig.find_bone(bone)).origin)


func check_stepped_underhand(style: int) -> void:
	lab.demonstration = true
	lab.jump_preview = true
	var weighted := style == Lab.Tuning.Rise.WEIGHTED
	var grounded := weighted or style == Lab.Tuning.Rise.GROUNDED
	lab.tuning.values.rise_style = style
	lab.tuning.values.hitstop = 0.0
	await stage(2.0)
	key(KEY_F)
	advance(60)
	key(KEY_F)
	advance(20)
	check(lab.action == A.RISE and lab.frame == 0, "Lost heavy to underhand handoff")
	var human = lab.model.human
	var rig: Skeleton3D = human.skeleton
	var left := bone_position(rig, "LeftFoot")
	var right := bone_position(rig, "RightFoot")
	var toes := bone_position(rig, "RightToes")
	var high_hips := Vector3.ZERO
	var wrists := {}
	var load := 0.0
	var low := 0.0
	var previous := Vector3.ZERO
	var peak := 0.0
	for tick in range(1, 106):
		advance(1)
		var front := bone_position(rig, "LeftFoot")
		var rear := bone_position(rig, "RightFoot")
		var edge: Vector3 = human.weapon.global_transform * Vector3(-0.317, 0.91, 0)
		if tick <= 20 or tick >= 37:
			check(front.distance_to(left) < 0.005, "Left foot slid at %d" % tick)
		if tick == 10:
			check(rear.y > right.y + (0.03 if grounded else 0.05), "Rear step missing")
		if tick == 20:
			load = bone_position(rig, "Hips").y
			low = edge.y
			check(right.z - rear.z > 0.30, "Rear foot did not advance")
			right = rear
		if tick > 20:
			if grounded:
				var pivot := bone_position(rig, "RightToes")
				check(pivot.distance_to(toes + Vector3.FORWARD * 0.88) < 0.005, "Rear toes lost contact at %d" % tick)
			else:
				check(rear.distance_to(right) < 0.005, "Right foot slid at %d" % tick)
		if tick == 28:
			if grounded:
				check(front.y - left.y > 0.03 and front.y - left.y < 0.06, "Lead foot should skim low")
				check(bone_position(rig, "Hips").y - load > 0.11, "Hips waited for second plant")
			else:
				check(front.y > left.y + 0.06, "Missing second step")
		if weighted:
			var hips := bone_position(rig, "Hips")
			if tick == 24:
				check(hips.x - lab.actor.position.x > 0.08, "Weight never crossed onto the right leg")
			if tick == 40:
				check(hips.y - load > 0.49, "Lost underhand hip extension")
			if tick == 45:
				high_hips = hips
			if tick == 54:
				check(hips.x - lab.actor.position.x < -0.07 and high_hips.z - hips.z > 0.05 and
						high_hips.y - hips.y > 0.05, "Body did not follow through onto the left leg")
		if grounded and tick == 40:
			check(rear.y > right.y + 0.035, "Heel did not roll through the strike")
		if grounded and tick in range(32, 45):
			for side in ["LeftHand", "RightHand"]:
				var rotation := rig.get_bone_pose_rotation(rig.find_bone(side))
				check(rotation.angle_to(wrists.get(side, rotation)) < deg_to_rad(16), "Wrist snap during lift")
				wrists[side] = rotation
		if tick == 32:
			check(bone_position(rig, "Hips").y - load > 0.14 and edge.y - low < 0.12, "Axe failed to lag behind leg drive")
		if tick == 36:
			check(left.z - front.z > (0.70 if grounded else 0.24) and absf(left.y - front.y) < 0.005 and not lab.hit, "Late front plant")
			left = front
		if tick in range(37, 43):
			peak = maxf(peak, edge.distance_to(previous) * 60)
		if tick == 45:
			check(peak > 22 and edge.y > 2.3 and lab.hit, "Missing explosive lift or high finish")
		previous = edge
	check(lab.action == A.IDLE and is_equal_approx(lab.actor.position.z, 1.12 if grounded else 1.6), "Lost forward travel in recovery")
	await stage(1.5)
	key(KEY_F)
	advance(60)
	key(KEY_F)
	advance(69)
	check(lab.action == A.RISE and lab.hit and lab.actor.position.z >= (1.09 if grounded else 1.39), "Overstepped close target")
	key(KEY_F)
	advance(1)
	var hand := rig.find_bone("LeftHand")
	var wrist := rig.get_bone_pose_rotation(hand)
	advance(1)
	check(lab.action == A.JUMP and wrist.angle_to(rig.get_bone_pose_rotation(hand)) < deg_to_rad(10), "Late jump handoff")
	if weighted:
		await stage(1.2)
		key(KEY_F)
		advance(60)
		key(KEY_F)
		advance(42)
		var rear_toes := bone_position(rig, "RightToes")
		for tick in 50:
			advance(1)
			check(bone_position(rig, "RightToes").distance_to(rear_toes) < 0.005, "Close-range toe slide")
	lab.demonstration = false
	lab.jump_preview = false
	lab.tuning.reset()


func check_power_cut(style: int) -> void:
	var explosive := style == Lab.Swing.Light.Cut.EXPLOSIVE
	lab.tuning.profiles[0] = lab.tuning.light_times_for(style)
	lab.tuning.values.cut_style = style
	var previous_speed := 0.0
	await stage(2.5)
	click(MOUSE_BUTTON_LEFT)
	var human = lab.model.human
	var hips: Node3D = human.get_node("Hips")
	var rig: Skeleton3D = human.skeleton
	var prev := Vector3.ZERO
	var wrists := {}
	var loaded_yaw := 0.0
	var loaded_depth := 0.0
	var loaded_z := 0.0
	var butt := 0.0
	for tick in range(1, 40):
		advance(1)
		var weapon: Transform3D = human.weapon.global_transform
		var edge := weapon * Vector3(0.317, 0.91, 0)
		var depth: float = (weapon * Vector3(0, 0.91, 0)).z - lab.actor.position.z
		for side in ["Left", "Right"]:
			var index := rig.find_bone(side + "Hand")
			var palm := rig.to_global(rig.get_bone_global_pose(index) * human.grip_offset(-1.0 if side == "Left" else 1.0))
			var along := -0.455 if side == "Left" else 0.185
			if side == "Right" and explosive and lab.refined:
				along = human.spacing - 0.455
				if tick == 16:
					check(absf(human.spacing - 0.724) < 0.001, "Light lost its wider draw")
				if tick == 32:
					check(absf(human.spacing - 0.666) < 0.003, "Light slide did not settle")
			check(palm.distance_to(weapon * (Vector3.UP * along)) < 0.002, "Light lost grip")
			var wrist := rig.get_bone_pose_rotation(index)
			check(wrist.angle_to(wrists.get(side, wrist)) < deg_to_rad(15), "Light wrist snap")
			wrists[side] = wrist
		if tick == 15:
			loaded_yaw = hips.rotation.y
			loaded_depth = depth
			loaded_z = human.position.z
		if explosive and tick == 20:
			var expected := 1.13 if lab.refined else 1.075
			check(absf(depth - expected) < 0.025, "Explosive backswing depth")
			check(hips.rotation.y - loaded_yaw > deg_to_rad(17), "Pelvis should turn under a loaded chest")
			check((hips.basis * lab.model.torso.basis).get_euler().y < deg_to_rad(-77), "Chest unwound too early")
		var speed := edge.distance_to(prev) / Lab.STEP
		if explosive and tick in range(22, 30):
			check(speed > previous_speed, "Edge slowed before contact on tick %d" % tick)
		if explosive and tick == 30:
			check(speed < previous_speed, "Speed should peak at contact")
		previous_speed = speed
		if not explosive and tick == 18:
			check(depth > 0.96 and depth > loaded_depth + 0.06, "Light lost the deeper load")
			check(hips.rotation.y - loaded_yaw > deg_to_rad(10), "Hips stopped leading the blade")
		if tick == 22:
			butt = (weapon * (Vector3.DOWN * 0.455)).x
		if tick in range(26, 33):
			check(weapon.basis.x.dot((edge - prev).normalized()) > 0.94, "Light edge turned off the cut")
		if tick == 29:
			check(butt - (weapon * (Vector3.DOWN * 0.455)).x > 0.5, "Lower hand failed to pull across")
			check(loaded_z - human.position.z > 0.35, "Missing weight transfer")
		prev = edge
	check(not lab.hit and lab.outcome_tick == 39, "Missed light timing")
	for distance in [2.0, 2.4]:
		await stage(distance)
		click(MOUSE_BUTTON_LEFT)
		advance(29 if distance == 2.0 else 30)
		check(lab.hit and lab.outcome_tick == lab.frame, "Weighted reach or timing")
		if distance == 2.0:
			var impact: Vector3 = human.weapon.global_transform * Vector3(0, 0.91, 0)
			advance(lab._hold + 3)
			var carry := impact.distance_to(human.weapon.global_transform * Vector3(0, 0.91, 0))
			check(carry > 0.12 and carry < 0.26, "Expected controlled carry into recoil")


func check_reactions() -> void:
	for landed in [true, false]:
		var distance := 2.0 if landed else 2.5
		var duration := 15 if landed else 21
		var move := "Diagonal heavy" if landed else "Rising underhand"
		var expected_key := "F"
		if landed and lab.tuning.values.refined:
			move = "Light / Heavy"
			expected_key = "LMB / F"
		for input in [-1, 0, duration - 1]:
			await stage(distance)
			click(MOUSE_BUTTON_LEFT)
			advance(8)
			key(KEY_F)
			check(not lab.queued and lab.hud.key_hint.text == ("DIR + RMB / Space" if lab.refined else "AIM"), "Light queued while turning")
			advance(12)
			check(not lab.queued and lab.hud.key_hint.text == "COMMITTED", "Light queued before resolution")
			for i in 55:
				if lab._window():
					break
				check(not lab.hit, "Missed the contact tick")
				advance(1)
			check(lab._window() and lab.hit == landed, "Wrong light result at %.1f m" % distance)
			check(landed or lab.attack.phase_progress() >= Lab.Melee.Blade.FOLLOW, "Miss called early")
			check(lab.hud.cue_text.text == move and lab.hud.cue_bar.value == 1, "Wrong reaction prompt")
			check(lab._close_frame - lab.frame == duration, "Incorrect reaction length")
			advance(lab._hold)
			for i in (duration if input < 0 else input):
				check(lab._window() and lab.hud.key_hint.text == expected_key, "Reaction bar out of sync")
				var before: float = lab.attack.progress
				advance(1)
				check(lab.attack.progress > before, "Light froze during reaction")
			var tip: Vector3 = lab.model.human.weapon.global_transform * Lab.TIP
			key(KEY_F)
			if input < 0:
				check(not lab.queued and lab.hud.key_hint.text == "RECOVERING", "Expired light input accepted")
				advance(48)
				check(lab.action == A.IDLE, "Skipped recovery to guard")
			else:
				check(lab.queued, "Valid reaction rejected")
				advance(1)
				check(lab.frame == 1 and lab.action == (A.HEAVY if landed else A.DRAW), "Wrong follow-up")
				var next: Vector3 = lab.model.human.weapon.global_transform * Lab.TIP
				check(tip.distance_to(next) < 0.25, "Axe snapped on " + move)
				if not landed:
					advance(Lab.Swing.LIGHT_LOAD)
					check(lab.action == A.RISE, "Miss failed to enter underhand")


func check_reaction_limits() -> void:
	for ms in [50, 600]:
		lab.tuning.values.hit_ms = ms
		lab.tuning.values.miss_ms = ms
		lab.tuning.profiles[0][5] = 40
		for distance in [2.0, 2.5]:
			await stage(distance)
			click(MOUSE_BUTTON_LEFT)
			for i in 50:
				if lab._window():
					break
				advance(1)
			advance(lab._hold + roundi(ms * 0.06) - 1)
			check(lab.action == A.LIGHT and lab._window(), "Window truncated by short recovery")
			advance(1)
			check(not lab._window(), "Extreme window did not close")
			advance(20)
			check(lab.action == A.IDLE, "Failed to settle after reaction")
	lab.tuning.reset()


func check_guide() -> void:
	await stage(2.0)
	var hud = lab.hud
	check(hud.cue.visible and hud.key_hint.text == "LMB", "Missing opener guide")
	key(KEY_C)
	advance(1)
	check(not hud.cue.visible, "Guide did not hide")
	key(KEY_C)
	for row in [[1.1, "S + LMB"], [2.4, "F"], [2.55, "Q"], [3.0, "Q"], [3.4, "W"]]:
		await stage(row[0])
		advance(1)
		check(hud.cue.visible and hud.key_hint.text == row[1], "Wrong range suggestion")
	await stage(2.0)
	click(MOUSE_BUTTON_LEFT)
	advance(4)
	check(hud.key_hint.text == ("CANCEL" if lab.refined else "WAIT") and not lab._window(), "Premature light cue")
	advance(1)
	check(hud.key_hint.text == "F NOW" and hud.cue_bar.value == 1.0, "Opening cue")
	advance(10)
	check(hud.cue_bar.value < 0.8 and hud.cue_bar.value > 0.5, "Countdown did not drain")
	key(KEY_F)
	advance(1)
	check(hud.key_hint.text == "QUEUED", "Light follow-up confirmation")
	for i in 145:
		advance(1)
		if lab.action in [A.HEAVY, A.RISE]:
			var early: bool = lab.attack.phase_progress() < (0.20 if lab.action == A.HEAVY else 0.18)
			if not lab.queued and lab.frame > 0 and lab.frame < lab._close_frame:
				check(lab._window() == (not early), "Guide changed the input timing")
				check((hud.key_hint.text == "F NOW") == lab._window(), "Guide out of sync")
			if lab._window() and lab.action == A.HEAVY and not lab.queued:
				key(KEY_F)
	check(lab.action == A.RISE and not lab.queued, "Unexpected automatic follow-up")
	await stage(2.0)


func check_stepping_bash() -> void:
	lab.tuning.values.hitstop = 0.0
	var rig: Skeleton3D = lab.model.human.skeleton
	for distance in [0.9, 1.6, 1.85, 2.0]:
		await stage(distance)
		var connects: bool = distance < 2.0
		var pivot := bone_position(rig, "RightToes")
		var front := Vector3.ZERO
		var rear := Vector3.ZERO
		var impact := 0.0
		lab.request(A.BASH)
		for tick in range(1, Lab.SteppingBash.END + 1):
			advance(1)
			var left := bone_position(rig, "LeftFoot")
			var right := bone_position(rig, "RightFoot")
			check(right.z - left.z > 0.32 and right.x - left.x > 0.4, "Lost stagger on frame %d" % tick)
			check(is_zero_approx(lab.actor.position.y), "Unexpected hop")
			if tick <= Lab.SteppingBash.PLANT:
				check(bone_position(rig, "RightToes").distance_to(pivot) < 0.003, "Rear toes slid during drive")
			if tick == Lab.SteppingBash.PLANT:
				front = left
				check(lab.swing.bash.contact < 0, "Shove before plant")
			if tick == Lab.Bash.EXTEND:
				impact = lab.actor.position.z
				check((lab.swing.bash.contact >= 0) == connects, "Wrong shaft contact")
				if distance >= 1.6:
					check(is_equal_approx(distance - impact, 0.58), "Missing forward drive")
			if tick >= Lab.SteppingBash.PLANT and tick <= Lab.SteppingBash.REAR_LAND:
				check(left.distance_to(front) < 0.003, "Front foot slid before rear plant")
			if tick == Lab.SteppingBash.REAR_LAND:
				rear = right
			if tick > Lab.SteppingBash.REAR_LAND:
				check(right.distance_to(rear) < 0.003, "Rear foot slid during front step")
			if connects and tick == 31:
				check(right.y > left.y + 0.05, "Rear step missing")
			if connects and tick == 45:
				check(left.y > right.y + 0.05, "Lead step missing")
		check(lab.action == A.IDLE, "Bash failed to recover")
		if connects:
			check(is_equal_approx(lab.actor.position.z - impact, 0.93), "Wrong retreat distance")
			check(lab.target.position.z < -0.25, "No pushback")
			await physics_frame
			await physics_frame
			key(KEY_F)
			advance(85)
			check(lab.hit, "Bash put the target beyond heavy reach")
		else:
			check(is_equal_approx(lab.actor.position.z, impact) and lab.target.position.is_zero_approx(), "Retreat or push on miss")
	for axis in ["move_back", "move_forward", "move_left", "move_right"]:
		await stage(2.0)
		Input.action_press(axis)
		advance(19)
		Input.action_release(axis)
		Input.action_press("move_back")
		click(MOUSE_BUTTON_LEFT)
		Input.action_release("move_back")
		var started := false
		for i in 68:
			advance(1)
			if lab.action != A.BASH or lab.frame == 0:
				continue
			started = true
			var separation := bone_position(rig, "RightFoot") - bone_position(rig, "LeftFoot")
			check(lab.actor.basis.z.dot(separation) > 0.32, "Lost lead foot after " + axis)
		check(started and lab.action == A.IDLE, "Bash from movement failed to finish")
	lab.tuning.reset()


func check_chop_arms(rig: Skeleton3D) -> void:
	for side in ["Left", "Right"]:
		var hand := rig.find_bone(side + "Hand")
		var elbow := rig.get_bone_parent(hand)
		var upper := rig.get_bone_parent(elbow)
		var joint := rig.get_bone_global_pose(elbow).origin
		var forearm := rig.get_bone_global_pose(hand).origin - joint
		var arm := rig.get_bone_global_pose(upper).origin - joint
		check(arm.angle_to(forearm) > deg_to_rad(150), "Folded " + side + " elbow on overhead contact")


func check_grounded_overhead() -> void:
	lab.tuning.reset()
	lab.tuning.values.hitstop = 0.0
	for distance in [2.0, 2.5]:
		await stage(distance)
		key(KEY_F)
		advance(60)
		key(KEY_F)
		advance(69 if distance == 2.0 else 62)
		key(KEY_F)
		advance(1 if distance == 2.0 else 8)
		check(lab.action == A.FINISH and lab.frame == 0, "Underhand hit to grounded overhead")
		var human = lab.model.human
		var rig: Skeleton3D = human.skeleton
		var start: Vector3 = lab.actor.position
		var step := 0.26 if distance == 2.0 else 0.36
		var toe := Vector3.ZERO
		var front := bone_position(rig, "LeftFoot")
		var edge := Vector3(0.317, 0.91, 0)
		var entry: Vector3 = human.weapon.global_transform * edge
		for tick in range(1, 106):
			var before_hit: bool = lab.hit
			advance(1)
			if lab.hit and not before_hit:
				check_chop_arms(rig)
			if tick == 23:
				var arch: Basis = human.get_node("Hips").basis * lab.model.torso.basis
				check(arch.get_euler().x > 0.20 and arch.get_euler().x < 0.50, "Lost overhead back arch")
				for hand in ["LeftHand", "RightHand"]:
					check(bone_position(rig, hand).y > bone_position(rig, "Head").y + 0.28, "Hands below overhead load")
			var left := bone_position(rig, "LeftFoot")
			var blade: Vector3 = human.weapon.global_transform * edge
			check(is_zero_approx(lab.actor.position.y), "Grounded overhead left the ground")
			if tick == 1:
				check(blade.distance_to(entry) < 0.12, "Pop at the crest of the underhand")
			if tick == 16:
				toe = bone_position(rig, "RightToes")
			if tick > 16 and tick <= 46:
				check(bone_position(rig, "RightToes").distance_to(toe) < 0.005, "Rear pivot slid during overhead")
			if tick == 25:
				check(left.y - front.y > 0.05 and left.z < front.z - 0.09 and human.spacing < 0.17, "Step and grip during load")
			if tick == 32:
				check(absf(front.z - left.z - step) < 0.005 and absf(left.y - front.y) < 0.005 and not lab.hit, "Plant before impact")
				front = left
			if tick > 32:
				check(front.distance_to(left) < 0.005, "Lead foot drifted after landing")
			if tick == 41:
				check(lab.hit, "Grounded overhead failed to connect")
			if tick == 46:
				var chest: Basis = human.get_node("Hips").basis * lab.model.torso.basis
				check(chest.get_euler().x < -1.0 and blade.y > 0 and blade.y < 0.15, "Overhead follow-through")
		check(lab.action == A.IDLE and is_equal_approx(start.z - lab.actor.position.z, step), "Lost overhead advance on recovery")
	lab.tuning.reset()


func check_weapon_side_parry() -> void:
	lab.drill = Lab.Target.SPAR
	await stage(2.0)
	lab._threat = 1
	lab._spar = 61
	var human = lab.model.human
	var rig: Skeleton3D = human.skeleton
	var hips: Node3D = human.get_node("Hips")
	var right := bone_position(rig, "RightFoot")
	var start := bone_position(rig, "LeftToes")
	var low := bone_position(rig, "Hips").y
	var plant := Vector3.ZERO
	var intercept := Vector3.ZERO
	Input.action_press("move_left")
	click(MOUSE_BUTTON_RIGHT)
	Input.action_release("move_left")
	for tick in range(1, 61):
		advance(1)
		var left := bone_position(rig, "LeftToes")
		var weapon: Transform3D = human.weapon.global_transform
		var tip := weapon * Lab.TIP
		var chest: Basis = hips.basis * lab.model.torso.basis
		var centre := weapon * (Vector3.UP * Lab.Guard.CENTRE)
		check(tip.y > 0.05, "Low parry struck the floor")
		check(right.distance_to(bone_position(rig, "RightFoot")) < 0.005, "Rear foot slipped")
		if tick == 10:
			plant = left
			check(start.x - left.x > 0.15 and absf(left.y - start.y) < 0.005, "Missing left plant")
			var load := bone_position(rig, "Hips").y
			check(low - load > 0.12, "Missing leg compression")
			low = load
		if tick in range(11, 33):
			check(plant.distance_to(left) < 0.005, "Left pivot slid")
		if tick == 14:
			check(hips.rotation.y < chest.get_euler().y - 0.12, "Hips must lead the right sweep")
		if tick == 17:
			intercept = centre
			check(lab.can_kick() and tip.y < 0.25 and weapon.basis.y.z > 0.38, "Right parry butt angle")
			check(bone_position(rig, "Hips").y - low > 0.07, "Missing push out of the left knee")
		if tick == 25:
			check(centre.x - intercept.x > 0.16 and chest.get_euler().y < -1.0, "Passive right parry")
			check(weapon.basis.y.y < -0.6 and weapon.basis.y.z > 0.55, "Butt failed to press forward")
	check(lab.action == A.IDLE and start.distance_to(bone_position(rig, "LeftToes")) < 0.005, "Failed to settle after parry")
	lab.drill = Lab.Target.STILL


func check_moveset() -> void:
	lab.tuning.reset()
	lab.tuning.values.hitstop = 0.0
	# Even an older preset with the leap selected cannot bind it in playtest.
	lab.tuning.values.finisher = Lab.Tuning.Finisher.JUMP
	await stage(2.0)
	key(KEY_Q)
	check(lab.action == A.DRAW, "Q alone must start underhand")
	advance(61)
	check(lab.action == A.RISE and lab.hit and lab.swing.two_step, "Direct underhand must use the long step")
	Input.action_press("move_forward")
	click(MOUSE_BUTTON_LEFT)
	Input.action_release("move_forward")
	advance(5)
	check(lab.action == A.FINISH and lab.swing.grounded != null, "Grounded chain from W + left-click")
	await stage(2.0)
	Input.action_press("move_forward")
	click(MOUSE_BUTTON_LEFT)
	Input.action_release("move_forward")
	advance(40)
	check(lab.action == A.OVERHEAD and lab.swing.grounded != null and lab.hit, "Grounded overhead from guard")
	check(is_equal_approx(lab.actor.position.z, 1.64) and is_zero_approx(lab.actor.position.y), "Missing grounded step")
	await stage(2.0)
	key(KEY_F)
	advance(62)
	key(KEY_Q)
	advance(18)
	check(lab.action == A.RISE, "Q should chain heavy into underhand")
	await stage(2.0)
	key(KEY_E)
	check(lab.action == A.IDLE, "Kick was available from idle")
	lab.drill = Lab.Target.SPAR
	for i in 4:
		await stage(2.0)
		lab.actor.position = Vector3.RIGHT * 2.0
		lab._threat = i
		lab._spar = 61
		var axis: String = ["move_right", "move_left", "move_forward", "move_back"][i]
		Input.action_press(axis)
		click(MOUSE_BUTTON_RIGHT)
		if i % 2 == 0:
			Input.action_release(axis)
		advance(16)
		if i >= 2:
			# Click one tick early and keep the button down through contact.
			click(MOUSE_BUTTON_RIGHT, false)
			click(MOUSE_BUTTON_RIGHT)
		check(not lab.queued and lab.buffered == A.IDLE, "Early right-click was buffered")
		advance(1)
		check(lab.can_kick() and lab.hud.key_hint.text == ("RMB / LMB / F" if lab.refined else "RMB"), "Missing kick reaction window")
		click(MOUSE_BUTTON_RIGHT, false)
		key(KEY_E)
		check(not lab.queued, "Hold, release or E triggered a kick")
		check(lab._axis().is_zero_approx() == (i % 2 == 0), "Unexpected movement state")
		click(MOUSE_BUTTON_RIGHT)
		click(MOUSE_BUTTON_RIGHT, false)
		Input.action_release(axis)
		check(lab.queued and lab.follow == A.IDLE, "Fresh right-click did not queue the kick")
		advance(30)
		check(lab.action == A.KICK and lab.hit, "Parry kick missed in rotated stance")
		if i == 1:
			var support := bone_position(lab.model.human.skeleton, "RightFoot")
			for tick in 12:
				advance(1)
				check(support.distance_to(bone_position(lab.model.human.skeleton, "RightFoot")) < 0.005, "Kick support slid")
			advance(26)
		else:
			advance(38)
		check(lab.action == A.IDLE and lab.target.position.x < -0.8, "Missing kick pushback or recovery")
	await stage(2.0)
	lab._spar = 61
	lab.request(A.PARRY, Vector2.RIGHT)
	advance(17 + Lab.KICK_WINDOW)
	click(MOUSE_BUTTON_RIGHT)
	check(not lab.queued, "Late kick accepted")
	await stage(2.0)
	lab._spar = 68
	Input.action_press("move_left")
	key(KEY_SPACE)
	Input.action_release("move_left")
	advance(10)
	check(lab._result == "Dodged" and lab.dodge.evading, "Missing dodge evasion")
	advance(14)
	check(lab.action == A.IDLE and lab.actor.position.x < -1.6, "Dodge travel and recovery")
	lab.drill = Lab.Target.STILL
	lab.tuning.reset()


func check_recovery() -> void:
	lab.tuning.values.hitstop = 0
	for move in [A.OVERHEAD, A.KICK, A.LIGHT, A.HEAVY, A.DRAW, A.BASH]:
		lab.drill = Lab.Target.SPAR if move == A.KICK else Lab.Target.STILL
		await stage(1.6 if move == A.BASH else 2.0)
		if move == A.KICK:
			lab._spar = 61
			lab._threat = 1
			lab.request(A.PARRY, Vector2.LEFT)
			advance(17)
			click(MOUSE_BUTTON_RIGHT)
		else:
			lab.request(move)
		for tick in 180:
			var span: Vector2i = lab.recovery_span()
			if span.y - lab.frame == 16:
				break
			advance(1)
		var recovery: int = lab.action
		check(recovery in Lab.MOVE_KEYS, "No late recovery for %d" % move)
		var lead: int = lab.recovery_leads(lab.recovery_span()).y
		var start: float = lab.actor.position.x
		Input.action_press("move_right")
		for left in range(16, 0, -1):
			check(lab.action == recovery, "Buffer interrupted %d" % move)
			if left >= lead:
				check(is_equal_approx(start, lab.actor.position.x), "Moved before release %d" % move)
			if left == 12:
				click(MOUSE_BUTTON_LEFT)
				check(not lab.can_buffer() and lab.buffered == A.IDLE, "Early press leaked into buffer")
			if left == 11:
				check(lab.can_buffer() and lab.hud.key_hint.text == "BUFFER", "Buffer cue")
				click(MOUSE_BUTTON_LEFT)
				check(lab.buffered == A.LIGHT and lab.hud.key_hint.text == "NEXT", "Missing buffered move")
			if left == 4:
				key(KEY_F)
			advance(1)
		Input.action_release("move_right")
		check(lab.actor.position.x > start + 0.1, "No early strafe for %d" % move)
		check(lab.action == A.HEAVY and lab.frame == 0 and lab.buffered == A.IDLE, "Last press did not fire at ready")
		advance(1)
		check(lab.frame == 1 and not lab.queued, "Buffer fired twice")
	lab.drill = Lab.Target.STILL
	await stage(2.0)
	lab.tuning.values.buffer_ms = 0
	lab.tuning.values.move_overhead = 0
	lab.request(A.OVERHEAD)
	# Keep the original grip during the movement-lock test. The opposite
	# direction now selects a different recovery with its own duration.
	Input.action_press("move_right")
	advance(104)
	key(KEY_F)
	check(lab.buffered == A.IDLE and is_zero_approx(lab.actor.position.x), "Zero settings did not restore lock")
	Input.action_release("move_right")
	advance(1)
	check(lab.action == A.IDLE, "Overhead duration changed")
	lab.tuning.reset()
	lab.request(A.OVERHEAD)
	advance(101)
	Input.action_press("move_left")
	click(MOUSE_BUTTON_RIGHT)
	Input.action_release("move_left")
	advance(5)
	check(lab.action == A.PARRY and lab.guard.direction == Vector2.LEFT, "Lost buffered defense direction")
	await stage(2.0)
	lab.request(A.OVERHEAD)
	advance(101)
	key(KEY_Q)
	check(lab.buffered == A.DRAW, "Underhand buffer")
	lab.reset()
	advance(10)
	check(lab.action == A.IDLE and lab.buffered == A.IDLE, "Reset kept buffered attack")


func strike(light: bool) -> void:
	if light:
		click(MOUSE_BUTTON_LEFT)
	else:
		key(KEY_F)


func side_attack(side: String, light: bool) -> void:
	Input.action_press(side)
	strike(light)
	Input.action_release(side)


func check_directional_openers() -> void:
	var rig: Skeleton3D = lab.model.human.skeleton
	for light in [true, false]:
		for start in [Lab.Tuning.Grip.RIGHT, Lab.Tuning.Grip.LEFT]:
			lab.tuning.values.grip = start
			await stage(2.0)
			var left: bool = start == Lab.Tuning.Grip.RIGHT
			var key_from := "move_right" if left else "move_left"
			var key_to := "move_left" if left else "move_right"
			var dest := Lab.Tuning.Grip.LEFT if left else Lab.Tuning.Grip.RIGHT
			side_attack(key_from, light)
			check(lab.swing.transfer == null and lab._delay == 0, "Same-side opener changed grip")
			lab.reset()
			Input.action_press(key_to)
			advance(16)
			check(lab.grip == start and lab.action == A.IDLE, "Strafing alone switched hands")
			var head := bone_position(rig, "Head")
			var rear := bone_position(rig, "RightFoot")
			strike(light)
			Input.action_release(key_to)
			check(head.distance_to(bone_position(rig, "Head")) < 0.04, "Head snapped on grip change")
			check(rear.distance_to(bone_position(rig, "LeftFoot")) < 0.04, "Passing foot snapped")
			Input.action_press(key_from)
			advance(5)
			Input.action_release(key_from)
			check(lab.strike_side() == dest and lab.grip == start, "Attack direction was overwritten")
			check(lab._delay == (8 if light else 18), "Incorrect transfer timing")
			if lab.refined:
				check(lab.hud.key_hint.text == "DIR + SPACE" and lab.hud.state_label.text == "Dodge only", "Switch dodge cue")
			else:
				check(lab.hud.key_hint.text == "SWITCHING" and lab.hud.state_label.text == "Can turn", "Switch cue")
			check(lab.hud.move_label.text == Lab.SIDES[dest] + (" light" if light else " heavy"), "Requested side")
			advance(26 if light else 65)
			check(lab.grip == dest and lab.swing.transfer == null, "Wrong grip after handoff")
			check(lab.hud.state_label.text == "Committed" and lab.hud.grip_label.text == Lab.SIDES[dest], "Commit cue")
			advance(110)
			check(lab.action == A.IDLE and lab.grip == dest, "New grip lost during recovery")
			strike(light)
			check(lab.strike_side() == dest and not lab.swing.transfer, "Neutral attack reset stance")
			key(KEY_R)
			check(lab.grip == start and lab.tuning.values.grip == start, "Reset lost starting grip")
			for vertical in ["move_forward", "move_back"]:
				Input.action_press(vertical)
				side_attack(key_to, light)
				Input.action_release(vertical)
				if light:
					check(not lab.swing.transfer and lab.action == (A.OVERHEAD if vertical == "move_forward" else A.BASH),
							"W/S lost priority for left-click")
				else:
					check(lab.action == A.HEAVY and lab.strike_side() == dest, "F lost its chosen side")
				lab.reset()
	lab.tuning.reset()
	await stage(2.0)
	lab.request(A.OVERHEAD)
	advance(101)
	side_attack("move_left", false)
	check(lab.buffered_label() == "Left heavy" and lab.hud.move_title.text == "NEXT", "Lost buffered side")
	Input.action_press("move_right")
	advance(6)
	Input.action_release("move_right")
	check(lab.action == A.HEAVY and lab.strike_side() == Lab.Tuning.Grip.LEFT and lab.swing.transfer != null,
			"Buffer resampled held direction")
	key(KEY_R)
	check(lab.grip_space.basis == Basis.IDENTITY and lab.swing.transfer == null, "Reset during transfer")
	await stage(0.94)
	side_attack("move_left", false)
	advance(36)
	check(lab.actor.position.distance_to(lab.target.position) >= 0.859, "Transfer stepped inside target")


func check_directional_combos() -> void:
	for distance in [2.0, 3.5]:
		await stage(distance)
		side_attack("move_left", true)
		for tick in 60:
			if lab._window():
				break
			advance(1)
		check(lab._window() and lab.hit == (distance == 2.0), "Transferred light contact")
		side_attack("move_right", false)
		advance(lab._hold + 1)
		check(lab.action == (A.HEAVY if distance == 2.0 else A.DRAW), "Wrong follow-up after switched light")
		check(not lab.swing.transfer and lab.grip == Lab.Tuning.Grip.LEFT, "Light chain switched hands")
	await stage(2.0)
	side_attack("move_left", false)
	var sequence := []
	for tick in 350:
		if lab.action not in sequence:
			sequence.append(lab.action)
		if lab._window() and not lab.queued:
			side_attack("move_right", false)
		advance(1)
	check(sequence == [A.HEAVY, A.RISE, A.FINISH, A.IDLE] and lab.grip == Lab.Tuning.Grip.LEFT,
			"Direction interrupted the transferred heavy combo")
	lab.tuning.reset()
	lab.reset()


func run() -> void:
	change_scene_to_file("res://tools/combat_lab/play_stage.tscn")
	await scene_changed
	lab = current_scene
	lab.set_physics_process(false)
	await check_directional_openers()
	await check_directional_combos()
	await check_recovery()
	await check_weapon_side_parry()
	await check_moveset()
	await check_grounded_overhead()
	await check_stepping_bash()
	await check_diagonals()
	await check_heavy_extension()
	await check_stepped_underhand(Lab.Tuning.Rise.TWO_STEP)
	await check_stepped_underhand(Lab.Tuning.Rise.GROUNDED)
	await check_stepped_underhand(Lab.Tuning.Rise.WEIGHTED)
	await check_power_cut(Lab.Swing.Light.Cut.WEIGHTED)
	await check_power_cut(Lab.Swing.Light.Cut.EXPLOSIVE)
	await check_reactions()
	await check_reaction_limits()
	lab.tuning.values.early = 1.0
	await check_guide()
	lab.tuning.values.early = 0.0
	var start: Vector3 = lab.model.human.weapon.global_transform * Lab.TIP
	Input.action_press("move_right")
	advance(1)
	var moving: Vector3 = lab.model.human.weapon.global_transform * Lab.TIP
	check(start.distance_to(moving) < 0.15, "Axe snapped on entering walk")
	advance(14)
	check(lab.actor.position.x > 0.4, "Strafe failed")
	key(KEY_Q)
	check(lab.action == A.DRAW, "Q while strafing")
	Input.action_release("move_right")
	advance(160)
	check(lab.action == A.IDLE, "Direct underhand failed to recover")
	for axis in ["move_left", "move_right", "move_forward", "move_back"]:
		Input.action_press(axis)
		lab.reset()
		click(MOUSE_BUTTON_LEFT)
		var expected := A.LIGHT
		if axis == "move_forward":
			expected = A.OVERHEAD
		if axis == "move_back":
			expected = A.BASH
		check(lab.action == expected, "LMB with " + axis)
		lab.reset()
		key(KEY_F)
		check(lab.action == A.HEAVY, "F with " + axis)
		lab.reset()
		key(KEY_SPACE)
		check(lab.action == A.DODGE, "Dodge with " + axis)
		advance(Lab.DODGE_TICKS)
		check(lab.action == A.IDLE and lab.actor.position.distance_to(lab.target.position) >= 0.859, "Dodge recovery")
		lab.reset()
		key(KEY_E)
		check(lab.action == A.IDLE, "E must not start a parry or kick from idle")
		click(MOUSE_BUTTON_RIGHT)
		check(lab.action == A.PARRY, "Parry with " + axis)
		Input.action_release(axis)
		advance(61)
		check(lab.action == A.IDLE, "Parry recovery")
	key(KEY_SPACE)
	check(lab.action == A.IDLE, "Space alone")
	click(MOUSE_BUTTON_RIGHT)
	check(lab.action == A.IDLE, "Right-click alone must not attack or select a parry direction")
	for row in [
		[A.LIGHT, 2.0, [A.HEAVY, A.RISE, A.FINISH]],
		[A.LIGHT, 2.5, [A.DRAW, A.RISE, A.FINISH]],
		[A.HEAVY, 2.0, [A.RISE, A.FINISH]],
		[A.HEAVY, 2.6, [A.RISE, A.FINISH]],
		[A.HEAVY, 3.2, [A.RISE, A.FINISH]],
		[A.HEAVY, 3.4, [A.RISE]],
		[A.DRAW, 2.0, [A.RISE, A.FINISH]],
		[A.DRAW, 3.2, [A.RISE, A.FINISH]],
		[A.DRAW, 3.4, [A.RISE]],
	]:
		await stage(row[1])
		lab.request(row[0])
		var sequence := []
		var previous: int = lab.action
		for i in 330:
			if lab._window() and not lab.queued:
				key(KEY_F)
				key(KEY_F)
			advance(1)
			if lab.action == A.IDLE:
				break
			if previous != lab.action:
				sequence.append(lab.action)
				previous = lab.action
		check(lab.action == A.IDLE and sequence == row[2], "Wrong chain %s for %s" % [sequence, row])
	for distance in [2.0, 2.6]:
		await stage(distance)
		key(KEY_F)
		key(KEY_F)
		check(not lab.queued, "Input before window was buffered")
		advance(85)
		check(lab.action == A.RETURN and lab.hit == (distance == 2.0), "Unqueued heavy recovery")
		advance(40)
		check((lab.action == A.IDLE) == (distance == 2.0), "Miss recovery time")
	await stage(2.0)
	click(MOUSE_BUTTON_LEFT)
	advance(70)
	check(lab.action == A.IDLE and lab.hit, "Light failed to stop after one hit")
	lab.request(A.OVERHEAD)
	advance(114)
	check(lab.action == A.IDLE and lab.hit, "Overhead did not land and recover")
	await stage(1.15)
	lab.actor.position = Vector3.RIGHT * 1.15
	lab.request(A.BASH)
	advance(54)
	check(lab.actor.position.x > 1.5 and lab.target.position.x < -0.5, "Bash along rotated facing")
	await stage(2.0)
	key(KEY_T)
	advance(45)
	check(lab.actor.position.distance_to(lab.target.position) > 2.4, "Target did not retreat")
	key(KEY_T)
	for i in 4:
		for tick in 180:
			if lab._spar == 61:
				break
			advance(1)
		lab.request(A.PARRY, Lab.DIRECTIONS[i])
		advance(17)
		check(lab._stagger == 30 and lab.guard.recoil == 0, "Parry direction %d" % i)
		advance(84)
	advance(61)
	lab.request(A.PARRY, Vector2.LEFT)
	advance(17)
	check(lab._stagger == 0 and lab.guard.recoil == -1, "Wrong parry direction succeeded")
	key(KEY_TAB)
	check(not lab.locked, "Free camera")
	key(KEY_ESCAPE)
	var frozen: int = lab.frame
	advance(2)
	check(lab.frame == frozen, "Escape did not pause")
	click(MOUSE_BUTTON_LEFT)
	check(not lab._paused, "Mouse capture failed")
	key(KEY_F2)
	await scene_changed
	check(current_scene.has_method("_swing_heavy"), "Could not return to animation lab")
	current_scene.hud.open_playtest()
	await scene_changed
	check(current_scene is Lab, "Could not return to playtest")
	if not failures:
		print("PASS: right arm follow-through, staggered bash drive, two-step retreat, both heavy diagonals, underhand weight transfer and follow-through, planted feet, weighted and explosive cuts, grip, impact, late hit and miss windows, handoffs, early queue, timing guide, range cues, playtest movement, bindings, parry cues, recovery, contact, manual chains, camera and lab navigation")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit(1 if failures else 0)
