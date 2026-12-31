extends SubViewport
## Draw street, river and taproom materials before the shoulder camera
## takes over. The player's transform and the clock stay put.

const Journey := preload("res://interface/journey.gd")
const Geometry := preload("res://levels/world/geometry.gd")
const Heraldry := preload("res://levels/world/north_road/heraldry.gd")
const Route := preload("res://levels/world/north_road/route.gd")
const Highhaven := preload("res://levels/world/north_road/highhaven.gd")
const Village := preload("res://levels/world/settlement.gd")
const Budget := preload("res://levels/world/build_budget.gd")
const Quarter := preload("res://levels/world/north_road/havens/quarter.gd")
const Wayside := preload("res://levels/world/north_road/wayside.gd")
const Embers := preload("res://levels/world/north_road/havens/embers.gd")

# Local eye, yaw in degrees, vertical field of view, sunlight, far plane.
# A wide side view catches the distinct outfits at both corner tables.
const VIEWS := [
	[Vector3(0.74, 1.82, 12.7), 0, 63, true, 640],
	[Vector3(0.30, 1.87, 8.35), 0, 87, true, 22],
	[Vector3(0, 1.87, 2.1), 0, 103, true, 22],
	# The player crosses the light threshold before the shoulder camera.
	[Vector3(0.74, 1.87, 7.4), 0, 78, false, 640],
	[Vector3(0.74, 1.87, 6.2), 0, 78, false, 640],
	[Vector3(0, 1.87, 2.1), 0, 103, false, 22],
	[Vector3(0, 1.87, 5.3), 0, 74, false, 22],
	[Vector3(0, 1.87, 6.35), 180, 95, false, 640],
	[Vector3(0, 1.87, -2.35), 180, 90, false, 640],
	[Vector3(-1.5, 1.55, -2.1), 208, 94, false, 640],
	[Vector3(-5.1, 1.4, 1.5), 270, 93, false, 640],
	[Vector3(4.4, 1.85, 0.1), 90, 104, false, 640],
	[Vector3(0, 2.1, -3.8), 180, 90, false, 640],
	[Vector3(0, 1.85, 3.8), 180, 82, true, 22],
	[Vector3(0, 1.85, 7.8), 180, 86, true, 640],
]

# Cross the gates as well as looking out from the spawn point. Residents
# change their clothes mesh at close range and firelight affects the street.
# Keep Highhaven's samples for the view through the tavern door.
const STREETS := ["ashwick", "dunmourn", "highhaven"]
const STATIONS := [0.0, 9.0, 19.0, 34.0]

var _eye := Camera3D.new()
var _screen: Journey


func light_player(road: Node3D) -> void:
	# Only the player and sky exist here. Let the driver prepare their
	# materials while the worker threads are still sampling the landscape.
	_screen = road.journey
	size = Vector2i(320, 180)
	msaa_3d = road.get_viewport().msaa_3d
	render_target_update_mode = UPDATE_ALWAYS
	_eye.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_eye)
	_eye.global_transform = road.get_viewport().get_camera_3d().global_transform
	_eye.far = 0.25
	await RenderingServer.frame_post_draw
	_eye.far = 5.0
	# A fresh driver may spend seconds compiling all skin, hair and outfit
	# variants at once. Reveal only the visible pieces, a few per draw.
	var parts: Array[MeshInstance3D] = []
	for part in road.player.model.find_children("*", "MeshInstance3D", true, false):
		if part.is_visible_in_tree() and part.mesh:
			parts.append(part)
	for part in parts:
		part.hide()
	for i in parts.size():
		parts[i].show()
		if i % 3 == 0 or i + 1 == parts.size():
			_screen.advance(13 + 5 * i / parts.size())
			await RenderingServer.frame_post_draw
	render_target_update_mode = UPDATE_DISABLED
	await get_tree().process_frame


