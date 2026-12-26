extends RefCounted
## Positive moves go right in camera space. Only the local player pays for a move.

const Stamina := preload("res://player/stamina.gd")
enum Kind { NONE, HOP, ROLL, STEP, BLINK }
const COST := 30.0
const DOUBLE_TAP := 0.26
const DURATION := [0.0, 0.40, 0.60, 0.36, 0.38]
const DISTANCE := [0.0, 1.65, 3.1, 1.9, 3.7]
const BLINK_AT := 0.42

var move := 0
var phase := 0.0
var heading := 0.0
var active: bool:
	get: return move != 0
var evading: bool:
	get: return active and phase >= 0.08 and phase < 0.75
var _last_side := 0
var _remaining := 0.0
var _request := 0


static func kind_for(role: String, teleport: bool) -> Kind:
	match role:
		"Warrior": return Kind.HOP
		"Rogue": return Kind.ROLL
		"Mage": return Kind.BLINK if teleport else Kind.STEP
	return Kind.NONE


func clear_taps() -> void:
	_request = 0
	_last_side = 0
	_remaining = 0.0


func tap(side: int) -> void:
	if active or _request:
		return
	if _last_side == side and _remaining > 0.0:
		clear_taps()
		_request = side
	else:
		_last_side = side
		_remaining = DOUBLE_TAP


func advance(delta: float, can_start: bool, kind: Kind, yaw: float, stamina: Stamina) -> Vector3:
	_remaining -= delta
	if not can_start:
		clear_taps()
	if _request:
		if kind != Kind.NONE and stamina.spend(COST):
			move = kind * _request
			heading = yaw
			phase = 0.0
		clear_taps()
	if not active:
		return Vector3.ZERO
	var previous := phase
	advance_pose(delta)
	if not active:
		return Vector3.ZERO
	# Integrate the distance curve, keeping distance independent of physics rate.
	var step := _distance(phase) - _distance(previous)
	return Vector3.RIGHT.rotated(Vector3.UP, heading) * signi(move) * step


func advance_pose(delta: float) -> void:
	if active:
		phase += delta / DURATION[absi(move)]
		if phase >= 1.0:
			move = 0
			phase = 0.0


func _distance(t: float) -> float:
	var kind := absi(move)
	if kind == Kind.BLINK:
		return DISTANCE[kind] if t >= BLINK_AT else 0.0
	return DISTANCE[kind] * smoothstep(0.04, 0.9, t)
