extends RefCounted
## Area names are permanent. Generate terrain, sites and their supplies from one seed.
## Travel north along negative Z. Every zone samples the same world coordinates.

const FarmCache := preload("res://loot/farm_cache.gd")
const Layout := preload("res://levels/world/valley_layout.gd")
const Biomes := preload("res://levels/world/north_road/biomes.gd")
const Byway := preload("res://levels/world/north_road/byway.gd")
const Cave := preload("res://levels/world/north_road/cave.gd")
const ZONES := Biomes.ZONES
const AREAS := Biomes.SOUTH + Biomes.BYWAYS + Biomes.MARCHES
const BYWAY_START := len(Biomes.SOUTH)
const NORTH_START := BYWAY_START + len(Biomes.BYWAYS)
const DISTRICTS := preload("res://levels/world/north_road/havens/plots.gd")
# Side offsets from the street to the doorstep or courtyard of a discoverable site.
const VISITS := {
	"camp": 10.0, "shelter": 10.0, "wagon": 6.0, "barn": 14.0, "well": 0.0, "orchard": 0.0,
	"guardhouse": 0.0, "kilns": 8.87, "refuge": 10.71, "sawyard": -9.68, "abbey": 13.79,
	"infirmary": 11.87, "burial": 11.62, "pyres": 9.0,
}
const APPROACH := {"market": 24.0, "smithy": 36.0, "citadel": 51.0}
const WIDTH := 500
const LENGTH := 800
const TOTAL := LENGTH * len(ZONES)
const INTERVAL := 160
const START := 24
const MILESTONE := START + 9
const MILESTONE_OFFSET := 4.5
const TERRACE := 31.0
const GATE_RUN := 7.0

# The flat strip across a boundary is shared by the road, the gates and their
# collision. Each pass gets one position even if its two zones are built apart.
class Pass:
	var north: int
	var origin: Vector3
	var kind: String
	var width: float
	var ridge: float
	var ramp: float

	func _init(index: int, x: float, rng: RandomNumberGenerator) -> void:
		north = index
		var profile: Dictionary = ZONES[north].entrance
		kind = profile.kind
		width = profile.width + rng.randf_range(-1.3, 3.0)
		ridge = profile.ridge * rng.randf_range(0.82, 1.18)
		ramp = rng.randf_range(31, 35)
		origin = Vector3(x, 3.0 + profile.rise * rng.randf_range(0.80, 1.06), -north * LENGTH)


# Every vertex across a strip at the same Z shares these inputs. Build
# them once per row on the worker that owns it. Never cache mutable state
# on the route, since two strips can sample the same border concurrently.
class Section:
	var z: float
	var center: float
	var stretch: float
	var level: float
	var terrace := 24.0
	var terrace_width := 0.0
	var relief: float
	var ridge := 0.0
	var cut := 0.0
	var crags: float
	var hollow := 0.0
	var end_distance: float
	var canopy: float
	var planted: bool
	var paved: bool
	var water: bool
	var trail: Byway


# The signpost and camera-relative directions use the same destinations.
class Junction:
	var position: Vector3
	var turn: int
	var names: Dictionary[Vector2, String]
	var market_direction := Vector2.ZERO

	func _init(p: Vector3, side: int, branch: String, north: String, south: String) -> void:
		position = p
		turn = side
		names = {Vector2(side, 0): branch, Vector2.UP: north, Vector2.DOWN: south}

	func caption(axis: Vector2) -> String:
		return ("Market · " if axis == market_direction else "") + names[axis]


