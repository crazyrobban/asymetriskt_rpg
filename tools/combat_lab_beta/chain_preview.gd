extends "res://tools/combat_lab_beta/preview.gd"
## Play the lab's existing heavy chain with its authored settings. Record the
## real handoffs, input windows and contacts, including the hit-gated finish.
const MOVES := [Action.HEAVY, Action.RISE, Action.FINISH]
const TITLES := ["Heavy attack", "Underhand", "Overhead"]
var starts := PackedInt32Array()
var impacts := PackedInt32Array()
var windows: Array[Vector2i] = []


func advance() -> void:
	if action in [Action.HEAVY, Action.RISE] and _window() and not queued:
		request(Action.HEAVY)
	super.advance()


func phase_names() -> Array:
	match action:
		Action.RISE: return Tuning.Underhand.PHASES
		Action.FINISH: return Tuning.OVERHEAD.PHASES
	return Tuning.Timing.PHASES


func measure() -> void:
	simulate_impact = false
	selected = Action.HEAVY
	tuning.values.range = 2.0
	phases.clear()
	tips.clear()
	starts.clear()
	impacts.clear()
	windows.clear()
	rewind()
	while action != Action.IDLE and cursor < 1800:
		if starts.size() < MOVES.size() and action == MOVES[starts.size()]:
			starts.append(cursor)
			impacts.append(-1)
			windows.append(Vector2i(-1, -1))
		var i := starts.size() - 1
		if _window():
			var first := cursor if windows[i].x < 0 else windows[i].x
			windows[i] = Vector2i(first, cursor + 1)
		if hit and impacts[i] < 0:
			impacts[i] = cursor
		tips.append(model.human.weapon.global_transform * TIP)
		phases.append(_phase())
		advance()
	tips.append(model.human.weapon.global_transform * TIP)
	rewind()


func current_move() -> int:
	return starts.bsearch(cursor, false) - 1
