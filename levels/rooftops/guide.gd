extends Control

const Style := preload("res://interface/style.gd")
const Court := preload("res://levels/rooftops/court.gd")
const Prompt := preload("res://player/climbing/prompt.gd")
const Motion := Prompt.Motion
enum { STREET, FIRST_GRIP, LINE_UP, KICK, HIGH_GRIP, RETURN, EXTRA, LET_GO, COMPLETE, MISSED }

var _step := -1
var _toward := ""
var _away := ""
var _retry := false
var _slow := ""
var _bracing := false
var _feedback := ""


func reset() -> void:
	_step = -1
	_bracing = false
	_feedback = ""


func _watch_attempt(player, pose: Motion) -> void:
	# Leave one specific cue after a miss. Input and timing stay with the
	# controller, so the lesson cannot make a jump easier than it is in town.
	if pose.move == Motion.BRACE:
		if not _bracing:
			_feedback = "Tap again when the green bar appears."
			if Input.is_action_pressed("jump"):
				_feedback = "Release Space between the two jumps."
		if Input.is_action_just_pressed("jump"):
			var key := Prompt.away_key(player.orbit, player.climb.normal)
			_feedback = "Press %s with Space to kick away." % key
		if player.position.x > 0.0:
			_feedback = "Jump at red first. Kick back toward green."
	elif pose.move == Motion.KICK:
		_feedback = "Start on the brass bird for more height."
	elif pose.move in [Motion.CATCH, Motion.HANG, Motion.PULL, Motion.LOWER]:
		_feedback = ""
	_bracing = pose.move == Motion.BRACE


func update_step(player, checkpoint: bool, crossed: bool, returned: bool) -> void:
	var pose: Motion = player.climb.pose
	if checkpoint:
		_watch_attempt(player, pose)
	# Keep the instruction stable while the camera arcs across the gap.
	if pose.move == Motion.KICK:
		return
	var next := STREET
	var x := absf(player.position.x)
	var z := absf(player.position.z)
	var direction := Vector3.LEFT
	if returned:
		next = COMPLETE
	elif pose.move == Motion.LOWER:
		next = LET_GO
	elif pose.move in [Motion.CATCH, Motion.HANG, Motion.LEFT, Motion.RIGHT, Motion.PULL]:
		if _step == LET_GO and pose.move != Motion.PULL:
			return
		next = FIRST_GRIP if player.climb.ledge.lip.y < Court.EAST - 0.2 else HIGH_GRIP
	elif crossed:
		if pose.move == Motion.DROP:
			return
		var extra: bool = player.is_on_floor() and player.position.x > 4.5 and z < 2.5
		next = EXTRA if extra and not player.climb.near_edge else RETURN
	elif checkpoint and (pose.move == Motion.DROP or player.position.y < Court.DECK - 0.23):
		next = MISSED
	elif checkpoint:
		if _feedback and x > 1.15 and player.is_on_floor() and not pose.active:
			next = MISSED
		else:
			var ready := Prompt.on_crest(player.orbit, player.position, direction)
			next = KICK if ready or player.jumping or pose.active else LINE_UP
	if next == STREET and player.position.z < 0:
		direction = Vector3.BACK
	elif next == STREET:
		direction = Vector3.FORWARD
	var toward := Prompt.away_key(player.orbit, direction)
	if next == KICK:
		toward = Prompt.launch_keys(player.orbit, direction)
	var away := Prompt.away_key(player.orbit, -direction)
	var slow := "C" if player.sneaking else ("V" if player.slow_walk_enabled else "")
	if _step != next or _toward != toward or _away != away or _retry != checkpoint or _slow != slow:
		_slow = slow
		_step = next
		_toward = toward
		_away = away
		_retry = checkpoint
		queue_redraw()


func _draw() -> void:
	var factor: float = get_node("/root/Preferences").window_factor()
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE * factor)
	var title := ""
	var line := ""
	var hint := ""
	var part := 1
	match _step:
		STREET:
			title = "Reach the gallery"
			line = "Stand a few steps from the green doors."
			hint = "Hold %s and tap Space to catch the brass rim." % _toward
		FIRST_GRIP:
			title = "Pull up"
			line = "Move along the ledge with A or D."
			hint = "Tap Space again to climb onto the gallery."
		LINE_UP:
			title = "Find your footing"
			part = 2
			line = "Stand in the centre of the brass bird."
			hint = "Look for the red banner on the taller tower."
		KICK:
			title = "Wall jump"
			part = 2
			line = "Hold %s and tap Space toward the red wall." % _toward
			hint = "On contact, release %s and tap %s + Space." % [_toward, _away]
		HIGH_GRIP:
			title = "The high ledge"
			part = 3
			line = "You caught the tower. Tap Space to climb."
			hint = "Explore the roof or lower yourself with Ctrl."
		RETURN:
			title = "Walk the roof"
			part = 3
			line = "Explore the roof, then return to the edge."
			hint = "Stop near the rim and press Ctrl to hang."
		EXTRA:
			title = "Optional crossing"
			part = 3
			line = "Take a running jump toward the red tower."
			hint = "Hold Shift + %s. Tap Space near the rim." % _toward
		LET_GO:
			title = "Controlled drop"
			part = 4
			line = "Wait until both hands catch the rim."
			hint = "Press Ctrl again when ready to let go."
		MISSED:
			title = "Try the crossing again" if _feedback else "Back to the gallery"
			part = 2
			line = _feedback if _feedback else "Your checkpoint is on the brass bird."
			hint = "Press R to line up and try again."
		COMPLETE:
			title = "Crossing complete"
			part = 4
			line = "You climbed a tower and landed safely."
			hint = "Try again or press 9 for Combat Practice."
		_:
			return
	if _step in [STREET, KICK, EXTRA] and _slow != "":
		hint = "Tap %s to return to full speed first." % _slow
	var accent := Style.ROLE.Rogue as Color
	Style.panel(self, Rect2(20, 20, 421, 139))
	Style.mark(self, Style.Mark.ROGUE, Vector2(49, 44), 24, accent)
	Style.text(self, "KESTREL COURT", 70, 44, 226, 15, Style.GOLD, HORIZONTAL_ALIGNMENT_LEFT, Style.TITLE)
	for i in 4:
		var p := Vector2(350 + i * 20, 44)
		Style.diamond(self, p, 5.7, accent if i < part else Style.BRASS)
		if i >= part:
			Style.diamond(self, p, 3.9, Style.INK)
	Style.text(self, title, 39, 78, 382, 23, Style.PAPER, HORIZONTAL_ALIGNMENT_LEFT, Style.TITLE)
	Style.text(self, line, 39, 111, 382, 16, Style.PAPER)
	Style.text(self, hint, 39, 135, 382, 16, accent)
	var width := size.x / factor
	var x := width - (474 if _retry else 314)
	Style.panel(self, Rect2(x, 20, width - x - 20, 48))
	Style.key(self, "R", x + 17, 44, 25)
	Style.text(self, "Retry", x + 51, 44, 58, 15)
	if _retry:
		Style.key(self, "Shift + R", x + 106, 44, 74)
		Style.text(self, "Restart", x + 189, 44, 74, 15)
		x += 160
	Style.key(self, "9", x + 109, 44, 25)
	Style.text(self, "Combat Practice", x + 143, 44, 139, 15, Style.DIM)
