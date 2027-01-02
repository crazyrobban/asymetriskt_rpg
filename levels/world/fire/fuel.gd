extends RefCounted
## Index only vegetation that can burn. The existing MultiMeshes own all
## geometry. Integer centimetres identify the same plant after streaming.

const Budget := preload("res://levels/world/build_budget.gd")

enum Kind { CROP, BUSH, TREE }
const SPECIES := {"Wheat": Kind.CROP, "Barley": Kind.CROP, "Flax": Kind.CROP,
		"Shrub": Kind.BUSH, "Oak": Kind.TREE, "Birch": Kind.TREE,
		"Fir": Kind.TREE, "Spruce": Kind.TREE, "Apple": Kind.TREE, "Blossom": Kind.TREE}
const LIFETIME := [6.8, 24.0, 42.0]
const BURN_THROUGH := 0.7
const SMOKE_SECONDS := 135.0
const CELL := 4.0
const STEP_X := 0.7
const STEP_Z := 0.52
const TICKS := 10
# A regular tick adds tens of neighbours. Rebuilding an old plot can
# add thousands. Limit catch-up to a small slice of a physics frame.
const REPLAY_BUDGET := 320
const REACH := [0.56, 0.96, 0.78]
const ADJACENT := [Vector2i(70, 0), Vector2i(-70, 0), Vector2i(0, 52), Vector2i(0, -52)]


class Plant:
	var kind: int
	var point: Vector3
	var scale: float
	var height: float
	var mesh: MultiMesh
	var index: int
	var start := INF
	var rain_at := INF
	var stop: float:
		get: return minf(start + LIFETIME[kind], rain_at)

	func singed() -> bool:
		# Rain can spare a tree or a bush if its wood has not burned
		# through yet. A lit sheaf is lost, its neighbours may survive.
		return kind != Kind.CROP and stop < start + BURN_THROUGH * LIFETIME[kind]

	func available(time: float) -> bool:
		return time < start or (time >= stop and singed())

	func touching(feet: Vector3) -> bool:
		var reach: float = 0.17 + REACH[kind] * scale
		return feet.y < point.y + minf(1.34, height) and feet.y > point.y - 1.65 \
				and Vector2(feet.x - point.x, feet.z - point.z).length_squared() < reach * reach

	func along(origin: Vector3, offset: Vector3, now: float) -> float:
		var radius := 0.44 if kind == Kind.CROP else 0.76
		if kind != Kind.TREE:
			return _ellipsoid(origin, offset, point + Vector3.UP * height * 0.46, radius * scale, height * 0.62)
		# The low trunk and higher canopy leave space to shoot between trees.
		var trunk := AABB(point - Vector3(0.26, 0, 0.26) * scale, Vector3(0.52 * scale, height, 0.52 * scale))
		var hit = trunk.intersects_segment(origin, origin + offset)
		var time := INF
		if now - start < LIFETIME[Kind.TREE] * BURN_THROUGH or singed():
			time = _ellipsoid(origin, offset, point + Vector3.UP * height * 0.72,
					minf(1.91 * scale, height * 0.36), height * 0.33)
		if hit is Vector3:
			time = minf(time, (hit - origin).dot(offset) / offset.length_squared())
		return time

	func _ellipsoid(origin: Vector3, offset: Vector3, center: Vector3, radius: float, half: float) -> float:
		var unit := Vector3(radius, half, radius)
		var relative := (origin - center) / unit
		var step := offset / unit
		var c := relative.length_squared() - 1.0
		if c <= 0.0:
			return 0.0
		var a := step.length_squared()
		var b := step.dot(relative)
		var d := b * b - a * c
		return INF if d < 0.0 or b >= 0.0 else c / (-b + sqrt(d))

	func finish(now: float) -> bool:
		var progress := clampf((minf(stop, now) - start) / LIFETIME[kind], 0.0, 1.0)
		var charred := smoothstep(0.0, 0.89, progress)
		var heat := 1.0 - smoothstep(0.62, 1.0, progress)
		if now >= stop:
			heat = 0.0
			if not singed():
				charred = 1.0
		mesh.set_instance_custom_data(index, Color(charred, heat, 0, 0))
		return now >= stop


var plants: Dictionary[Vector2i, Plant] = {}
var active: Dictionary[Vector2i, Plant] = {}
var smoking: Dictionary[Vector2i, Plant] = {}
var _cells: Dictionary[Vector2i, Array] = {}
var _due: Dictionary[int, Array] = {}
var behind := false


static func key(p: Vector3) -> Vector2i:
	return Vector2i(roundi(p.x * 100.0), roundi(p.z * 100.0))


static func cell(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / CELL), floori(p.z / CELL))


