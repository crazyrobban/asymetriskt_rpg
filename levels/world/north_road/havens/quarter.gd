extends Node3D
## Local X is mirrored when a new layout switches the side of the road.
## Directions are in degrees for the street plans. A person faces north
## at zero. Fronts of shops and the carvings on stones face south at zero.

const Embers := preload("res://levels/world/north_road/havens/embers.gd")
const Sounds := preload("res://levels/world/north_road/havens/street_sounds.gd")
const Shift := preload("res://levels/world/north_road/havens/shift.gd")
const Craft := preload("res://levels/world/architecture.gd")
const Workshop := preload("res://levels/world/north_road/havens/workshop.gd")
const Roosts := preload("res://levels/world/north_road/havens/roosts.gd")
const Route := preload("res://levels/world/north_road/route.gd")

enum Preview { OFF, STREET, CLOSE }

var kind: String
var side: int
var hardship: int
var people: Array[Shift] = []
var rng: RandomNumberGenerator
var _townsfolk: RandomNumberGenerator
var _active := false
var _sounds: Sounds
var _shade: MultiMesh
var _fires: Array[Embers.Firelight] = []
var _plan: Route


func _init(plan: Route, site: Dictionary) -> void:
	_plan = plan
	kind = site.kind
	name = kind.capitalize().replace(" ", "") + "Quarter"
	side = site.side
	position = plan.route_point(site.point.y)
	hardship = Route.ZONES[Route.zone_at(position.z)].get("hardship", 0)
	_sounds = Sounds.new(self, kind, hardship)
	rng = plan.random_stream("lot/" + kind, hardship)
	_townsfolk = plan.random_stream("people/" + kind, hardship)


func point(x: float, z: float, y := 0.0) -> Vector3:
	return Vector3(x*side, y, z)


func belfry(church: Node3D) -> void:
	_sounds.bell = Sounds.source(church, Sounds.KNELL, Vector3(0, 13.47, -3.1), -11.0, 98.0, 21.0)
	_sounds.bell.pitch_scale = 0.897 if hardship == 2 else 1.08


func station(job: StringName, x: float, z: float, degrees: float, height := 1.54) -> Shift:
	var shift := _employ(job)
	shift.place(point(x, z), deg_to_rad(degrees * side))
	if job in Workshop.TOOLS:
		Workshop.install(shift, job)
	if height > 0.0:
		Craft.column(self, shift.position, 0.247, height, "Worker")
	return shift


func talk(x: float, z: float, degrees: float) -> void:
	var direction := Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(degrees))
	var one := station(&"talk", x, z, degrees)
	var two := station(&"talk", x+1.53*direction.x, z+1.53*direction.z, degrees+180)
	two.phase = one.phase
	two.partner = true


func errand(job: StringName, path: PackedVector2Array, speed := 1.29, pause := 2.25) -> Shift:
	var shift := _employ(job)
	for i in path.size():
		path[i].x *= side
	shift.follow(path, speed * _townsfolk.randf_range(0.92, 1.07),
			pause * _townsfolk.randf_range(0.86, 1.2), _townsfolk.randf())
	return shift


func procession(route: PackedVector2Array) -> void:
	for i in route.size():
		route[i].x *= side
	var offset := _townsfolk.randf()
	var beat := offset*21.7
	for rear: bool in [false, true]:
		var worker := _employ(&"bearer")
		worker.partner = rear
		worker.phase = beat
		var march := Shift.Procession.new(route, 0.776, 0.0, offset)
		march.pole = march.ARM if rear else -march.ARM
		worker.rounds = march
		worker._walk(0.0, 0.0, Vector3.INF)


func _employ(job: StringName) -> Shift:
	var shift := Shift.new(job, _townsfolk, hardship)
	add_child(shift, true)
	people.append(shift)
	return shift