var seed_value: int
var sites: Array[Dictionary] = []
var barns: Dictionary[int, FarmCache] = {}
var crossings: Array[Vector2] = []
var passes: Array[Pass] = []
var byways: Array[Byway] = []
var junctions: Array[Junction] = []
var cave: Cave
var _center := PackedFloat32Array()
var _grade := PackedFloat32Array()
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
		var crops := random_stream("harvest", sites.size())
		var harvest := ["Wheat", "Barley", "Flax"] if crops.randi() % 2 else ["Wheat", "Flax", "Barley"]
		var field_count := 0
		for kind in _site_order(zone):
			var x := rng.randi_range(-38, 38)
			var z := -sites.size() * INTERVAL - rng.randi_range(65, 95)
			# Leave room for a level entrance between the two shortest terraces.
			if not sites.is_empty() and sites.size() % zone.sites.size() == 0:
				var last := int(sites.back().point.x)
				x = clampi(x, last - 40, last + 40)
			var side := 1 if rng.randi_range(0, 1) else -1
			var fields: Array[Rect2] = []
			var crop_types: Array[String] = []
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
					var crop := field_count if field_count < harvest.size() else crops.randi_range(0, 2)
					crop_types.append(harvest[crop])
					field_count += 1
			sites.append({"kind": kind, "point": Vector2(x, z), "side": side, "fields": fields, "crops": crop_types})
	_trace_road()
	# The two Alder Downs lots trade roles with the seed. Always leave a
	# walk-in chest and a locked one, without consuming the terrain RNG.
	var sealed := bool(random_stream("locks", 0).randi() % 2)
	for site in sites:
		if site.kind == "barn":
			var id := int(site.point.y)
			var center := destination(site)
			barns[id] = FarmCache.new(id, center, sealed, random_stream("leather", id))
			sealed = not sealed
	for data in Biomes.BYWAYS:
		var trail := Byway.new(data, road_x, random_stream("byway", data.side))
		byways.append(trail)
		for p in trail.exits:
			var index := zone_at(p.y)
			var north: String = ZONES[mini(index + 1, ZONES.size() - 1)].name
			var south: String = ZONES[index - 1].name if index > 0 else "Trailhead"
			var fork := Junction.new(trail.point(p), trail.side, data.name, north, south)
			for site in sites:
				if site.kind == "market" and zone_at(site.point.y) == index:
					fork.market_direction = Vector2.UP if site.point.y < p.y else Vector2.DOWN
			junctions.append(fork)
		junctions.append(Junction.new(trail.point(trail.fork), -trail.side,
				ZONES[zone_at(trail.exits[1].y)].name, ZONES[zone_at(trail.exits[2].y)].name,
				ZONES[zone_at(trail.exits[0].y)].name))
	var cave_z := -3760.0
	var cave_x := roundf((road_x(cave_z) + 35.0) / 2.0) * 2.0
	cave = Cave.new(Vector3(cave_x, height(cave_x, cave_z), cave_z),
			random_stream("cave", 0).randi())


func _site_order(zone: Dictionary) -> Array:
	# Only trade lots with the same footprint and number of fields. Market
	# and gate approaches, crossings and the zone borders stay fixed.
	var order: Array = zone.sites.duplicate()
	var rng := random_stream("lots", hash(zone.id))
	for pair in [["orchard", "well"], ["barn", "wagon"], ["camp", "pasture"], ["grove", "clearing"],
			["sawyard", "refuge"], ["kilns", "abbey"], ["burial", "infirmary"]]:
		var a := order.find(pair[0])
		var b := order.find(pair[1])
		if a >= 0 and b >= 0 and rng.randi() % 2:
			order[a] = pair[1]
			order[b] = pair[0]
	return order


# Named streams keep changing a roof, a harvest or a pass from moving other sites.
func random_stream(key: String, index: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, key, index])
	return rng


func _trace_road() -> void:
	# Each knot stores the centre, distance north and length of straight road
	# needed on either side. Fields and markets have a longer apron than woods.
	var knots: Array[Vector3] = []
	for i in sites.size():
		var site := sites[i]
		var p: Vector2 = site.point
		var zone := zone_at(p.y)
		var flat := TERRACE if ZONES[zone].fields else 14.0
		if zone >= BYWAY_START:
			flat = DISTRICTS.extent(site.kind).y + 1.0
		if zone > passes.size():
			var rng := random_stream("pass", zone)
			var before: Vector3 = knots.back()
			var d := float(zone * LENGTH)
			var left := d - GATE_RUN - before.y - before.z
			var right := -p.y - flat - d - GATE_RUN
			var x := lerpf(before.x, p.x, left / (left + right))
			x += rng.randf_range(-0.15, 0.15) * minf(left, right)
			var link := Pass.new(zone, x, rng)
			passes.append(link)
			knots.append(Vector3(x, d, GATE_RUN))
		elif i > 0:
			# Straighten the trunk at forks so the branches meet it squarely.
			for data in Biomes.BYWAYS:
				if i * INTERVAL in data.exits:
					var x := lerpf(knots.back().x, p.x, 0.5)
					knots.append(Vector3(x, i * INTERVAL, GATE_RUN))
		knots.append(Vector3(p.x, -p.y, flat))
	var bends := random_stream("bends", 0)
	var index := 0
	var drift := 0.0
	for d in TOTAL + 1:
		if index + 1 < knots.size() and d >= knots[index + 1].y:
			index += 1
		var a := knots[index]
		var b := knots[mini(index + 1, knots.size() - 1)]
		var run := b.y - b.z - a.y - a.z
		if d == int(a.y):
			var slack := maxf(0.0, run - absf(b.x - a.x))
			drift = bends.randf_range(-0.16, 0.16) * slack
		var t := clampf((d - a.y - a.z) / maxf(run, 1), 0, 1)
		# Both the tangent and lateral drift vanish at each landing.
		var bell := 4 * t * (1 - t)
		_center.append(lerpf(a.x, b.x, smoothstep(0, 1, t)) + drift * bell * bell)
		_grade.append(_elevation(d))


