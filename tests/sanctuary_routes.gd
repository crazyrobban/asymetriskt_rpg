extends SceneTree
## Build just the streets and their real colliders. Sample whole errands and
## force a passer-by to approach from each side. Pass -- 250 for a longer run.

const Road := preload("res://levels/world/north_road/north_road.gd")
const Route := preload("res://levels/world/north_road/route.gd")
const Landmarks := preload("res://levels/world/north_road/landmarks.gd")
const Quarter := preload("res://levels/world/north_road/havens/quarter.gd")
const Shift := preload("res://levels/world/north_road/havens/shift.gd")
const CASES := [667, 669, 681, 42, 607, 3460, 3451, 4559, 45693, 91273, 128, 5501, 7856, 8327]

var _check := PhysicsShapeQueryParameters3D.new()
var _sweep := PhysicsShapeQueryParameters3D.new()
var _shape := CapsuleShape3D.new()
var _tested := 0
var _seed := 0
var _failed := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var seeds: Array = CASES.duplicate()
	var args := OS.get_cmdline_user_args()
	if not args.is_empty() and args[0].is_valid_int():
		var candidate := 6
		for i in args[0].to_int():
			while candidate in CASES:
				candidate += 157
			seeds.append(candidate)
			candidate += 157
	_shape.height = 1.86
	_check.shape = _shape
	_check.collision_mask = 1
	_sweep.shape = CapsuleShape3D.new()
	_sweep.shape.height = _shape.height
	_sweep.collision_mask = 1
	var sides := {}
	for value in seeds:
		_seed = value
		var plan := Route.new(_seed)
		var land := Node3D.new()
		root.add_child(land)
		var inns: Dictionary[String, Road.Inn] = {}
		for town: String in Road.Inn.PLOTS:
			inns[town] = Road.Inn.new(plan, town)
			land.add_child(inns[town])
		var districts: Array[Quarter] = []
		for i in Route.ZONES.size():
			var profile: Dictionary = Route.ZONES[i]
			if profile.type != "Sanctuary":
				continue
			var zone := Node3D.new()
			zone.name = profile.id
			land.add_child(zone)
			await Landmarks.new().build(zone, plan, i, inns.highhaven)
			districts.append_array(await Road.populate(zone, plan, i))
			if zone.name != &"highhaven":
				inns[String(zone.name)].furnish(zone)
		await physics_frame
		await physics_frame
		for id: String in Route.Biomes.STOPS:
			if not id.is_empty():
				_arrivals(plan, id)
		for inn in inns.values():
			_tavern_approach(inn)
		for town in districts:
			sides[town.kind + str(town.side)] = true
			for worker in town.people:
				if worker.rounds:
					_route(worker, town)
				else:
					_post(worker, town)
		land.free()
		await process_frame
		if _failed:
			break
	for kind in Route.DISTRICTS.CENTERS:
		if not sides.has(kind+"1") or not sides.has(kind+"-1"):
			_fail("Missing mirrored layout for " + kind)
	if not _failed:
		print("PASS: %d layouts, %d workplace, route and sidestep samples" % [seeds.size(), _tested])
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit(1 if _failed else 0)


func _arrivals(plan: Route, town: String) -> void:
	_shape.radius = 0.41
	var party := PackedVector3Array()
	for seat in range(-1, 4):
		var spot := plan.sanctuary_approach(town, seat)
		_tested += 1
		if not spot.is_finite() or not Route.is_safe(spot.z):
			_fail("Unsafe arrival at " + town)
			continue
		_check.transform = Transform3D(Basis.IDENTITY, spot + Vector3.UP*0.994)
		if not root.world_3d.direct_space_state.intersect_shape(_check, 1).is_empty():
			_fail("Blocked arrival at %s seat %d" % [town, seat])
		if seat >= 0:
			for other in party:
				if spot.distance_to(other) < 1.21:
					_fail("Overlapping seats in " + town)
			party.append(spot)


