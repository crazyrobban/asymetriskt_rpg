extends SceneTree
## Exercise the same world, rigs and lighting as the player on the North Road.

const Visit := preload("res://tests/road_visit.gd")
const Road := preload("res://levels/world/north_road/north_road.gd")
const Route := preload("res://levels/world/north_road/route.gd")
const Quarter := preload("res://levels/world/north_road/havens/quarter.gd")
const Shift := preload("res://levels/world/north_road/havens/shift.gd")
const Crow := preload("res://levels/world/north_road/havens/crow.gd")
const Aftermath := preload("res://levels/world/north_road/havens/aftermath.gd")
const Workshop := preload("res://levels/world/north_road/havens/workshop.gd")
const Sounds := preload("res://levels/world/north_road/havens/street_sounds.gd")
const Slots := preload("res://characters/slots.gd")
const CENTERS := {"market": "highhaven", "smithy": "ashwick", "citadel": "dunmourn"}

var road: Road
var saved := DirAccess.create_temp("sanctuaries")
var failed := false


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func frames(count: int) -> void:
	for i in count:
		await process_frame


func run() -> void:
	Slots.directory = saved.get_current_dir()
	check(Slots.create(0, "Rook", "Warrior") == OK and Slots.select(0), "Could not create traveller")
	change_scene_to_file("res://menu/main_menu.tscn")
	await scene_changed
	# Let the menu and its preview viewports draw before choosing a trip.
	await frames(2)
	var visit: Button = current_scene.get_node("Actions/Tavern")
	var picker := visit.get_node("Sanctuaries")
	check(picker.destination().is_empty(), "Tavern should be the first choice")
	picker.get_node("Previous").pressed.emit()
	check(picker.destination() == "dunmourn", "Selection does not wrap to Dunmourn")
	visit.pressed.emit()
	await scene_changed
	road = current_scene
	while road.arriving:
		await process_frame
	check(road.sanctuary == "dunmourn" and road.spawn.origin.distance_to(
			road.plan.sanctuary_approach("dunmourn")) < 0.2, "Visit button lost starting point")
	await road.generate(667)
	await frames(9)
	var original := await _manifest()
	await _tour()
	var former: WeakRef = weakref(road._crows[0])
	await road.generate(681)
	await frames(8)
	check(not former.get_ref(), "Rerolled the terrain but left a stale perch")
	check(await _manifest() != original, "No variation between town layouts")
	await _tour()
	await road.generate(667)
	await frames(8)
	check(await _manifest() == original, "Replayed seed changed workplaces or people")
	if not failed:
		print("PASS: three sanctuaries, two layouts and a replay, grading, work, wounds, vigil, crows and visibility")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit(1 if failed else 0)


func _manifest() -> Array:
	var result := []
	# Ashwick's window includes Dunmourn. Gather once per owner, in the
	# same order regardless of which neighbour was ready first.
	for town in ["highhaven", "ashwick", "dunmourn"]:
		await Visit.at(road, road.plan.sanctuary_approach(town))
		var section := road.get_node("Valley/" + town)
		var total := 0
		for district in road.quarters:
			if not section.is_ancestor_of(district):
				continue
			total += 1
			result.append([district.kind, district.position, district.side])
			for worker in district.people:
				result.append([worker.job, worker.seed_value, worker.phase,
						worker.rounds.route if worker.rounds else worker.position])
		check(total == 5, "Expected five inhabited plots in " + town)
		for bird in road._crows:
			if section.is_ancestor_of(bird):
				result.append([bird.global_position, bird.refuge, bird.feeding, bird.crossing, bird.belfry])
	return result


func _visit(point: Vector3) -> void:
	await Visit.at(road, point)
	await frames(26)
	check(road.player.is_on_floor(), "Unsafe arrival at %s" % point)


