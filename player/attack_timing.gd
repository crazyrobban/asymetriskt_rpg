extends RefCounted
## Remap elapsed time to the pose coordinates used by the rig, grip and weapon traces.
## Keep elapsed progress linear for cooldown displays. Profiles are in milliseconds.
const Blade := preload("res://player/one_handed_blade.gd")
const Gear := preload("res://inventory/gear.gd")
const PHASES := ["Preparation", "Windup", "Acceleration", "Strike", "Follow-through", "Recovery"]
const POSES := [0.0, 0.08, Blade.WINDUP, Blade.THRUST_CONTACT, 0.48, Blade.FOLLOW, 1.0]
const GREATAXE := {
	Blade.Move.LEFT: [105, 235, 135, 125, 160, 440],
	Blade.Move.RIGHT: [110, 250, 125, 115, 170, 430],
	Blade.Move.OVERHEAD: [120, 300, 130, 100, 145, 405],
	Blade.Move.STAB: [90, 200, 120, 130, 145, 515],
}

var durations: PackedInt32Array
var total_ms := 0
var _slopes := PackedFloat64Array()


func _init(times: PackedInt32Array) -> void:
	assert(times.size() == PHASES.size())
	durations = times.duplicate()
	for ms in durations:
		assert(ms > 0)
		total_ms += ms
	# Match velocity at phase boundaries without overshooting either pose.
	# Harmonic means keep the curve monotone even with extreme slider settings.
	var previous := 0.0
	for i in durations.size():
		var rate: float = (POSES[i + 1] - POSES[i]) / durations[i]
		_slopes.append(rate if i == 0 else 2.0 * previous * rate / (previous + rate))
		previous = rate
	_slopes.append(previous)


static func profile(weapon: int, move: int) -> Array:
	if weapon == Gear.ITEMS.Greataxe and GREATAXE.has(move):
		return GREATAXE[move].duplicate()
	return []


func phase_at(progress: float) -> int:
	var elapsed := progress * total_ms
	for i in durations.size():
		if elapsed < durations[i]:
			return i
		elapsed -= durations[i]
	return durations.size() - 1


func pose_at(progress: float) -> float:
	var elapsed := progress * total_ms
	for i in durations.size():
		if elapsed <= durations[i]:
			var t := maxf(0.0, elapsed) / durations[i]
			var start := _slopes[i] * durations[i]
			var end := _slopes[i + 1] * durations[i]
			return lerpf(POSES[i], POSES[i + 1], t * t * (3.0 - 2.0 * t)) \
					+ t * (1.0 - t) * (start * (1.0 - t) - end * t)
		elapsed -= durations[i]
	return 1.0
