extends SceneTree

const Melee := preload("res://player/melee.gd")
const Style := preload("res://tools/combat_lab/loaded_swing.gd").Style
const Timing := Melee.Timing
const G := Melee.Gear.ITEMS
const Move := Melee.Blade.Move
var failed := false
var saves := DirAccess.create_temp("combat_lab")


func _initialize() -> void:
	run.call_deferred()
	# Full previews now take about 53 simulated seconds at 60 Hz.
	create_timer(60).timeout.connect(func(): quit(1))


func check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failed = true


func check_profile(values: Array) -> void:
	var profile := Timing.new(values)
	var elapsed := 0.0
	for i in values.size():
		var progress := elapsed / profile.total_ms
		check(is_equal_approx(profile.pose_at(progress), Timing.POSES[i]), "Timing marker %d" % i)
		elapsed += values[i]
	var previous := 0.0
	for ms in profile.total_ms + 1:
		var pose := profile.pose_at(float(ms) / profile.total_ms)
		check(pose >= previous and pose <= 1.0, "Invalid pose curve")
		previous = pose
	check(previous == 1.0, "Incomplete recovery")


func bone_position(rig: Skeleton3D, bone: String) -> Vector3:
	return rig.to_global(rig.get_bone_global_pose(rig.find_bone(bone)).origin)


func check_follow_through(lab, plant: Dictionary, point: Vector3) -> void:
	var human = lab.model.human
	var rig: Skeleton3D = human.skeleton
	var left := bone_position(rig, "LeftFoot")
	var toes := bone_position(rig, "RightToes")
	var heel := bone_position(rig, "RightFoot")
	var hips := bone_position(rig, "Hips")
	if lab.tick == 60:
		plant.left = left
		plant.toes = toes
		plant.heel = heel
		plant.hips = hips
	check(left.distance_to(plant.left) < 0.003, "Lead foot slipped during chop")
	check(toes.distance_to(plant.toes) < 0.003, "Rear toes slipped during heel lift")
	var weapon: Transform3D = human.weapon.global_transform
	var support := rig.get_bone_global_pose(rig.find_bone("LeftHand"))
	var grip := rig.to_global(support * human.grip_offset(-1.0))
	check(grip.distance_to(weapon * (Vector3.DOWN * (human.spacing + human.grip_slide))) < 0.006,
			"Support hand lost the haft")
	if lab.tick == 65:
		check(human.spacing >= 0.40 and human.spacing <= 0.45, "Compact grip spacing")
		check(lab.contact_tick == 65 and absf(point.x) < 0.12, "Overhead missed the center line")
	if lab.tick == 80:
		var lead := bone_position(rig, "LeftArm").z - bone_position(rig, "RightArm").z
		check(lead > 0.30 and hips.y < plant.hips.y - 0.17 and hips.z < plant.hips.z - 0.12,
				"Missing forward weight transfer and right shoulder lead")
		check(heel.y > plant.heel.y + 0.03 and human.spacing > 0.35, "Missing heel lift or wider grip")
		var edge := weapon * Vector3(0.268, 1.094, 0)
		check(edge.y > 0.0 and edge.y < 0.20 and point.x < left.x - 0.15 and point.x > left.x - 0.33,
				"Expected a low finish just outside the left foot")
	if lab.tick == 88:
		check(heel.distance_to(plant.heel) < 0.003, "Rear heel did not settle before recovery")


func elbow_bend(rig: Skeleton3D, side: String) -> float:
	var elbow := bone_position(rig, side + "Forearm")
	var upper := elbow - bone_position(rig, side + "Arm")
	var lower := bone_position(rig, side + "Hand") - elbow
	return rad_to_deg(upper.angle_to(lower))


func check_slash(lab) -> void:
	# Measure the leading edge used by melee collision in the raider's frame.
	# The tip alone can pass behind the target while the edge drops vertically.
	var edge := Vector3(0.317, 0.91, 0)
	var weapon: Node3D = lab.model.human.weapon
	var previous := Vector3.ZERO
	var low := Vector3.ZERO
	var entry := Vector3.ZERO
	var rig: Skeleton3D = lab.model.human.skeleton
	var stance := bone_position(rig, "LeftFoot")
	var rear := bone_position(rig, "RightToes")
	var plant := Vector3.ZERO
	var loaded := Vector3.ZERO
	var brace := Vector2.ZERO
	lab.playing = true
	while lab.tick < 98:
		var frame: int = lab.tick
		await physics_frame
		if frame == lab.tick: # Hitstop holds the same pose.
			continue
		var foot := bone_position(rig, "LeftFoot")
		if lab.tick == 52:
			loaded = bone_position(rig, "Hips")
			check(foot.y - stance.y > 0.10 and foot.y - stance.y < 0.15 and loaded.z > 0.04,
					"Missing front knee lift and weight on rear leg")
		if lab.tick >= 52 and lab.tick <= 76:
			check(bone_position(rig, "RightToes").distance_to(rear) < 0.003, "Rear toes slipped")
		if lab.tick == 62:
			check(foot.y > stance.y + 0.005, "Front foot landed early")
		if lab.tick == 63:
			plant = foot
			check(absf(foot.y - stance.y) < 0.003 and foot.z < stance.z - 0.12, "Missing plant")
		if lab.tick >= 63 and lab.tick <= 76:
			check(foot.distance_to(plant) < 0.003, "Front foot slid under load")
		if lab.tick >= 63 and lab.tick <= 67:
			var bend := Vector2(elbow_bend(rig, "Right"), elbow_bend(rig, "Left"))
			if lab.tick == 63:
				brace = bend
			check(bend.x > 20 and bend.y > 20 and bend.distance_to(brace) < 12, "Elbows lost brace")
		if lab.tick == 67:
			var drive := loaded - bone_position(rig, "Hips")
			check(drive.z > 0.25 and drive.y > 0.18, "Missing forward and downward weight transfer")
		var point: Vector3 = weapon.to_global(edge) - lab.target.global_position
		if lab.tick == 65:
			entry = point
			check(lab.contact_tick == 65 and point.distance_to(Vector3(0.17, 1.50, 0)) < 0.08,
					"Slash must enter at the base of the neck")
		elif lab.tick == 66:
			check(point.distance_to(Vector3(0, 1.12, 0)) < 0.10, "Edge missed the torso")
		elif lab.tick == 67:
			check(point.distance_to(Vector3(-0.21, 0.77, 0)) < 0.11, "Slash missed the opposite upper thigh")
			var drop := entry.y - point.y
			var across := entry.x - point.x
			check(absf(rad_to_deg(atan2(across, drop)) - 27.5) <= 2.5, "Expected a 25–30 degree cut from vertical")
		if lab.tick >= 64 and lab.tick <= 70:
			var cut := point - previous
			check(cut.x < -0.10 and cut.y < 0.40 * cut.x, "Broken diagonal at frame %d" % lab.tick)
		if lab.tick == 73:
			low = point
			check(low.y > 0.08 and low.y < 0.23 and low.x < -0.75, "Missing low follow-through")
		if lab.tick > 73 and lab.tick <= 79:
			check(point.distance_to(low) < 0.06, "Late sweep in the low-left finish")
		if lab.tick >= 80 and absf(point.x) < 0.4:
			check(point.z > 0.5, "Recovery crossed back through target")
		previous = point


func check_styles(lab) -> void:
	var panel = lab.hud
	var human = lab.model.human
	var rig: Skeleton3D = human.skeleton
	check(panel.style == Style.ROTATIONAL and lab._offset.style == Style.ROTATIONAL, "Rotational comparison")
	lab.playing = true
	while lab.tick < 52:
		await physics_frame
	lab.playing = false
	var raised: Basis = human.weapon.global_basis
	panel.select_style(Style.EXTENDED)
	await physics_frame
	check(lab.tick == 52 and not lab.playing and lab._offset.style == Style.EXTENDED, "Paused comparison lost its frame")
	check(raised.is_equal_approx(human.weapon.global_basis), "Step changed the windup angle")
	lab.playing = true
	while lab.tick < 76:
		await physics_frame
		if lab.tick == 65:
			check(human.spacing < 0.31, "Extended grip changed")
	lab.playing = false
	var extended: Vector3 = human.weapon.to_global(Vector3.UP * 1.10)
	var hit: int = lab.contact_tick
	panel.select_style(Style.COMPACT)
	await physics_frame
	var compact: Vector3 = human.weapon.to_global(Vector3.UP * 1.10)
	check(lab.tick == 76 and lab.contact_tick == hit and hit == 65 and lab.target.health == 90,
			"Comparison must preserve the frame and compute one hit")
	check(-extended.z > 2.25 and -compact.z < 2.12 and compact.z - extended.z > 0.16,
			"Compact should finish closer than extended")
	check(elbow_bend(rig, "Left") > 25, "Compact support arm locked out")
	var compact_chest: Basis = human.get_node("Hips").basis * lab.model.torso.basis
	panel.select_style(Style.ROTATIONAL)
	await physics_frame
	var rotated: Vector3 = human.weapon.to_global(Vector3.UP * 1.10)
	for side in ["Left", "Right"]:
		var hand := rig.get_bone_global_pose(rig.find_bone(side + "Hand"))
		var palm := rig.to_global(hand * human.grip_offset(-1.0 if side == "Left" else 1.0))
		var slide: float = human.grip_slide + (human.spacing if side == "Left" else 0.0)
		check(palm.distance_to(human.weapon.to_global(Vector3.DOWN * slide)) < 0.006, "Lost " + side + " grip")
	var chest: Basis = human.get_node("Hips").basis * lab.model.torso.basis
	check(lab.tick == 76 and lab.contact_tick == hit and lab.target.health == 90, "Rotational comparison drift")
	check(chest.get_euler().x > compact_chest.get_euler().x + 0.35 and
			chest.get_euler().y > compact_chest.get_euler().y + 0.38, "Expected less lean and more turn")
	check(rotated.x < compact.x - 0.10 and rotated.z > compact.z + 0.45 and
			rotated.length() < compact.length() - 0.25, "Expected a closer finish outside the left leg")
	check(rotated.y < 0.36 and rotated.z < -1.44 and bone_position(rig, "LeftArm").z - bone_position(rig, "RightArm").z > 0.40,
			"Missing low blade or right shoulder lead")
	# Tip travel must already be diagonal before contact. Most of the
	# lateral motion should be complete by the time the edge reaches knee height.
	for i in range(hit - 1, hit + 3):
		var cut: Vector3 = lab._points[i] - lab._points[i - 1]
		check(cut.y < -0.20 and cut.x < cut.y * 0.25 and absf(cut.x) < 0.75 * absf(cut.y),
				"Expected one downward diagonal through contact at frame %d" % i)
	check(absf(lab._points[hit + 5].x - lab._points[76].x) < 0.17, "Blade swept sideways after the chop")
	panel.select_style(Style.COMPACT)
	panel.reset()


func study_pose(rig: Skeleton3D) -> Array[Transform3D]:
	var bones: Array[Transform3D] = []
	for bone in ["Hips", "Torso", "Head", "LeftFoot", "RightFoot"]:
		bones.append(rig.global_transform * rig.get_bone_global_pose(rig.find_bone(bone)))
	return bones


func check_grip(human, wrists: Dictionary, lower := 0.50) -> void:
	var rig: Skeleton3D = human.skeleton
	var weapon: Transform3D = human.weapon.global_transform
	for point in [Vector3(0, 1.216, 0), Vector3(0.268, 1.094, 0), Vector3(-0.268, 1.094, 0)]:
		check((weapon * point).y > 0.02, "Combo clipped the floor")
	for side in ["Left", "Right"]:
		var index := rig.find_bone(side + "Hand")
		var hand := rig.get_bone_global_pose(index)
		var palm := rig.to_global(hand * human.grip_offset(-1.0 if side == "Left" else 1.0))
		var along: float = -lower if side == "Left" else human.spacing - lower
		check(palm.distance_to(weapon * (Vector3.UP * along)) < 0.002, "Lost combo grip")
		var wrist := rig.get_bone_pose_rotation(index)
		check(wrist.angle_to(wrists.get(side, wrist)) < deg_to_rad(15), "Combo wrist snap")
		wrists[side] = wrist


