extends SceneTree
## Measure the posed bones, including the root and character scaling applied by the game.

const Player := preload("res://player/player.tscn")
const Companion := preload("res://multiplayer/companion.gd")
const Model := preload("res://player/class_model.gd")
const Gear := preload("res://inventory/gear.gd")
const G := Gear.ITEMS
const OUTFIT := G.Shirt | G.Gloves | G.Pants | G.Shoes
const STEP := 1.0 / 60.0
const SIDES := ["Left", "Right"]

var failed := {}


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	if not ok and not failed.has(label):
		push_error(label)
		failed[label] = true


func run() -> void:
	for build in [
		["Warrior", {"height": 190, "fit": 88, "fat": 15}],
		["Mage", {"height": 205, "fat": 100}],
		["Rogue", {"gender": "Female", "height": 160, "fit": 100, "hair": "TwinBraids"}],
		["Warrior", {"gender": "Female", "height": 205, "fat": 100, "hair": "LongBraid"}],
		["Mage", {"gender": "Female", "hair": "LooseWaves"}],
	]:
		var role: String = build[0]
		var model := Model.new(role, build[1])
		var controller := Node3D.new()
		root.add_child(controller)
		controller.add_child(model)
		if role != "Warrior":
			model.human.wear(OUTFIT)
		check_breath(model)
		check_crouch(model)
		var walk := cycle(model, 3.4, false)
		var slow := cycle(model, 1.35, false)
		check(slow.y < walk.y and slow.z <= 7 and slow.z < walk.z,
				"Relaxed walk should lower rise and keep a natural number of steps")
		if model.appearance.gender == "Female":
			cycle(model, 1.8, false)
		var quiet := cycle(model, 1.65, true)
		var run_height := cycle(model, 6.5, false)
		check(quiet.x < walk.x - 0.1 and quiet.y < walk.y, role + " sneak should stay lower and bob less")
		check(run_height.z > walk.z and walk.z > quiet.z, role + " step cadence should follow pace")
		cycle(model, 3.4, false, Vector3(0, 1, 0.28).normalized())
		cycle(model, 1.65, true, Vector3(0, 1, -0.28).normalized())
		cycle(model, 1.65, true, Vector3(0.27, 1, 0).normalized())
		for sneak in [false, true]:
			check_steering(model, sneak, Vector3.RIGHT, 0.0)
			check_steering(model, sneak, Vector3.FORWARD, 1.75 if sneak else -1.75)
		controller.position = Vector3.ZERO
		model.rotation.y = 0.0
		transitions(model)
		model.human.wear(OUTFIT | G.Sword)
		check_breath(model)
		model.human.sheathed = true
		check_breath(model)
		model.human.sheathed = false
		for sneak in [false, true]:
			check_restart(model, sneak)
		controller.free()
	check_remote_takeoff()
	await check_incline()
	if failed.is_empty():
		print("PASS: foot plants, toe roll, gait timing, counter-rotation, restarts and co-op slope contact")
	quit(0 if failed.is_empty() else 1)


func bone(rig: Skeleton3D, name: String) -> Transform3D:
	return rig.global_transform * rig.get_bone_global_pose(rig.find_bone(name))


func check_crouch(model: Model) -> void:
	var rig := model.human.skeleton
	var held := bone(rig, "LeftFoot")
	var rear := bone(rig, "RightFoot")
	for sneak in [true, false]:
		var clearance := 0.0
		for i in 18:
			model.animate_motion(0.0, STEP, false, sneak)
			var ankle := bone(rig, "LeftFoot")
			var stepping := bone(rig, "RightFoot")
			check(ankle.origin.distance_to(held.origin) < 0.002, model.base_class + " shifted the supporting foot")
			check(model.stride.touchdown == -1, "Crouch toggle triggered a walking sound")
			clearance = maxf(clearance, stepping.origin.y - rear.origin.y)
		check(clearance > 0.02, "Rear shoe slid when toggling sneak")
		var back := bone(rig, "RightFoot").origin - rear.origin
		check(back.z > 0.15 if sneak else back.length() < 0.002, "Crouch step ended out of place")