static func zone_at(z: float) -> int:
	return clampi(floori(-z / LENGTH), 0, ZONES.size() - 1)


# Strip indices refer to terrain, area indices to the public map and --zone.
static func area_for_zone(index: int) -> int:
	return index if index < BYWAY_START else index + Biomes.BYWAYS.size()


static func zone_for_area(index: int) -> int:
	if index < BYWAY_START:
		return index
	return index - Biomes.BYWAYS.size() if index >= NORTH_START else -1


static func area_at(x: float, z: float) -> int:
	for i in Biomes.BYWAYS.size():
		if Byway.contains(Biomes.BYWAYS[i], x, z):
			return BYWAY_START + i
	return area_for_zone(zone_at(z))


static func is_safe(z: float, x := 0.0) -> bool:
	return AREAS[area_at(x, z)].type == "Sanctuary"


# Start facing the square or gate from its unobstructed stretch of road.
# A reroll changes the lot, so look up the approach on the new plan.
func sanctuary_approach(id: String, seat := -1) -> Vector3:
	for site in sites:
		if APPROACH.has(site.kind) and ZONES[zone_at(site.point.y)].id == id:
			var z: float = site.point.y + APPROACH[site.kind]
			if seat < 0:
				return route_point(z)
			# Two ranks still fit inside the paved centre at the narrowest village gate.
			var p := route_point(z + (1.84 if seat >= 2 else 0.0))
			p.x += -0.78 if seat%2 == 0 else 0.78
			return p
	return Vector3.INF


func byway_at(z: float) -> Byway:
	for trail in byways:
		if z <= trail.exits[0].y + Byway.BLEND and z >= trail.exits[2].y - Byway.BLEND:
			return trail
	return null


func trail_distance(x: float, z: float) -> float:
	var trail := byway_at(z)
	return trail.distance_to_road(x, z) if trail else INF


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
	var d := clampf(-z, 0, TOTAL)
	var i := floori(d)
	return lerpf(_grade[i], _grade[mini(i + 1, TOTAL)], d - i)


func _elevation(d: float) -> float:
	var edge := _pass_distance(-d)
	var number := roundi(d / LENGTH)
	if edge < 36 and number > 0 and number <= passes.size():
		var link := passes[number - 1]
		return lerpf(link.origin.y, 3.0, smoothstep(4, link.ramp, edge))
	var rise: float = ZONES[zone_at(-d)].terrain.rise
	return 3.0 + rise * smoothstep(36, 310, edge)


func route_point(z: float) -> Vector3:
	return Vector3(road_x(z), road_height(z), z)


# Map markers and the actual structures share the same off-road offsets.
static func yard_offset(rng: RandomNumberGenerator) -> float:
	return rng.randf_range(12.1, 13.7)


func destination(site: Dictionary) -> Vector3:
	var across: float = VISITS[site.kind]
	if site.kind in ["well", "orchard", "guardhouse"]:
		across = yard_offset(random_stream(site.kind, zone_at(site.point.y)))
		if site.kind == "well":
			across -= 3.3
	return route_point(site.point.y) + Vector3.RIGHT * (across * site.side)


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


static func orchard_bounds(site: Dictionary) -> Rect2:
	var corner: Vector2 = site.point + Vector2(6 if site.side > 0 else -41, -28.5)
	return Rect2(corner, Vector2(35, 57))


