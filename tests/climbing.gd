extends SceneTree
## Drive the real player and court with physical key presses and isolated saves.

const PartyMember := preload("res://multiplayer/companion.gd")
const Slots := preload("res://characters/slots.gd")
const Court := preload("res://levels/rooftops/court.gd")
const Motion := preload("res://player/climbing/motion.gd")
const Sounds := preload("res://player/climbing/foley.gd")
const Prompt := preload("res://player/climbing/prompt.gd")
const PRACTICE := "res://levels/rooftops/practice.tscn"
const ARENA := "res://levels/block_practice.tscn"
const MENU := "res://menu/main_menu.tscn"

var saves := DirAccess.create_temp("climb")
var player: CharacterBody3D
var court: Court
var pose: Motion
var failed := false


func _initialize() -> void:
	run.call_deferred()
	create_timer(95.0).timeout.connect(func(): push_error("Climb test timed out"); quit(1))


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error("%s  (%s, move %d)" % [message, player.position, pose.move])
		failed = true


func key(code: Key, down: bool, shift := false) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	event.shift_pressed = shift
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func tap(code: Key) -> void:
	key(code, true)
	await frames(2)
	key(code, false)


func until(move: int, n := 110) -> bool:
	for i in n:
		if pose.move == move:
			return true
		await physics_frame
	check(false, "Did not reach move %d" % move)
	return false


func place(point: Vector3, yaw := 0.0) -> void:
	player.climb.reset()
	player.stamina.current = player.stamina.MAXIMUM
	player.position = point + Vector3.UP * 0.04
	player.velocity = Vector3.ZERO
	player.orbit.rotation.y = yaw
	player.model.rotation.y = yaw
	player.jumping = false
	player.reset_physics_interpolation()
	await frames(12)


func run() -> void:
	Slots.directory = saves.get_current_dir()
	# Start through either F6 or the release build's optional shortcut.
	var shortcut := "--rooftops" in OS.get_cmdline_user_args()
	change_scene_to_file(MENU if shortcut else PRACTICE)
	await scene_changed
	if shortcut and current_scene and current_scene.scene_file_path == MENU:
		await scene_changed
	if current_scene.scene_file_path != PRACTICE:
		push_error("Rooftop shortcut did not start the lesson")
		quit(1)
		return
	player = current_scene.player
	pose = player.climb.pose
	check(Slots.active.is_empty() and player.model.base_class == "Rogue", "Need an unsaved practice Rogue")
	if shortcut:
		check(not auto_accept_quit, "Rooftop audio cleanup did not hook window close")
		await frames(9)
		await tap(KEY_ESCAPE)
		await frames(20)
		current_scene.escape_menu.get_node("%Quit").pressed.emit()
		await scene_changed
		await frames(8)
		if current_scene.scene_file_path != MENU or not Slots.active.is_empty() or not auto_accept_quit:
			push_error("Leaving rooftop practice did not restore the main menu, selection or close behavior")
			quit(1)
			return
	for role: String in ["Warrior", "Mage", "Rogue"]:
		if Slots.create(Slots.CLASSES.find(role), role, role) != OK:
			quit(1)
			return
		change_scene_to_file(ARENA)
		await scene_changed
		await frames(4)
		player = current_scene.player
		pose = player.climb.pose
		var timer: Control = current_scene.get_node("HUD/NextImp")
		var actions: Control = current_scene.get_node("HUD/Controls")
		var guide: Control = current_scene.get_node("HUD/Guide")
		check(timer.position.y > guide.position.y + 90 and not timer.get_rect().intersects(actions.get_rect()),
				"Imp countdown overlaps the practice shortcuts")
		key(KEY_9, true)
		key(KEY_9, false)
		if role == "Rogue":
			await scene_changed
			break
		await frames(5)
		check(current_scene.scene_file_path == ARENA, "A non-Rogue entered the training route")
		court = Court.new()
		current_scene.add_child(court)
		await place(Vector3(0, Court.DECK, 2.92))
		await tap(KEY_CTRL)
		await tap(KEY_SPACE)
		check(not pose.active and player.is_on_floor(), "Only a Rogue can jump or lower")
	await frames(8)
	player = current_scene.player
	court = current_scene.get_node("Yard/KestrelCourt")
	pose = player.climb.pose
	check(current_scene.scene_file_path == PRACTICE, "9 did not open rooftop practice")
	check(not FileAccess.file_exists(Slots.slot_path(Slots.active.slot).path_join("inventory.json")),
			"Practice wrote its equipment to disk")
	await gallery()
	await timing()
	await practice_hints()
	await chord()
	for angle in [-44, 0, 44]:
		await cancelled_approach(angle)
	await contact_frame()
	await crossing()
	await second_roof()
	await obstructions()
	_remote_cues()
	check(not failed, "A climbing regression failed")
	key(KEY_9, true)
	key(KEY_9, false)
	await scene_changed
	if current_scene.scene_file_path != ARENA or not auto_accept_quit:
		push_error("9 did not restore Combat Practice and window close behavior")
		failed = true
	await preload("res://tests/audio_cleanup.gd").drain(self)
	if not failed:
		print("PASS: class gates, physical inputs, bounds, interruptions, timed kicks, retry, stealth and landing")
	quit(1 if failed else 0)