# Return the highest hip position, vertical travel and number of contacts.
func cycle(model: Model, speed: float, sneak: bool, normal := Vector3.UP) -> Vector3:
	var rig := model.human.skeleton
	var controller := model.get_parent() as Node3D
	controller.position = Vector3.ZERO
	var label := "%s %s %s m/s %s " % [model.appearance.gender, model.base_class, speed, normal]
	var last := [Vector3.ZERO, Vector3.ZERO]
	var held := [false, false]
	var previous := -1
	var contacts := 0
	var plants := 0
	var flight := 0
	var low := INF
	var high := -INF
	var flex := 0.0
	var hip_roll := 0.0
	var head_roll := 0.0
	var check_walk: bool = model.appearance.gender == "Female" and not sneak and speed <= 1.95 and normal == Vector3.UP
	var velocity := Vector3.FORWARD * speed
	var travel := velocity
	travel.y = -velocity.dot(normal) / normal.y
	for tick in 218:
		controller.position += travel * STEP
		model.animate_motion(speed, STEP, false, sneak, 1.0, false, 0, velocity, null, normal)
		if tick < 38:
			continue
		high = maxf(high, model.position.y)
		low = minf(low, model.position.y)
		if check_walk:
			hip_roll = maxf(hip_roll, absf(bone(rig, "Hips").basis.orthonormalized().x.y))
			head_roll = maxf(head_roll, absf(bone(rig, "Head").basis.orthonormalized().x.y))
		var bottom := INF
		for i in 2:
			var foot := bone(rig, SIDES[i] + "Foot")
			var toes := bone(rig, SIDES[i] + "Toes")
			var heel := (foot * Vector3(0, -0.092, 0.068)).dot(normal)
			var tip := (toes * Vector3(0, -0.02, -0.074)).dot(normal)
			var ball := toes * Vector3(0, -0.02, 0)
			var flat := absf(heel) < 0.0001 and absf(ball.dot(normal)) < 0.0001
			if flat and held[i]:
				plants += 1
				var distance: float = last[i].distance_to(ball)
				check(distance < 0.002, label + "planted foot slid")
			held[i] = flat
			last[i] = ball
			var contact := minf(heel, tip)
			bottom = minf(bottom, contact)
			flex = maxf(flex, rig.get_bone_pose_rotation(rig.find_bone(SIDES[i] + "Toes")).get_angle())
			if model.stride.touchdown == i:
				check(contact < 0.002, label + "footstep sounded before landing")
				check(previous != i, label + "consecutive strikes on the same foot")
				previous = i
				contacts += 1
				if check_walk:
					var width := (foot.origin.x - controller.position.x) * (-1 if i == 0 else 1) / model.rig.scale.x
					check(width > 0.05 and width < 0.08, label + "footfall crossed or spread too wide")
				if speed == 3.4:
					var lead := bone(rig, SIDES[1 - i] + "Hand")
					var rear := bone(rig, SIDES[i] + "Hand")
					check(lead.origin.z < rear.origin.z, label + "arm should oppose the leading leg")
					var chest := bone(rig, "Torso")
					var hips := bone(rig, "Hips")
					check(chest.basis.x.z * hips.basis.x.z < 0, label + "hips and shoulders should counter-rotate")
		check(bottom > -0.002, label + "sole below floor")
		if bottom > 0.002:
			flight += 1
	check(contacts >= 5 and plants > 4, label + "too few ground contacts")
	if check_walk:
		check(hip_roll > 0.05 and head_roll < 0.02, label + "weight should transfer under a steady head")
	check(flex > 0.12, label + "toes never bent at push-off")
	if speed > 5.0:
		check(flight > 20, label + "missing sprint flight phase")
	elif speed == 3.4:
		check(flight > 5 and flight < 85, label + "jog should briefly leave the ground")
		check(model.right_forearm.rotation.x > 0.82, label + "jog needs a bent elbow")
	else:
		check(flight == 0, label + "walk and sneak need continuous support")
	return Vector3(high, high - low, contacts)