func check_light_impact(lab) -> void:
	var panel = lab.hud
	var human = lab.model.human
	var rig: Skeleton3D = human.skeleton
	var collision: CollisionShape3D = lab.target.get_node("Collision")
	var capsule: CapsuleShape3D = collision.shape
	var reference: Array[Transform3D] = []
	var last_travel := INF
	var hitstop: float = panel.hitstop.value
	lab.playing = false
	panel.hitstop.value = 0
	# Same cut, same range. Compare the full miss to free travel and then
	# check that progressively harder targets arrest the edge sooner.
	for settings in [[60, 60, 100, -1], [100, 100, 0, 26], [100, 100, 35, 26],
			[100, 100, 75, 26], [100, 100, 100, 26], [150, 160, 100, 25]]:
		panel.enemy_height.value = settings[0]
		panel.enemy_width.value = settings[1]
		panel.resistance.value = settings[2]
		lab.restart()
		await physics_frame
		await physics_frame
		check(is_equal_approx(capsule.height, 1.86 * lab.target.model.scale.y)
				and is_equal_approx(capsule.radius, 0.34 * lab.target.model.scale.x)
				and is_equal_approx(collision.position.y, capsule.height * 0.5), "Target shape lost scale")
		lab._swing_light()
		lab.playing = false
		var wrists := {}
		var at_hit := Vector3.ZERO
		var chest := 0.0
		var elbow := 0.0
		var hips: Node3D = human.get_node("Hips")
		for frame in range(1, 55):
			lab._advance(false)
			var weapon: Transform3D = human.weapon.global_transform
			check_grip(human, wrists, 0.455)
			if settings[3] < 0:
				reference.append(weapon)
			elif frame < settings[3] or settings[2] == 0:
				check(weapon.is_equal_approx(reference[frame - 1]), "Light drift before resistance")
			var edge := weapon * Vector3(0.317, 0.91, 0)
			if frame == lab.contact_tick:
				at_hit = edge
				chest = (hips.basis * lab.model.torso.basis).get_euler().y
				elbow = elbow_bend(rig, "Right")
			if frame == 31 and settings[0] == 100:
				var travel := at_hit.distance_to(edge)
				check(travel < last_travel, "More resistance should reduce edge travel")
				last_travel = travel
				if settings[2] == 75:
					check(travel > 0.025 and travel < 0.15, "Expected short travel after impact")
					var turn: float = (hips.basis * lab.model.torso.basis).get_euler().y - chest
					check(turn > deg_to_rad(7) and elbow_bend(rig, "Right") > elbow + 5.0,
							"Stopped the body or locked the arms on contact")
					panel.resistance.value = 0
					check(reference[frame - 1].is_equal_approx(human.weapon.global_transform),
							"Removing resistance did not restore the full swing")
					panel.resistance.value = 75
					check(weapon.is_equal_approx(human.weapon.global_transform)
							and lab.tick == frame and lab.target.health == 90, "Impact replay drift")
		check(lab.contact_tick == settings[3] and lab.target.health == (100 if settings[3] < 0 else 90),
				"Unexpected size-dependent light contact")
		check(reference.back().is_equal_approx(human.weapon.global_transform), "Impact lost guard")
	panel.hitstop.value = hitstop
	panel.resistance.value = 75


func check_miss_chain(lab, heavy_frames: Array[Transform3D]) -> void:
	var panel = lab.hud
	var human = lab.model.human
	var rig: Skeleton3D = human.skeleton
	var hips: Node3D = human.get_node("Hips")
	var key := InputEventKey.new()
	key.keycode = KEY_M
	key.pressed = true
	lab._unhandled_input(key)
	check(panel.miss_chain.button_pressed and panel.chain.button_pressed, "Miss shortcut changed hit option")
	panel.distance.value = 2.5
	await physics_frame
	await physics_frame
	var rear := bone_position(rig, "RightFoot")
	var lead := bone_position(rig, "LeftFoot")
	var guard: Transform3D = human.weapon.global_transform
	var wrists := {}
	var start := 57
	var shaft := Vector3.ZERO
	var turn := 0.0
	var last := Vector3.ZERO
	var spacing := 0.64
	lab._swing_light()
	lab.playing = false
	for i in range(1, start + 123):
		lab._advance(false)
		var weapon: Transform3D = human.weapon.global_transform
		var tip := weapon * (Vector3.UP * 1.216)
		check_grip(human, wrists, human.spacing + human.grip_slide)
		if i == 34:
			check(tip.x < -0.85 and tip.y < 0.60 and lab._offset.light.heavy_tick == 0,
					"Miss cut short the low follow-through")
		if i == 36:
			turn = hips.rotation.y
			shaft = weapon.basis.y
			check(lab.opening_hit == -1 and lab._offset.light.heavy_tick == start, "Miss gather timing")
		if i == 41:
			check(turn - hips.rotation.y > deg_to_rad(4) and shaft.angle_to(weapon.basis.y) < deg_to_rad(4)
					and is_equal_approx(human.spacing, 0.64), "Axe did not lag the hip turn")
		if i >= 36 and i <= start + 8:
			check(tip.distance_to(last) < 0.24 and tip.x > last.x - 0.005, "Discontinuous miss arc")
			check(lead.distance_to(bone_position(rig, "LeftFoot")) < 0.003
					and rear.distance_to(bone_position(rig, "RightFoot")) < 0.003, "Miss foot slide")
			check(spacing >= human.spacing and spacing - human.spacing < 0.015, "Uneven miss grip slide")
		if i == 49:
			check(absf(tip.x) < 0.2 and tip.y > 0.85 and tip.z > -1.72, "Expected an inward arc")
		if i >= start + 8 and i <= start + 86:
			var reference := heavy_frames[i - start - 8]
			check(weapon.origin.distance_to(reference.origin) < 0.015
					and weapon.basis.is_equal_approx(reference.basis), "Miss changed the heavy strike")
		if i < start + 70:
			check(lab.contact_tick == -1 and lab.target.health == 100, "Miss redirect dealt damage")
		last = tip
		spacing = human.spacing
	check(lab.contact_tick == start + 70 and lab.target.health == 90, "Heavy should reach after a miss")
	check(lab.attack.progress == 1.0 and guard.origin.distance_to(human.weapon.global_position) < 0.012,
			"Miss chain lost guard")


func check_light_chain(lab) -> void:
	var panel = lab.hud
	var human = lab.model.human
	var rig: Skeleton3D = human.skeleton
	var hitstop: float = panel.hitstop.value
	panel.hitstop.value = 0
	panel.enemy_width.value = 100
	panel.enemy_height.value = 100
	var key := InputEventKey.new()
	key.keycode = KEY_H
	key.pressed = true
	lab._unhandled_input(key)
	check(panel.chain.button_pressed, "Heavy on hit shortcut")
	var heavy_frames: Array[Transform3D] = []
	for resistance in [75, 0, 100]:
		panel.resistance.value = resistance
		lab.restart()
		await physics_frame
		await physics_frame
		var guard: Transform3D = human.weapon.global_transform
		var rear := bone_position(rig, "RightFoot")
		var lead := bone_position(rig, "LeftFoot")
		var wrists := {}
		var spacing := 0.64
		var start := 26 + roundi(lerpf(24, 12, resistance * 0.01))
		lab._swing_light()
		lab.playing = false
		for i in range(1, start + 123):
			lab._advance(false)
			var lower: float = human.spacing + human.grip_slide
			check_grip(human, wrists, lower)
			if i == 26:
				check(lab.opening_hit == 26 and lab.target.health == 90
						and lab._offset.light.heavy_tick == start, "Heavy scheduled before light contact")
			if i <= 29:
				check(is_equal_approx(human.spacing, 0.64), "Grip moved before absorbing contact")
			if i >= 29 and i <= start + 8:
				check(spacing >= human.spacing and spacing - human.spacing < 0.015,
						"Uneven hand slide on recoil")
				check(lead.distance_to(bone_position(rig, "LeftFoot")) < 0.003
						and rear.distance_to(bone_position(rig, "RightFoot")) < 0.003, "Recoil foot slide")
			spacing = human.spacing
			if i == start + 8:
				check(is_equal_approx(spacing, 0.50) and is_equal_approx(lower, 0.50),
						"Missing end grip on heavy windup")
			if resistance == 75 and i >= start + 8 and i <= start + 86:
				heavy_frames.append(human.weapon.global_transform)
		check(lab.contact_tick == start + 68 and lab.target.health == 80, "Chained heavy hit timing")
		check(lab.attack.progress == 1.0 and is_equal_approx(spacing, 0.64)
				and guard.origin.distance_to(human.weapon.global_position) < 0.012, "Chain lost guard")
	panel.distance.value = 2.8
	await physics_frame
	await physics_frame
	lab._swing_light()
	lab.playing = false
	for i in 54:
		lab._advance(false)
	check(lab.contact_tick == -1 and lab._offset.light.heavy_tick == 0
			and lab.attack.progress == 1.0 and lab.target.health == 100, "Miss chained into a heavy with M off")
	await check_miss_chain(lab, heavy_frames)
	panel.distance.value = 2.0
	panel.select_style(Style.END_GRIP)
	lab.restart()
	for i in range(1, 87):
		lab._advance(false)
		if i >= 8:
			var reference: Transform3D = heavy_frames[i - 8]
			check(reference.origin.distance_to(human.weapon.global_position) < 0.015
					and reference.basis.is_equal_approx(human.weapon.global_basis), "Chained cut drift")
	panel.hitstop.value = hitstop


func check_steep_backhand(lab, finish: Transform3D) -> void:
	var panel = lab.hud
	var human = lab.model.human
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_T
	lab._unhandled_input(key)
	check(panel.steep_cut.visible and panel.steep_cut.button_pressed, "Missing steep backhand")
	for distance in [2.5, 2.8]:
		panel.distance.value = distance
		lab.restart()
		await physics_frame
		await physics_frame
		lab._swing_light()
		lab.playing = false
		var wrists := {}
		var tip := Vector3.ZERO
		var low := Vector3.ZERO
		var pelvis := 0.0
		var entry := Vector3.ZERO
		for i in range(1, 216 if distance == 2.5 else 158):
			lab._advance(false)
			check_grip(human, wrists, human.spacing + human.grip_slide)
			var weapon: Transform3D = human.weapon.global_transform
			var head := weapon * Vector3(0, 0.91, 0)
			var previous := tip
			tip = weapon * Vector3(0, 1.216, 0)
			if i > 36 and i <= 92:
				check(tip.distance_to(previous) > 0.005, "Steep backhand paused")
			if i == 64:
				low = head
				pelvis = bone_position(human.skeleton, "Hips").y
			if i == 70:
				check(bone_position(human.skeleton, "Hips").y > pelvis + 0.075
						and head.y - low.y < 0.035, "Hips must lift before the blade")
			if i == 87:
				entry = head
			if i == 92:
				var arc := head - entry
				var angle := rad_to_deg(atan2(arc.y, arc.x))
				check(angle > 69 and angle < 76 and arc.y > 1.0, "Lost steep rising cut")
			if i == 102 and distance == 2.5:
				check(weapon.is_equal_approx(finish), "Steep backhand changed high finish")
			if distance == 2.8:
				check(lab._finish_tick == 0 and lab.actor.position.y == 0.0, "Jump after miss")
		if distance == 2.5:
			check(lab.rising_hit == 88 and lab.contact_tick == 143 and lab.target.health == 80,
					"Steep underhand and jump contact")
		else:
			check(lab.target.health == 100 and lab.attack.progress == 1.0, "Steep miss recovery")


