extends RefCounted
## Each trip rolls its own fronts. Sample the shared street clock directly so
## a late load, reroll or host handoff needs no catch-up simulation.

const CLEAR := Vector2(0, 0)
const CLOUDS := Vector2(1, 0)
const RAIN := Vector2(1, 1)
const PHASES := [CLEAR, CLOUDS, RAIN, CLOUDS]
const OPTIONS := {"clear": CLEAR, "clouds": CLOUDS, "rain": RAIN}
const THRESHOLD := 0.02

var clouds := 0.0
var rain := 0.0
var wetness := 0.0
var sheltered := false
var ends := PackedFloat64Array()
var fades := PackedFloat64Array()
var _override := ""
var _rain_starts := PackedFloat64Array()


func start(world_seed: int, preview := "") -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([world_seed, "weather"])
	_override = preview
	ends.clear()
	fades.clear()
	_rain_starts.clear()
	var at := 0.0
	for i in 48:
		var sky: Vector2 = PHASES[i % PHASES.size()]
		# Keep a front for several minutes at normal speed. The short
		# --weather=fast preview still samples the exact same forecast.
		var hold := rng.randf_range(150.0, 330.0)
		if sky == CLOUDS:
			hold = rng.randf_range(75.0, 160.0)
		elif i == 0:
			hold = rng.randf_range(105.0, 210.0)
		fades.append(rng.randf_range(18.0, 32.0))
		at += hold + fades[i]
		ends.append(at)
		if PHASES[(i + 1) % PHASES.size()] == RAIN:
			# Invert the same smoothstep as _sky. A fire started far from
			# the camera must stop at the very same tick on every machine.
			var fraction := 0.5 - sin(asin(1.0 - 2.0 * THRESHOLD) / 3.0)
			_rain_starts.append(at - (1.0 - fraction) * fades[i])
	sample(0.0, false)


# Absolute time of the first rain after a dry instant. Sheltering the
# camera does not keep a field outside dry. Sample without advancing time.
func next_rain(seconds: float) -> float:
	if _override in OPTIONS:
		return seconds if _override == "rain" else INF
	if ends.is_empty():
		return INF
	var rate := 6.0 if _override == "fast" else 1.0
	var time := fposmod(seconds * rate, ends[-1])
	if _sky(time).y >= THRESHOLD:
		return seconds
	var next := _rain_starts.bsearch(time)
	var onset := _rain_starts[next] if next < _rain_starts.size() else ends[-1] + _rain_starts[0]
	return seconds + (onset - time) / rate


func sample(seconds: float, inside: bool) -> void:
	sheltered = inside
	var time := fposmod(seconds * (6.0 if _override == "fast" else 1.0), ends[-1])
	var sky := _sky(time)
	clouds = sky.x
	rain = sky.y
	# Sample the last half minute of the shared clock, including on late
	# arrival. Pools build up gradually and stay after the final raindrops.
	wetness = 0.21 * rain + 0.35 * _sky(time - 4.0).y + 0.29 * _sky(time - 12.0).y + 0.15 * _sky(time - 26.0).y


func _sky(time: float) -> Vector2:
	if time < 0:
		time += ends[-1]
	var i := mini(ends.bsearch(time, false), ends.size() - 1)
	var blend := smoothstep(ends[i] - fades[i], ends[i], time)
	var current: Vector2 = PHASES[i % PHASES.size()]
	var next: Vector2 = PHASES[(i + 1) % PHASES.size()]
	return OPTIONS.get(_override, current.lerp(next, blend))


func exposed() -> bool:
	return not sheltered and rain > THRESHOLD
