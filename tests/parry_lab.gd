extends SceneTree

var failed := false


func _initialize() -> void:
	run.call_deferred()
	create_timer(30).timeout.connect(func(): quit(1))


func check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		push_error(label)


func key(lab, code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	lab._unhandled_input(event)


func joint(rig: Skeleton3D, bone: String) -> Vector3:
	return rig.to_global(rig.get_bone_global_pose(rig.find_bone(bone)).origin)


func check_clearance(lab, rig: Skeleton3D, sword: bool) -> void:
	var blade: Transform3D = lab.attacker.human.weapon.global_transform
	var a := blade * (Vector3.UP * 0.18 if sword else Vector3(-0.317, 0.91, 0))
	var b := blade * (Vector3.UP * 1.57 if sword else Vector3(0.317, 0.91, 0))
	check(minf(a.y, b.y) > 0.05, "Incoming blade hit the floor")
	var knee := joint(rig, "LeftShin")
	for bone in ["LeftThigh", "LeftFoot"]:
		var pair := Geometry3D.get_closest_points_between_segments(knee, joint(rig, bone), a, b)
		check(pair[0].distance_to(pair[1]) > 0.15, "Incoming blade crossed the lead leg")


func trial(lab, sword: bool) -> void:
	key(lab, KEY_2 if sword else KEY_1)
	check(lab.sword == sword and lab.contact < 0 and lab.tick == 0, "Switch drill")
	var angle: float = lab.guard.angle
	check(absf(rad_to_deg(angle) - (7.0 if sword else 51.0)) < 3.0, "Wrong plane")
	var human = lab.defender.human
	var rig: Skeleton3D = human.skeleton
	var left := joint(rig, "LeftFoot")
	var right := joint(rig, "RightFoot")
	var enemy: Skeleton3D = lab.attacker.human.skeleton
	var enemy_hips := Vector3.ZERO
	var enemy_support := Vector3.ZERO
	var wrists := {}
	var arrival := Vector3.ZERO
	var plant := Vector3.ZERO
	var loaded := 0.0
	var turn := 0.0
	var intercept := Vector3.ZERO
	var edge := Vector3(0, 1.10, 0) if sword else Vector3(0.317, 0.91, 0)
	for frame in range(1, lab.TOTAL + 1):
		lab.advance()
		var elapsed: int = frame - lab.ARRIVAL
		var expected := 0
		if lab.guard.simple and elapsed >= 0:
			expected = maxi(0, 30 - elapsed)
			if elapsed == 0:
				enemy_hips = joint(enemy, "Hips")
				enemy_support = joint(enemy, "RightFoot")
			if elapsed == 17:
				var retreat := enemy_hips - joint(enemy, "Hips")
				check(retreat.z > 0.10 and retreat.y > 0.03, "Missing stagger weight transfer")
			if expected > 0:
				check(joint(enemy, "RightFoot").distance_to(enemy_support) < 0.003, "Rear foot slipped during stagger")
		check(lab.stagger_remaining() == expected, "Unexpected stagger duration or style")
		var haft: Transform3D = human.weapon.global_transform
		check(is_equal_approx(lab.guard.angle, angle), "Tracked after committing")
		check(joint(rig, "LeftFoot").distance_to(left) < 0.003, "Support foot slid")
		for side in ["Left", "Right"]:
			var hand := rig.find_bone(side + "Hand")
			var position := rig.get_bone_global_pose(hand)
			var palm := rig.to_global(position * human.grip_offset(-1.0 if side == "Left" else 1.0))
			var grip := haft * (Vector3.UP * (-0.455 if side == "Left" else 0.185))
			check(palm.distance_to(grip) < 0.002, "Grip separated")
			var rotation := rig.get_bone_pose_rotation(hand)
			check(rotation.angle_to(wrists.get(side, rotation)) < deg_to_rad(16), "Wrist snap")
			wrists[side] = rotation
		var point: Vector3 = lab.attacker.human.weapon.global_transform * edge
		if lab.guard.sweeping:
			var torso := rig.get_bone_global_pose(rig.find_bone("Torso")).basis.get_euler().y
			var knee := rig.get_bone_pose_rotation(rig.find_bone("RightShin")).get_angle()
			var toes := joint(rig, "RightToes")
			var centre: Vector3 = haft * (Vector3.UP * lab.Guard.CENTRE)
			if frame == lab.ARRIVAL - 4:
				plant = toes
				loaded = knee
				check(loaded > deg_to_rad(80), "Missing right leg compression")
			if frame >= lab.ARRIVAL - 4 and frame <= lab.ARRIVAL + 17:
				check(toes.distance_to(plant) < 0.003, "Rear pivot slid")
				check(knee > deg_to_rad(15), "Right knee locked")
			if frame == lab.ARRIVAL:
				turn = torso
				intercept = centre
				check(lab._stop == 1, "Sweep stalled on contact")
			if frame > lab.ARRIVAL and frame <= lab.ARRIVAL + (8 if lab.guard.downward else 5):
				var blade: Transform3D = lab.attacker.human.weapon.global_transform
				var a := blade * (Vector3.UP * 0.18 if sword else Vector3(-0.317, 0.91, 0))
				var b := blade * (Vector3.UP * 1.57 if sword else Vector3(0.317, 0.91, 0))
				var pair := Geometry3D.get_closest_points_between_segments(
						centre - haft.basis.y * 0.24, centre + haft.basis.y * 0.24, a, b)
				check(pair[0].distance_to(pair[1]) <= 0.055, "Blade bounced off the shaft")
			if frame == lab.ARRIVAL + 9:
				check(loaded - knee > deg_to_rad(35), "Leg failed to drive the sweep")
				if lab.guard.simple:
					check(torso - turn > deg_to_rad(20) and torso - turn < deg_to_rad(40), "Expected a shorter turn")
					check(centre.x > intercept.x - 0.26, "Simple sweep carried too far")
				else:
					check(torso - turn > deg_to_rad(40), "Stopped turning before contact")
				check(centre.x < intercept.x - 0.19, "No counter-sweep")
				if lab.guard.downward:
					check(centre.y < intercept.y - 0.15, "Shaft did not press down")
				else:
					check(centre.y < 1.15 if sword else centre.y > 1.49, "Incorrect finish height")
			if lab.guard.downward and frame >= lab.ARRIVAL and frame <= lab.ARRIVAL + 21:
				check_clearance(lab, rig, sword)
				if frame == lab.ARRIVAL + 21:
					check(haft.basis.y.y < -0.15, "Shaft did not roll down")
					check(point.x < left.x - 0.28 and point.y < 0.60, "Finish outside the lead leg")
		if frame == lab.ARRIVAL:
			check(lab.contact == frame and lab.separation <= 0.054, "Expected shaft contact")
			check(lab.marker.visible and absf((haft.affine_inverse() * lab.marker.position).y
					- lab.Guard.CENTRE) < 0.25, "Impact outside the grip")
			check(joint(rig, "RightFoot").x - right.x > 0.15, "Missing step to the right")
			check(absf(atan2(haft.basis.y.x, haft.basis.y.y) - angle) < 0.01, "Incorrect shaft angle")
			arrival = point
		if frame == lab.ARRIVAL + (17 if lab.guard.downward else 9):
			check(point.x < arrival.x - 0.35, "Incoming weapon did not deflect")
	check(joint(rig, "RightFoot").distance_to(right) < 0.003, "Incomplete recovery")
	key(lab, KEY_M)
	for press in [-1] + range(47, 61):
		lab.restart()
		while lab.tick < lab.ARRIVAL + 6:
			if lab.tick == press:
				key(lab, KEY_F)
			lab.advance()
		check((lab.contact >= 0) == (press >= 48 and press <= 59), "Manual window %d" % press)
		if lab.guard.simple:
			check((lab.stagger_remaining() > 0) == (lab.contact >= 0), "Manual stagger needs contact")
	key(lab, KEY_M)
	lab.attacker.position.x = -3.0
	for i in 80:
		lab.advance()
	check(lab.contact < 0 and lab.stagger_remaining() == 0, "Timing alone awarded a parry or stagger")
	lab.attacker.position.x = 0


# Sample the existing heavy diagonal on the defender at the actual
# landing spot. The lab preview itself stops in guard.
func heavy_reaches(lab) -> bool:
	var enemy: Skeleton3D = lab.attacker.human.skeleton
	var base := joint(enemy, "Hips")
	var top := joint(enemy, "Head")
	var reached := false
	lab.defender.overhead = lab.attacker.overhead
	for f in range(42, 51):
		lab.defender.animate_motion(0, 0.0, false, false, f * 0.01, false, lab.Blade.Move.OVERHEAD)
		var axe: Transform3D = lab.defender.human.weapon.global_transform
		var pair := Geometry3D.get_closest_points_between_segments(base, top,
				axe * Vector3(-0.317, 0.91, 0), axe * Vector3(0.317, 0.91, 0))
		if pair[0].distance_to(pair[1]) < 0.26:
			reached = true
	lab.defender.overhead = lab.guard
	return reached


func kick_trial(lab, sword: bool) -> void:
	key(lab, KEY_2 if sword else KEY_1)
	var kick = lab.guard.kick
	var rig: Skeleton3D = lab.defender.human.skeleton
	var start: float = lab.attacker.position.z
	var support := Vector3.ZERO
	var wrists := {}
	for i in lab.duration():
		lab.advance()
		if kick.impact < 0:
			check(is_equal_approx(lab.attacker.position.z, start), "Push before boot contact")
		if kick.frame == 12:
			support = joint(rig, "RightFoot")
		if kick.frame >= 12 and kick.frame <= 40:
			check(joint(rig, "RightFoot").distance_to(support) < 0.004, "Kick support slid")
		if kick.frame == 24:
			check(joint(rig, "LeftFoot").y > 0.92, "Missing front kick extension")
			var weapon: Transform3D = lab.defender.human.weapon.global_transform
			var mid: Vector3 = weapon * (Vector3.UP * lab.Guard.CENTRE)
			check(mid.x > 0.32 and mid.y > 1.10, "Axe did not draw back to the right")
		if kick.frame >= 0:
			for side in ["Left", "Right"]:
				var hand := rig.find_bone(side + "Hand")
				var rot := rig.get_bone_pose_rotation(hand)
				check(rot.angle_to(wrists.get(side, rot)) < deg_to_rad(16), "Wrist snap during kick")
				wrists[side] = rot
	check(lab.contact == lab.ARRIVAL and kick.impact > lab.contact and kick.impact < lab.contact + 30,
			"Automatic kick should land during stagger")
	check(is_equal_approx(start - lab.attacker.position.z, 0.88), "Unexpected kick pushback")
	check(heavy_reaches(lab), "Heavy blade cannot reach after kick")
	key(lab, KEY_M)
	for press in [-1, 47, 54, 60]:
		lab.restart()
		check(kick.impact < 0 and lab.defender.position.z == 0.0, "Kick leaked into replay")
		for i in 124:
			if lab.tick == press:
				key(lab, KEY_F)
			if lab.tick == 63:
				key(lab, KEY_Q)
			lab.advance()
		check((kick.impact >= 0) == (press == 54), "Queued kick requires a parry")
	lab.restart()
	for i in 120:
		if lab.tick == lab.START:
			key(lab, KEY_F)
		lab.advance()
	check(lab.contact >= 0 and kick.frame == -1, "Manual kick should be optional")
	# A late follow-up can be pressed on confirmation. Moving the
	# attacker clear after the parry should make the kick miss.
	for sidestep in [false, true]:
		lab.restart()
		for i in 130:
			if lab.tick == lab.START:
				key(lab, KEY_F)
			if lab.tick == lab.ARRIVAL + 12:
				key(lab, KEY_Q)
			if sidestep and kick.frame == 12:
				lab.attacker.position.x = 1.5
			lab.advance()
		check(kick.frame > 25 and (kick.impact < 0) == sidestep, "Kick needs actual boot contact")
		if sidestep:
			check(is_equal_approx(lab.attacker.position.z, start), "Missed kick pushed enemy")
		lab.attacker.position.x = 0.0
	key(lab, KEY_M)


func run() -> void:
	change_scene_to_file("res://tools/combat_lab/preview_stage.tscn")
	await scene_changed
	key(current_scene, KEY_Y)
	await scene_changed
	var lab = current_scene
	lab.set_physics_process(false)
	check(lab.automatic, "Expected demo")
	key(lab, KEY_RIGHT)
	check(not lab.playing and lab.tick == 1, "Single step")
	check(lab.guard.style == lab.Guard.Style.KICK, "Default to front kick")
	for sword in [false, true]:
		kick_trial(lab, sword)
	key(lab, KEY_C)
	for style in [lab.Guard.Style.SIMPLE, lab.Guard.Style.DOWN, lab.Guard.Style.SWEEP, lab.Guard.Style.ORIGINAL]:
		check(lab.guard.style == style, "Cycle through the previous parries")
		for sword in [false, true]:
			trial(lab, sword)
		key(lab, KEY_C)
	key(lab, KEY_M)
	for i in lab.START:
		lab.advance()
	var direction := InputEventKey.new()
	direction.keycode = KEY_D
	direction.pressed = true
	Input.parse_input_event(direction)
	await process_frame
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.position = Vector2(640, 350)
	click.pressed = true
	Input.parse_input_event(click)
	await process_frame
	check(lab.input_tick == lab.START, "D + RMB input")
	click.pressed = false
	direction.pressed = false
	Input.parse_input_event(click)
	Input.parse_input_event(direction)
	await process_frame
	key(lab, KEY_Y)
	await scene_changed
	check(current_scene.name == "CombatLab", "Return to attack lab")
	if not failed:
		print("PASS: queued front kick, pushback, heavy range, short sweep, 0.5 s stagger on contact, downward guide, lead leg clearance, active counter-sweep, toe pivot, original parry, parry angles, grip, step, swept contact, deflection, manual timing, misses and lab navigation")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit(1 if failed else 0)