func check_light_rise(lab) -> void:
	var panel = lab.hud
	var human = lab.model.human
	var hitstop: float = panel.hitstop.value
	panel.hitstop.value = 0
	panel.select_style(Style.LIGHT)
	lab.restart()
	lab.playing = false
	var key := InputEventKey.new()
	key.keycode = KEY_U
	key.pressed = true
	lab._unhandled_input(key)
	check(panel.rise_chain.button_pressed and not panel.miss_chain.button_pressed
			and panel.chain.button_pressed, "Underhand should only replace the miss branch")
	# Compare the two windups at the same range and with identical timing.
	check(panel.deep_draw.visible and panel.deep_draw.button_pressed, "Missing deep draw option")
	key.keycode = KEY_B
	lab._unhandled_input(key)
	check(not panel.deep_draw.button_pressed, "Cannot restore the original windup")
	panel.distance.value = 2.5
	lab.restart()
	await physics_frame
	await physics_frame
	lab._swing_light()
	lab.playing = false
	var original: Array[Transform3D] = []
	for i in 89:
		lab._advance(false)
		original.append(human.weapon.global_transform)
	check(lab.contact_tick == 89, "Original underhand timing changed")
	lab._unhandled_input(key)
	check(panel.deep_draw.button_pressed, "Cannot select the deeper windup")
	key.keycode = KEY_T
	lab._unhandled_input(key)
	check(not panel.steep_cut.button_pressed, "Cannot restore the previous deep draw")
	var finish := Transform3D.IDENTITY
	for distance in [2.5, 2.8]:
		panel.distance.value = distance
		lab.restart()
		await physics_frame
		await physics_frame
		var guard: Transform3D = human.weapon.global_transform
		lab._swing_light()
		lab.playing = false
		var wrists := {}
		var peak := 0.0
		var spacing := 0.64
		var start := Vector3.ZERO
		var previous_tip := Vector3.ZERO
		for i in range(1, 216 if distance == 2.5 else 158):
			lab._advance(false)
			var weapon: Transform3D = human.weapon.global_transform
			var tip := weapon * Vector3(0, 1.216, 0)
			var head := weapon * Vector3(0, 0.91, 0)
			if i == 102 and distance == 2.5:
				finish = weapon
			if distance == 2.5 and (i <= 36 or (i >= 84 and i <= 89)):
				check(weapon.is_equal_approx(original[i - 1]), "Windup changed light or rising strike")
			if i > 36 and i < 84:
				check(tip.distance_to(previous_tip) > 0.005, "Axe stopped in the backhand windup")
			if i == 36:
				start = head
			if i == 60:
				check(head.z > start.z + 0.25 and head.y < start.y - 0.30,
						"Backhand must draw down and back from the light finish")
			previous_tip = tip
			check_grip(human, wrists, human.spacing + human.grip_slide)
			peak = maxf(peak, lab.actor.position.y)
			if i >= 36 and i <= 72:
				check(human.spacing <= spacing + 0.001 and human.spacing >= 0.549,
						"Grip reversed direction while loading underhand")
			spacing = human.spacing
			if i == 52:
				check(lab._join_tick == 52 and lab._offset.light_rise and lab.target.health == 100,
						"Missing low transition after a missed light")
			if i < 89:
				check(lab._finish_tick == 0 and lab.contact_tick < 0, "Jump before contact")
			if i == 89 and distance == 2.5:
				check(lab.contact_tick == i and lab._finish_tick == 102, "Underhand did not unlock jump")
		check(lab.attack.progress == 1.0 and is_equal_approx(spacing, 0.64)
				and guard.origin.distance_to(human.weapon.global_position - lab.actor.position) < 0.015,
				"Underhand chain lost light guard")
		if distance == 2.5:
			check(lab.rising_hit == 89 and lab.contact_tick == 143 and lab.target.health == 80
					and peak > 0.2, "Missing jump or landing hit after underhand")
		else:
			check(lab._finish_tick == 0 and peak == 0.0 and lab.contact_tick == -1
					and lab.target.health == 100, "Missed underhand allowed a jump")
	await check_steep_backhand(lab, finish)
	key.keycode = KEY_M
	lab._unhandled_input(key)
	check(panel.miss_chain.button_pressed and not panel.rise_chain.button_pressed,
			"Cannot restore the missed light into diagonal heavy")
	panel.select_style(Style.DRIVE)
	lab.restart()
	for i in 185:
		lab._advance(false)
	check(lab._finish_tick == 0 and lab.contact_tick == -1 and lab.target.health == 100,
			"Drive jumped into reach after missing the underhand")
	panel.distance.value = 2.0
	panel.hitstop.value = hitstop


func check_push_off(lab) -> void:
	var panel = lab.hud
	var rig: Skeleton3D = lab.model.human.skeleton
	var knee := rig.find_bone("LeftShin")
	for settings in [[1.15, 75, false], [1.15, 0, true], [0.8, 100, true], [1.6, 75, false]]:
		panel.distance.value = settings[0]
		panel.resistance.value = settings[1]
		lab.restart()
		if settings[2]:
			lab._swap_grip()
			for i in lab._offset.grip_change.TICKS:
				lab._combat_idle()
		var rear := bone_position(rig, "RightFoot")
		var front := bone_position(rig, "LeftFoot")
		var toes := Vector3.ZERO
		var loaded := 0.0
		var peak := 0.0
		var travel: Vector3 = Vector3.BACK * (0.30 + settings[1] * 0.0016)
		lab._shaft_bash()
		for i in range(1, lab.Bash.TOTAL + 1):
			lab._advance(false)
			var tip := bone_position(rig, "LeftToes")
			var back := bone_position(rig, "RightFoot")
			var ankle := bone_position(rig, "LeftFoot")
			var bend := rig.get_bone_pose_rotation(knee).get_angle()
			peak = maxf(peak, lab.actor.position.y)
			if i == 16:
				toes = tip
			if settings[0] == 1.6:
				check(back.distance_to(rear) < 0.003 and lab.actor.position.is_zero_approx(), "Hop on miss")
				continue
			if i >= 16 and i <= lab.Bash.RELEASE:
				check(tip.distance_to(toes) < 0.002, "Lead toe slid during push-off")
			if i == 21:
				loaded = bend
			if i == lab.Bash.RELEASE:
				check(loaded > deg_to_rad(90) and loaded - bend > deg_to_rad(24), "Weak leg drive")
				check(ankle.y > front.y + 0.04 and back.y > rear.y + 0.02, "Missing heel roll")
			if i >= lab.Bash.CATCH:
				check(back.distance_to(rear + travel) < 0.002, "Rear foot slipped on landing")
			if i == lab.Bash.CATCH:
				check(tip.y > toes.y + 0.025, "Both feet landed together")
			if i >= lab.Bash.SETTLE:
				check(ankle.distance_to(front + travel) < 0.002, "Front foot failed to settle")
		if settings[0] != 1.6:
			check(peak > 0.02 and peak < 0.04, "Push-off should stay low")
		check(lab._idle and lab._offset.grip_change.left == settings[2], "Push-off lost guard")


func check_power_bash(lab) -> void:
	var panel = lab.hud
	var rig: Skeleton3D = lab.model.human.skeleton
	for settings in [[1.15, 75, false], [1.15, 100, true], [0.8, 0, true], [1.60, 75, false]]:
		panel.distance.value = settings[0]
		panel.resistance.value = settings[1]
		lab.restart()
		if settings[2]:
			lab._swap_grip()
			for i in lab._offset.grip_change.TICKS:
				lab._combat_idle()
		var start: float = lab.target.position.z
		var back := bone_position(rig, "RightFoot")
		var lift := 0.0
		var stagger := 0.0
		var retreat := 0.0
		lab._shaft_bash()
		for i in range(1, lab.Bash.TOTAL + 1):
			lab._advance(false)
			var foot := bone_position(rig, "RightFoot")
			var root: Vector3 = lab.actor.position
			lift = maxf(lift, foot.y - back.y)
			stagger = maxf(stagger, lab.target.model.torso.rotation.x)
			check(root.z >= retreat and root.y >= 0.0, "Hop reversed or sank below ground")
			retreat = root.z
			if i <= lab.Bash.TAKEOFF or lab._bash.contact < 0:
				check(root.is_zero_approx(), "Hop before push off or on miss")
			if i >= lab.Bash.LAND:
				check(is_zero_approx(root.y), "Failed to land")
			if lab._bash.contact >= 0:
				var shaft: Vector3 = lab.Bash.midpoint(lab.model.human.weapon.global_transform)
				check(shaft.z - lab.target.position.z > 0.332, "Power bash passed through target")
		check(lab._idle and lab._offset.grip_change.left == settings[2], "Power bash lost grip")
		check(lab.target.health == 100 and lab.contact_tick == -1, "Power bash cut the target")
		var push: float = start - lab.target.position.z
		if settings[0] == 1.6:
			check(lab._bash.contact < 0 and push == 0 and stagger == 0 and lift < 0.003, "Miss caused recoil")
			continue
		check(lift > 0.055 and lift < 0.09 and stagger > 0.15, "Expected short hop and stagger")
		check(is_zero_approx(lab.target.model.torso.rotation.x), "Target never recovered")
		check(is_equal_approx(push, 0.22 * (4.5 - settings[1] * 0.02)), "Push distance")
		check(is_equal_approx(retreat, 0.30 + settings[1] * 0.0016), "Hop distance")
		lab._combat_idle()
		check(is_equal_approx(lab.actor.position.z, retreat), "Landing snapped back")
		if settings[2]:
			lab._shaft_bash()
		else:
			lab._swing_light()
		check(lab.actor.position.is_zero_approx() and is_equal_approx(lab.target.position.z, start),
				"Next trial inherited spacing")


func check_shaft_bash(lab) -> void:
	var human = lab.model.human
	var rig: Skeleton3D = human.skeleton
	var panel = lab.hud
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_Q
	var stagger: float = panel.stagger.value
	panel.low_guard.button_pressed = true
	panel.stagger.value = 0.22
	check(panel.power.button_pressed, "Expected power bash by default")
	check(panel.push_off.button_pressed, "Expected front foot push-off by default")
	check_push_off(lab)
	key.keycode = KEY_K
	lab._unhandled_input(key)
	check(not panel.push_off.button_pressed, "Cannot switch to previous hop")
	check_power_bash(lab)
	lab.restart()
	key.keycode = KEY_P
	lab._unhandled_input(key)
	check(not panel.power.button_pressed, "Cannot switch to the original bash")
	key.keycode = KEY_Q
	var light_push := 0.0
	for settings in [[1.15, 0, false], [1.15, 100, true], [0.8, 75, false], [1.6, 75, true]]:
		panel.distance.value = settings[0]
		panel.resistance.value = settings[1]
		lab.restart()
		if settings[2]:
			lab._swap_grip()
			for i in lab._offset.grip_change.TICKS:
				lab._combat_idle()
		var start: float = lab.target.position.z
		var foot := bone_position(rig, "RightFoot")
		var wrists := {}
		var peak := 0.0
		lab._unhandled_input(key)
		lab.step()
		lab._physics_process(0.0)
		check(lab._bash.frame == 1 and not lab._idle, "Cannot step the shaft bash")
		for i in range(2, 49):
			lab._advance(false)
			var weapon: Transform3D = human.weapon.global_transform
			var bar := weapon * Vector3(0, -0.135, 0)
			peak = maxf(peak, start - lab.target.position.z)
			check(foot.distance_to(bone_position(rig, "RightFoot")) < 0.003, "Bash rear foot slide")
			for side in ["Left", "Right"]:
				var index := rig.find_bone(side + "Hand")
				var hand := rig.get_bone_global_pose(index)
				var palm := rig.to_global(hand * human.grip_offset(-1.0 if side == "Left" else 1.0))
				var high: bool = (side == "Left") == settings[2]
				var grip := weapon * Vector3(0, 0.185 if high else -0.455, 0)
				check(palm.distance_to(grip) < 0.002, "Hand left shaft during bash")
				var wrist := rig.get_bone_pose_rotation(index)
				check(wrist.angle_to(wrists.get(side, wrist)) < deg_to_rad(15), "Bash wrist snap")
				wrists[side] = wrist
			if i == 12:
				lab._swap_grip()
				lab._swing_light()
				lab._unhandled_input(key)
				check(lab._bash.frame == i and not lab._offset.grip_change.frame, "Interrupted bash")
			if i >= 16 and i <= 21:
				check(absf(weapon.basis.y.x) > 0.98 and bar.y > 1.0, "Shaft must push across chest")
			if lab._bash.contact >= 0:
				check(bar.z - lab.target.position.z > 0.332, "Shaft penetrated target")
		check(lab.target.health == 100 and lab.contact_tick == -1, "Bash applied blade damage")
		check(lab._idle and lab._offset.grip_change.left == settings[2]
				and is_equal_approx(lab.target.position.z, start), "Bash lost guard or target mark")
		if settings[0] == 1.6:
			check(lab._bash.contact == -1 and peak == 0.0, "Bash hit outside shaft reach")
		elif settings[0] == 0.8:
			check(lab._bash.contact < 17 and peak > 0.20, "Early contact failed to push")
		else:
			check(lab._bash.contact == 17 and peak > 0.15, "Bash missed at close range")
			if settings[1] == 0:
				light_push = peak
			else:
				check(peak < light_push, "Resistance failed to reduce pushback")
	panel.distance.value = 2.0
	panel.resistance.value = 0
	panel.stagger.value = stagger
	panel.power.button_pressed = true
	panel.push_off.button_pressed = true
	panel.low_guard.button_pressed = false
	lab.restart()
	lab.playing = true


