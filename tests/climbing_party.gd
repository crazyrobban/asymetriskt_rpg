extends "res://tests/party.gd"
## Real Highhaven and Dunmourn peers. Only the guest Rogue receives traversal input.
## The host and remaining guests must see the same animation and hear each cue once.

const Court := preload("res://levels/rooftops/court.gd")
const Lookout := preload("res://levels/rooftops/lookout.gd")
const Motion := preload("res://player/climbing/motion.gd")
const Sounds := preload("res://player/climbing/foley.gd")
const Companion := preload("res://multiplayer/companion.gd")

var climber: Node3D
var roof: Node3D
var local := false
var cues: Array[StringName] = []
var steps: Array[StringName] = []
var moves: Array[int] = []


func start_destination() -> void:
	session.launch(true, "dunmourn" if count == 3 else "highhaven")


func report_success() -> void:
	if count == 3:
		print("PASS: three players in Dunmourn, free-hanging pose, consecutive handholds and spatial cues")
		return
	print("PASS: %d peers in Highhaven, Rogue traversal, hand contact, spatial cues, stealth and independent cameras" % count)


func _tick() -> void:
	await physics_frame
	var move: int = climber.model.climb.move
	if moves.is_empty() or moves.back() != move:
		moves.append(move)


func _until(move: int, y := -1.0) -> bool:
	var timeout := create_timer(3.2)
	while timeout.time_left > 0.0:
		await _tick()
		if climber.model.climb.move != move:
			continue
		if y > 0.0 and absf(climber.position.y - roof.global_position.y - y) > 0.045:
			continue
		return true
	fail("Expected motion %d at %.2f, saw %s near %s" % [move, y, moves, climber.position - roof.global_position])
	return false


func _tap(action: StringName) -> void:
	if not local:
		return
	Input.action_press(action)
	await _tick()
	await _tick()
	Input.action_release(action)


func _hang(height: float, stage: String) -> bool:
	if not await _until(Motion.HANG):
		return false
	await create_timer(0.28).timeout
	if not climber.jumping or climber.sneaking or climber.is_blocking:
		fail("Hanging changed into a grounded action")
		return false
	if climber.model.climb.open_below != (count == 3):
		fail("Wrong support under the boots at " + stage)
		return false
	var rig: Skeleton3D = climber.model.human.skeleton
	for name in ["LeftHand", "RightHand"]:
		var wrist := rig.to_global(rig.get_bone_global_pose(rig.find_bone(name)).origin)
		if absf(wrist.y - roof.global_position.y - height) > 0.11:
			fail("A hand missed the %s ledge by %.3f m" % [stage, wrist.y - roof.global_position.y - height])
			return false
	return await sync_pose(stage)


func _sounds(node: Node) -> void:
	if node is Sounds:
		node.played.connect(func(cue: StringName): cues.append(cue))