func is_orchard(x: float, z: float, margin: float) -> bool:
	var site := site_at(z)
	return site.kind == "orchard" and orchard_bounds(site).grow(margin).has_point(Vector2(x, z))


# A negative cover value encodes the paving mask on the same grid as crops.
# The two sides of each pass sample this in world space, including footsteps.
func paving(x: float, z: float) -> float:
	if absf(x) > Byway.BORDER + 14:
		return 0.0
	var haven: bool = ZONES[zone_at(z)].type == "Sanctuary"
	var apron := 0.0
	if haven:
		# Follow the spur all the way to the eastern gate and widen at the arch.
		var trail := byway_at(z)
		if trail and absf(z - trail.fork.y) < 13:
			var q := Vector2(x, z)
			var gap := q.distance_to(trail.spur.get_closest_point(q))
			var reach := x * trail.side - Byway.BORDER
			var span := 2.22 + 1.35 * smoothstep(-16, -5, reach)
			apron = (1.0 - smoothstep(span - 1, span + 1, gap)) * (1.0 - smoothstep(6, 14, reach))
	if zone_at(z) >= BYWAY_START:
		var plot := site_at(z)
		var d := Vector2(x, z) - Vector2(plot.point)
		var lane := absf(x - road_x(z)) / road_stretch(z)
		return DISTRICTS.paving(plot.kind, d, lane, plot.side)
	if absf(x) > 64:
		return apron
	var edge := _pass_distance(z)
	var gate := roundi(-z / LENGTH)
	var through_gate := gate > 0 and gate <= passes.size() and edge < 14 \
			and passes[gate - 1].kind in ["gatehouse", "ruin"]
	if not haven and not through_gate:
		return 0.0
	var lateral := absf(x - road_x(z)) / road_stretch(z)
	var width := 2.47 if haven else 0.0
	if through_gate:
		width = maxf(width, 3.9 * (1.0 - smoothstep(6, 14, edge)))
	var site := site_at(z)
	if site.kind in ["well", "guardhouse", "orchard"]:
		var entry := absf(z - site.point.y)
		var across: float = (x - site.point.x) * site.side
		if entry < 17 and across > 0 and across < 16:
			var corner := Vector2(maxf(0, across - 10.1), maxf(0, entry - 8.6))
			apron = maxf(apron, 1.0 - smoothstep(3.43, 5.33, corner.length()))
	if site.kind == "market":
		var along := z - float(site.point.y)
		# A broad plaza at the shops, a lane between the cottages, and a
		# paved apron stretching back from the southern gate.
		var courtyard := smoothstep(9, 15, along) * (1.0 - smoothstep(25, 30, along))
		width = maxf(width, lerpf(3.0, 24.0, courtyard) * smoothstep(-39, -25, along))
		if absf(along) < 14:
			width = maxf(width, 5.6)
		# The lane behind the northern cottages opens into Kestrel Court.
		var east := x - float(site.point.x)
		if along < -12.0 and east > 0.0:
			var corner := Vector2(maxf(0, east - 22.0), maxf(0, absf(along + 18.4) - 1.8))
			apron = maxf(apron, 1.0 - smoothstep(0.82, 2.91, corner.length()))
		# Continue the paving under the belfry steps and in front of the mill.
		if along >= 6 and along <= 17:
			var walk := absf(x - float(site.point.x) + 20.25 * site.side)
			var mill := absf(x - float(site.point.x) - 21 * site.side)
			if minf(walk, mill) < 3.2:
				return 1.0
	return maxf(apron, 1.0 - smoothstep(width - 1.25, width + 1.25, lateral))


