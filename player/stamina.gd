extends RefCounted

const MAXIMUM := 100.0
const REST := 1.0
const RECOVERY := 20.0
const RAIN_RECOVERY := 14.0

var current := MAXIMUM
var _delay := 0.0


func spend(cost: float) -> bool:
	if not is_finite(cost) or cost <= 0.0 or cost > current:
		return false
	current -= cost
	_delay = REST
	return true


func advance(delta: float, soaked := false) -> void:
	var rest := minf(delta, _delay)
	_delay -= rest
	var rate := RAIN_RECOVERY if soaked else RECOVERY
	current = minf(MAXIMUM, current + rate * (delta - rest))