func check_world() -> void:
	while not session._loading.is_empty():
		await process_frame
	var level: Node = lobby.level
	var player: CharacterBody3D = level.player
	local = player.model.base_class == "Rogue"
	if local:
		climber = player
		player.gear.toggle("Dagger")
		player.refresh_gear()
	else:
		for guest: Companion in lobby.companions.values():
			if guest.model.base_class == "Rogue":
				climber = guest
	if not climber:
		fail("Rogue missing from Highhaven")
		return
	climber.model.child_entered_tree.connect(_sounds)
	climber.footsteps.stepped.connect(func(surface): steps.append(surface))
	var index := session.players.keys().find(session.multiplayer.get_unique_id())
	if count == 3:
		await _lookout(level, player, index)
		return
	roof = level.get_node("Valley/highhaven/KestrelCourt")
	var start := Vector3(0, 0.08, 5.57) if local else Vector3(0.8 * index, 0.08, 7.79)
	player.position = roof.to_global(start)
	player.velocity = Vector3.ZERO
	player.orbit.rotation.y = 0.0 if local else 0.13
	player.reset_physics_interpolation()
	await create_timer(0.4).timeout
	if not await sync_pose("at the doors"):
		return
	if local:
		Input.action_press("move_forward")
		await _tap(&"jump")
	if not await _hang(Court.DECK, "gallery"):
		return
	if local:
		Input.action_release("move_forward")
		await _tap(&"move_right")
	if not await _until(Motion.RIGHT) or not await _hang(Court.DECK, "traverse"):
		return
	if local:
		await _tap(&"jump")
	steps.clear()
	if not await _until(Motion.PULL) or not await _until(Motion.FREE, Court.DECK):
		return
	if steps != [&"wood"]:
		fail("Expected one gallery contact, heard %s" % [steps])
		return
	if not await sync_pose("on the deck"):
		return
	if local:
		Input.action_press("move_forward")
		while player.position.z - roof.global_position.z > 0.53:
			await _tick()
		Input.action_release("move_forward")
		await create_timer(0.22).timeout
		Input.action_press("move_left")
		await _tap(&"jump")
	if not await _until(Motion.BRACE):
		return
	if local:
		Input.action_release("move_left")
		await create_timer(0.13).timeout
		Input.action_press("move_right")
		await _tap(&"jump")
		Input.action_release("move_right")
	if not await _until(Motion.KICK) or not await _hang(Court.EAST, "east tower"):
		return
	if local:
		await _tap(&"jump")
	steps.clear()
	if not await _until(Motion.PULL) or not await _until(Motion.FREE, Court.EAST):
		return
	if steps != [&"stone"]:
		fail("Expected one roof contact, heard %s" % [steps])
		return
	if not await sync_pose("on the tower"):
		return
	if local:
		await _tap(&"sneak")
		await create_timer(0.25).timeout
		await _tap(&"climb_down")
	if not await _until(Motion.LOWER) or not await _hang(Court.EAST, "return"):
		return
	if local:
		await _tap(&"climb_down")
	if not await _until(Motion.DROP) or not await _until(Motion.FREE, Court.DECK):
		return
	await create_timer(0.31).timeout
	if steps != [&"stone", &"wood"]:
		fail("Expected one wooden landing after the roof, heard %s" % [steps])
		return
	if not climber.sneaking or climber.model.human.sheathed or not climber.model.human.drawn_id:
		fail("Landing failed to restore stealth and weapon state")
		return
	if not local and (player.position.distance_to(roof.to_global(start)) > 0.11 or player.climb.active):
		fail("The Rogue moved another player")
		return
	if root.get_camera_3d() != player.get_node("Orbit/Shoulder/Camera3D"):
		fail("The observer lost their own camera")
		return
	if cues.count(&"wall") != 1 or cues.count(&"haul") != 3 or cues.count(&"timber") != 3 \
			or cues.count(&"grip") != 2 or cues.count(&"let_go") != 2:
		fail("Unexpected contact sounds %s in %s" % [cues, moves])
		return
	await sync_pose("landed")


func _lookout(level: Node, player: CharacterBody3D, index: int) -> void:
	var district := level.get_node("Valley/dunmourn/CitadelQuarter")
	roof = district.get_node("SouthLookout")
	var side: int = district.side
	var start := Vector3(-5.4 * side, 0.08, -0.76 * side) if local else Vector3(-7.3 * side, 0.08, index * 0.9)
	player.position = roof.to_global(start)
	player.velocity = Vector3.ZERO
	player.orbit.rotation.y = -side * PI / 2.0
	player.reset_physics_interpolation()
	await create_timer(0.42).timeout
	if not await sync_pose("at the gate"):
		return
	if local:
		Input.action_press("move_forward")
		await _tap(&"jump")
	if not await _hang(Lookout.STAGE, "loading bay"):
		return
	# Hold through three steps. Intermediate hangs last only one simulation
	# tick and can fall between network packets on the other two computers.
	if local:
		Input.action_release("move_forward")
		Input.action_press("move_right")
	if not await _until(Motion.RIGHT):
		return
	var limit := create_timer(3.0)
	while side * roof.to_local(climber.global_position).z < 0.12:
		if limit.time_left <= 0.0:
			fail("Consecutive handholds stalled")
			return
		await _tick()
	if local:
		Input.action_release("move_right")
	if not await _hang(Lookout.STAGE, "third grip"):
		return
	if cues.count(&"timber") != 7:
		fail("Expected one catch and six hand contacts, heard %s" % [cues])
		return
	await _tap(&"jump")
	if not await _until(Motion.PULL) or not await _until(Motion.FREE, Lookout.STAGE):
		return
	if climber.model.climb.open_below or cues.count(&"haul") != 1:
		fail("Free hang remained active after a pull-up or haul audio did not play once")
		return
	await sync_pose("above the gate")