func _tour() -> void:
	check(road.plan.sanctuary_approach("thornwood") == Vector3.INF, "Woodland became a sanctuary")
	check(Route.is_safe(-4800) and not Route.is_safe(-4799) and Route.is_safe(-6399), "Safety at the pass")
	var world: Environment = road.get_node("WorldEnvironment").environment
	var last := 1.31
	var faces := {}
	var crossings := [0, 0, 0]
	var perches := [0, 0, 0]
	var carrion := 0
	for kind: String in CENTERS:
		var town: String = CENTERS[kind]
		var point := road.plan.sanctuary_approach(town)
		await _visit(point)
		var section := road.get_node("Valley/" + town)
		for bird in road._crows:
			if not section.is_ancestor_of(bird):
				continue
			var zone := Route.zone_at(bird.global_position.z)
			var tier: int = Route.ZONES[zone].get("hardship", 0)
			if bird.feeding:
				carrion += 1
				check(tier == 2, "Feeding bird outside Dunmourn")
			elif bird.crossing:
				crossings[tier] += 1
				_flight(bird)
			else:
				perches[tier] += 1
		check(Route.AREAS[road.current_zone].id == town and Route.is_safe(point.z), "Wrong town entrance")
		check(last - world.adjustment_saturation > 0.27, "Atmosphere did not change at " + town)
		last = world.adjustment_saturation
		var place: Quarter = road.get_node("Valley/" + town + "/" + kind.capitalize() + "Quarter")
		check(road.get_node("HUD/Travel")._danger == "Safe", "Wrong HUD at " + town)
		road.route_map.locate(road.plan, point, 0.0)
		check(road.route_map._squares.size() == 3 and road.route_map._area == road.current_zone, "Map lost a town")
		await _visit(place.global_position)
		var jobs := []
		for worker in place.people:
			jobs.append(worker.job)
			check(worker.actor != null, "Missing resident at " + town)
			var face: Mesh = worker.actor.human.skeleton.get_node("Face").mesh
			if worker.job == &"mourner":
				check(face == preload("res://assets/havens/maren.res") and not faces.has(face),
						"Maren lost her own portrait")
			else:
				check(face != preload("res://assets/havens/maren.res"), "Shared grieving portrait")
				faces[face] = true
		if kind == "market":
			for job in [&"mend", &"cobbler", &"sweep", &"water", &"basket", &"sawyer", &"cook"]:
				check(job in jobs, "Missing market job " + str(job))
			await _market(place)
		elif kind == "smithy":
			_forge(place)
		else:
			check(jobs.count(&"guard") >= 5 and &"patrol" in jobs and &"limp" in jobs, "Missing watch or patients")
			_vigil(place)
		for other in road.quarters:
			if other != place:
				for worker in other.people:
					check(worker.actor == null, "Remote crowd left active")
		match kind:
			"market": await _well()
			"smithy": await _camp()
			"citadel": await _procession()
	check(carrion >= 6 and crossings.min() >= 2 and perches.min() >= 3, "Missing carrion or rooftop crows")
	# Walking back over the last col must restore the sunny grade.
	await _visit(road.plan.sanctuary_approach("highhaven"))
	check(not world.adjustment_enabled and is_equal_approx(world.adjustment_saturation, 1.0), "Grade stuck on return")


func _camp() -> void:
	var camp: Quarter = road.get_node("Valley/ashwick/RefugeQuarter")
	await _visit(camp.global_position)
	var guest := (camp.get_node("Supper") as Shift).actor
	var other := (camp.get_node("Warm") as Shift).actor
	check(guest != null and other != null and not camp._fires.is_empty(), "Missing campfire gathering")
	var rig := guest.human.skeleton
	for beat in [0.7, 3.42]:
		guest.work(beat, 0.05, 0.0, Vector3.ZERO, false)
		var spoon := guest.tool.global_position
		if beat < 1:
			var scoop := guest.fireside.bowl.to_local(spoon)
			check(Vector2(scoop.x, scoop.z).length() < 0.095 and scoop.y < 0.061, "Spoon missed stew")
		else:
			var skull := rig.get_bone_global_pose(rig.find_bone("Head"))
			var lips := rig.to_global(skull * Vector3(0, 0.086, -0.139))
			check(spoon.distance_to(lips) < 0.007, "Spoon missed lips")


func _well() -> void:
	var yard: Quarter = road.get_node("Valley/highhaven/WellQuarter")
	await _visit(yard.global_position)
	var shift: Shift = yard.get_node("Draw")
	var winch: Node3D = shift.get_node("Winch")
	var well: Node3D = yard.get_parent().get_node("VillageWell")
	check(winch.global_position.distance_to(well.global_position) < 0.002, "Crank detached from village well")
	var gear := shift.actor.windlass
	shift.actor.work(0, 0.05, 0, Vector3.ZERO, false)
	var raised := gear._pail.position.y
	var air := yard._sounds._loop
	check(air.playing and air.stream.loop and air.bus == &"SFX", "Silent fields")
	shift.actor.work(0.98, 0.05, 0, Vector3.ZERO, false)
	shift.actor.work(1.05, 0.05, 0, Vector3.ZERO, false)
	check(shift.actor.has_node("Winch"), "Crank does not sound as it turns")
	shift.actor.work(4.23, 0.05, 0, Vector3.ZERO, false)
	check(raised - gear._pail.position.y > 1.0, "Winch does not lower its pail")
	var knot := gear._rope.to_global(Vector3.DOWN)
	check(knot.distance_to(gear._pail.global_position) < 0.002, "Detached well rope")