func gallery() -> void:
	key(KEY_W, true)
	key(KEY_SPACE, true)
	await frames(75)
	key(KEY_SPACE, false)
	key(KEY_W, false)
	check(pose.move == Motion.HANG and not player.is_on_floor(), "Holding Space climbed without a second press")
	check(not player.sneaking and not player.is_blocking and not player.hud.hotbar.visible, "Grounded actions still active")
	await pause_on_ledge()
	var equipment: int = player.gear.worn
	var sheathed: bool = player.model.human.sheathed
	Input.action_press("attack")
	Input.action_press("block")
	await tap(KEY_H)
	await tap(KEY_Q)
	check(player.attack.progress == 1.0 and not player.is_blocking and player.model.human.sheathed == sheathed,
			"A combat command used occupied hands")
	Input.action_release("attack")
	Input.action_release("block")
	player.set_controls_enabled(false)
	await tap(KEY_CTRL)
	await tap(KEY_SPACE)
	check(pose.move == Motion.HANG and not player.hud.visible, "Disabled controls accepted a climb command")
	player.set_controls_enabled(true)
	key(KEY_A, true)
	await frames(190)
	key(KEY_A, false)
	await frames(34)
	check(pose.move == Motion.HANG and player.position.x < -1.6 and player.position.x > -2.09,
			"Hand-over-hand travel must stop before either hand passes the corner")
	await tap(KEY_D)
	await until(Motion.HANG)
	check(player.position.x > -1.65 and not player.dodge.active, "Could not move back along the ledge")
	await tap(KEY_SPACE)
	await until(Motion.FREE)
	await frames(8)
	check(player.is_on_floor() and absf(player.position.y - Court.DECK) < 0.01,
			"Pull-up did not end on the gallery")
	check(player.gear.worn == equipment and player.model.human.sheathed == sheathed, "Climbing changed the loadout")
	check(current_scene.checkpoint and player.climb.near_edge, "Missing checkpoint or lower prompt")
	await tap(KEY_R)
	await frames(9)
	check(player.position.distance_to(Vector3.UP * Court.DECK) < 0.01, "Retry missed the middle of the deck")


func pause_on_ledge() -> void:
	var point := player.position
	for code: Key in [KEY_ESCAPE, KEY_I]:
		await tap(code)
		await frames(19)
		check(paused and not player.hud.visible, "Menu left climbing controls active")
		var phase := pose.phase
		await tap(KEY_R)
		await tap(KEY_9)
		await frames(4)
		check(phase == pose.phase and pose.move == Motion.HANG, "Practice shortcut interrupted a paused grip")
		await tap(KEY_ESCAPE)
		await frames(22)
		check(not paused and player.hud.visible and not player.hud.hotbar.visible, "Menu lost the climbing HUD")
		check(pose.move == Motion.HANG and point.distance_to(player.position) < 0.001, "Menu lost the grip")


func brace(toward: Key) -> void:
	key(toward, true)
	await tap(KEY_SPACE)
	await until(Motion.BRACE, 66)
	key(toward, false)