func check_grip_change(lab) -> void:
	var human = lab.model.human
	var rig: Skeleton3D = human.skeleton
	var panel = lab.hud
	var change = lab._offset.grip_change
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_G
	for low in [true, false]:
		panel.low_guard.button_pressed = low
		lab.restart()
		var left := bone_position(rig, "LeftFoot")
		var right := bone_position(rig, "RightFoot")
		var wrists := {}
		for returning in [false, true]:
			for i in 37:
				lab._combat_idle()
			var previous: Transform3D = human.weapon.global_transform
			lab._unhandled_input(key)
			for i in range(1, change.TICKS + 1):
				if i > 1:
					lab._combat_idle()
				var weapon: Transform3D = human.weapon.global_transform
				var palms: Array[Vector3] = []
				for side in ["Left", "Right"]:
					var index := rig.find_bone(side + "Hand")
					var hand := rig.get_bone_global_pose(index)
					var centre := rig.to_global(hand * human.grip_offset(-1.0 if side == "Left" else 1.0))
					palms.append(weapon.affine_inverse() * centre)
					var wrist := rig.get_bone_pose_rotation(index)
					check(wrist.angle_to(wrists.get(side, wrist)) < deg_to_rad(15), "Grip change wrist snap")
					wrists[side] = wrist
				var support := palms[0 if returning else 1]
				var free := palms[1 if returning else 0]
				check(Vector2(support.x, support.z).length() < 0.002, "Supporting hand lost axe")
				check(free.distance_to(support) > 0.16, "Hands crossed through each other")
				check(weapon.basis.y.angle_to(previous.basis.y) < deg_to_rad(6)
						and weapon.basis.x.dot(Vector3.FORWARD) > 0.8, "Blade flipped during handoff")
				check(bone_position(rig, "LeftFoot").distance_to(left) < 0.003
						and bone_position(rig, "RightFoot").distance_to(right) < 0.003, "Grip change foot slide")
				if i == 28:
					check(Vector2(free.x, free.z).length() > 0.15, "Free palm stuck on shaft")
					panel.front.button_pressed = true
					lab._unhandled_input(key)
					lab._swing_light()
					panel.front.button_pressed = false
					check(change.frame == i and weapon.is_equal_approx(human.weapon.global_transform),
							"Camera or input interrupted grip change")
				if i == change.TICKS:
					check(absf(free.y - 0.185) < 0.002 and absf(support.y + 0.455) < 0.002
							and Vector2(free.x, free.z).length() < 0.002, "Wide grip not restored")
				previous = weapon
			check(change.left != returning and lab._idle and lab.tick == 0 and lab.target.health == 100,
					"Grip transfer must finish in guard without damage")
		lab._swap_grip()
		lab.step()
		lab._physics_process(0.0)
		check(change.frame == 2 and lab._idle, "Stepping the transfer started an attack")
		for i in change.TICKS:
			lab._combat_idle()
		lab._swing_light()
		check(change.queued and lab._idle, "Left guard should transfer before striking")
		for i in change.TICKS - 1:
			lab._combat_idle()
		check(not lab._idle and not change.left and lab.tick == 0, "Early strike during handoff")
		for i in 26:
			lab._advance(false)
			lab._swap_grip()
		check(lab.contact_tick == 26 and not change.frame, "Swap interrupted a committed strike")
	lab.restart()


func check_low_guard(lab) -> void:
	var human = lab.model.human
	var rig: Skeleton3D = human.skeleton
	var panel = lab.hud
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_I
	var old: Transform3D = human.weapon.global_transform
	var chest_height := bone_position(rig, "Torso").y
	lab._unhandled_input(key)
	check(panel.low_guard.button_pressed and lab._idle, "Missing low guard")
	var rest: Transform3D = human.weapon.global_transform
	var blade := Vector3(0, 0.91, 0)
	check((old * blade).y - (rest * blade).y > 0.25
			and chest_height - bone_position(rig, "Torso").y > 0.025, "Guard did not settle")
	var left := bone_position(rig, "LeftFoot")
	var right := bone_position(rig, "RightFoot")
	var hips := bone_position(rig, "Hips")
	var sway := 0.0
	var wrists := {}
	var last := rest * blade
	var cycle: int = lab._offset.light.idle_ticks
	for i in cycle:
		lab._combat_idle()
		check_grip(human, wrists, 0.455)
		check(left.distance_to(bone_position(rig, "LeftFoot")) < 0.003
				and right.distance_to(bone_position(rig, "RightFoot")) < 0.003, "Low guard foot slide")
		var head: Vector3 = human.weapon.global_transform * blade
		check(head.distance_to(last) < 0.005, "Low guard jumped between frames")
		last = head
		sway = maxf(sway, hips.distance_to(bone_position(rig, "Hips")))
	check(sway > 0.015 and sway < 0.05, "Low guard weight transfer")
	check(lab._idle and lab._offset.idle_tick == 0 and rest.is_equal_approx(human.weapon.global_transform),
			"Low guard loop seam")
	for start in [cycle / 4, cycle * 3 / 4]:
		lab.restart()
		for i in start:
			lab._combat_idle()
		var before: Transform3D = human.weapon.global_transform
		lab._swing_light()
		wrists.clear()
		for i in 54:
			lab._advance(false)
			check_grip(human, wrists, 0.455)
			if i == 0:
				check((before * blade).distance_to(human.weapon.global_transform * blade) < 0.05,
						"Low guard snapped on input")
		check(lab.contact_tick == 26 and lab.attack.progress == 1.0, "Low guard changed light timing")
		check(rest.origin.distance_to(human.weapon.global_position) < 0.012, "Light lost low guard")
	lab._unhandled_input(key)
	check(old.is_equal_approx(human.weapon.global_transform), "Original guard not restored")


func check_heavy_rise(lab) -> void:
	var panel = lab.hud
	var human = lab.model.human
	var rig: Skeleton3D = human.skeleton
	var key := InputEventKey.new()
	key.pressed = true
	check(not panel.heavy_rise.button_pressed and panel.heavy_rise.visible, "Expected solo heavy on startup")
	key.keycode = KEY_U
	lab._unhandled_input(key)
	key.keycode = KEY_M
	check(panel.heavy_rise.button_pressed, "Underhand follow-up missing")
	var previous: Array[Transform3D] = []
	var hit_ms := 0
	var stop: float = panel.hitstop.value
	panel.hitstop.value = 0
	lab.playing = false
	for distance in [2.0, 2.6, 2.8]:
		if distance == 2.6:
			lab._unhandled_input(key)
			check(is_equal_approx(panel.distance.value, distance), "Miss range shortcut")
		else:
			panel.distance.value = distance
		lab.restart()
		await physics_frame
		await physics_frame
		lab._swing_heavy()
		lab.playing = false
		var wrists := {}
		var lead := Vector3.ZERO
		var bottom := Vector3.ZERO
		var hips: Node3D = human.get_node("Hips")
		var turn := 0.0
		var last_height := 0.0
		for i in 210:
			lab._advance(false)
			var weapon: Transform3D = human.weapon.global_transform
			var blade := weapon * Vector3(0, 0.91, 0)
			if distance == 2.0:
				previous.append(weapon)
			elif lab.tick <= lab._join_tick:
				check(weapon.is_equal_approx(previous[i]), "Miss changed the opening heavy")
			elif lab.tick >= 138 and lab.tick <= 154:
				var reference := previous[i - 12] * Vector3(0, 0.91, 0)
				check(blade.distance_to(reference) < 0.01, "Miss altered the underhand strike or high finish")
			if lab.tick == lab._join_tick:
				lead = bone_position(rig, "LeftFoot")
				bottom = blade
				turn = hips.rotation.y
				last_height = bone_position(rig, "Hips").y
			if lab.tick >= lab._join_tick and lab.tick <= 135:
				check_grip(human, wrists)
				check(lead.distance_to(bone_position(rig, "LeftFoot")) < 0.003, "Lead foot drifted after heavy")
			if lab.tick == 96:
				if distance > 2.0:
					check(blade.x < bottom.x - 0.15 and blade.z > bottom.z + 0.14, "No extra carry on miss")
					check(hips.rotation.y > turn and bone_position(rig, "Hips").y < last_height - 0.05,
							"Missing weight transfer on miss")
				else:
					check(blade.distance_to(bottom) < 0.1, "Hit picked up the miss follow-through")
			if lab.attack.progress >= 1.0:
				break
		if distance == 2.0:
			hit_ms = lab._total_ms
			check(lab.opening_hit == 68 and lab.contact_tick == 115 and lab.target.health == 80,
					"Changed successful heavy or underhand timing")
		else:
			check(lab.opening_hit == -1 and lab._total_ms == hit_ms + 200, "Missing windup penalty")
			if distance == 2.6:
				check(lab.contact_tick == 129 and lab.target.health == 90, "Underhand failed to punish at 2.6 m")
			else:
				check(lab.contact_tick == -1 and lab.target.health == 100, "Out-of-range hit")
		var end: Transform3D = human.weapon.global_transform
		lab.playing = true
		lab._physics_process(lab.STEP)
		lab.playing = false
		check(lab._idle and (end * lab.TIP).distance_to(human.weapon.global_transform * lab.TIP) < 0.01,
				"Underhand did not settle into guard")
	lab._unhandled_input(key)
	key.keycode = KEY_U
	lab._unhandled_input(key)
	check(not panel.heavy_rise.button_pressed and lab._join_tick == 0, "Solo heavy unavailable")
	panel.hitstop.value = stop
	await physics_frame
	await physics_frame
	lab.playing = true


func check_heavy_return(lab) -> void:
	var panel = lab.hud
	var human = lab.model.human
	var rig: Skeleton3D = human.skeleton
	var stop: float = panel.hitstop.value
	panel.hitstop.value = 0
	lab.playing = false
	for missed in [false, true]:
		panel.distance.value = 2.6 if missed else 2.0
		lab.restart(108)
		await physics_frame
		await physics_frame
		lab._swing_heavy()
		lab.playing = false
		var wrists := {}
		var lead := Vector3.ZERO
		var bottom := Vector3.ZERO
		var lift := 0.0
		var guard := false
		for i in 150:
			lab._advance(false)
			var blade: Vector3 = human.weapon.global_transform * Vector3(0, 0.91, 0)
			var foot := bone_position(rig, "LeftFoot")
			if lab.tick == lab._return_tick:
				lead = foot
				bottom = blade
			if lab.tick >= lab._return_tick:
				check_grip(human, wrists, human.spacing + human.grip_slide)
				var t: float = lab._offset.recovery
				if t <= 0.5:
					check(foot.distance_to(lead) < 0.003, "Lead foot moved before the weight transfer")
				if lab.tick == 95 and missed:
					check(blade.x < bottom.x - 0.12 and blade.z > bottom.z + 0.12, "Lost the missed cut's carry")
				if t > 0.42 and t < 0.48:
					guard = blade.x < -0.4 and blade.y < 0.9 and human.spacing > 0.52
				lift = maxf(lift, foot.y - lead.y)
			if lab.attack.progress >= 1.0:
				break
		check(guard and lift > 0.035, "Expected low left guard and corrective step")
		check(lab.tick == (136 if missed else 118), "Expected 620 ms recovery and 300 ms miss penalty")
		check(lab.contact_tick == (-1 if missed else 68) and lab.target.health == (100 if missed else 90),
				"Recovery changed heavy contact")
		var end: Transform3D = human.weapon.global_transform
		lab.playing = true
		lab._physics_process(lab.STEP)
		lab.playing = false
		check(lab._idle and (end * lab.TIP).distance_to(human.weapon.global_transform * lab.TIP) < 0.01,
				"Solo heavy did not settle into the current idle pose")
	panel.hitstop.value = stop
	panel.distance.value = 2.0
	lab.restart()
	await physics_frame
	await physics_frame
	lab.playing = true


