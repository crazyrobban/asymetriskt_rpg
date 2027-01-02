extends "res://tests/climbing.gd"
## Walk both streets from their normal visitor spawns. Real movement detects
## obstacles that would go unnoticed by a test starting on the marked plank.

const Road := preload("res://levels/world/north_road/north_road.gd")
const Lookout := preload("res://levels/rooftops/lookout.gd")

var road: Road
var landmark: Node3D


func _initialize() -> void:
	run.call_deferred()
	preload("res://tests/road_visit.gd").time_limit(self, 180, "Climbing routes")


func run() -> void:
	Slots.directory = saves.get_current_dir()
	if Slots.create(0, "Kite", "Rogue") != OK:
		quit(1)
		return
	road = load("res://levels/world/north_road/north_road.tscn").instantiate()
	road.world_seed = 681
	road.sanctuary = "highhaven"
	root.add_child(road)
	current_scene = road
	player = road.player
	pose = player.climb.pose
	while road.arriving:
		await process_frame
	await frames(12)
	await _market()
	var former: WeakRef = weakref(landmark)
	await road.generate(91273)
	await frames(12)
	check(not former.get_ref() and not pose.active and player.is_on_floor(), "Reroll kept a stale hold")
	await _market()
	player.reset_traversal()
	await preload("res://tests/road_visit.gd").at(road, road.plan.sanctuary_approach("dunmourn"))
	await _gate(-1)
	road.sanctuary = "dunmourn"
	await road.generate(681)
	await frames(12)
	await _gate(1)
	if not failed:
		print("PASS: both market approaches, reroll while hanging, mirrored south gates, underpasses and wall walks")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit(1 if failed else 0)


func _walk(yaw: float, limit: float, sprint := false, stop := true) -> void:
	var direction := Vector3.FORWARD.rotated(Vector3.UP, yaw)
	player.orbit.rotation.y = yaw
	if sprint:
		key(KEY_SHIFT, true)
	key(KEY_W, true)
	for i in 480:
		if landmark.to_local(player.global_position).dot(direction) >= limit:
			break
		await physics_frame
	check(landmark.to_local(player.global_position).dot(direction) >= limit, "Street obstructed at " + landmark.name)
	if sprint:
		key(KEY_SHIFT, false)
	if stop:
		key(KEY_W, false)
		await frames(22)


func _first_grip() -> void:
	check(Prompt.hint(player) == "Catch", "The first jump was not signposted")
	await tap(KEY_SPACE)
	await until(Motion.HANG)
	key(KEY_W, false)
	check(pose.wood, "Missed the wood grip on " + landmark.name)
	check(Prompt.hint(player).is_empty(), "A ground hint followed the Rogue up the wall")


func _market() -> void:
	landmark = road.get_node("Valley/highhaven/KestrelCourt")
	# Rerolling while hanging carries the previous sprint and jump costs.
	for tick in 510:
		if player.stamina.current >= player.stamina.MAXIMUM:
			break
		await physics_frame
	await _walk(0.0, -7.43, true)
	await _walk(-PI / 2.0, -0.9, true)
	# A sprint across town can leave too little stamina for a jump.
	await frames(60)
	await _walk(0.0, -5.7, false, false)
	await _first_grip()
	check(not pose.open_below, "Feet dangled in front of solid timber")
	check(player.climb.ledge and player.climb.ledge.wall == landmark.get_node("Storehouse"),
			"Market lane missed Kestrel Court")


func _gate(side: int) -> void:
	var district := road.get_node("Valley/dunmourn/CitadelQuarter")
	landmark = district.get_node("SouthLookout")
	check(district.side == side, "Missing mirror layout")
	# The patrol below and the Rogue above must both have room to move.
	var yaw := -side * PI / 2.0
	await place(landmark.global_position - Vector3.RIGHT * side * 4.5, yaw)
	await _walk(yaw, 4.1)
	check(player.is_on_floor() and not pose.active, "Patrol lane interrupted")
	await place(road.plan.sanctuary_approach("dunmourn"))
	await _walk(0.0, -0.92, true)
	physics_frame.connect(_watch_gate)
	await _walk(yaw, -5.39, false, false)
	physics_frame.disconnect(_watch_gate)
	await _first_grip()
	_check_overhang()
	await tap(KEY_SPACE)
	await until(Motion.FREE)
	await _walk(yaw, -0.18)
	check(absf(landmark.to_local(player.global_position).y - Lookout.STAGE) < 0.01, "Stage is not walkable")
	check(Prompt.hint(player) == ("A" if side > 0 else "D"), "Wrong approach key at the kickboard")
	await brace(KEY_A if side > 0 else KEY_D)
	await frames(9)
	var away := KEY_D if side > 0 else KEY_A
	key(away, true)
	await tap(KEY_SPACE)
	key(away, false)
	await until(Motion.HANG)
	_check_overhang()
	check(player.climb.ledge and player.climb.ledge.wall == landmark.get_node("WallWalk"), "Missed the rampart")
	await tap(KEY_SPACE)
	await until(Motion.FREE)
	await _walk(yaw, 8.6)
	check(player.is_on_floor() and absf(landmark.to_local(player.global_position).y - Lookout.WALK) < 0.01,
			"Could not walk along the rampart")
	await tap(KEY_CTRL)
	await until(Motion.HANG)
	_check_overhang()
	await tap(KEY_CTRL)
	await until(Motion.FREE)
	await frames(6)
	check(player.is_on_floor() and absf(landmark.to_local(player.global_position).y) < 0.01,
			"Failed to drop to the street")


func _watch_gate() -> void:
	var camera := root.get_camera_3d()
	if camera and not failed:
		check(camera.global_position.distance_to(player.orbit.global_position) > 2.4,
				"The gate furniture forced the camera into the Rogue")


func _check_overhang() -> void:
	var data := pose.snapshot()
	check(pose.open_below and Motion.valid(data), "Missing exposed beam pose")
	var remote := Motion.new()
	remote.follow(data, 0.2)
	check(remote.open_below and remote.wood and remote.move == Motion.HANG, "Guest missed the overhang")
	if not player.climb.ledge:
		return
	var edge = player.climb.ledge
	var rig: Skeleton3D = player.model.human.skeleton
	for name in ["LeftFoot", "RightFoot"]:
		var ankle := rig.to_global(rig.get_bone_global_pose(rig.find_bone(name)).origin)
		check((ankle - edge.lip).dot(edge.normal) > 0.39, "Boot braced against air")
