extends RefCounted
## Coordinates are in metres. The main road runs north (towards negative Z).
const HALF_X := 100
const HALF_Z := 162
const END := 128
const DECK := 7.0
const ROAD_HALF := 2.4
const WATER_LEVEL := 2.26
const RIVER_HALF_WIDTH := 5.75
const RIVER_END_X := 82

var seed_value: int
var town: Vector2
var pass_at: Vector2
var crossings: Array[Vector2]
var fields: Array[Rect2] = []
var village_name: String
var forest_side: float
var _route: Array[Vector2]
var _noise := FastNoiseLite.new()
var _phase: float
var _road_x := PackedFloat32Array()


func _init(world_seed: int) -> void:
	seed_value = world_seed
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed
	_noise.seed = world_seed
	_noise.frequency = 0.038
	_noise.fractal_octaves = 3
	_phase = rng.randf_range(0, TAU)
	forest_side = -1.0 if rng.randf() < 0.5 else 1.0
	var side := -1.0 if rng.randf() < 0.5 else 1.0
	town = Vector2(rng.randi_range(-16, 16), rng.randi_range(17, 36))
	pass_at = Vector2(town.x + side * rng.randi_range(15, 30), rng.randi_range(-39, -25))
	var south := Vector2(town.x, town.y + rng.randi_range(34, 41))
	var north := Vector2(pass_at.x - side * rng.randi_range(17, 32), rng.randi_range(-93, -78))
	crossings = [south, north]
	# Straight abutments join both banks. Horizontal curves flatten at each waypoint.
	_route = [Vector2(town.x + side * rng.randi_range(12, 27), END),
			south + Vector2(0, 12), town - Vector2(0, 13), pass_at,
			north + Vector2(0, 12), north - Vector2(0, 12),
			Vector2(north.x - side * rng.randi_range(11, 23), -END)]
	for z in range(-HALF_Z, HALF_Z + 1):
		_road_x.append(_center(z))
	for direction in [-1, 1]:
		var width := rng.randi_range(17, 26)
		var x := town.x + (15 if direction > 0 else -15 - width)
		fields.append(Rect2(x, town.y - 14, width, rng.randi_range(24, 31)))
	village_name = ["Alder", "Haven", "Briar", "Thorn", "Raven", "Elder"][rng.randi_range(0, 5)] + \
			["wick", "ford", "stead", "brook", "wood"][rng.randi_range(0, 4)]


func _center(z: float) -> float:
	for i in range(1, _route.size()):
		var a := _route[i - 1]
		var b := _route[i]
		if z >= b.y:
			return lerpf(a.x, b.x, 1.0 - smoothstep(b.y, a.y, z))
	return _route.back().x


func road_x(z: float) -> float:
	var index := clampf(z + HALF_Z, 0.0, _road_x.size() - 1.0)
	var i := floori(index)
	return lerpf(_road_x[i], _road_x[mini(i + 1, _road_x.size() - 1)], index - i)


func road_distance(x: float, z: float) -> float:
	var slope := (road_x(z + 1) - road_x(z - 1)) * 0.5
	return absf(x - road_x(z)) / sqrt(1.0 + slope * slope)


func footpath(x: float, z: float) -> float:
	# Narrow paths link the roadside cottages and the mill to the main track.
	var u := x - town.x
	var v := z - town.y
	if absf(u) < 8 and absf(v) < 13:
		return absf(v - roundf(v / 10) * 10)
	if u * forest_side >= 0 and v > 16:
		return Vector2(u, v).distance_to(Geometry2D.get_closest_point_to_segment(
				Vector2(u, v), Vector2(0, 18), Vector2(forest_side * 18, 22)))
	return INF


func lane_distance(x: float, z: float) -> float:
	var lateral := road_distance(x, z) + maxf(0.0, absf(z) - END)
	return minf(lateral, footpath(x, z) + 1.22)


func footstep_surface(point: Vector3, normal: Vector3) -> StringName:
	# Foot rays hit the submerged terrain. The water mesh has no collision.
	var bank := bank_distance(point.x, point.z)
	if point.y < WATER_LEVEL and bank <= RIVER_HALF_WIDTH and absf(point.x) <= RIVER_END_X:
		return &"water"
	# Match the middle of the blended sand and rock edges in ground.gdshader.
	if lane_distance(point.x, point.z) <= 2.18 or bank < 5.55:
		return &"dirt"
	if normal.y < 0.745 or point.y > 17.0:
		return &"stone"
	return &"dirt" if is_farm(point.x, point.z) else &"grass"


