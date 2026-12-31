extends RefCounted
## Compact replacement for the weapon and skill panels while both hands are busy.

const Style := preload("res://interface/style.gd")
const Motion := preload("res://player/climbing/motion.gd")


static func away_key(orbit: Node3D, normal: Vector3) -> String:
	var axis := orbit.global_basis.inverse() * normal
	if absf(axis.x) >= absf(axis.z):
		return "D" if axis.x > 0 else "A"
	return "S" if axis.z > 0 else "W"


static func draw(canvas: Control, player) -> void:
	var pose: Motion = player.climb.pose
	var mid := floorf(canvas.size.x * 0.5)
	match pose.move:
		Motion.BRACE:
			# Put the short-lived timing cue close to the action.
			var key := away_key(player.orbit, player.climb.normal)
			canvas.draw_set_transform(Vector2(mid - 146, canvas.size.y * 0.785))
			Style.panel(canvas, Rect2(0, 0, 292, 64), Style.GOLD)
			Style.mark(canvas, Style.Mark.JUMP, Vector2(30, 26), 30, Style.ROLE.Rogue)
			Style.text(canvas, "Wall jump", 52, 26, 107, 18)
			Style.key(canvas, key, 163, 26, 30, true)
			Style.text(canvas, "+", 199, 26, 15, 16, Style.DIM)
			Style.key(canvas, "Space", 217, 26, 57, true)
			Style.bar(canvas, Rect2(17, 47, 258, 5), 1.0 - pose.phase, Style.ROLE.Rogue)
		Motion.CATCH, Motion.HANG, Motion.LEFT, Motion.RIGHT:
			canvas.draw_set_transform(Vector2(mid - 209, canvas.size.y - 78))
			Style.panel(canvas, Rect2(0, 0, 418, 52))
			Style.key(canvas, "Space", 19, 26, 58)
			Style.text(canvas, "Climb", 85, 26, 58)
			Style.key(canvas, "A", 153, 26, 23, pose.move == Motion.LEFT)
			Style.key(canvas, "D", 182, 26, 23, pose.move == Motion.RIGHT)
			Style.text(canvas, "Move", 213, 26, 56)
			Style.key(canvas, "Ctrl", 292, 26, 41)
			Style.text(canvas, "Drop", 341, 26, 55)
		Motion.FREE:
			var pace_label: bool = player.sneaking or player.slow_walk_enabled
			canvas.draw_set_transform(Vector2(mid - 105, canvas.size.y - (185 if pace_label else 139)))
			Style.panel(canvas, Rect2(0, 0, 210, 41))
			Style.key(canvas, "Ctrl", 18, 20, 42)
			Style.text(canvas, "Hang from edge", 69, 20, 133, 15)
