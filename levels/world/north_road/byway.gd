extends RefCounted
## A side valley is cut into the same terrain as the North Road. Its through
## road and a third spur meet at a T. All coordinates here are world X/Z.

const BORDER := 106.0
const SPINE := 158.0
const REACH := 50.0
const BLEND := 78.0
const CLEARANCE := 5.2

var profile: Dictionary
var side: int
var exits: Array[Vector2] = []
var road := Curve2D.new()
var spur := Curve2D.new()
var fork: Vector2
var sights: Array[Dictionary] = []
var _plots: Dictionary[int, Dictionary] = {}
var _phase: float


func _init(data: Dictionary, x_at: Callable, rng: RandomNumberGenerator) -> void:
	profile = data
	side = profile.side
	_phase = rng.randf_range(0, TAU)
	for d in profile.exits:
		exits.append(Vector2(x_at.call(-d), -d))
	# Keep the corners broad enough for the shoulder camera. Horizontal
	# tangents at the mountain doors also give us level foundations.
	road.bake_interval = 2.0
	spur.bake_interval = 2.0
	_arm(road, 0, rng)
	var lead := Vector2(0, 29)
	road.add_point(Vector2(side * SPINE, exits[0].y - 52), lead, -lead * 1.4)
	fork = Vector2(side * rng.randf_range(149, 169), exits[1].y)
	_meander(exits[0].y - 52, fork.y, rng)
	road.add_point(fork, lead * 1.3, -lead * 1.3)
	_meander(fork.y, exits[2].y + 52, rng)
	road.add_point(Vector2(side * SPINE, exits[2].y + 52), lead * 1.4, -lead)
	_arm(road, 2, rng)
	_arm(spur, 1, rng)
	spur.add_point(fork)
	# Force both lazy caches to finish before the terrain workers read them.
	road.get_baked_length()
	spur.get_baked_length()
	_sites(rng)


func _sites(rng: RandomNumberGenerator) -> void:
	# Keep the middle junction and all three approaches free. Sample the curve
	# by distance, then use its normal to face each plot back toward the road.
	var middle := road.get_closest_offset(fork)
	var options: Array = profile.sights
	var first := rng.randi_range(0, options.size() - 1)
	var d := rng.randf_range(221, 280)
	while d < road.get_baked_length() - 199:
		if absf(middle - d) > 62:
			var on_road := road.sample_baked(d)
			var forward := road.sample_baked(d + 1) - road.sample_baked(d - 1)
			var outward := forward.normalized().orthogonal()
			if rng.randi() % 2:
				outward = -outward
			var p := on_road + outward * rng.randf_range(12.5, 15.0)
			if absf(p.x) < 128 or absf(p.x) > 190:
				p = on_road - outward * 13.5
			var kind: String = options[(first + sights.size()) % options.size()]
			# Cut the lot at the road's elevation, even on a steep hillside.
			var plot := {"kind": kind, "point": p, "height": elevation(on_road.x, on_road.y),
					"approach": on_road, "yaw": atan2(on_road.x - p.x, on_road.y - p.y)}
			sights.append(plot)
			# Plots are separated by at least 136 m along the track. Index
			# just the affected rows so a vertex only tests one approach.
			for row in range(floori(p.y) - 22, floori(p.y) + 23):
				_plots[row] = plot
		d += rng.randf_range(136.0, 205.0)


func _arm(path: Curve2D, index: int, rng: RandomNumberGenerator) -> void:
	var start := exits[index]
	var door := Vector2(side * BORDER, start.y)
	var middle := start.lerp(door, 0.53) + Vector2.UP * rng.randf_range(-6, 6)
	var handle := Vector2.RIGHT * side * start.distance_to(door) * 0.19
	var turn := Vector2.RIGHT * side * 29
	if index == 2:
		path.add_point(door, turn, -handle)
		path.add_point(middle, handle, -handle)
		path.add_point(start, handle)
	else:
		path.add_point(start, Vector2.ZERO, handle)
		path.add_point(middle, -handle, handle)
		path.add_point(door, -handle, turn)


func _meander(start: float, end: float, rng: RandomNumberGenerator) -> void:
	var runs := maxi(2, roundi((start - end) / 140.0))
	for i in range(1, runs):
		var z := lerpf(start, end, (i + rng.randf_range(-0.15, 0.15)) / runs)
		var offset := rng.randf_range(8, 23) * (-1 if i % 2 else 1)
		var direction := Vector2(0, rng.randf_range(24, 43))
		road.add_point(Vector2(side * (SPINE + offset), z), direction, -direction)