func check_guard_heavy(lab) -> void:
	var panel = lab.hud
	var human = lab.model.human
	var rig: Skeleton3D = human.skeleton
	var hips: Node3D = human.get_node("Hips")
	var change = lab._offset.grip_change
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_E
	check(panel.style == Style.GUARD_HEAVY and lab._idle and lab._offset.light.low_guard,
			"Expected a heavy from low guard on startup")
	var stop: float = panel.hitstop.value
	panel.hitstop.value = 0
	panel.select_style(Style.END_GRIP)
	lab.restart()
	var original: Array[Transform3D] = []
	var lead: Array[Vector3] = []
	while lab.attack.progress < 1.0:
		lab._advance(false)
		original.append(human.weapon.global_transform)
		lead.append(bone_position(rig, "LeftFoot"))
	var hit: int = lab.contact_tick
	check(hit > 0, "Original heavy missed")
	panel.select_style(Style.GUARD_HEAVY)
	for start in [108, 324]:
		lab.restart(start)
		var right := bone_position(rig, "RightFoot")
		var before: Transform3D = human.weapon.global_transform
		var yaw := hips.rotation.y
		var spacing: float = human.spacing
		var wrists := {}
		check_grip(human, wrists, 0.455)
		lab._unhandled_input(key)
		check(not lab._idle and lab._guard_start == start, "Heavy restarted the guard")
		for i in original.size():
			lab._advance(false)
			var pose: float = lab.attack.pose_progress(true)
			var weapon: Transform3D = human.weapon.global_transform
			check_grip(human, wrists, human.spacing + human.grip_slide)
			if i == 0:
				check((before * lab.TIP).distance_to(weapon * lab.TIP) < 0.025, "Snap leaving low guard")
			if pose < 0.165:
				check(hips.rotation.y <= yaw + 0.001, "Hips reversed in the draw")
				check(human.spacing <= spacing + 0.001 and human.spacing >= 0.499, "Hands slid apart")
				check(lead[i].distance_to(bone_position(rig, "LeftFoot")) < 0.003
						and right.distance_to(bone_position(rig, "RightFoot")) < 0.003, "Changed the heavy footwork")
			elif lab.tick <= lab._return_tick:
				check((original[i] * lab.TIP).distance_to(weapon * lab.TIP) < 0.01,
						"Guard changed the slow pull or cut")
			yaw = hips.rotation.y
			spacing = human.spacing
			if lab.attack.progress >= 1.0:
				break
		check(lab.contact_tick == hit and lab.attack.progress >= 1.0, "Heavy timing changed")
		var end: Transform3D = human.weapon.global_transform
		lab._physics_process(lab.STEP)
		check(lab._idle and (end * lab.TIP).distance_to(human.weapon.global_transform * lab.TIP) < 0.01,
				"Heavy recovery jumped back to idle")
	panel.select_style(Style.LIGHT)
	lab.restart()
	lab._swap_grip()
	for i in change.TICKS:
		lab._combat_idle()
	lab._unhandled_input(key)
	check(change.frame and change.left and lab._idle, "Heavy skipped the handoff")
	for i in change.TICKS - 1:
		lab._combat_idle()
	check(lab._guard_heavy and not change.left and not lab._idle and lab.tick == 0, "Heavy handoff failed")
	panel.select_style(Style.LIGHT)
	panel.low_guard.button_pressed = false
	panel.hitstop.value = stop
	lab.restart()


func check_light(lab) -> void:
	var panel = lab.hud
	var human = lab.model.human
	var rig: Skeleton3D = human.skeleton
	check(panel.style == Style.LIGHT and lab._idle and panel.hold_ms() == 0
			and lab._total_ms == 900, "Expected light guard in L Light")
	check(panel.resistance.value == 75, "Expected default resistance")
	check(panel.chain.button_pressed and panel.miss_chain.button_pressed, "Expected both follow-ups")
	panel.chain.button_pressed = false
	panel.miss_chain.button_pressed = false
	panel.resistance.value = 0
	var stop: float = panel.hitstop.value
	panel.hitstop.value = 0
	check_shaft_bash(lab)
	check_grip_change(lab)
	check_low_guard(lab)
	panel.hitstop.value = stop
	var rest: Transform3D = human.weapon.global_transform
	var left := bone_position(rig, "LeftFoot")
	var right := bone_position(rig, "RightFoot")
	for i in 180:
		await physics_frame
	check(lab._idle and lab.tick == 0 and rest.origin.distance_to(human.weapon.global_position) > 0.005,
			"Manual guard should breathe without attacking")
	var key := InputEventKey.new()
	key.keycode = KEY_F
	key.pressed = true
	lab._unhandled_input(key)
	var wrists := {}
	var before := Vector3.ZERO
	var loaded_hips := Vector3.ZERO
	var drawn_elbow := 0.0
	var drawn_yaw := 0.0
	var drawn_depth := 0.0
	var last := -1
	while not lab._idle:
		await physics_frame
		if lab._idle or last == lab.tick:
			continue
		last = lab.tick
		check_grip(human, wrists, 0.455)
		check(is_equal_approx(human.spacing, 0.64), "Light grip narrowed")
		check(left.distance_to(bone_position(rig, "LeftFoot")) < 0.003
				and right.distance_to(bone_position(rig, "RightFoot")) < 0.003, "Light foot slide")
		var weapon: Transform3D = human.weapon.global_transform
		var edge := weapon * Vector3(0.317, 0.91, 0)
		if last == 14:
			loaded_hips = bone_position(rig, "Hips")
			drawn_elbow = elbow_bend(rig, "Right")
			var hips: Node3D = human.get_node("Hips")
			var chest: Basis = hips.basis * lab.model.torso.basis
			drawn_yaw = hips.rotation.y
			drawn_depth = (weapon * Vector3(0, 0.91, 0)).z
			check(rad_to_deg(chest.get_euler().y) < -68.0 and drawn_depth > 0.75,
					"Light cut lost its shoulder turn or backswing")
		if last == 15:
			var hips: Node3D = human.get_node("Hips")
			var depth := (weapon * Vector3(0, 0.91, 0)).z
			check(hips.rotation.y > drawn_yaw + deg_to_rad(3.0) and depth > drawn_depth + 0.01,
					"Light axe should drift back while hips turn forward")
			check(depth > 0.79 and depth < 0.85, "Light backswing depth")
		if last >= 23 and last <= 30:
			check(weapon.basis.x.dot((edge - before).normalized()) > 0.95, "Light edge misaligned")
		if last == 26:
			var bend := elbow_bend(rig, "Right")
			check(loaded_hips.z - bone_position(rig, "Hips").z > 0.28 and bend > 65.0,
					"Light cut lost its braced weight transfer")
			check(drawn_elbow - bend > 25.0, "Upper arm stayed rigid through the light cut")
			check(lab.contact_tick == 26 and lab.target.health == 90, "Light contact timing")
			lab._unhandled_input(key)
		if last == 33:
			var head := weapon * Vector3(0, 0.91, 0)
			check(head.y > 0.62 and head.x < -0.74 and head.x > -0.88,
					"Light should finish across the body above knee height")
		before = edge
	check(last == 54 and rest.origin.distance_to(human.weapon.global_position) < 0.003,
			"Light did not return to guard")
	panel.distance.value = 2.8
	panel.loop.button_pressed = true
	for i in 158:
		await physics_frame
	check(not lab._idle, "Loop should swing after one idle cycle")
	while lab.tick < 54:
		await physics_frame
	check(lab.contact_tick == -1 and lab.target.health == 100, "Light reached too far")
	panel.loop.button_pressed = false
	panel.distance.value = 2.0
	await check_light_impact(lab)
	await check_light_chain(lab)
	await check_light_rise(lab)
	panel.select_style(Style.DRIVE)
	lab.restart()
	check(lab.target.model.scale.is_equal_approx(Vector3.ONE), "Target size leaked into the combo")
	lab.playing = true


func check_drive(lab) -> void:
	var human = lab.model.human
	var rig: Skeleton3D = human.skeleton
	var panel = lab.hud
	check(panel.style == Style.DRIVE and lab._join_tick == 80 and lab._finish_tick == 0, "Missing landing strike")
	var wrists := {}
	var plant := Vector3.ZERO
	var impact_height := 0.0
	var last := -1
	var before := Vector3.ZERO
	while lab.playing:
		await physics_frame
		if last == lab.tick:
			continue
		last = lab.tick
		if last == 68:
			check(lab._finish_tick == 0, "Opener unlocked jumping overhead")
		if last == 115:
			check(lab._finish_tick == 130, "Underhand failed to unlock jumping overhead")
		if last < 130:
			continue
		check_grip(human, wrists)
		var weapon: Transform3D = human.weapon.global_transform
		var blade := weapon * Vector3(0, 0.91, 0)
		var chest: Basis = human.get_node("Hips").basis * lab.model.torso.basis
		var left := bone_position(rig, "LeftFoot")
		var right := bone_position(rig, "RightFoot")
		if last == 158:
			check(lab.actor.position.y > 0.22 and weapon.basis.y.z > 0.98, "Drive lost the high draw")
		if last >= 168 and last <= 170:
			check(left.y > 0.12 and right.y > 0.18 and lab.target.health == 80, "Early landing or hit")
			check(chest.get_euler().x < deg_to_rad(-28) and blade.y < before.y, "Missing airborne cut")
		if last == 171:
			plant = left
			impact_height = bone_position(rig, "Hips").y
			check(left.y < 0.10 and right.y > 0.14 and lab.contact_tick == last,
					"Lead foot must land on impact before the rear heel settles")
		if last >= 171 and last <= 190:
			check(left.distance_to(plant) < 0.003, "Front foot slid through impact")
		if last >= 171 and last <= 180:
			check(absf(blade.x) < 0.05 and blade.y < before.y, "Drive lost the vertical follow-through")
		if last == 181:
			check(right.y < 0.10 and bone_position(rig, "Hips").y < impact_height - 0.19
					and chest.get_euler().x < deg_to_rad(-58), "Landing did not absorb the strike")
		before = blade
	check(lab.opening_hit == 68 and lab.rising_hit == 115 and lab.contact_tick == 171
			and lab.target.health == 70, "Drive contact windows")
	check(last == 243 and lab.actor.position.is_equal_approx(Vector3.FORWARD * 0.45), "Drive recovery")
	panel.select_style(Style.LEAP)
	lab.restart()
	lab.playing = true


func check_leap(lab) -> void:
	var human = lab.model.human
	var rig: Skeleton3D = human.skeleton
	var panel = lab.hud
	check(panel.style == Style.LEAP and lab._join_tick == 80 and lab._finish_tick == 0, "Missing high jump preview")
	var wrists := {}
	var plant := Vector3.ZERO
	var arch := 0.0
	var last := -1
	var before := Vector3.ZERO
	while lab.playing:
		await physics_frame
		if last == lab.tick:
			continue
		last = lab.tick
		if last < 105:
			continue
		check_grip(human, wrists)
		var weapon: Transform3D = human.weapon.global_transform
		var blade := weapon * Vector3(0, 0.91, 0)
		var chest: Basis = human.get_node("Hips").basis * lab.model.torso.basis
		var left := bone_position(rig, "LeftFoot")
		if last >= 152 and last <= 185:
			check(absf(human.spacing - 0.14) < 0.001, "Leap lost the close grip")
		if last == 158:
			arch = chest.get_euler().x
			check(lab.actor.position.y > 0.22 and left.y > 0.47
					and bone_position(rig, "RightFoot").y > 0.40, "High jump missing")
		if last >= 158 and last <= 165:
			var head := bone_position(rig, "Head")
			for side in ["Left", "Right"]:
				check(bone_position(rig, side + "Hand").y > head.y + 0.20, "Hands below the forehead")
		if last == 164:
			check(arch - chest.get_euler().x > deg_to_rad(17)
					and weapon.basis.y.z > 0.98 and blade.z > 0.55, "Axe did not trail the chest")
		if last == 171:
			plant = left
			check(left.y < 0.11 and chest.get_euler().x < deg_to_rad(-20)
					and lab.target.health == 80, "Leap did not land before impact")
		if last >= 171 and last <= 190:
			check(left.distance_to(plant) < 0.003, "Lead foot drifted after the leap")
		if last >= 173 and last <= 183:
			check(absf(blade.x) < 0.05 and blade.y < before.y, "Leap veered off the vertical")
		if last == 183:
			check(chest.get_euler().x < deg_to_rad(-59) and blade.y < 0.45, "Missing chest follow-through")
		before = blade
	check(lab.opening_hit == 68 and lab.rising_hit == 115 and lab.contact_tick == 175
			and lab.target.health == 70, "Leap contact windows")
	check(last == 243 and lab.actor.position.is_equal_approx(Vector3.FORWARD * 0.45), "Leap recovery")
	panel.select_style(Style.TRIPLE)
	lab.restart()
	lab.playing = true