func timing() -> void:
	# A regular jump into the destination falls short even at the apex.
	key(KEY_D, true)
	key(KEY_SPACE, true)
	await until(Motion.BRACE, 65)
	key(KEY_D, false)
	key(KEY_A, true)
	await frames(23)
	check(pose.move == Motion.DROP and player.position.y + 1.94 < Court.EAST,
			"Held Space repeated a jump or reached the high roof")
	key(KEY_SPACE, false)
	await tap(KEY_SPACE)
	key(KEY_A, false)
	check(pose.move == Motion.DROP, "Late Space restarted the wall window")
	await frames(46)
	for wrong: Key in [KEY_A, KEY_W, KEY_NONE]:
		await place(Vector3.UP * Court.DECK)
		await brace(KEY_A)
		if wrong:
			key(wrong, true)
		await tap(KEY_SPACE)
		if wrong:
			key(wrong, false)
		check(pose.move == Motion.BRACE, "A non-away jump was accepted")
		await frames(18)
		check(pose.move == Motion.DROP, "A wrong press extended the timing window")
	# Turn the camera 90 degrees. A and D are now parallel to the wall.
	await place(Vector3.UP * Court.DECK, PI / 2.0)
	await brace(KEY_W)
	check(Prompt.away_key(player.orbit, player.climb.normal) == "S", "Wrong camera-relative prompt")
	await frames(15)
	key(KEY_S, true)
	await tap(KEY_SPACE)
	key(KEY_S, false)
	check(pose.move == Motion.KICK, "A valid late-window kick failed")
	await watch_flight()
	check(player.climb.ledge.wall == court.get_node("EastTower"), "Rotated kick missed the opposite roof")
	# The camera may rotate around a wall. It must not steer a held key or
	# reinterpret the opposite key before takeoff.
	await place(Vector3.UP * Court.DECK, -PI / 2.0)
	await brace(KEY_S)
	check(Prompt.away_key(player.orbit, player.climb.normal) == "W", "Backward approach changed controls")
	check(root.get_camera_3d().global_position.distance_to(player.orbit.global_position) > 2.0,
			"The wall pushed the camera through the Rogue")
	key(KEY_W, true)
	await tap(KEY_SPACE)
	key(KEY_W, false)
	await watch_flight()
	await tap(KEY_R)
	await frames(14)


func watch_flight() -> void:
	var camera := root.get_camera_3d()
	var nearest := INF
	for i in 82:
		await physics_frame
		nearest = minf(nearest, camera.global_position.distance_to(player.orbit.global_position))
		if pose.move == Motion.HANG:
			break
	check(pose.move == Motion.HANG and nearest > 2.0, "The camera lost the wall jump")


func practice_hints() -> void:
	var guide := current_scene.get_node("HUD/Guide")
	await place(Vector3(1.09, Court.DECK, 0.0))
	check(guide._step == guide.LINE_UP, "Off-centre takeoff was too far from the wall")
	await place(Vector3(0.38, Court.DECK, 0.31), PI / 4.0)
	check(guide._step == guide.KICK and guide._toward == "W+A", "Missing diagonal launch keys")
	key(KEY_W, true)
	await brace(KEY_A)
	key(KEY_W, false)
	await frames(9)
	var away := KEY_D if guide._away == "D" else KEY_S
	key(away, true)
	await tap(KEY_SPACE)
	key(away, false)
	await until(Motion.HANG)
	check(player.climb.ledge and player.climb.ledge.wall == court.get_node("EastTower"),
			"Following the diagonal prompt missed the high ledge")
	for reason in ["Release", "D with Space", "green bar", "red first"]:
		await tap(KEY_R)
		await frames(9)
		check(guide._feedback.is_empty(), "Retry kept the previous hint")
		var approach := KEY_D if reason == "red first" else KEY_A
		key(approach, true)
		key(KEY_SPACE, true)
		await frames(3)
		if reason != "Release":
			key(KEY_SPACE, false)
		await until(Motion.BRACE, 70)
		key(approach, false)
		await frames(5)
		if reason == "D with Space":
			await tap(KEY_SPACE)
		await until(Motion.DROP, 30)
		key(KEY_SPACE, false)
		await frames(9)
		check(reason in guide._feedback, "Wrong retry hint for %s (%s)" % [reason, guide._feedback])
	await tap(KEY_R)
	await frames(9)


func chord() -> void:
	# Two fingers do not always land on the same physics tick. Accept
	# either order during the window as long as both keys overlap.
	await place(Vector3.UP * Court.DECK)
	await brace(KEY_A)
	await frames(5)
	key(KEY_SPACE, true)
	await frames(3)
	key(KEY_D, true)
	await frames(2)
	key(KEY_SPACE, false)
	key(KEY_D, false)
	check(pose.move == Motion.KICK, "Jump just before away missed a valid chord")
	await until(Motion.HANG)
	# Releasing Space first or holding it too long cannot bank a kick.
	for hold in [false, true]:
		await place(Vector3.UP * Court.DECK)
		await brace(KEY_A)
		key(KEY_SPACE, true)
		await frames(2)
		if hold:
			await frames(6)
		else:
			key(KEY_SPACE, false)
		key(KEY_D, true)
		await frames(3)
		check(pose.move == Motion.BRACE, "An old or released tap turned into a kick")
		key(KEY_SPACE, false)
		key(KEY_D, false)
		await until(Motion.DROP, 20)
	# The grace between keys must not extend the end of the contact window.
	await place(Vector3.UP * Court.DECK)
	await brace(KEY_A)
	await frames(16)
	key(KEY_SPACE, true)
	await frames(3)
	key(KEY_D, true)
	await frames(2)
	check(pose.move == Motion.DROP, "Direction arrived after the window, but kicked")
	key(KEY_SPACE, false)
	key(KEY_D, false)