func update(now: float, delta: float, at: Vector3, indoors := 0.0,
		guests := PackedVector3Array(), preview := Preview.OFF) -> void:
	var preparing := preview != Preview.OFF
	var observer := at - global_position
	# Include a full street beyond the furthest worker's draw distance.
	var extent := Shift.RELEASE + 65.0
	if observer.length_squared() > extent * extent:
		if _active:
			_sounds.stop()
			for worker in people:
				worker.dismiss()
			_active = false
			_shade.visible_instance_count = 0
		return
	if not preparing:
		_sounds.advance(now, delta, observer.length(), indoors)
	if not _shade:
		_shadows()
		for lamp in find_children("*", "OmniLight3D", true, false):
			if lamp is Embers.Firelight:
				_fires.append(lamp)
	for lamp in _fires:
		if lamp.global_position.distance_squared_to(at) < 54.0*54.0:
			lamp.advance(now)
	_active = true
	var visitors := PackedVector3Array()
	for guest in guests:
		visitors.append(guest - global_position)
	var spawned := false
	var count := 0
	for worker in people:
		# Stage skeleton allocation during a normal approach. Starting in
		# a town or arriving directly still shows the nearest people.
		var near := worker.position.distance_squared_to(observer) < 20.0 * 20.0
		if worker.step(now, delta, observer, preparing or near or not spawned, visitors):
			spawned = true
		if worker.actor:
			if preparing:
				# Exercise the near and far clothing without advancing a shift.
				worker.actor.detail.update(0.0 if preview == Preview.CLOSE else worker.position.distance_squared_to(observer))
			elif worker.rounds and indoors < 0.75 and worker.position.distance_squared_to(observer) < 64.0:
				_step_sound(worker, indoors)
			var distance := worker.position.distance_to(observer)
			if distance >= 102.0:
				continue
			var opacity := 0.53 * (1.0 - smoothstep(82.0, 102.0, distance))
			_shade.set_instance_custom_data(count, Color(opacity, 0.073, 0.0, 0.0))
			var base := worker.position + Vector3.UP*0.012
			var pose := Transform3D(Basis.from_scale(Vector3(0.55, 1.0, 0.37)), base)
			_shade.set_instance_transform(count, pose)
			count += 1
	_shade.visible_instance_count = count


func survey(space: PhysicsDirectSpaceState3D, query: PhysicsShapeQueryParameters3D) -> void:
	if _active:
		for worker in people:
			if worker.rounds:
				worker.survey(space, query)


func _step_sound(worker: Shift, indoors: float) -> void:
	var shoe := worker.actor.stride.touchdown
	if shoe < 0 or worker.rounds.speed < 0.37:
		return
	var rig := worker.actor.human.skeleton
	var foot := rig.find_bone("LeftFoot" if shoe == 0 else "RightFoot")
	var p := rig.to_global(rig.get_bone_global_pose(foot).origin)
	# The route already knows the surface under each shoe. No crowd raycasts.
	var ground := _plan.footstep_surface(p, Vector3.UP)
	var clips: Array = preload("res://player/footsteps.gd").CLIPS[ground]
	var index := (worker.seed_value + worker.footfalls) % clips.size()
	worker.footfalls += 1
	var level := -14.5 if worker.job in [&"patrol", &"limp"] else -18.5
	var pitch := 0.94 + 0.01 * (worker.seed_value % 15)
	Sounds.cue(self, clips[index], to_local(p), level - 16.0*indoors, 10.0, pitch)


func _shadows() -> void:
	var patches := MultiMeshInstance3D.new()
	patches.name = "FootShadows"
	var plane := PlaneMesh.new()
	var effect := ShaderMaterial.new()
	effect.shader = preload("res://assets/tavern/contact.gdshader")
	plane.material = effect
	_shade = MultiMesh.new()
	_shade.transform_format = MultiMesh.TRANSFORM_3D
	_shade.use_custom_data = true
	_shade.mesh = plane
	_shade.instance_count = people.size()
	patches.multimesh = _shade
	patches.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(patches)