func _procession() -> void:
	var pyres: Quarter = road.get_node("Valley/dunmourn/PyresQuarter")
	await _visit(pyres.global_position)
	var lead: Shift = pyres.get_node("Bearer")
	var rear: Shift = pyres.get_node("Bearer2")
	var march := lead.rounds as Shift.Procession
	var frame := lead.actor.tool
	check(frame.has_node("Shroud") and not rear.actor.tool, "Expected one shared burden")
	var moved := false
	for i in 145:
		var now := march.period*i/145
		march.locate(now)
		var observer := march.center + Vector3.UP*2.7
		var party := PackedVector3Array([march.center+Vector3(0.1, 0, -0.3)])
		for worker in [lead, rear]:
			worker.step(now, 0.05, observer, true, party)
		check(is_equal_approx(lead._avoid, rear._avoid), "Bearers stepped apart")
		moved = moved or absf(lead._avoid) > 0.52
		for worker: Shift in [lead, rear]:
			var end := 1.0 if worker.partner else -1.0
			var human := worker.actor.human
			var rig := human.skeleton
			for side: int in [-1, 1]:
				var wrist := rig.get_bone_global_pose(rig.find_bone("LeftHand" if side < 0 else "RightHand"))
				var palm := rig.to_global(wrist * human.grip_offset(side))
				var handle := frame.to_global(Vector3(side * 0.441, 0.243, end * 1.202))
				check(palm.distance_to(handle) < 0.02, "Lost grip on funeral bier")
	check(moved, "Party did not influence the funeral procession")


func _market(place: Quarter) -> void:
	var worker := place.people[0]
	var actor := worker.actor
	var cargo := actor.tool
	var start := worker.position
	await frames(217)
	check(start.distance_to(worker.position) > 0.17, "The fruit basket stood still")
	check(actor == worker.actor and cargo == actor.tool, "A travelling resident was rebuilt")
	var carrier := (place.get_node("Water") as Shift).actor
	var wave := carrier.greeting
	# Arrival is asynchronous. Let a previous greeting on the approach
	# finish and simulate a new visitor, regardless of the street clock.
	for i in 130:
		carrier.work(-13.0 + i * 0.1, 0.1, 0, Vector3(0, 0, -10), false)
	check(wave._ready, "Carrier never greeted a new visitor")
	for i in 9:
		carrier.work(i*0.1, 0.1, 0, Vector3(0, 0, -3.2), false)
	check(carrier.left_forearm.rotation.x > 1.37 and carrier.tool.visible, "Carrier did not use free hand")
	for i in 18:
		carrier.work(0.9+i*0.1, 0.1, 0, Vector3(0, 0, -3.2), false)
	check(not wave._ready and carrier.left_forearm.rotation.x < 0.61, "Repeated wave at the same visitor")
	for distance in [18.0, 14.0, 11.0]:
		actor.detail.update(distance*distance)
		check(actor.detail.reduced == (distance > 13.0), "Incorrect detail switch or hysteresis")
		check(actor.human.skeleton.get_node("Face").visible != actor.detail.reduced, "Both faces drawn")
		check(cargo.visible and cargo.transform.is_finite(), "Lost basket at distance")


func _forge(place: Quarter) -> void:
	var smith := (place.get_node("Smith") as Shift).actor
	smith.work(0.78, 0.05, 0, Vector3.ZERO, false)
	var up := smith.tool.position
	smith.work(1.12, 0.05, 0, Vector3.ZERO, false)
	check(up.distance_to(smith.tool.position) > 0.44, "Smith did not lift the hammer")
	check(Workshop.IRON.distance_to(smith.tool.position) < 0.003, "Hammer misses the anvil")
	check(smith.bench._source.playing and smith.bench._source.bus == &"SFX", "Silent hammer impact")