func cancelled_approach(angle: int) -> void:
	# Facing away, jump backwards then release the key before contact.
	# Follow the world camera through the handoff from the arm to the orbit.
	await place(Vector3.UP * Court.DECK, -PI / 2.0 + deg_to_rad(angle))
	key(KEY_S, true)
	await tap(KEY_SPACE)
	await frames(roundi((15 if angle == 0 else 40) / player.JUMP_RATE))
	key(KEY_S, false)
	check(player.climb.approaching and absf(player.shoulder.rotation.y) > 0.30,
			"Did not preview the backward approach")
	var eye := root.get_camera_3d()
	var previous := eye.global_basis.z
	var last := eye.global_position
	var max_swing := 0.0
	var max_travel := 0.0
	for i in 94:
		await physics_frame
		max_swing = maxf(max_swing, previous.angle_to(eye.global_basis.z))
		max_travel = maxf(max_travel, eye.global_position.distance_to(last))
		last = eye.global_position
		previous = eye.global_basis.z
	check(max_swing < 0.10 and max_travel < 0.48, "Camera snapped back on a cancelled approach")
	var camera := eye.global_basis.z.slide(Vector3.UP).normalized()
	check(player.is_on_floor() and not pose.active and camera.dot(player.orbit.global_basis.z) > 0.999,
			"The view stayed out of alignment with movement after a missed wall")


func contact_frame() -> void:
	# Trigger the second jump one physics tick before impact, when switching
	# directions still leaves enough inward momentum for the slide to collide.
	await place(Vector3.UP * Court.DECK)
	key(KEY_A, true)
	await tap(KEY_SPACE)
	for i in 65:
		await physics_frame
		if player.test_move(player.global_transform, Vector3.LEFT * 0.048):
			break
	key(KEY_A, false)
	key(KEY_D, true)
	await tap(KEY_SPACE)
	await until(Motion.KICK, 12)
	await until(Motion.HANG)
	var caught := player.position
	await frames(32)
	check(player.position.distance_to(caught) < 0.001, "Held launch direction moved the grip")
	key(KEY_D, false)
	await frames(2)
	await tap(KEY_D)
	check(pose.move == Motion.RIGHT, "A fresh sideways press was ignored")
	await tap(KEY_R)
	await frames(12)


func shared_ledge() -> void:
	# Two Rogues looking along the same wall should never share a camera
	# or have to steer in a new direction after one passes the other.
	var angle: float = player.orbit.rotation.y
	var peer := PartyMember.new({"name": "Lark", "base_class": "Rogue"},
			player.position + Vector3.BACK * 2.85)
	current_scene.add_child(peer)
	peer.update_target(peer.position, player.model.rotation.y, 0.0, true, false, false,
			0, 0, 0.0, false, pose.snapshot())
	await frames(24)
	var eye := root.get_camera_3d()
	var aim: Vector3 = player.orbit.global_position
	var chest := peer.global_position + Vector3.UP * 1.28
	var ray := Geometry3D.get_closest_point_to_segment(chest, eye.global_position, aim)
	check(chest.distance_to(ray) > 0.85 and peer.model.is_visible_in_tree(),
			"A nearby climber filled the side view")
	check(is_equal_approx(angle, player.orbit.rotation.y), "The shared camera changed movement direction")
	peer.queue_free()
	await frames(24)
	check(is_zero_approx(player.shoulder.rotation.y), "The camera stayed turned after the other Rogue left")


