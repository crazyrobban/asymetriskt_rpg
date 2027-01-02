extends RefCounted
## Roll each patrol once per journey. Separate streams keep landmarks, crops,
## camp occupancy and wolves independent of one another and of visit order.

const Route := preload("res://levels/world/north_road/route.gd")
enum Kind { WOLF, BANDIT, ARCHER }
const CAMPSIDE := [Vector3(-1.22, 0, 0.62), Vector3(1.21, 0, 0.36), Vector3(0.13, 0, 2.48)]
const MIN_GAP := 88.0
const MIN_ROAD := 47.0
const MAX_ROAD := 82.0


class Post:
	var kind: Kind
	var point: Vector3
	var heading: float
	var camp: int
	var asleep := false

	func _init(type: Kind, p: Vector3, facing: Vector3, site := -1) -> void:
		kind = type
		point = p
		heading = atan2(p.x - facing.x, p.z - facing.z)
		camp = site


var posts: Array[Post] = []


func _init(route: Route) -> void:
	# Leave either tent free some nights, but never empty the entire road.
	var camps: Array[int] = []
	for i in route.sites.size():
		if route.sites[i].kind == "camp":
			camps.append(i)
	if not camps.is_empty():
		var occupied := route.random_stream("outlaws", 0).randi_range(0, camps.size() - 1)
		for i in camps.size():
			_camp(route, camps[i], i == occupied)
	var first_wolf := posts.size()
	for zone in Route.ZONES.size():
		var area: Dictionary = Route.ZONES[zone]
		if area.type == "Sanctuary":
			continue
		var rng := route.random_stream("wolves", zone)
		var count := rng.randi_range(1, 2) + int(not area.fields)
		for attempt in 224:
			if count == 0:
				break
			var z := -zone * Route.LENGTH - rng.randf_range(105.0, Route.LENGTH - 85.0)
			# The pass walls, fenced lots, bridges and junctions stay free.
			if absf(route.site_at(z).point.y - z) < 47.0:
				continue
			var side := -1 if rng.randi() % 2 else 1
			var x := route.road_x(z) + side * rng.randf_range(MIN_ROAD, MAX_ROAD) * route.road_stretch(z)
			if route.trail_distance(x, z) < MIN_ROAD:
				continue
			if _wolf(route, x, z, route.route_point(z)):
				count -= 1
	for trail in route.byways:
		var rng := route.random_stream("trail wolves", trail.side)
		var count := rng.randi_range(1, 2) + int(trail.profile.danger == "High")
		var path := trail.road
		for attempt in 240:
			if count == 0:
				break
			var d := rng.randf_range(215.0, path.get_baked_length() - 215.0)
			var foot := path.sample_baked(d)
			var normal := (path.sample_baked(d + 1.0) - path.sample_baked(d - 1.0)).normalized().orthogonal()
			var mark := foot + normal * rng.randf_range(MIN_ROAD, MAX_ROAD) * (-1 if rng.randi() % 2 else 1)
			if absf(mark.x) < 139.0 or absf(mark.x) > 206.0 or trail.distance_to_road(mark.x, mark.y) < MIN_ROAD:
				continue
			if _wolf(route, mark.x, mark.y, trail.point(foot)):
				count -= 1
	# Roll after placement so a change of sleep habits never moves a den.
	var rest := route.random_stream("sleeping wolves", 0)
	var sleepers := 0
	for i in range(first_wolf, posts.size()):
		posts[i].asleep = rest.randf() < 0.35
		sleepers += int(posts[i].asleep)
	var wolves := posts.size() - first_wolf
	if wolves > 1 and (sleepers == 0 or sleepers == wolves):
		posts[rest.randi_range(first_wolf, posts.size() - 1)].asleep = sleepers == 0


func _wolf(route: Route, x: float, z: float, facing: Vector3) -> bool:
	if absf(x) > Route.WIDTH * 0.5 - 10.0 or Route.is_safe(z, x) or route.reserved(x, z, 8.0) or route.bank_distance(x, z) < 18.0:
		return false
	var p := Vector3(x, route.height(x, z), z)
	if absf(p.y - facing.y) > 9.0 or p.distance_squared_to(route.cave.entrance) < 24.0 * 24.0:
		return false
	# Test a walking corridor around the den before accepting a hillside.
	for side in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		if absf(route.height(x + side.x * 3, z + side.y * 3) - p.y) > 1.2:
			return false
	for post in posts:
		if p.distance_squared_to(post.point) < MIN_GAP * MIN_GAP:
			return false
	posts.append(Post.new(Kind.WOLF, p, facing))
	return true


func _camp(route: Route, site_id: int, occupied: bool) -> void:
	var camp: Dictionary = route.sites[site_id]
	var fire := route.destination(camp)
	var rng := route.random_stream("camp watch", site_id)
	if not occupied and rng.randf() < 0.55:
		return
	var count := rng.randi_range(1, 3)
	var first := rng.randi_range(0, 2)
	for i in count:
		var offset: Vector3 = CAMPSIDE[(i + first) % 3]
		var point := fire + offset + Vector3(rng.randf_range(-0.09, 0.09), 0, rng.randf_range(-0.12, 0.12))
		var type := Kind.ARCHER if i == 1 and rng.randf() < 0.7 else Kind.BANDIT
		var watch := route.route_point(fire.z + 7.0) if i == 0 else fire
		posts.append(Post.new(type, point, watch, site_id))