static func contains(data: Dictionary, x: float, z: float) -> bool:
	return x * data.side >= BORDER and -z >= data.exits[0] - REACH and -z <= data.exits[2] + REACH


func distance_to_road(x: float, z: float) -> float:
	var u := x * side
	if u < -40 or u > 210:
		return INF
	var at_start := absf(z - exits[0].y) <= 35
	var at_end := absf(z - exits[2].y) <= 35
	var at_fork := absf(z - fork.y) <= 35
	if u < 104 and not (at_start or at_fork or at_end):
		return INF
	var p := Vector2(x, z)
	var dist := INF
	if u >= 104 or at_start or at_end:
		dist = p.distance_to(road.get_closest_point(p))
	if at_fork:
		dist = minf(dist, p.distance_to(spur.get_closest_point(p)))
	return dist


func elevation(x: float, z: float) -> float:
	var u := side * x
	var swell := sin(z * 0.022 + _phase) + 0.54 * cos(z * 0.047 - _phase)
	return 3.0 + profile.rise * smoothstep(46, 99, u) + 1.8 * swell * smoothstep(118, 150, u)


func point(p: Vector2) -> Vector3:
	return Vector3(p.x, elevation(p.x, p.y), p.y)


func footpath_distance(x: float, z: float) -> float:
	var row := floori(z)
	if x * side < 114 or not _plots.has(row):
		return INF
	var plot := _plots[row]
	var p := Vector2(x, z)
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, plot.approach, plot.point))


func ground(x: float, z: float, landscape: float, noise: float, distance: float) -> float:
	var u := side * x
	var end := maxf(z - exits[0].y, exits[2].y - z)
	var blend := smoothstep(92, BORDER, u) * (1.0 - smoothstep(REACH, BLEND, end))
	if blend > 0.0:
		# A dividing ridge separates the roads. Only the three doors cut
		# through it. The outer wall rises well before the last terrain row.
		var ridge := maxf(1.0 - smoothstep(BORDER, 142, u), smoothstep(10, REACH, end))
		# Set the wall back in a few broad folds, leaving room to explore
		# beyond the side roads while keeping the steep map boundary.
		var fold := smoothstep(0.1, 0.83, sin(z * 0.027 + _phase))
		var perimeter := smoothstep(183 + 24 * fold, 238, u)
		var strata := sin(0.29 * z + 0.17 * u + _phase + 5.0 * noise)
		var rock := maxf(ridge, perimeter) * (35.0 + noise * 26.0 + 4.7 * strata)
		var hills := maxf(0.0, 5.6 + 13.0 * noise)
		var wall := 3.0 * clampf(u - 211.0, 0.0, 8.0)
		landscape = lerpf(landscape, elevation(x, z) + hills + rock + wall, blend)
	if distance < 23.0:
		# Vary the foot of the cut beyond the guaranteed track clearance.
		var shoulder := CLEARANCE + 1.65 * (1.0 + sin(0.28 * u + 0.16 * z + noise * 8.0))
		landscape = lerpf(elevation(x, z), landscape, smoothstep(shoulder, 23, distance))
	if u > BORDER and distance > 3.5 and _plots.has(floori(z)):
		var sight := _plots[floori(z)]
		var r := Vector2(x, z).distance_to(sight.point)
		# Ease the hillside back into the plot. Preserve the road grade at
		# the near end and the ridge separating the two valleys at the far end.
		var apron := smoothstep(BORDER, 116, u) * smoothstep(3.5, 6.5, distance)
		var slope := minf(smoothstep(6.1, 21.0, r), smoothstep(2.8, 6, footpath_distance(x, z)))
		return lerpf(landscape, sight.height, apron * (1.0 - slope))
	return landscape


func reserved(x: float, z: float, margin: float, distance: float) -> bool:
	# Trunks and rocks need clear sightlines. Low plants can grow up to
	# the edge of the road, including around the sign and stonework.
	var low := margin < 0.5
	if distance < (2.05 if low else CLEARANCE) + margin:
		return true
	if side * x > 113 and _plots.has(floori(z)):
		var sight := _plots[floori(z)]
		if Vector2(x, z).distance_to(sight.point) < 5.3 + margin or footpath_distance(x, z) < 1.25 + margin:
			return true
	if low:
		return false
	for start in exits:
		if absf(z - start.y) < 10 + margin and (absf(x - start.x) < 10 + margin or \
				absf(side * x - BORDER) < 9 + margin):
			return true
	return Vector2(x, z).distance_to(fork) < 10 + margin