func crossing() -> void:
	await brace(KEY_A)
	key(KEY_D, true)
	await tap(KEY_SPACE)
	key(KEY_D, false)
	await frames(15)
	await tap(KEY_SPACE)
	check(pose.move == Motion.KICK, "An airborne press interrupted the launch")
	await until(Motion.HANG)
	check(not pose.wood and player.position.y > Court.DECK + 2.0, "Missed the stone tower")
	await shared_ledge()
	await tap(KEY_SPACE)
	await until(Motion.FREE)
	await frames(12)
	check(current_scene.crossed and player.is_on_floor() and absf(player.position.y - Court.EAST) < 0.01,
			"High tower has no walkable roof")
	key(KEY_D, true)
	await frames(29)
	key(KEY_D, false)
	await frames(12)
	check(player.position.x > 4.25 and player.is_on_floor(), "Could not walk across the roof")
	await tap(KEY_CTRL)
	check(not pose.active, "Allowed lowering from the centre of a roof")
	await place(Vector3(2.98, Court.EAST, 0), PI / 2.0)
	await tap(KEY_C)
	await tap(KEY_CTRL)
	await until(Motion.HANG)
	check(not player.is_on_floor() and not player.sneaking, "Lowering left the player grounded")
	check(root.get_camera_3d().global_position.distance_to(player.orbit.global_position) > 2.0,
			"The camera was inside the roof while lowering")
	await tap(KEY_CTRL)
	await until(Motion.FREE)
	await frames(7)
	check(player.model.crouch > 0.8, "The legs did not take the landing")
	await frames(9)
	check(current_scene.returned and player.sneaking and player.is_on_floor(), "Did not land in sneak")
	await tap(KEY_C)
	key(KEY_R, true, true)
	key(KEY_R, false, true)
	await frames(10)
	check(not current_scene.checkpoint and player.position.y < 0.01, "Full restart left a checkpoint")


func second_roof() -> void:
	# Sprint off the green crest, catch the red tower and walk on its roof.
	await place(Vector3(6.99, Court.EAST, 0))
	key(KEY_SHIFT, true)
	key(KEY_A, true)
	await frames(24)
	await tap(KEY_SPACE)
	await until(Motion.HANG)
	key(KEY_A, false)
	key(KEY_SHIFT, false)
	check(player.climb.ledge != null and player.climb.ledge.wall == court.get_node("WestTower"),
			"Could not cross to the second roof")
	await tap(KEY_SPACE)
	await until(Motion.FREE)
	key(KEY_A, true)
	await frames(40)
	key(KEY_A, false)
	await frames(10)
	check(player.is_on_floor() and player.position.x < -4.4 and absf(player.position.y - Court.WEST) < 0.01,
			"The red tower has no walkable roof")
	key(KEY_R, true, true)
	key(KEY_R, false, true)
	await frames(12)


func obstructions() -> void:
	var store: StaticBody3D = court.get_node("Storehouse")
	store.remove_from_group(&"climbable")
	key(KEY_W, true)
	await tap(KEY_SPACE)
	await frames(48)
	key(KEY_W, false)
	check(not pose.active, "Grabbed an unmarked wall")
	store.add_to_group(&"climbable")
	var roof := Court.Craft.solid(court, Vector3(0, 3.9, 2.93), Vector3(3.0, 0.2, 0.65), "LowRoof")
	await place(Vector3(0, 0, 5.57))
	key(KEY_W, true)
	await tap(KEY_SPACE)
	await until(Motion.BRACE, 48)
	await frames(5)
	key(KEY_W, false)
	check(pose.move == Motion.BRACE, "Grabbed a ledge with blocked headroom")
	roof.queue_free()
	await place(Vector3(0, 0, 3.98))
	key(KEY_W, true)
	await tap(KEY_SPACE)
	await until(Motion.HANG)
	key(KEY_W, false)
	store.queue_free()
	await frames(5)
	check(pose.move == Motion.DROP, "Removing a wall left the Rogue suspended")
	await frames(44)
	check(player.is_on_floor() and not pose.active, "Failed to recover after the wall disappeared")


func _remote_cues() -> void:
	# Two steps in the same direction. A lost packet between them hides the
	# one-frame hang and the next swing's first quarter. Duplicates are normal.
	var sounds := Sounds.new()
	current_scene.add_child(sounds)
	var heard: Array[StringName] = []
	sounds.played.connect(func(cue: StringName): heard.append(cue))
	var state := Motion.new()
	for t in [0.0, 0.3, 0.3, 0.7, 0.96, 0.33, 0.33, 0.85]:
		var data := Vector4(Motion.RIGHT, t, 1.81, 0.41)
		check(Motion.valid(data), "Rejected a valid shimmy")
		state.follow(data, 1.0)
		sounds.sync(state)
	check(heard == [&"grip", &"grip", &"grip", &"grip"], "Wrong cue count after a lost packet")
	for wrong in [Motion.DROP + 1, Motion.OVERHANG, Motion.OVERHANG + Motion.DROP, 1.5, INF]:
		check(not Motion.valid(Vector4(wrong, 0.1, 0, 0)), "Accepted an invalid climbing pose")
	check(not Motion.valid(Vector4(Motion.HANG, 1.1, 1.81, 0.41)), "Accepted an invalid animation phase")
	check(not Motion.valid(Vector4(Motion.HANG, 0.1, NAN, 0.41)), "Accepted an invalid ledge height")
