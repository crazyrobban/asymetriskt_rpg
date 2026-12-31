extends RefCounted
## Compact visual state shared by the local controller and remote puppets.
## The two distances are measured from the feet to the rim in the wall plane.

enum { FREE, BRACE, KICK, CATCH, HANG, LEFT, RIGHT, PULL, LOWER, DROP }

const WINDOW := 0.30
const CATCH_TIME := 0.24
const STEP_TIME := 0.48
const PULL_TIME := 1.12
const LOWER_TIME := 1.26
const TURN := 0.18
const OVER := 0.61

var move := FREE
var phase := 0.0
var height := 0.0
var distance := 0.0
var wood := false

var active: bool:
	get: return move != FREE
var approach: float:
	get: return phase if move == FREE else 0.0
var ascent: float:
	get:
		match move:
			PULL: return phase
			LOWER: return 1.0 - clampf((phase - TURN) / (1.0 - TURN), 0.0, 1.0)
		return 0.0


func start(next: int) -> void:
	move = next
	phase = 0.0
	if next == FREE or next == KICK or next == DROP or next == BRACE:
		height = 0.0
		distance = 0.0


func snapshot() -> Vector4:
	if not active and phase == 0.0:
		return Vector4.ZERO
	return Vector4(-move if wood else move, phase, height, distance)


static func valid(data: Vector4) -> bool:
	return data.is_finite() and data.x == roundf(data.x) and absf(data.x) <= DROP \
			and data.y >= 0.0 and data.y <= 1.0 and absf(data.z) < 2.5 and absf(data.w) < 1.5


func follow(data: Vector4, weight: float) -> void:
	var kind := absi(int(data.x))
	if move != kind or data.y < phase:
		weight = 1.0
	move = kind
	wood = data.x < 0
	phase = lerpf(phase, data.y, weight)
	height = lerpf(height, data.z, weight)
	distance = lerpf(distance, data.w, weight)
