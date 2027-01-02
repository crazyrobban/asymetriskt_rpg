extends RefCounted
## Compact replacement for the weapon and skill panels while both hands are busy.

const Style := preload("res://interface/style.gd")
const Motion := preload("res://player/climbing/motion.gd")


static func away_key(orbit: Node3D, normal: Vector3) -> String:
	var axis := orbit.global_basis.inverse() * normal
	if absf(axis.x) >= absf(axis.z):
		return "D" if axis.x > 0 else "A"
	return "S" if axis.z > 0 else "W"


# Aim the first jump within half an eighth-turn of the red panel. On
# contact the kick only needs one key, even with a diagonal camera.
static func launch_keys(orbit: Node3D, toward: Vector3) -> String:
	var axis := orbit.global_basis.inverse() * toward
	if maxf(absf(axis.x), absf(axis.z)) >= cos(PI / 8.0):
		return away_key(orbit, toward)
	return ("S" if axis.z > 0 else "W") + "+" + ("D" if axis.x > 0 else "A")


static func on_crest(orbit: Node3D, offset: Vector3, toward: Vector3) -> bool:
	if offset.slide(Vector3.UP).length_squared() > 0.8 * 0.8:
		return false
	# Both panels stand 2.4 m from the bird. A 0.32 m capsule needs to
	# cover 2.08 m from centre. Project a 2.52 m approach onto the panel
	# normal so there's still time to kick near the end of the window.
	var local := (orbit.global_basis.inverse() * toward).abs()
	var alignment := maxf(maxf(local.x, local.z), (local.x + local.z) / sqrt(2.0))
	return 2.08 - offset.dot(toward) <= 2.52 * alignment


# These markers are directions for visitors. The traversal controller
# always tests physical geometry, even when there is no sign nearby.
static func mark(parent: Node3D, footing: Vector3, toward: Vector3, kick := false) -> void:
	var marker := Marker3D.new()
	marker.position = footing
	marker.basis = Basis.looking_at(toward)
	marker.set_meta(&"wall_jump", kick)
	marker.add_to_group(&"climb_signs")
	parent.add_child(marker)


static func hint(player) -> String:
	if not player.is_on_floor() or player.climb.active or player.is_blocking or player.dodge.active:
		return ""
	for marker: Marker3D in player.get_tree().get_nodes_in_group(&"climb_signs"):
		var feet := marker.to_local(player.global_position)
		if absf(feet.y) > 0.16 or absf(feet.x) > 1.23:
			continue
		var forward := -marker.global_basis.z
		if marker.get_meta(&"wall_jump"):
			if on_crest(player.orbit, player.global_position - marker.global_position, forward):
				return launch_keys(player.orbit, forward)
		elif feet.z > 0.68 and feet.z < (3.85 if Input.is_action_pressed("sprint") else 2.28) \
				and forward.dot(-player.orbit.global_basis.z) > 0.94:
			return "Catch"
	return ""


static func draw(canvas: Control, player, entry := "") -> void:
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
			var y := canvas.size.y - (185 if pace_label else 139)
			if not player.climb.near_edge and entry:
				var key := ("W" if entry == "Catch" else entry) + " + Space"
				var help := "Catch the ledge" if entry == "Catch" else "Jump to red wall"
				if player.stamina.current < player.JUMP_COST:
					key = "Wait"
					help = "Need 30 stamina"
				elif player.sneaking or (player.slow_walk_enabled and not Input.is_action_pressed("sprint")):
					key = "C" if player.sneaking else "V"
					help = "Use normal pace"
				canvas.draw_set_transform(Vector2(mid - 141, y))
				Style.panel(canvas, Rect2(0, 0, 282, 41))
				Style.key(canvas, key, 14, 20, 98)
				Style.text(canvas, help, 126, 20, 147, 15)
				return
			canvas.draw_set_transform(Vector2(mid - 105, y))
			Style.panel(canvas, Rect2(0, 0, 210, 41))
			Style.key(canvas, "Ctrl", 18, 20, 42)
			Style.text(canvas, "Hang from edge", 69, 20, 133, 15)