func check_steering(model: Model, sneak: bool, direction: Vector3, yaw_rate: float) -> void:
	var controller := model.get_parent() as Node3D
	var rig := model.human.skeleton
	var speed := 1.65 if sneak else 3.4
	var label := "%s %s m/s %s " % [model.base_class, speed, "shuffle" if yaw_rate == 0.0 else "bend"]
	var previous: Array[Vector3] = []
	var contacts := 0
	var slip := 0.0
	for tick in 186:
		model.rotation.y += yaw_rate * STEP
		var velocity := model.basis * direction * speed
		controller.position += velocity * STEP
		model.animate_motion(speed, STEP, false, sneak, 1.0, false, 0, velocity)
		if tick < 60:
			continue
		var soles: Array[Vector3] = []
		for side in SIDES:
			soles.append(bone(rig, side + "Foot") * Vector3(0, -0.092, 0.068))
			soles.append(bone(rig, side + "Toes") * Vector3(0, -0.02, -0.074))
		if not previous.is_empty():
			for i in soles.size():
				if absf(soles[i].y) < 0.0001 and absf(previous[i].y) < 0.0001:
					contacts += 1
					slip = maxf(slip, soles[i].distance_to(previous[i]))
		previous = soles
	check(contacts > 40, label + "too few planted frames")
	check(slip < 0.002, label + "heel or toe drifted %.1f mm" % (slip * 1000))


func check_incline() -> void:
	# Use the actual capsule and the companion's floor probe. A capsule's
	# contact point on a hill sits uphill from the player's origin.
	var ramp := StaticBody3D.new()
	ramp.rotation.x = 0.22
	var collision := CollisionShape3D.new()
	var deck := BoxShape3D.new()
	deck.size = Vector3(12, 1, 60)
	collision.shape = deck
	collision.position.y = -0.5
	ramp.add_child(collision)
	root.add_child(ramp)
	current_scene = ramp
	var player := Player.instantiate() as CharacterBody3D
	var guest := Companion.new({"name": "Guest", "base_class": "Rogue"}, Vector3.RIGHT * 2.0)
	root.add_child(player)
	root.add_child(guest)
	Input.action_press("move_forward")
	for tick in 220:
		if tick == 105:
			Input.action_press("sneak")
		if tick == 106:
			Input.action_release("sneak")
		await physics_frame
		var speed := Vector2(player.velocity.x, player.velocity.z).length()
		guest.update_target(player.position + Vector3.RIGHT * 2.0, 0.0, speed,
				false, player.sneaking, false, 0, 0, 0.0)
		if tick < 45:
			continue
		for actor in [player, guest]:
			var rig: Skeleton3D = actor.model.human.skeleton
			var contact := INF
			for side in SIDES:
				var heel := bone(rig, side + "Foot") * Vector3(0, -0.092, 0.068)
				var toe := bone(rig, side + "Toes") * Vector3(0, -0.020, -0.074)
				contact = minf(contact, minf(heel.dot(ramp.basis.y), toe.dot(ramp.basis.y)))
			var airborne: bool = actor.model.stride._run > 0.0 and actor.model.stride.touchdown < 0
			check(contact > -0.003 and contact < (0.07 if airborne else 0.003),
					actor.model.base_class + " lost contact on the ramp")
	check(player.position.y > 1.5 and guest.position.y > 1.5, "Players did not climb the ramp")
	Input.action_release("move_forward")
	player.queue_free()
	guest.queue_free()
	await preload("res://tests/audio_cleanup.gd").drain(self)