func check_triple(lab) -> Array[Transform3D]:
	var human = lab.model.human
	var rig: Skeleton3D = human.skeleton
	var panel = lab.hud
	check(panel.style == Style.TRIPLE and lab._join_tick == 80 and lab._finish_tick == 0, "Missing three-hit preview")
	var shared: Array[Transform3D] = [human.weapon.global_transform]
	var wrists := {}
	var plant := Vector3.ZERO
	var loaded := 0.0
	var rear := Vector3.ZERO
	var rising_hip := 0.0
	var spacing := 0.46
	var last := -1
	var before := Vector3.ZERO
	while lab.playing:
		await physics_frame
		if last == lab.tick:
			continue
		last = lab.tick
		var weapon: Transform3D = human.weapon.global_transform
		if last > 0 and last <= 120:
			shared.append(weapon)
		if last < 68:
			continue
		check_grip(human, wrists)
		var head := weapon * Vector3(0, 0.91, 0)
		var left := bone_position(rig, "LeftFoot")
		var hip := bone_position(rig, "Hips")
		if last == 68:
			rear = bone_position(rig, "RightFoot")
		if last >= 74 and last <= 94:
			var foot := bone_position(rig, "RightFoot")
			check(foot.z < rear.z and foot.y > 0.10, "Rear step stalled across the low join")
			rear = foot
		if last == 80:
			check(rear.z < 0.06 and head.y < before.y, "Rear step should overlap the descending blade")
		if last == 98:
			check(bone_position(rig, "RightFoot").y < 0.10 and hip.y < 0.43, "Missing loaded plant")
		if last == 121:
			rising_hip = hip.y
		if last == 125:
			check(hip.y < rising_hip - 0.025 and head.y > before.y, "Jump load must overlap the rise")
		if last >= 131 and last <= 152:
			check(human.spacing < spacing, "Top hand stopped sliding in the windup")
			spacing = human.spacing
		if last >= 152 and last <= 180:
			check(absf(human.spacing - 0.14) < 0.001, "Close grip opened during the finisher")
		if last == 150:
			var chest: Basis = human.get_node("Hips").basis * lab.model.torso.basis
			check(chest.get_euler().x > deg_to_rad(38), "Missing back arch during the jump")
		if last > 129 and last <= 145:
			check(head.z > before.z and head.distance_to(before) < 0.12, "Axe stopped at the high join")
		if last == 137:
			loaded = hip.y
			check(loaded < 0.62, "Missing compression before takeoff")
		if last == 154:
			check(left.y > 0.28 and bone_position(rig, "RightFoot").y > 0.20, "Missing jump")
			check(hip.y > loaded + 0.31 and head.z > 0.25, "Axe did not trail the jump")
		if last == 163:
			plant = left
			check(plant.y < 0.10 and plant.z < -0.80 and lab.target.health == 80, "Lead foot landing")
		if last >= 163 and last <= 188:
			check(left.distance_to(plant) < 0.003, "Lead foot slid after landing")
		if last >= 165 and last <= 174:
			check(absf(head.x) < 0.05 and head.y < before.y, "Lost vertical cut")
		if last == 175:
			check(hip.y < loaded - 0.035 and head.y < 0.45, "Missing compression on follow-through")
		before = head
	check(lab.opening_hit == 68 and lab.rising_hit == 115 and lab.contact_tick == 167
			and lab.target.health == 70, "Triple contact windows")
	check(last == 235 and lab.actor.position.is_equal_approx(Vector3.FORWARD * 0.39), "Bound recovery")
	panel.front.button_pressed = true
	check(lab.target.health == 100 and lab._finish_tick == 0 and lab._offset.finish_frame == 0
			and lab.actor.position.is_zero_approx(), "Targetless replay should be grounded")
	panel.front.button_pressed = false
	check(lab.target.health == 70, "Triple replay lost contact")
	panel.select_style(Style.COMBO)
	lab.restart()
	lab.playing = true
	return shared


func check_combo(lab, shared: Array[Transform3D]) -> void:
	var human = lab.model.human
	var rig: Skeleton3D = human.skeleton
	var panel = lab.hud
	check(panel.style == Style.COMBO and lab._join_tick == 80, "Missing end-grip combo")
	var lead := Vector3.ZERO
	var rear := Vector3.ZERO
	var plant := Vector3.ZERO
	var low := Transform3D.IDENTITY
	var high := Transform3D.IDENTITY
	var initial_height := 0.0
	var crouch_height := 0.0
	var blade_height := 0.0
	var edge := Vector3.ZERO
	var plane := Plane()
	var wrists := {}
	var last := -1
	while lab.playing:
		await physics_frame
		if lab.tick == last:
			continue
		last = lab.tick
		var weapon: Transform3D = human.weapon.global_transform
		if last < shared.size():
			check(weapon.is_equal_approx(shared[last]), "Triple changed the combo at %d" % last)
		var before := edge
		edge = weapon * Vector3(-0.317, 0.91, 0)
		if last == 79:
			low = weapon
			initial_height = bone_position(rig, "Hips").y
			lead = bone_position(rig, "LeftFoot")
			rear = bone_position(rig, "RightFoot")
		if last < 80:
			continue
		check_grip(human, wrists)
		if last <= 137:
			check(lead.distance_to(bone_position(rig, "LeftFoot")) < 0.003, "Lead foot drifted")
		if last == 92:
			check(bone_position(rig, "RightFoot").y > rear.y + 0.05, "Rear step never lifted")
		if last == 98:
			plant = bone_position(rig, "RightFoot")
			check(absf(rear.z - plant.z - 0.42) < 0.02 and plant.y < 0.11 and plant.z > lead.z,
					"Rear foot should plant just behind the lead foot")
			crouch_height = bone_position(rig, "Hips").y
			blade_height = (weapon * Vector3(0, 0.91, 0)).y
			check(initial_height - crouch_height > 0.075, "Missing leg compression")
		if last == 101:
			var hip: float = human.get_node("Hips").rotation.y
			check(hip < deg_to_rad(40) and edge.y < 0.65 and human.spacing > 0.54, "Axe failed to lag hips")
		if last == 108:
			var hip_rise := bone_position(rig, "Hips").y - crouch_height
			var blade_rise := (weapon * Vector3(0, 0.91, 0)).y - blade_height
			check(hip_rise > 0.13 and blade_rise > 0.0 and blade_rise < 0.05, "Lost leg-driven lift")
		if last >= 98 and last <= 137:
			check(plant.distance_to(bone_position(rig, "RightFoot")) < 0.003, "Rear foot slipped")
		if last == 114:
			plane = Plane(weapon.basis.z, edge)
			check(absf(plane.normal.angle_to(Vector3.RIGHT) - deg_to_rad(32)) < deg_to_rad(1),
					"Underhand should be steeper than the diagonal opener")
		if last >= 114 and last <= 124:
			var movement := edge - before
			check(movement.x > 0 and movement.y > 0 and -weapon.basis.x.dot(movement.normalized()) > 0.95,
					"Opposite edge did not lead the rise")
			check(absf(plane.distance_to(edge)) < 0.002, "Underhand left its cutting plane")
		if last == 132:
			high = weapon
			check(edge.x > 0.65 and edge.y > 2.2 and edge.z > 0.0, "Missing high right finish")
	check(lab.opening_hit == 68 and lab.contact_tick == 115 and lab.target.health == 80, "Combo hit count")
	lab.restart()
	while lab.tick < 132:
		lab._advance(false)
	panel.front.button_pressed = true
	check(high.is_equal_approx(human.weapon.global_transform) and lab.target.health == 100, "Combo replay drift")
	panel.front.button_pressed = false
	check(lab.target.health == 80, "Replay lost combo contacts")
	panel.distance.value = 2.8
	lab.playing = true
	while lab.playing:
		await physics_frame
	check(lab.opening_hit == -1 and lab.contact_tick == -1 and lab.target.health == 100, "Combo miss")
	panel.select_style(Style.END_GRIP)
	panel.distance.value = 2.0
	await physics_frame
	while lab.tick < 79:
		lab._advance(false)
	check(low.is_equal_approx(human.weapon.global_transform), "Combo changed the opening slash")
	lab.restart()
	lab.playing = true


func check_end_grip(lab) -> void:
	var human = lab.model.human
	var rig: Skeleton3D = human.skeleton
	var panel = lab.hud
	check(panel.style == Style.END_GRIP and is_equal_approx(panel.distance.value, 2.0),
			"Expected end grip at two metres on launch")
	check(panel.times() == panel.LAB_END_GRIP, "Missing extended recovery")
	var previous := Vector3.ZERO
	var plane := Plane()
	var last_spacing := 0.50
	var last_tick := -1
	var speed := INF
	var contact := Transform3D.IDENTITY
	while lab.playing:
		await physics_frame
		if lab.tick == last_tick:
			continue
		last_tick = lab.tick
		var weapon: Transform3D = human.weapon.global_transform
		var edge := weapon * Vector3(0.317, 0.91, 0)
		for point in [Vector3(0, 1.216, 0), Vector3(0.268, 1.094, 0), Vector3(-0.268, 1.094, 0)]:
			check((weapon * point).y > 0.02, "Long axe clipped the floor")
		# The mesh ends at -0.577 m. Both hands move 50 cm toward that end.
		for side in ["Left", "Right"]:
			var hand := rig.get_bone_global_pose(rig.find_bone(side + "Hand"))
			var palm := rig.to_global(hand * human.grip_offset(-1.0 if side == "Left" else 1.0))
			var along: float = -0.50 if side == "Left" else human.spacing - 0.50
			check(palm.distance_to(weapon * (Vector3.UP * along)) < 0.002, "Lost end grip")
		if lab.tick <= 52 or lab.tick >= 110:
			check(is_equal_approx(human.spacing, 0.50), "Narrow end-grip guard")
		elif lab.tick < 63:
			check(human.spacing < last_spacing and last_spacing - human.spacing < 0.02, "Uneven slide")
		elif lab.tick <= 80:
			check(is_equal_approx(human.spacing, 0.41), "Hands moved during braking")
		last_spacing = human.spacing
		if lab.tick == 63:
			plane = Plane(weapon.basis.z, edge)
		if lab.tick >= 63 and lab.tick <= 79:
			check(plane.normal.is_equal_approx(weapon.basis.z) and absf(plane.distance_to(edge)) < 0.001,
					"End grip left the cutting plane")
		if lab.tick == 68:
			contact = weapon
		if lab.tick >= 70 and lab.tick <= 79:
			var delta := previous - edge
			check(delta.y > delta.x and delta.x > 0 and delta.length() < speed, "Lost diagonal braking")
			speed = delta.length()
		if lab.tick == 79:
			check(edge.x < -1.0 and edge.y < 0.12 and speed < 0.04, "Missing low end-grip finish")
		previous = edge
	check(lab.contact_tick == 68 and lab.target.health == 90, "Expected one end-grip contact")
	check(lab.tick == 122, "End grip returned to guard too soon")
	panel.distance.value = 2.65
	lab.playing = true
	while lab.playing:
		await physics_frame
	check(lab.contact_tick == -1 and lab.target.health == 100, "End grip reached too far")
	panel.distance.value = 2.0
	lab.playing = true
	while lab.tick < 68:
		await physics_frame
	lab.playing = false
	panel.select_style(Style.SLASH)
	await physics_frame
	check(lab.tick == 68 and not human.weapon.global_transform.is_equal_approx(contact), "Missing short grip")
	panel.select_style(Style.END_GRIP)
	await physics_frame
	check(lab.tick == 68 and human.weapon.global_transform.is_equal_approx(contact), "End-grip replay drift")
	panel._timings[5].value = 680
	panel.save_timings()
	panel.reset()
	panel.load_timings()
	check(panel.times()[5] == 680, "Lost saved end-grip recovery")
	panel.select_style(Style.SLASH)
	check(panel.times() == panel.LAB_OVERHEAD, "End grip changed original slash timings")
	panel.distance.value = 1.5
	lab.playing = true