# Clearance for roadside props, in local coordinates facing the road.
func reserved(x: float, z: float, margin: float) -> bool:
	if cave and cave.distance(x, z) < margin + 5.0:
		return true
	if absf(minf(-z, TOTAL + z) - MILESTONE) < 0.9 + margin \
			and absf(x - road_x(z) - MILESTONE_OFFSET) < 1.6 + margin:
		return true
	var trail := byway_at(z)
	if trail and trail.reserved(x, z, margin, trail.distance_to_road(x, z)):
		return true
	var boundary := roundi(-z / LENGTH)
	if margin >= 0.5 and boundary > 0 and boundary <= passes.size():
		var offset := passes[boundary - 1].origin
		if absf(z - offset.z) < 6.0 + margin and absf(x - offset.x) < 26.0 + margin:
			return true
	var site := site_at(z)
	var along := z - float(site.point.y)
	if zone_at(z) >= BYWAY_START:
		var lot := DISTRICTS.extent(site.kind)
		return absf(x - site.point.x) < lot.x + margin and absf(along) < lot.y + margin
	var across := (x - float(site.point.x)) * float(site.side)
	# Leave the carriers a strip of grass between the road and the crop.
	# In particular, keep randomized streetlights out of the harvesting route.
	var verge := 2.56 if site.kind == "wheat" and ZONES[zone_at(z)].id == &"highhaven" else 0.0
	for field: Rect2 in site.fields:
		if field.grow(margin+verge).has_point(Vector2(x, z)):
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
			return absf(across) < 28 + margin and absf(along) < 29 + margin
		"orchard":
			# Fruit trees belong inside the orchard, clear of the two fences
			# and the yard between the cottages.
			var bounds := orchard_bounds(site)
			if absf(absf(along) - bounds.size.y * 0.5) <= margin + 0.1 and bounds.grow(margin).has_point(Vector2(x, z)):
				return true
			return across > 2.8 - margin and across < 23 + margin and absf(along) < 17 + margin
		"well", "guardhouse":
			return across > 2.8 - margin and across < 23 + margin and absf(along) < 18 + margin
	return false


func is_clearing(x: float, z: float) -> bool:
	var site := site_at(z)
	return site.kind == "clearing" and Vector2(x, z).distance_to(site.point) < 20.0


func forest(x: float, z: float, canopy := -1.0) -> float:
	var grove := _noise.get_noise_2d(x + 170, z - 140)
	var edge := smoothstep(30, 140, absf(x))
	if canopy < 0:
		canopy = ZONES[zone_at(z)].trees.canopy * smoothstep(0, 42, _pass_distance(z))
	var shade := smoothstep(-0.15, 0.65, grove + edge * 0.45)
	return lerpf(shade, 1.0, canopy)


func section(z: float) -> Section:
	var row := Section.new()
	row.z = z
	row.center = road_x(z)
	row.stretch = road_stretch(z)
	row.level = road_height(z)
	row.trail = byway_at(z)
	var site := site_at(z)
	var zone: Dictionary = ZONES[zone_at(z)]
	var edge := _pass_distance(z)
	var blend := smoothstep(0, 50, edge)
	row.canopy = zone.trees.canopy * smoothstep(0, 42, edge)
	row.planted = not site.fields.is_empty() and absf(z - site.point.y) < TERRACE
	row.paved = zone.type == "Sanctuary" or edge < 14
	row.water = site.kind == "river"
	row.relief = lerpf(1.0, zone.terrain.relief, blend)
	row.crags = zone.terrain.crags * blend
	# Open an occasional side valley between the Frostgate landmarks.
	# Keep the opposite cliff and the ridge behind the den intact.
	if row.crags > 0.0 and edge > 62.0:
		var gap := roundi(-z / INTERVAL)
		var left := (gap + seed_value) % 2 == 0
		var distance := absf(z + gap * INTERVAL)
		row.hollow = (-1.0 if left else 1.0) * (1.0 - smoothstep(13, 46, distance))
	row.end_distance = minf(-z, TOTAL + z)
	if zone_at(z) >= BYWAY_START:
		var lot := DISTRICTS.extent(site.kind)
		row.terrace = absf(z - site.point.y) - lot.y
		row.terrace_width = lot.x
	elif zone.fields or site.kind == "market":
		row.terrace = absf(z - site.point.y) - 30
		row.terrace_width = 56
	elif site.kind == "shelter":
		row.terrace = absf(z - site.point.y) - 8
		row.terrace_width = 16
	var boundary := roundi(-z / LENGTH)
	if edge < 62 and boundary > 0 and boundary <= passes.size():
		var link := passes[boundary - 1]
		row.cut = link.width
		row.ridge = link.ridge * (1.0 - smoothstep(0, 62, edge))
	return row


func height(x: float, z: float) -> float:
	var row := section(z)
	var offset := row.trail.distance_to_road(x, z) if row.trail else INF
	return terrain_height(row, x, bank_distance(x, z), offset)


