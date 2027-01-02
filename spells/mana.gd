extends RefCounted
## One pool for channeled spells and individual shots. Keep fractional costs
## across spell swaps, but a new cast always interrupts fractional recovery.

const MAXIMUM := 100
const RECOVERY := 5.0
const DELAY := 2.0

var current := MAXIMUM
var delay := 0.0
var _drain := 0.0
var _credit := 0.0


func spend(cost: int) -> bool:
	if cost <= 0 or current < cost:
		return false
	current -= cost
	_interrupt()
	return true


func channel(delta: float, rate: float) -> void:
	_interrupt()
	_drain += delta * rate
	var amount := floori(_drain + 0.000001)
	_drain -= amount
	current = maxi(0, current - amount)


func _interrupt() -> void:
	delay = DELAY
	_credit = 0.0


func recover(delta: float) -> void:
	# Count only the part of this frame after the cooldown. The result is
	# the same across frame rates and after an unusually long frame.
	var waiting := minf(delay, delta)
	delay -= waiting
	if delta <= waiting or current >= MAXIMUM:
		return
	_credit += (delta - waiting) * RECOVERY
	var gain := floori(_credit + 0.000001)
	_credit -= gain
	current = mini(MAXIMUM, current + gain)
	if current == MAXIMUM:
		_drain = 0.0
		_credit = 0.0