func check_braced_slash(lab) -> void:
	var human = lab.model.human
	var rig: Skeleton3D = human.skeleton
	check(lab.hud.style == Style.SLASH and is_equal_approx(lab.hud.distance.value, 1.5),
			"Expected short-range slash for comparison")
	var brace := Vector2.ZERO
	var lock := Transform3D.IDENTITY
	var previous := Vector3.ZERO
	var contact_pose := Transform3D.IDENTITY
	var normal := Vector3.ZERO
	var last_spacing := 0.50
	var plane_offset := 0.0
	var grips := {}
	var wrists := {}
	var poses := {}
	while lab.playing:
		await physics_frame
		if poses.has(lab.tick):
			continue
		var weapon: Transform3D = human.weapon.global_transform
		poses[lab.tick] = weapon
		var edge := weapon * Vector3(0.317, 0.91, 0)
		check(edge.y > 0 and (weapon * Vector3(-0.317, 0.91, 0)).y > 0, "Slash below floor")
		var blade := weapon * Vector3(0, 0.91, 0)
		if lab.tick <= 28:
			check(blade.y <= 1.10, "Blade rose above waist on the draw")
		if lab.tick == 12:
			check(blade.x > 0.9 and blade.z > 0, "Axe did not pass the right hip")
		if lab.tick == 28:
			check(blade.z > 0.95 and blade.y < 0.45, "Missing low rear load")
		if lab.tick == 32:
			normal = weapon.basis.z
		if lab.tick >= 32 and lab.tick <= 74:
			check(normal.is_equal_approx(weapon.basis.z), "Blade rolled during lift or cut")
		var spacing: float = human.spacing
		if lab.tick <= 52 or lab.tick >= 100:
			check(is_equal_approx(spacing, 0.50), "Missing wide starting grip")
		elif lab.tick < 63:
			check(spacing < last_spacing and last_spacing - spacing < 0.02, "Uneven hand slide")
		elif lab.tick <= 76:
			check(is_equal_approx(spacing, 0.41), "Grip moved during cut")
		last_spacing = spacing
		for side in ["Left", "Right"]:
			var index := rig.find_bone(side + "Hand")
			var hand := rig.get_bone_global_pose(index)
			var palm := rig.to_global(hand * human.grip_offset(-1.0 if side == "Left" else 1.0))
			var along := 0.0 if side == "Left" else spacing
			check(palm.distance_to(weapon * (Vector3.UP * along)) < 0.002, "Lost slash grip")
			var grip := (weapon.basis.inverse() * hand.basis).get_rotation_quaternion()
			var wrist := rig.get_bone_pose_rotation(index)
			if not grips.has(side):
				grips[side] = grip
			# Allow for the Warrior's non-uniform skeleton scale.
			check(grip.angle_to(grips[side]) < deg_to_rad(2), "Palm rolled around the haft")
			if wrists.has(side):
				var limit := 2.0 if lab.tick >= 63 and lab.tick <= 74 else 15.0
				check(wrist.angle_to(wrists[side]) < deg_to_rad(limit), "Wrist snapped during slash")
			wrists[side] = wrist
		if lab.tick >= 63 and lab.tick <= 74:
			var chest: Basis = human.get_node("Hips").basis * lab.model.torso.basis
			var local := Transform3D(chest, bone_position(rig, "Torso")).affine_inverse() * weapon
			var bend := Vector2(elbow_bend(rig, "Left"), elbow_bend(rig, "Right"))
			if lab.tick == 63:
				brace = bend
				lock = local
				plane_offset = normal.dot(edge)
				check(human.get_node("Hips").rotation.y - chest.get_euler().y > deg_to_rad(32),
						"Expected hips to lead the braced slash")
			check(minf(bend.x, bend.y) > 85 and brace.distance_to(bend) < 9, "Elbows lost brace")
			check(lock.origin.distance_to(local.origin) < 0.035 and lock.basis.is_equal_approx(local.basis),
					"Axe rotated or extended independently of chest")
			check(absf(normal.dot(edge) - plane_offset) < 0.001, "Axe drifted off cutting plane")
			if lab.tick > 63:
				check(weapon.basis.x.dot((edge - previous).normalized()) > 0.9, "Edge turned away from cut")
			if lab.tick == 68:
				contact_pose = weapon
				check(lab.contact_tick == 68 and absf(edge.x) < 0.1, "Missing slash contact")
			if lab.tick >= 67:
				var cut := previous - edge
				check(cut.x > 0 and cut.y > cut.x, "Late sweep in braced slash")
			if lab.tick == 74:
				var left := bone_position(rig, "LeftFoot")
				check(chest.get_euler().y > deg_to_rad(110) and edge.x < left.x - 0.6 and edge.y < 0.18,
						"Missing low outside finish and shoulder turn")
		previous = edge
	check(lab.target.health == 90, "Expected one slash hit")
	lab.hud.distance.value = 2.05
	lab.playing = true
	while lab.playing:
		await physics_frame
		check(human.weapon.global_transform.is_equal_approx(poses[lab.tick]), "Target changed slash reach")
	check(lab.contact_tick == -1 and lab.target.health == 100, "Slash reached too far")
	lab.hud.distance.value = 1.5
	lab.playing = true
	while lab.tick < 68:
		await physics_frame
	lab.playing = false
	lab.hud.select_style(Style.AXE)
	await physics_frame
	check(human.fixed_grip_roll == Vector2.ZERO, "Slash changed finisher grip")
	check(lab.tick == 68 and not human.weapon.global_transform.is_equal_approx(contact_pose),
			"Finisher unavailable in paused comparison")
	lab.hud.select_style(Style.SLASH)
	await physics_frame
	check(lab.tick == 68 and human.weapon.global_transform.is_equal_approx(contact_pose),
			"Lost braced pose on return")


func check_armed_study(lab) -> Dictionary:
	var human = lab.model.human
	var rig: Skeleton3D = human.skeleton
	var poses := {}
	var previous := Vector3.ZERO
	var guard: Transform3D = human.weapon.global_transform
	check(lab.hud.style == Style.AXE and human.weapon.visible and lab.target.visible, "Overhead finisher preview")
	while lab.playing:
		await physics_frame
		if poses.has(lab.tick):
			continue # Hitstop holds this frame.
		poses[lab.tick] = study_pose(rig)
		var weapon: Transform3D = human.weapon.global_transform
		var edge := weapon * Vector3(0.317, 0.91, 0)
		var tip := weapon * Vector3(0, 1.216, 0)
		var head := bone_position(rig, "Head") + Vector3.UP * 0.1
		var closest := Geometry3D.get_closest_point_to_segment(head, weapon * (Vector3.DOWN * 0.577), tip)
		check(closest.distance_to(head) > 0.16, "Shaft crossed the head")
		check(minf(edge.y, (weapon * Vector3(-0.317, 0.91, 0)).y) > 0 and tip.y > 0, "Axe below floor")
		for side in ["Left", "Right"]:
			var hand := rig.get_bone_global_pose(rig.find_bone(side + "Hand"))
			var palm := rig.to_global(hand * human.grip_offset(-1.0 if side == "Left" else 1.0))
			var slide: float = human.grip_slide + (human.spacing if side == "Left" else 0.0)
			check(palm.distance_to(weapon * (Vector3.DOWN * slide)) < 0.006, "Lost " + side + " grip")
			if lab.tick >= 63 and lab.tick <= 70:
				check(elbow_bend(rig, side) > 25, "Arm locked during shoulder drive")
		if lab.tick == 32:
			check(tip.z > 1.25 and tip.y < 0.45, "Missing low backswing")
		if lab.tick == 67:
			check(lab.contact_tick == 67 and edge.distance_to(lab.target.position + Vector3(0.16, 1.5, 0)) < 0.10,
					"Missed neck-height entry")
		if lab.tick == 69:
			check(edge.x < -0.33 and absf(edge.y - 0.78) < 0.10, "Missed opposite thigh")
		if lab.tick >= 68 and lab.tick <= 74:
			var cut := previous - edge
			var angle := rad_to_deg(atan2(cut.x, cut.y))
			check(angle > 20 and angle < 55, "Lost diagonal at frame %d" % lab.tick)
		if lab.tick == 74:
			var foot := bone_position(rig, "LeftFoot")
			var chest: Basis = human.get_node("Hips").basis * lab.model.torso.basis
			check(chest.z.z < -0.3 and bone_position(rig, "RightArm").z < foot.z - 0.16,
					"Opponent must see the right shoulder and upper back")
			check(edge.x < foot.x - 0.55 and absf(edge.z - foot.z) < 0.45 and edge.y < 0.16,
					"Expected a low finish outside the wielder's left foot")
			lab.playing = false
			lab.hud.front.button_pressed = true
			check(lab.tick == 74 and not lab.target.visible and lab.contact_tick < 0,
					"Front view lost the frame or retained a hit")
			check(human.weapon.global_transform.is_equal_approx(weapon), "Front view changed the strike")
			lab.hud.front.button_pressed = false
			check(lab.tick == 74 and lab.target.visible and lab.contact_tick == 67, "Lost contact on return")
			lab.playing = true
		previous = edge
	check(lab.target.health == 90 and lab.tick == 108, "Expected one hit and full recovery")
	check(guard.origin.distance_to(human.weapon.global_position) < 0.015, "Axe failed to return to guard")
	return poses


func check_matching_pose(rig: Skeleton3D, armed: Dictionary, tick: int) -> void:
	var pose := study_pose(rig)
	# Only the armed chest and head turn farther during the cut and recovery.
	for i in pose.size():
		if i in [1, 2] and tick >= 66 and tick <= 92:
			continue
		check(pose[i].is_equal_approx(armed[tick][i]), "Axe changed the body at frame %d" % tick)