func check_breath(model: Model) -> void:
	var rig := model.human.skeleton
	for i in 60:
		model.animate_motion(0.0, STEP, false, false)
	var foot := bone(rig, "LeftFoot").origin
	var low := INF
	var high := -INF
	var low_arm := INF
	var high_arm := -INF
	for tick in 216:
		model.animate_motion(0.0, STEP, false, false)
		var chest := bone(rig, "Torso").origin.y
		var arm := bone(rig, "RightArm").origin.y
		low = minf(low, chest)
		high = maxf(high, chest)
		low_arm = minf(low_arm, arm)
		high_arm = maxf(high_arm, arm)
		check(foot.distance_to(bone(rig, "LeftFoot").origin) < 0.001, "Idle breath moved a planted foot")
	check(high - low > 0.009 and high - low < 0.021, "Missing or exaggerated chest movement")
	check(high_arm - low_arm > 0.01 and high_arm - low_arm < 0.024, "Missing or exaggerated shoulder lift")


func check_remote_takeoff() -> void:
	# Two jumps, three simulation ticks per packet. The sender landed
	# between packets so no grounded flag reaches this character.
	var guest := Companion.new({"name": "Guest", "base_class": "Rogue"}, Vector3.ZERO)
	root.add_child(guest)
	for bounce in 2:
		var previous := 0.0
		for tick in 45:
			if tick % 3 == 0:
				var phase := (tick + 1.0) / 45.0
				var y := 1.32 * 4.0 * phase * (1.0 - phase)
				guest.update_target(Vector3(0, y, -tick * 0.05 - bounce * 2.25), 0.0, 3.0,
						true, false, false, 0, 0, 0.0)
			guest._physics_process(STEP)
			var bend := guest.model.left_thigh.rotation.x
			check(absf(bend - previous) < 0.32, "Remote knee snapped on takeoff")
			if tick == 16:
				check(bend > 1.0, "Missed a second jump between network updates")
			previous = bend
	guest.free()


func check_restart(model: Model, sneak: bool) -> void:
	# Restart partway through the last step. Rewinding directly to the
	# walking phase used to snap a boot across the weapon stance.
	var rig := model.human.skeleton
	var controller := model.get_parent() as Node3D
	for gap in [13, 19, 25]:
		model.animate_motion(0.0, 0.6, false, sneak)
		var speed := 0.0
		var pace := 1.65 if sneak else 3.4
		for i in 44 + gap:
			speed = move_toward(speed, pace if i < 44 else 0.0, 24.0 * STEP)
			controller.position.z -= speed * STEP
			model.animate_motion(speed, STEP, false, sneak)
		var left := bone(rig, "LeftFoot").origin
		var right := bone(rig, "RightFoot").origin
		controller.position.z -= 0.4 * STEP
		model.animate_motion(0.4, STEP, false, sneak)
		check(left.distance_to(bone(rig, "LeftFoot").origin) < 0.045, "Left foot snapped on restart")
		check(right.distance_to(bone(rig, "RightFoot").origin) < 0.045, "Right foot snapped on restart")


func transitions(model: Model) -> void:
	var rig := model.human.skeleton
	var velocity := Vector3.ZERO
	var head := Vector3.ZERO
	var hand := Vector3.ZERO
	for direction: Vector3 in [Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT, Vector3.ZERO]:
		for tick in 54:
			velocity = velocity.move_toward(direction * 3.4, 24.0 * STEP)
			model.position += velocity * STEP
			model.animate_motion(velocity.length(), STEP, false, false, 1.0, false, 0, velocity)
			var wrist := bone(rig, "RightHand").origin - model.position
			var gaze := bone(rig, "Head").origin - model.position
			if not head.is_zero_approx():
				check(wrist.distance_to(hand) < 0.18, model.base_class + " arm snapped during a turn")
				check(gaze.distance_to(head) < 0.07, model.base_class + " head snapped during a turn")
			head = gaze
			hand = wrist
	check(is_zero_approx(model.gait) and model.stride.touchdown == -1, "Still walking after stop")
	for side in SIDES:
		var ankle := bone(rig, side + "Foot")
		check(absf((ankle * Vector3(0, -0.092, 0)).y) < 0.002, model.base_class + " foot left aloft")
