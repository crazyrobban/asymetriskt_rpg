extends RefCounted
## Compact visual state shared by the local controller and remote puppets.
## The two distances are measured from the feet to the rim in the wall plane.

enum { FREE, BRACE, KICK, CATCH, HANG, LEFT, RIGHT, PULL, LOWER, DROP, VAULT }

# Reserve the next bit of the move ID for dangling feet. The sign still
# encodes the contact material. Neither flag needs a second network update.
const OVERHANG := 1 << 4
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
var open_below := false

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
		open_below = false
		height = 0.0
		distance = 0.0


func snapshot() -> Vector4:
	if not active and phase == 0.0:
		return Vector4.ZERO
	var kind := move | OVERHANG if open_below else move
	return Vector4(-kind if wood else kind, phase, height, distance)


static func allowed(data: Vector4, role: String) -> bool:
	if not valid(data):
		return false
	if data == Vector4.ZERO:
		return true
	if data.x == -VAULT:
		return role in ["Warrior", "Mage"]
	return role == "Rogue"


static func valid(data: Vector4) -> bool:
	if not data.is_finite() or data.x != roundf(data.x) or absf(data.x) > OVERHANG + LOWER:
		return false
	var kind := absi(int(data.x))
	return (kind <= DROP or data.x == -VAULT or (kind >= OVERHANG + CATCH and kind <= OVERHANG + LOWER)) \
			and data.y >= 0.0 and data.y <= 1.0 and absf(data.z) < 2.5 and absf(data.w) < 1.5


func follow(data: Vector4, weight: float) -> void:
	var encoded := absi(int(data.x))
	open_below = (encoded & OVERHANG) != 0
	var kind := encoded & ~OVERHANG
	if move != kind or data.y < phase:
		weight = 1.0
	move = kind
	wood = data.x < 0
	phase = lerpf(phase, data.y, weight)
	height = lerpf(height, data.z, weight)
	distance = lerpf(distance, data.w, weight)