func terrain_height(row: Section, x: float, bank: float, trail_offset: float) -> float:
	var z := row.z
	var side := absf(x - row.center)
	var noise := _noise.get_noise_2d(x, z)
	var terrace := maxf(row.terrace, side - row.terrace_width)
	var rolling := smoothstep(0, 24, terrace) * smoothstep(5, 46, side) * row.relief
	var y := row.level + rolling * maxf(0, 5.0 + 9.0 * noise)
	if bank < 20:
		y = lerpf(1.35, lerpf(3.0, y, smoothstep(7, 20, bank)), smoothstep(3, 7, bank))
	# Mountain saddles separate zones but leave the road open in both directions.
	var ridge := 0.0
	if row.ridge > 0:
		var shoulder := smoothstep(row.cut, row.cut + 38 + 9 * noise, side)
		ridge = row.ridge * shoulder * smoothstep(0, 20, terrace)
	if row.crags > 0.0:
		var rock := _noise.get_noise_2d(x * 2.8, z * 2.8)
		var width := 14.0 + 8.0 * _noise.get_noise_2d(x * 0.6, z * 0.3)
		var ledge := smoothstep(width, width + 34.0 + noise * 17, side)
		if (x - row.center) * row.hollow > 0.0:
			ledge *= 1.0 - absf(row.hollow) * (1.0 - smoothstep(66, 107, side))
		y += row.crags * ledge * (1.0 + 0.68 * noise + 0.32 * rock)
	# Stagger the near foothills and distant spurs. Keep the final steep
	# rise inside the playable heightmap, even at the widest point.
	var rim := absf(x)
	var outer := 0.0
	var wall := 0.0
	if row.end_distance < 36.0:
		# Break up the two end cliffs with spurs and scree, but leave a
		# level turning area and room for the camera behind each start.
		var crest := _noise.get_noise_2d(x * 2.67 - 71, z * 1.24)
		var spur := _noise.get_noise_2d(x * 6.24, z * 3.78 + 58)
		var foot := 19.0 + 2.9 * crest + 12.0 * smoothstep(5, 28, side)
		y += (1.0 - smoothstep(0, foot, row.end_distance)) * (14.0 + 9.0 * crest + 8.0 * spur)
		wall = 16.0 + 3.8 * crest + 1.1 * spur - row.end_distance
	if rim >= 110:
		var spine := _noise.get_noise_2d(x * 0.67, z * 0.32)
		var tooth := _noise.get_noise_2d(x * 1.86, z * 1.47)
		var base := 143 + 23 * spine + 8 * noise
		var rise := smoothstep(base, base + 84 + 15 * noise, rim)
		outer = rise * (43.0 + 26.0 * spine + 14.0 * tooth)
		wall = maxf(wall, rim - 201 - 15 * spine)
	var peaks := maxf(ridge, outer)
	y += peaks * (1.0 + noise * 0.68) + 3.0 * clampf(wall - 6, 0, 7)
	if row.trail and x * row.trail.side >= -40.0:
		y = row.trail.ground(x, z, y, noise, trail_offset)
	if cave and absf(z - cave.entrance.z) < 30.0:
		var local := Vector2(x - cave.entrance.x, z - cave.entrance.z)
		var apron := Rect2(-4, -6, 20, 12)
		var gap := local.distance_to(local.clamp(apron.position, apron.end))
		y = lerpf(cave.entrance.y, y, smoothstep(2.0, 14.0, gap))
	return y


func footstep_surface(point: Vector3, normal: Vector3) -> StringName:
	var bank := bank_distance(point.x, point.z)
	if point.y < Layout.WATER_LEVEL and bank <= Layout.RIVER_HALF_WIDTH:
		return &"water"
	if paving(point.x, point.z) >= 0.5:
		return &"stone"
	var on_road := minf(-point.z, TOTAL + point.z) > 18 \
			and absf(point.x - road_x(point.z)) < 2.2 * road_stretch(point.z)
	var trail := byway_at(point.z)
	if trail and (trail.distance_to_road(point.x, point.z) < 1.86 or trail.footpath_distance(point.x, point.z) < 1.25):
		return &"dirt"
	if on_road or bank < 5.55 or is_field(point.x, point.z):
		return &"dirt"
	return &"stone" if normal.y < 0.745 or point.y > 17 else &"grass"
