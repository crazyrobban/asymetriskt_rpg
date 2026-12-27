extends RefCounted
## The map is permanent. Only the terrain and placement of sites depend on the session.
## Travel north along negative Z. Every zone samples the same world coordinates.

const Layout := preload("res://levels/world/valley_layout.gd")
const Biomes := preload("res://levels/world/north_road/biomes.gd")
const ZONES := Biomes.ZONES
const WIDTH := 500
const LENGTH := 800
const TOTAL := LENGTH * len(ZONES)
const INTERVAL := 160
const START := 24

var seed_value: int
var sites: Array[Dictionary] = []
var crossings: Array[Vector2] = []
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
		assert(zone.sites.size() * INTERVAL == LENGTH)
		for kind in zone.sites:
			var x := rng.randi_range(-38, 38)
			var z := -sites.size() * INTERVAL - rng.randi_range(65, 95)
			var side := 1 if rng.randi_range(0, 1) else -1
			var fields: Array[Rect2] = []
			if kind == "river":
				# Odd Z puts both ends of the 14 m deck on terrain grid lines.
				z |= 1
				crossings.append(Vector2(x, z))
			elif zone.fields and kind != "market":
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
	var edge := _pass_distance(z)
	var rise: float = ZONES[zone_at(z)].terrain.rise
	# All passes meet at 8 m. A long approach on either side keeps the summit walkable.
	return 3.0 + 5.0 * (1.0 - smoothstep(0, 32, edge)) + rise * smoothstep(32, 310, edge)


func route_point(z: float) -> Vector3:
	return Vector3(road_x(z), road_height(z), z)


func river_z(x: float, crossing: Vector2) -> float:
	var dx := x - crossing.x
	return crossing.y + smoothstep(6, 40, absf(dx)) * (9 * sin(dx * 0.06 + _phase) + 4 * sin(dx * 0.11))


func bank_distance(x: float, z: float) -> float:
	# A river bends at most 13 m from its site. Its influence ends well inside
	# the same interval, even when two consecutive sites both carry water.
	var site := site_at(z)
	if site.kind != "river":
		return 32.0
	return minf(32.0, absf(z - river_z(x, site.point)))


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
		"shelter":
			return absf(across - 10) < 4.5 + margin and absf(along) < 5 + margin
		"cairn", "gate":
			return absf(absf(across) - 5) < 2 + margin and absf(along) < 3 + margin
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


func is_clearing(x: float, z: float) -> bool:
	var site := site_at(z)
	return site.kind == "clearing" and Vector2(x, z).distance_to(site.point) < 20.0


func forest(x: float, z: float) -> float:
	var grove := _noise.get_noise_2d(x + 170, z - 140)
	var edge := smoothstep(30, 140, absf(x))
	var canopy: float = ZONES[zone_at(z)].trees.canopy
	var shade := smoothstep(-0.15, 0.65, grove + edge * 0.45)
	return lerpf(shade, 1.0, canopy * smoothstep(0, 42, _pass_distance(z)))


func height(x: float, z: float) -> float:
	var side := absf(x - road_x(z))
	var noise := _noise.get_noise_2d(x, z)
	var site := site_at(z)
	var zone: Dictionary = ZONES[zone_at(z)]
	var edge := _pass_distance(z)
	var blend := smoothstep(0, 50, edge)
	var terrace := 24.0
	if zone.fields or site.kind == "market":
		terrace = maxf(absf(z - site.point.y) - 30, side - 56)
	elif site.kind == "shelter":
		terrace = maxf(absf(z - site.point.y) - 8, side - 16)
	var rolling := smoothstep(0, 24, terrace) * smoothstep(5, 46, side)
	rolling *= lerpf(1.0, zone.terrain.relief, blend)
	var y := road_height(z) + rolling * maxf(0, 5.0 + 9.0 * noise)
	var bank := bank_distance(x, z)
	if bank < 20:
		y = lerpf(1.35, lerpf(3.0, y, smoothstep(7, 20, bank)), smoothstep(3, 7, bank))
	# Mountain saddles separate zones but leave the road open in both directions.
	var ridge := (1.0 - smoothstep(0, 60, edge)) * smoothstep(7, 58, side)
	ridge *= smoothstep(0, 20, terrace)
	# Keep the middle of the pass clear and vary the valley width with noise.
	if zone.terrain.crags > 0.0:
		var rock := _noise.get_noise_2d(x * 2.8, z * 2.8)
		var width := 14.0 + 8.0 * _noise.get_noise_2d(x * 0.6, z * 0.3)
		var ledge := smoothstep(width, width + 34.0 + noise * 17, side)
		y += blend * ledge * float(zone.terrain.crags) * (1.0 + 0.68 * noise + 0.32 * rock)
	var end_distance := minf(-z, TOTAL + z)
	var wall := maxf(absf(x) - 160, 16 - end_distance)
	y += (1.0 - smoothstep(0, 21, end_distance)) * (12.0 + noise * 15)
	var peaks := maxf(ridge, smoothstep(0, 80, absf(x) - 156))
	return y + peaks * (38 + noise * 26) + 3.0 * clampf(wall - 6, 0, 7)


func footstep_surface(point: Vector3, normal: Vector3) -> StringName:
	var bank := bank_distance(point.x, point.z)
	if point.y < Layout.WATER_LEVEL and bank <= Layout.RIVER_HALF_WIDTH:
		return &"water"
	var on_road := minf(-point.z, TOTAL + point.z) > 18 \
			and absf(point.x - road_x(point.z)) < 2.2 * road_stretch(point.z)
	if on_road or bank < 5.55 or is_field(point.x, point.z):
		return &"dirt"
	return &"stone" if normal.y < 0.745 or point.y > 17 else &"grass"