func prepare(road: Node3D) -> void:
	_screen.advance(66)
	await _screen.next_frame()
	# Draw street decals, firelight and the assembled party in the main
	# framebuffer. Some of these passes differ from the small preview.
	var spawn: Vector3 = road.spawn.origin
	var shoulder := road.get_viewport().get_camera_3d()
	_screen.show_world()
	_eye.reparent(road)
	_eye.make_current()
	_eye.global_transform = shoulder.global_transform
	# Split shaders for nearby clothing, buildings and distant scenery.
	# The lobby can process departures and readiness between draws.
	var planes := [2.4, 8.0, 17.0, 48.0]
	for i in planes.size():
		_eye.far = planes[i]
		await RenderingServer.frame_post_draw
		_screen.advance(68 + 2 * i)
	# The first step on dirt or snow draws the tracks material. Prime a
	# single footprint under the departure card and remove it immediately.
	var stamp: Vector3 = _eye.global_position - _eye.global_basis.z * 2.0 - Vector3.UP * 0.65
	road._tracks.plant(stamp, Vector3.UP, Vector3.FORWARD, &"dirt", 0)
	_eye.far = 640
	_eye.fov = 98
	await _crossings()
	var samples := Node3D.new()
	road.add_child(samples)
	for i in STREETS.size():
		var entry: Vector3 = road.plan.sanctuary_approach(STREETS[i])
		road.day.illuminate(entry.z, 0.0, 0.0)
		# Prepare the player's outfit in each region's light too.
		_eye.global_transform = shoulder.global_transform
		_screen.advance(75 + 4 * i)
		await _workshop()
		_screen.advance(76 + 4 * i)
		var districts: Array = road.quarters
		if not road.stream.contains(entry):
			districts = await _street_samples(road, samples, entry)
		# The northern checkpoint and brickworks sit well outside the
		# main square. Show their sentries and firelit materials as well.
		for district: Quarter in districts:
			if district.kind in ["pickets", "kilns"] and Route.zone_at(district.position.z) == Route.zone_at(entry.z):
				_eye.rotation_degrees = Vector3(-12, 0, 0)
				for distance in [47.0, 22.0, 8.0]:
					_eye.global_position = district.global_position + Vector3(0, 1.87, distance)
					var view := Quarter.Preview.CLOSE if distance < 10 else Quarter.Preview.STREET
					district.update(0, 0, _eye.global_position, 0, PackedVector3Array(), view)
					await RenderingServer.frame_post_draw
		for j in STATIONS.size():
			var point: Vector3 = road.plan.route_point(entry.z - STATIONS[j])
			_eye.global_position = point + Vector3.UP * 1.87
			if j == 0:
				# Draw the architecture before adding the animated crowd.
				_eye.rotation_degrees = Vector3(-12, 0, 0)
				await RenderingServer.frame_post_draw
				_screen.advance(77 + 4 * i)
			# Show the close outfits once even if a patrol starts far away.
			_stage_street(districts, point, Quarter.Preview.CLOSE if j == 1 else Quarter.Preview.STREET)
			for angle in [0, 90, 180, 270]:
				_eye.rotation_degrees = Vector3(-12, angle, 0)
				await RenderingServer.frame_post_draw
			if j < 2:
				_screen.advance(78 + 4 * i + j)
		if STREETS[i] != "highhaven":
			for piece in samples.get_children():
				piece.free()
	road._tracks.clear()
	shoulder.make_current()
	_eye.reparent(self)
	_eye.make_current()
	render_target_update_mode = UPDATE_ALWAYS
	_screen.advance(88)
	# Prime water and tavern shaders even for a start outside Highhaven.
	# No terrain beyond the resident strips is needed for either pass.
	var ford: Vector2 = road.plan.crossings[0]
	if not road.stream.contains(Vector3(0, 0, ford.y)):
		var ground := preload("res://levels/world/terrain.gd")
		ground.water(samples, road.plan.river_z.bind(ford), 86, road.get_node("RiverReflection"))
	road.day.illuminate(ford.y, 0.0, 0.0)
	_eye.global_position = road.plan.route_point(ford.y + 11.0) + Vector3.UP * 1.87
	_eye.rotation_degrees = Vector3(-14, 0, 0)
	await RenderingServer.frame_post_draw
	road.day.illuminate(road.tavern.global_position.z, 0.0, 0.0)
	# Draw the local outfit in overlapping firelight while the sun is off.
	# Otherwise a fields start first compiles this variant in the doorway.
	for i in 3:
		Embers.lamp(samples, spawn + Vector3.UP * 1.5, 3.0, 0.4)
	await _room(road)
	samples.free()
	_stage_street(road.quarters, spawn)
	road.day.illuminate(spawn.z, 0.0, 0.0)
	render_target_update_mode = UPDATE_DISABLED
	_screen.advance(96)
	await get_tree().process_frame