func check_body_study(lab, armed: Dictionary) -> void:
	var human = lab.model.human
	var rig: Skeleton3D = human.skeleton
	var hips: Node3D = human.get_node("Hips")
	var guard := bone_position(rig, "RightHand")
	var high := Vector3.ZERO
	var previous := Vector3.ZERO
	var speed := 0.0
	var foot := bone_position(rig, "LeftFoot")
	var plant := Vector3.ZERO
	var brace := Vector2.ZERO
	check(lab.hud.style == Style.BODY and not human.weapon.visible and not lab.target.visible,
			"Body study should start without axe or target")
	while lab.tick < 70:
		await physics_frame
		check_matching_pose(rig, armed, lab.tick)
		var lead := bone_position(rig, "LeftFoot")
		if lab.tick == 52:
			check(lead.y > foot.y + 0.1, "Missing front leg lift")
		if lab.tick == 60:
			var chest: float = (hips.basis * lab.model.torso.basis).get_euler().y
			check(hips.rotation.y > 0.15 and chest < -0.5, "Hips must open before chest")
			check(bone_position(rig, "RightHand").y > 1.55, "Hands dropped before plant")
		var hands := (bone_position(rig, "LeftHand") + bone_position(rig, "RightHand")) * 0.5
		if lab.tick >= 60 and lab.tick <= 67:
			var distance := hands.distance_to(previous)
			check(distance >= speed * 0.98, "Hands stalled near the head at frame %d" % lab.tick)
			speed = distance
		if lab.tick >= 63:
			var bend := Vector2(elbow_bend(rig, "Right"), elbow_bend(rig, "Left"))
			if lab.tick == 63:
				plant = lead
				brace = bend
				var turn: Vector3 = (hips.basis * lab.model.torso.basis).get_euler()
				check(hips.rotation.y > deg_to_rad(37) and turn.y < deg_to_rad(-26),
						"Keep chest wound back as hips turn through the plant")
				check(absf(turn.x) < deg_to_rad(8), "Too much lean at foot plant")
				check(absf(plant.y - foot.y) < 0.003 and absf(foot.z - plant.z - 0.12) < 0.008,
						"Expected a short planted step")
			check(lead.distance_to(plant) < 0.003, "Lead foot slid during body study")
			check(bend.distance_to(brace) < 12, "Arms extended during body turn")
			if lab.tick == 65:
				high = hands
				check(high.y > 1.56, "Hands dropped too early")
			elif lab.tick > 65:
				check(hands.y < previous.y and hands.x < previous.x, "Hand path reversed")
			if lab.tick == 70:
				var cut := high - hands
				var angle := rad_to_deg(atan2(cut.x, cut.y))
				check(cut.y > 0.76 and angle > 20 and angle < 32, "Expected steep diagonal hand path")
		previous = hands
	lab.playing = false
	var hand := bone_position(rig, "RightHand")
	check(hand.y < 1.10 and bone_position(rig, "RightArm").z < -0.5, "Missing shoulder drive")
	check(lab.contact_tick == -1 and lab._points.is_empty(), "Unexpected contact or trail")
	lab.hud.select_style(Style.AXE)
	await physics_frame
	check(lab.tick == 70 and human.weapon.visible and lab.contact_tick == 67, "Paused axe comparison lost frame")
	lab.hud.select_style(Style.ROTATIONAL)
	await physics_frame
	check(lab.tick == 70 and human.weapon.visible and lab.target.visible and lab.contact_tick == 65,
			"Armed comparison lost contact or frame")
	lab.hud.select_style(Style.BODY)
	await physics_frame
	check(lab.tick == 70 and hand.distance_to(bone_position(rig, "RightHand")) < 0.003,
			"Body comparison lost pose")
	check(lab.target.health == 100 and lab.contact_tick == -1 and not human.weapon.visible,
			"Armed preview leaked into body study")
	lab.playing = true
	# The last few frames used to turn sideways after the initial chop.
	var shoulder := bone_position(rig, "RightArm")
	var last_drop := INF
	while lab.tick < 74:
		await physics_frame
		check_matching_pose(rig, armed, lab.tick)
		var hands := (bone_position(rig, "LeftHand") + bone_position(rig, "RightHand")) * 0.5
		var descent := previous - hands
		var angle := rad_to_deg(atan2(descent.x, descent.y))
		check(descent.y > 0 and descent.y < last_drop and angle > 14 and angle < 33,
				"Follow-through lost its diagonal or slowdown at frame %d" % lab.tick)
		var current := bone_position(rig, "RightArm")
		check(current.y < shoulder.y and current.z < shoulder.z, "Shoulder stopped driving down and forward")
		check(bone_position(rig, "LeftFoot").distance_to(plant) < 0.003, "Lead foot slipped at finish")
		shoulder = current
		previous = hands
		last_drop = descent.y
	check(previous.y < 0.50, "Body study should finish low beside the lead leg")
	while lab.playing:
		await physics_frame
		check_matching_pose(rig, armed, lab.tick)
	check(lab.tick == 108 and guard.distance_to(bone_position(rig, "RightHand")) < 0.015,
			"Body study did not return to guard")


func run() -> void:
	check_profile([40, 800, 40, 800, 40, 800])
	change_scene_to_file("res://tools/combat_lab/preview_stage.tscn")
	await scene_changed
	var lab = current_scene
	var panel = lab.hud
	panel.save_path = saves.get_current_dir().path_join("preview.cfg")
	panel.loop.button_pressed = false
	await check_heavy_rise(lab)
	await check_heavy_return(lab)
	check_guard_heavy(lab)
	await check_light(lab)
	await check_drive(lab)
	await check_leap(lab)
	var shared := await check_triple(lab)
	await check_combo(lab, shared)
	await check_end_grip(lab)
	check(panel.offset_swing.button_pressed and lab.attack.timing.total_ms == 1600, "Offset lab default")
	await check_braced_slash(lab)
	panel.select_style(Style.AXE)
	panel.distance.value = 1.9
	lab.playing = true
	var armed := await check_armed_study(lab)
	panel.select_style(Style.BODY)
	lab.restart()
	lab.playing = true
	await check_body_study(lab, armed)
	panel.select_style(Style.ROTATIONAL)
	lab.restart()
	var offset_clip = lab.model.overhead.clip
	panel.offset_swing.button_pressed = false
	check(lab.model.overhead.clip != offset_clip and lab.attack.timing.total_ms == 1600, "Compare at equal timing")
	panel.offset_swing.button_pressed = true
	check(lab.model.overhead.clip == offset_clip, "Restore offset swing")
	check(panel.hold_ms() == 200, "Default slow pull")
	var ready_hips: Node3D = lab.model.human.get_node("Hips")
	check(is_zero_approx(ready_hips.rotation.y), "Pelvis turned before the backswing")
	panel.bottom_hold.value = 0
	lab.playing = true
	while lab.playing:
		await physics_frame
	var baseline: int = lab.contact_tick
	check(baseline > 0 and lab.tick == 96, "Zero hold must preserve the offset swing")
	panel.reset()
	await check_slash(lab)
	panel.reset()
	await check_styles(lab)
	var attack := Melee.new("Warrior", lab.actor)
	for move in Timing.GREATAXE:
		var times := Timing.profile(G.Greataxe, move)
		check_profile(times)
		attack.start(G.Greataxe, move)
		check(attack.cooldown == Melee.attack_cooldown(G.Greataxe, false), "Inventory cooldown")
		panel.select_move(move)
		var overhead: bool = move == Move.OVERHEAD
		var clock := Timing.new(panel.LAB_OVERHEAD if overhead else times)
		var previous := Vector3.ZERO
		var speed := 0.0
		var low := Vector3.ZERO
		var hip_yaw := 0.0
		var chest_yaw := 0.0
		var rear_foot := Vector3.ZERO
		var grip_height := 0.0
		var held := 0
		var plant := {}
		lab.playing = true
		while lab.playing:
			await physics_frame
			check(clock.pose_at(lab.attack.progress) == lab.attack.pose_progress(true), "Preview drift")
			if overhead:
				var point: Vector3 = lab.model.human.weapon.to_global(Vector3.UP * 1.10)
				var distance := point.distance_to(previous)
				if lab.tick == 26:
					check(point.z > 1.0 and point.y < 0.45, "Missing low backswing behind hip")
				if lab._offset.holding:
					var human = lab.model.human
					var hips: Node3D = human.get_node("Hips")
					var chest: float = (hips.basis * lab.model.torso.basis).get_euler().y
					var rig: Skeleton3D = human.skeleton
					var foot := rig.to_global(rig.get_bone_global_pose(rig.find_bone("RightFoot")).origin)
					var grip: Vector3 = human.weapon.to_global(Vector3.DOWN * (human.grip_slide + human.spacing * 0.5))
					if held == 0:
						low = point
						hip_yaw = hips.rotation.y
						chest_yaw = chest
						rear_foot = foot
						grip_height = grip.y
					else:
						check(point.z > previous.z and point.x < previous.x, "Axe reversed during pull")
						check(distance > 0.004 and distance < 0.024, "Axe froze or jumped during pull")
						# Give the entry and exit ramps room to ease into the slow arc.
						if held >= 3 and held <= 10:
							check(distance < 0.011, "Axe rushed through low point")
					held += 1
					check(rear_foot.distance_to(foot) < 0.003, "Rear foot slipped during pull")
					check(low.distance_to(point) < 0.11 and lab.contact_tick < 0, "Blade lifted too soon")
					if held == 4:
						check(hips.rotation.y - hip_yaw > 0.13 and absf(chest - chest_yaw) < 0.03, "Hips must lead")
					if held == 12:
						check(hips.rotation.y - hip_yaw > 0.48 and chest - chest_yaw > 0.29, "Weak body turn")
						check(grip.y - grip_height > 0.15 and point.y - low.y < 0.05, "Axe should lag the hands")
				if lab.tick >= 36 and lab.tick <= 64:
					check(distance >= speed * 0.96, "Lost momentum at frame %d" % lab.tick)
				if lab.tick == 58:
					check(point.x > 0.35 and point.y > 2.4 and lab.contact_tick == -1, "Shoulder clearance")
				if lab.tick >= 60 and lab.tick <= 88:
					check_follow_through(lab, plant, point)
				if lab.tick >= 62 and lab.tick <= 73 and lab.tick != lab.contact_tick:
					check(point.x < previous.x and point.y < previous.y, "Cut turned back too early")
				previous = point
				speed = distance
		check(lab.contact_tick > 0 and lab.target.health == 90, "Expected one hit for move %d" % move)
		if overhead:
			check(held == 12 and lab.contact_tick == baseline + 12, "Hold duration or contact delay")
		check(lab.tick == (108 if overhead else 72) and not lab.attack.locks_movement(), "Recovery or frame count")
	attack.start(G.Sword, Move.LEFT)
	attack.advance(0.1)
	check(attack.timing == null and attack.pose_progress(true) == attack.progress, "Sword fallback")
	attack.start(G.Greataxe, Move.SWEEP)
	check(attack.timing == null, "Special attack fallback")
	panel.select_move(Move.OVERHEAD)
	panel._timings[1].value = 500
	check(lab.attack.timing.total_ms == 1700 and lab.tick == 0, "Edited windup")
	panel.bottom_hold.value = 300
	panel.save_timings()
	panel.reset()
	check(lab.attack.timing.total_ms == 1600 and panel.hold_ms() == 200, "Reset")
	panel.load_timings()
	check(lab.attack.timing.total_ms == 1700 and panel.hold_ms() == 300, "Reload")
	attack.start(G.Greataxe, Move.OVERHEAD)
	check(attack.timing.total_ms == 1200, "Edited shared defaults")
	panel.select_move(Move.LEFT)
	check(lab.attack.timing.total_ms == 1200, "Edited another direction")
	panel.select_move(Move.OVERHEAD)
	panel.step.emit()
	await physics_frame
	check(lab.tick == 1 and not lab.playing, "Single step")
	panel.speed.value = 0.25
	panel.toggle.emit()
	for i in 12:
		await physics_frame
	check(lab.tick == 4, "Slow motion")
	panel.speed.value = 1.0
	while lab.contact_tick < 0 and lab.playing:
		await physics_frame
	check(lab.contact_tick > 47, "Longer windup should delay contact")
	await physics_frame
	check(lab.tick == lab.contact_tick and lab.camera.v_offset > 0, "Impact hold and camera")
	panel.step.emit()
	await physics_frame
	check(lab.tick == lab.contact_tick + 1 and lab.target.model.position.length() > 0, "Step through contact")
	panel.distance.value = 2.8
	panel.travel.value = 0.25
	panel.toggle.emit()
	while lab.playing:
		await physics_frame
	check(lab.actor.position.z == -0.25, "Preview travel")
	check(lab.contact_tick == -1 and lab.target.health == 100 and lab.tick == 120, "Miss")
	check(lab.camera.v_offset == 0.0 and lab.target.model.position == Vector3.ZERO, "Feedback on miss")
	if not failed:
		print("PASS: low left recovery on hit and miss, heavy hit and longer miss into underhand, heavy from low guard, grip handoff and original cut timing, front foot push-off, rear-first landing, power bash, contact-only hop, stagger, original shaft bash from both grips, grip changes in both directions, low guard, steep hip-led backhand, deep backhand draw, missed light into underhand, jump on contact, miss into heavy, recoil into heavy, impact resistance, target sizes, combat guard, manual and automatic light cut, landing strike, high leap, jumping finisher, underhand combo, end grip, braking, braced slash, fixed reach, shared footwork, shoulder turn, continuous diagonal and front view, three legacy overhead styles, continuous hip-led pull, timing curves, four contacts, isolation, save/load, step, slow motion, hitstop and miss")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit(1 if failed else 0)
