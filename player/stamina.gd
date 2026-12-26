extends RefCounted

const MAXIMUM := 100.0
const REST := 1.0
const RECOVERY := 20.0

var current := MAXIMUM
var _delay := 0.0


func spend(cost: float) -> bool:
	if not is_finite(cost) or cost <= 0.0 or cost > current:
		return false
	current -= cost
	_delay = REST
	return true


func advance(delta: float) -> void:
	var rest := minf(delta, _delay)
	_delay -= rest
	current = minf(MAXIMUM, current + RECOVERY * (delta - rest))