# Distant props first enter the frustum without local lights. The bridge
# deck clips at the waterline, and the cave uses untextured vertex colour.
# Draw those exact materials on two small samples under the arrival card.
func _crossings() -> void:
	var stage := Node3D.new()
	_eye.add_child(stage)
	stage.position = Vector3(0, 55, -200.0)
	var props := Geometry.new()
	props.box(Vector3.ZERO, Vector3.ONE, Color.WHITE)
	props.place(stage, "Rock", Vector3.LEFT)
	props.place(stage, "Bridge", Vector3.RIGHT, true)
	Heraldry.banner(stage, Vector3(0, 1, 0), Vector2(0.7, 1.0), Heraldry.RIDGE)
	Wayside.light_fire(stage, Vector3(0, -1.5, 0), 0.83)
	await RenderingServer.frame_post_draw
	stage.position = Vector3(0, 0, -6.0)
	Embers.lamp(stage, Vector3.UP, 8.0, 0.48)
	await RenderingServer.frame_post_draw
	stage.free()


func _workshop(boulder: Mesh = null) -> void:
	# The first hammer blow and saw stroke happen after the town clock
	# starts. Draw their short bursts here without making the workers act.
	var effects := Node3D.new()
	_eye.add_child(effects)
	effects.position = Vector3(0, -0.5, -2.0)
	if boulder:
		# Looking out of the taproom can draw distant scree without sun
		# or lanterns. Use an instance, as in the actual vegetation tiles.
		var sample := MultiMeshInstance3D.new()
		sample.multimesh = MultiMesh.new()
		sample.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		sample.multimesh.mesh = boulder
		sample.multimesh.instance_count = 1
		sample.multimesh.set_instance_transform(0, Transform3D.IDENTITY)
		sample.position = Vector3(0, 6, -42)
		effects.add_child(sample)
	Embers.plume(effects, Vector3.ZERO, 0.35, 1.1, true)
	Embers.plume(effects, Vector3.FORWARD * 116.0, 1.1, 11.0)
	for dust in [false, true]:
		var burst := Embers.sparks(effects, Vector3.ZERO, dust)
		burst.process_mode = PROCESS_MODE_ALWAYS
		burst.preprocess = 0.06
		burst.emitting = true
	await RenderingServer.frame_post_draw
	Embers.flame(effects, Vector3.LEFT, 0.2)
	Wayside.light_fire(effects, Vector3.RIGHT, 0.8)
	Embers.lamp(effects, Vector3.ZERO, 1.0, 0.6)
	await RenderingServer.frame_post_draw
	effects.queue_free()


# Stage only the distinct outfits and buildings for the current view.
# The taproom looks onto the lit square. Include its lanterns and stalls
# when the inn is absent, without generating the rest of the section.
func _street_samples(road: Node3D, preview: Node3D, entry: Vector3) -> Array[Quarter]:
	var districts: Array[Quarter] = []
	var index := Route.zone_at(entry.z)
	for site in road.plan.sites:
		if Route.zone_at(site.point.y) != index:
			continue
		if site.kind not in Route.APPROACH and site.kind not in ["pickets", "kilns"]:
			continue
		if site.kind == "market":
			var square: Vector3 = road.plan.route_point(site.point.y)
			var village := Village.new()
			village.prepare(preview, road.plan.seed_value)
			await Highhaven.new().build(preview, village, square, site.side,
					road.plan.random_stream("market", index), road.tavern, Budget.new())
		districts.append(await road.district(preview, road.plan, site))
	return districts


func _stage_street(districts: Array, point: Vector3, view := Quarter.Preview.STREET) -> void:
	for district: Quarter in districts:
		district.update(0.0, 0.0, point, 0.0, PackedVector3Array(), view)


func _room(road: Node3D) -> void:
	var inn: Node3D = road.tavern
	var sun: DirectionalLight3D = road.get_node("Sun")
	var lit := sun.visible
	inn.preview_room(true)
	for i in VIEWS.size():
		var view: Array = VIEWS[i]
		if sun.visible and not view[3]:
			# Street smoke and fire are also visible through the open doors
			# when the interior suppresses directional light.
			sun.hide()
			_eye.far = 640
			await _workshop(road._plants.meshes.Boulder)
		sun.visible = view[3]
		_eye.global_transform = inn.global_transform * Transform3D(Basis(Vector3.UP, deg_to_rad(view[1])), view[0])
		_eye.fov = view[2]
		_eye.far = view[4]
		await RenderingServer.frame_post_draw
		_screen.advance(89 + 6 * i / (VIEWS.size() - 1))
	inn.preview_room(false)
	sun.visible = lit
