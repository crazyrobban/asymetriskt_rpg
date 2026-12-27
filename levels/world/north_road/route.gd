extends RefCounted
## The map is permanent. Only the terrain and placement of sites depend on the session.
## Travel north along negative Z. All four zones use the same metre grid.

const Layout := preload("res://levels/world/valley_layout.gd")
const ZONES := [
	{"id": &"goldfields", "name": "Goldfields", "type": "Farmland", "danger": "Low",
		"sites": ["wheat", "wheat", "pasture", "wheat", "wheat"]},
	{"id": &"alder_downs", "name": "Alder Downs", "type": "Farmland", "danger": "Low",
		"sites": ["barn", "pasture", "wagon", "barn", "pasture"]},
	{"id": &"reedford", "name": "Reedford", "type": "Farmland", "danger": "Medium",
		"sites": ["camp", "wheat", "river", "camp", "pasture"]},
	{"id": &"highhaven", "name": "Highhaven", "type": "Sanctuary", "danger": "Safe",
		"sites": ["market", "pasture", "wheat", "pasture", "pasture"]},
]
const WIDTH := 500
const LENGTH := 800
const TOTAL := LENGTH * len(ZONES)
const INTERVAL := 160
const START := 24

var seed_value: int
var sites: Array[Dictionary] = []
var crossing: Vector2
var _center := PackedFloat32Array()
var _noise := FastNoiseLite.new()
var _phase: float


func _init(session_seed: int) -> void:
	seed_value = session_seed
	_noise.seed = session_seed
	_noise.frequency = 0.016
	var rng := RandomNumberGenerator.new()
	rng.seed = session_seed
	_phase = rng.randf_range(0, TAU)
	for zone in ZONES:
		for kind in zone.sites:
			var x := rng.randi_range(-38, 38)
			var z := -sites.size() * INTERVAL - rng.randi_range(65, 95)
			var side := 1 if rng.randi_range(0, 1) else -1
			var fields: Array[Rect2] = []
			if kind == "river":
				# Odd Z puts both ends of the 14 m deck on terrain grid lines.
				z |= 1
				crossing = Vector2(x, z)
			elif kind != "market":
				for direction in [-1, 1]:
					if direction == side and kind != "wheat":
						continue
					var width := rng.randi_range(20, 42)
					var depth := rng.randi_range(32, 54)
					var edge := rng.randi_range(6, 12)
					var left := x + edge if direction > 0 else x - edge - width
					fields.append(Rect2(left, z - depth * 0.5, width, depth))
			sites.append({"kind": kind, "point": Vector2(x, z), "side": side, "fields": fields})
	# Hold the road straight through each terrace. Interpolate between sites across
	# zone boundaries, so there is only one possible road position at each seam.
	var index := 0
	for d in TOTAL + 1:
		if index + 1 < sites.size() and d >= -sites[index + 1].point.y:
			index += 1
		var a: Vector2 = sites[index].point
		var b: Vector2 = sites[mini(index + 1, sites.size() - 1)].point
		var t := smoothstep(-a.y + 32, -b.y - 32, d) if a != b else 0.0
		_center.append(lerpf(a.x, b.x, t))


static func zone_at(z: float) -> int:
	return clampi(floori(-z / LENGTH), 0, ZONES.size() - 1)


static func is_safe(z: float) -> bool:
	return ZONES[zone_at(z)].type == "Sanctuary"


func road_x(z: float) -> float:
	var d := clampf(-z, 0, TOTAL)
	var i := floori(d)
	return lerpf(_center[i], _center[mini(i + 1, TOTAL)], d - i)


func road_stretch(z: float) -> float:
	var slope := (road_x(z + 1) - road_x(z - 1)) * 0.5
	return sqrt(1.0 + slope * slope)


func _pass_distance(z: float) -> float:
	return absf(wrapf(z + LENGTH * 0.5, 0, LENGTH) - LENGTH * 0.5)


func road_height(z: float) -> float:
	return 3.0 + 5.0 * (1.0 - smoothstep(0, 32, _pass_distance(z)))


func route_point(z: float) -> Vector3:
	return Vector3(road_x(z), road_height(z), z)


func river_z(x: float) -> float:
	var dx := x - crossing.x
	return crossing.y + smoothstep(6, 40, absf(dx)) * (9 * sin(dx * 0.06 + _phase) + 4 * sin(dx * 0.11))


func site_at(z: float) -> Dictionary:
	return sites[clampi(floori(-z / INTERVAL), 0, sites.size() - 1)]


func is_field(x: float, z: float) -> bool:
	var site := site_at(z)
	for field: Rect2 in site.fields:
		if field.has_point(Vector2(x, z)):
			return true
	return false


# Clearance for roadside props, in local coordinates facing the road.
func reserved(x: float, z: float, margin: float) -> bool:
	var site := site_at(z)
	var along := z - float(site.point.y)
	var across := (x - float(site.point.x)) * float(site.side)
	for field: Rect2 in site.fields:
		if field.grow(margin).has_point(Vector2(x, z)):
			return true
	match site.kind:
		"barn":
			return absf(across - 14) < 6 + margin and absf(along) < 11 + margin
		"wagon":
			return absf(across - 6) < 1.5 + margin and absf(along) < 4 + margin
		"camp":
			return absf(across - 10) < 3 + margin and absf(along) < 5 + margin
		"pasture":
			return absf(across - 9) < 2 + margin and absf(along) < 2 + margin
		"market":
			return absf(across) < 14 + margin and absf(along) < 22 + margin or \
					absf(across - 19) < 4 + margin and absf(along - 7) < 5 + margin
	return false


func forest(x: float, z: float) -> float:
	var grove := _noise.get_noise_2d(x + 170, z - 140)
	var edge := smoothstep(30, 140, absf(x))
	return smoothstep(-0.15, 0.65, grove + edge * 0.45)


func height(x: float, z: float) -> float:
	var side := absf(x - road_x(z))
	var noise := _noise.get_noise_2d(x, z)
	var site := site_at(z)
	var terrace := maxf(absf(z - site.point.y) - 30, side - 56)
	var rolling := smoothstep(0, 24, terrace) * smoothstep(5, 46, side)
	var y := road_height(z) + rolling * maxf(0, 5.0 + 9.0 * noise)
	var bank := absf(z - river_z(x))
	if bank < 20:
		y = lerpf(1.35, lerpf(3.0, y, smoothstep(7, 20, bank)), smoothstep(3, 7, bank))
	# Mountain saddles separate zones but leave the road open in both directions.
	var pass_distance := _pass_distance(z)
	var ridge := (1.0 - smoothstep(0, 60, pass_distance)) * smoothstep(7, 58, side)
	ridge *= smoothstep(0, 20, terrace)
	var wall := maxf(absf(x) - 160, 16 - minf(-z, TOTAL + z))
	var peaks := maxf(ridge, smoothstep(0, 80, absf(x) - 156))
	return y + peaks * (38 + noise * 26) + 3.0 * clampf(wall - 6, 0, 7)


func footstep_surface(point: Vector3, normal: Vector3) -> StringName:
	var bank := absf(point.z - river_z(point.x))
	if point.y < Layout.WATER_LEVEL and bank <= Layout.RIVER_HALF_WIDTH:
		return &"water"
	if absf(point.x - road_x(point.z)) < 2.2 * road_stretch(point.z) or bank < 5.55 or is_field(point.x, point.z):
		return &"dirt"
	return &"stone" if normal.y < 0.745 or point.y > 17 else &"grass"