func add(batch: MultiMeshInstance3D, species: String, transforms: Array, budget: Budget) -> void:
	var kind: int = SPECIES[species]
	var mesh := batch.multimesh
	var high := mesh.mesh.get_aabb().end.y
	var keys: Array[Vector2i] = []
	keys.resize(transforms.size())
	for i in transforms.size():
		if i % 256 == 0:
			await budget.pause()
		var pose: Transform3D = transforms[i]
		var item := Plant.new()
		item.kind = kind
		item.point = pose.origin
		item.scale = pose.basis.y.length()
		item.height = maxf(0.24, high * item.scale)
		item.mesh = mesh
		item.index = i
		var id := key(item.point)
		var tile := cell(item.point)
		plants[id] = item
		keys[i] = id
		if not _cells.has(tile):
			_cells[tile] = []
		_cells[tile].append(item)
	batch.tree_exiting.connect(_remove.bind(keys, mesh), CONNECT_ONE_SHOT)


func _remove(keys: Array[Vector2i], mesh: MultiMesh) -> void:
	for id in keys:
		var item := plants.get(id) as Plant
		if not item or item.mesh != mesh:
			continue
		var tile := cell(item.point)
		_cells[tile].erase(item)
		if _cells[tile].is_empty():
			_cells.erase(tile)
		plants.erase(id)
		active.erase(id)
		smoking.erase(id)


func nearby(point: Vector3) -> Array[Plant]:
	var result: Array[Plant] = []
	var center := cell(point)
	for x in range(center.x - 1, center.x + 2):
		for z in range(center.y - 1, center.y + 2):
			result.append_array(_cells.get(Vector2i(x, z), []))
	return result


func trace(origin: Vector3, end: Vector3, now: float) -> Dictionary:
	var offset := end - origin
	if offset.length_squared() < 0.0000001:
		return {}
	var lo := cell(origin.min(end)) - Vector2i.ONE
	var hi := cell(origin.max(end)) + Vector2i.ONE
	var closest: Plant
	var first := 1.00001
	for x in range(lo.x, hi.x + 1):
		for z in range(lo.y, hi.y + 1):
			for plant: Plant in _cells.get(Vector2i(x, z), []):
				if plant.kind != Kind.TREE and not plant.available(now):
					continue
				var t := plant.along(origin, offset, now)
				if t >= 0.0 and t <= 1.0 and t < first:
					first = t
					closest = plant
	if not closest:
		return {}
	return {"key": key(closest.point), "kind": closest.kind, "contact": origin + offset * first}


func light(id: Vector2i, at: float, rain := INF) -> void:
	var plant := plants.get(id) as Plant
	if plant and at < rain and plant.available(at):
		_schedule(id, plant, floori(at * TICKS), rain)


func _schedule(id: Vector2i, plant: Plant, tick: int, rain: float) -> void:
	plant.start = float(tick) / TICKS
	plant.rain_at = rain
	if not _due.has(tick):
		_due[tick] = []
	_due[tick].append(id)


func pending() -> bool:
	return not _due.is_empty()


# Advance only the leading edge. Walking into a field must not schedule an
# entire harvest on the frame the bolt lands. Catch up in chronological
# order after streaming, including fields ignited from opposite ends.
func advance(time: float) -> void:
	behind = false
	var count := 0
	var limit := floori(time * TICKS)
	while not _due.is_empty():
		var tick: int = _due.keys().min()
		if tick > limit:
			break
		var queue := _due[tick]
		while not queue.is_empty():
			if count >= REPLAY_BUDGET:
				behind = true
				return
			count += 1
			var id: Vector2i = queue.pop_back()
			var plant := plants.get(id) as Plant
			if not plant or is_inf(plant.start) or roundi(plant.start * TICKS) != tick:
				continue # Unloaded, or a nearer flame arrived first.
			if time < plant.stop:
				active[id] = plant
			else:
				_finish(id, plant, time)
			if plant.kind == Kind.CROP:
				_spread(id, tick, plant.rain_at)
		_due.erase(tick)


func update_heat(time: float) -> void:
	for id: Vector2i in smoking.keys():
		if time >= smoking[id].stop + SMOKE_SECONDS:
			smoking.erase(id)
	for id: Vector2i in active.keys():
		if _finish(id, active[id], time):
			active.erase(id)


func _finish(id: Vector2i, plant: Plant, time: float) -> bool:
	if not plant.finish(time):
		return false
	if plant.kind == Kind.TREE and not plant.singed() and time < plant.stop + SMOKE_SECONDS:
		smoking[id] = plant
	return true


func _spread(from: Vector2i, tick: int, rain: float) -> void:
	# Stalks vary in dryness. The prevailing wind favours the east, so
	# a flame follows irregular furrows without crossing a missing row.
	for delta: Vector2i in ADJACENT:
		var next := from + delta
		# Field edges at a half centimetre can round in opposite directions.
		if not plants.has(next):
			var side := delta.sign()
			next = next + side if plants.has(next + side) else next - side
		var neighbour := plants.get(next) as Plant
		if not neighbour or neighbour.kind != Kind.CROP or neighbour.start * TICKS <= tick + 2:
			continue
		var delay := 2 + absi(hash(next)) % 6
		if delta.x < 0:
			delay += 2
		var at := float(tick + delay) / TICKS
		# Never queue a spark for the far side of the next shower.
		if at < rain and neighbour.start > at:
			_schedule(next, neighbour, tick + delay, rain)