func _vigil(place: Quarter) -> void:
	_knell(place)
	var digger := (place.get_node("Sexton") as Shift).actor
	digger.work(1.34, 0.04, 0, Vector3.ZERO, false)
	check(digger.sexton._load.visible and absf(digger.tool.position.y + digger.position.y) < 0.04, "Shovel missed the soil")
	digger.work(2.07, 0.04, 0, Vector3.ZERO, false)
	check(digger.sexton._soil.visible and not digger.sexton._load.visible
			and digger.tool.position.y + digger.position.y > 0.65, "No earth cast on the fresh grave")
	var aftermath := place.get_node("Aftermath") as Aftermath
	var maren := (place.get_node("Mourner") as Shift).actor
	var medic := (place.get_node("Herbalist") as Shift).actor
	check(place.has_node("Memorial/Wreath") and place.has_node("Portcullis2")
			and place.has_node("EndWall") and place.has_node("SideWall"), "Missing walls, gate or memorial")
	check(aftermath.bodies.size() >= 20 and aftermath.birds.size() >= 3, "Unloaded corpse carts")
	check(medic.care.patient != null and medic.care.patient.job == &"wounded", "Dressing has no patient")
	maren.work(12.1, 0.04, 0, Vector3.ZERO, false)
	var lap := maren.grief._linen.position
	var drop: float = maren.grief._tears.get_shader_parameter("left_drop")
	maren.work(3.9, 0.04, 0, Vector3.ZERO, false)
	var face: MeshInstance3D = maren.human.skeleton.get_node("Face")
	check(face.material_overlay == maren.grief._tears
			and maren.grief._tears.get_shader_parameter("left_drop") < drop
			and maren.human.skeleton.get_node("Dirndl").visible, "Missing tear motion or dress")
	check(face.get_blend_shape_value(face.find_blend_shape_by_name("Blink")) > 0.95
			and maren.grief._linen.position.y > lap.y + 0.36, "Mourner did not close her eyes and wipe them")
	var preferences := root.get_node("Preferences")
	var original: bool = preferences.values.gore
	for enabled in [false, true, original]:
		preferences.values.gore = enabled
		preferences.applied.emit()
		for cloth in [aftermath._cloth, aftermath._contact, medic.care.patient.care._cloth]:
			check(cloth.get_shader_parameter("stains") == enabled, "Stains ignored the gore preference")
	var bird := aftermath.birds[0]
	bird._travel = 0.0
	bird._away = false
	bird._delay = 0.0
	bird._time = 0.36
	bird._rest()
	var tip := bird.to_local(bird.head.to_global(Crow.TIP))
	check(tip.distance_to(Crow.low_point()) < 0.0015 and bird.peck > 0.99, "Beak misses feeding mark")


func _flight(bird: Crow) -> void:
	var start := (2.0*bird._span - bird._phase) / bird._frequency
	var eye := bird.global_position + Vector3.UP*4
	bird.advance(start + bird._flight * 0.5 / bird._frequency, 0.3, eye, PackedVector3Array())
	check(bird.is_flying() and bird.wings[0].visible, "Crow never left roof")
	check((bird.feet.transform*Crow.ANKLE).distance_to(Crow.ANKLE) < 0.001, "Disconnected talons")
	bird.advance(start + (bird._flight+1.0) / bird._frequency, 0.3, eye, PackedVector3Array())
	check(not bird.is_flying() and bird._bird.position.distance_to(bird.refuge) < 0.001, "Missed far roof")


func _knell(place: Quarter) -> void:
	var sounds := place._sounds
	sounds.advance(Sounds.FIRST-0.1, 0.1, 0.0, 0.0)
	sounds.advance(Sounds.FIRST+0.1, 0.2, 0.0, 0.0)
	check(sounds.bell.playing and sounds.bell.bus == &"SFX", "Silent bell")
	var flock := 0
	for bird in road._crows:
		if bird.belfry == -1 or not place.is_ancestor_of(bird):
			continue
		flock += 1
		bird.advance(Sounds.FIRST+3.1, 0.3, place.global_position, PackedVector3Array())
		check(bird.is_flying() and bird._bird.position.y > 1.0, "Bird did not take wing after bell")
		bird.advance(Sounds.FIRST+10.1, 0.3, place.global_position, PackedVector3Array())
		check(not bird.is_flying() and bird._bird.position.is_zero_approx(), "Did not return to ridge")
	check(flock == 3, "Missing belfry flock")