func _tavern_approach(inn: Road.Inn) -> void:
	_shape.radius = 0.41
	var doorstep := inn.THRESHOLD + Vector3.BACK
	if not inn.room or not inn.near_door(doorstep):
		_fail("Missing tavern entrance in " + inn.town)
		return
	var street := inn.arrival(-1)
	for step in 19:
		var feet := street.lerp(inn.to_global(doorstep), step / 18.0)
		_check.transform = Transform3D(Basis.IDENTITY, feet + Vector3.UP * 0.994)
		_tested += 1
		for hit in root.world_3d.direct_space_state.intersect_shape(_check, 1):
			_fail("Approach to %s blocked by %s" % [inn.title, hit.collider.get_path()])


func _post(worker: Shift, town: Quarter) -> void:
	_shape.radius = 0.378
	var spots := [Vector3.ZERO]
	if worker.job in [&"cook", &"sawyer", &"smith"]:
		spots.append(Vector3(0, 0, -0.619))
	if worker.job == &"sawyer":
		spots.append_array([Vector3(-1.48, 0, -0.651), Vector3(-0.69, 0, -0.633)])
	for point: Vector3 in spots:
		_check_at(worker, town, worker.to_global(point))


func _route(worker: Shift, town: Quarter) -> void:
	_shape.radius = 0.51 if worker.job in [&"water", &"limp"] else 0.421
	var rounds := worker.rounds
	var steps := ceili(rounds.period*5.0)
	for i in steps:
		var t := rounds.period*i/steps
		rounds.locate(t)
		var p := rounds.foot
		_check_at(worker, town, town.to_global(Vector3(p.x, 0, p.y)))
		if rounds is Shift.Procession:
			_load(worker, town)
		for other in town.people:
			if not other.rounds or worker == other:
				continue
			other.rounds.locate(t)
			if other.rounds.foot.distance_to(p) < 0.77:
				_fail("%s and %s share a lane in %s" % [worker.name, other.name, town.kind])
	# Stand directly in the path with each shoulder forward in turn. Use
	# the live clearance check and verify its result against a second shape.
	var space := root.world_3d.direct_space_state
	for side in [-1, 1]:
		worker.dismiss()
		for i in ceili(rounds.period*10):
			var t := i*0.1
			rounds.locate(t)
			var passer := Vector3(rounds.foot.x, 0, rounds.foot.y)
			passer += Vector3(side*0.13, 0, -0.55).rotated(Vector3.UP, rounds.bearing)
			worker._walk(t, 0.0, passer)
			worker.survey(space, _sweep)
			worker._walk(t, 0.1, passer)
			_check_at(worker, town, worker.global_position)


func _load(worker: Shift, town: Quarter) -> void:
	var march := worker.rounds as Shift.Procession
	# Both bearers sidestep together. Sweep the width of the frame,
	# including the full offset in each direction and the curved turns.
	if worker.partner:
		return
	_shape.radius = 0.598
	for lane: int in [-1, 0, 1]:
		for z in [-1.22, -0.61, 0.0, 0.61, 1.22]:
			var p := march.center + Vector3(lane*Shift.STEP, 0, z).rotated(Vector3.UP, march.bearing)
			_check_at(worker, town, town.to_global(p))
	_shape.radius = 0.421


func _check_at(worker: Shift, town: Quarter, feet: Vector3) -> void:
	_tested += 1
	_check.transform = Transform3D(Basis.IDENTITY, feet + Vector3.UP*0.994)
	for hit in root.world_3d.direct_space_state.intersect_shape(_check, 6):
		var body: Node3D = hit.collider
		if not worker.rounds:
			# Stationary workers have a body at their post, plus their own bench.
			var delta := body.global_position - worker.global_position
			if worker.is_ancestor_of(body) or Vector2(delta.x, delta.z).length() < 0.017:
				continue
		_fail("%s in %s meets %s at %s" % [worker.name, town.kind, body.get_path(), feet])


func _fail(reason: String) -> void:
	if not _failed:
		push_error("Seed %d. %s" % [_seed, reason])
	_failed = true