func road_height(z: float) -> float:
	# Two floodplains, a broad village terrace and a saddle between peaks.
	return 3.0 + 5.2 * smoothstep(crossings[1].y + 10, pass_at.y, z) * \
			(1.0 - smoothstep(pass_at.y, town.y - 20, z)) + \
			3.5 * smoothstep(crossings[0].y + 12, END, z) + 2.5 * (1.0 - smoothstep(-END, crossings[1].y - 10, z))


func route_point(z: float) -> Vector3:
	return Vector3(road_x(z), road_height(z), z)


func river_z(crossing: Vector2, x: float) -> float:
	var dx := x - crossing.x
	return crossing.y + smoothstep(5, 28, absf(dx)) * (4.8 * sin(dx * 0.09 + _phase) + 2.8 * sin(dx * 0.19))


func bank_distance(x: float, z: float) -> float:
	var crossing := crossings[0] if z > 0 else crossings[1]
	return absf(z - river_z(crossing, x))


func ridge(x: float, z: float) -> float:
	var crest := pass_at.y + 9.0 * sin((x - pass_at.x) * 0.07)
	return (1.0 - smoothstep(1, 23, absf(z - crest))) * smoothstep(5, 35, absf(x - road_x(z)))


func height(x: float, z: float) -> float:
	var side := absf(x - road_x(z))
	var rough := _noise.get_noise_2d(x, z)
	var outskirts := maxf(absf(x - town.x) - 42, absf(z - town.y) - 26)
	var rolling := (rough * 2.1 + sin(0.13 * x + _phase) * 0.8) * smoothstep(3, 18, side)
	var y := road_height(z) + rolling * smoothstep(0, 10, outskirts)
	var bank := bank_distance(x, z)
	# Keep the stream below both banks. Leave a level landing at each deck end.
	y = lerpf(1.35, lerpf(3.0, y, smoothstep(7, 10 + smoothstep(3, 18, side) * 8, bank)), smoothstep(3, DECK, bank))
	var wall := maxf(absf(x) - 64, absf(z) - 131)
	var peaks := smoothstep(-4, 33, wall + rough * 4.0)
	peaks *= smoothstep(0, 9, maxf(side - 4.0, absf(z) - END))
	var crags := maxf(peaks, 0.66 * ridge(x, z))
	y += crags * (26.0 + rough * 15.0 + 6.0 * sin(0.17 * x + 0.21 * z + _phase))
	# Stop distant ridges lifting the corners of a field off its terrace.
	var terrace := maxf(absf(x - town.x) - 42, absf(z - town.y) - 17)
	y = lerpf(3.0, y, smoothstep(0, 5, terrace))
	# A steep band of rock closes the perimeter. Limit variation here so even
	# the lowest saddle is too steep to walk up and too high to jump over.
	var ledge := 15.0 + 5.0 * sin(x * 0.075 + z * 0.10 + _phase)
	var edge := smoothstep(9, 14, wall) * (1.0 - smoothstep(18, 26, wall))
	return lerpf(y, ledge, edge) + 2.8 * clampf(wall - 14.0, 0.0, 4.0)


func forest(x: float, z: float) -> float:
	var patch := _noise.get_noise_2d(x * 0.62, z * 0.62)
	var grove := cos((z - pass_at.y) * 0.064 + _phase) * 0.27
	var flank := forest_side * (x - road_x(z))
	var cover := smoothstep(-0.2, 0.4, patch + grove + flank * 0.009)
	# Reserve a meadow below the southern hills and a dense grove north of the pass.
	var meadow := Vector2(flank + 19, z - crossings[0].y - 28).length()
	var grove_center := Vector2(flank - 16, z - crossings[1].y - 20).length()
	return maxf(cover * smoothstep(13, 30, meadow), 1.0 - smoothstep(14, 28, grove_center))


func is_farm(x: float, z: float) -> bool:
	return fields[0].has_point(Vector2(x, z)) or fields[1].has_point(Vector2(x, z))
