extends Control

const Style := preload("res://interface/style.gd")
var _message := ""
var _left := 0.0
@onready var level := $"../.."


func impact(result: String) -> void:
	report(result, 0.78)


func report(message: String, seconds := 1.26) -> void:
	_message = message
	_left = seconds


func _process(delta: float) -> void:
	_left = maxf(0.0, _left - delta)
	if visible:
		queue_redraw()


func _draw() -> void:
	var factor: Vector2 = level.player.hud.scale
	draw_set_transform(Vector2.ZERO, 0, factor)
	var gauntlet: bool = level.mode == level.Mode.GAUNTLET
	var title := "Blackpine Pass"
	if gauntlet:
		title = "Round %d / %d" % [level.wave + 1, level.Roster.WAVES.size()]
	Style.panel(self, Rect2(20, 20, 411, 86))
	Style.mark(self, Style.Mark.SWORDS, Vector2(49, 47), 29)
	Style.text(self, title, 72, 47, 163, 17, Style.GOLD, HORIZONTAL_ALIGNMENT_LEFT, Style.TITLE)
	Style.key(self, "8", 232, 47, 22)
	Style.text(self, "Bestiary", 261, 47, 68, 15, Style.PAPER)
	Style.key(self, "R", 343, 47, 22)
	Style.text(self, "Retry", 372, 47, 51, 15, Style.PAPER)
	Style.rule(self, 39, 68, 372)
	if level.player.attack.progress < 1.0:
		Style.bar(self, Rect2(39, 82, 372, 9), level.player.attack.progress, Style.GOLD)
	else:
		var hint := "Tab  Target      ·      Left  Attack      ·      Right  Block"
		if level.player.stasis and level.player.stasis.channeling:
			hint = "Release left mouse to end Stasis"
		elif level.player.focusing:
			hint = "Release left mouse to close the doors"
		elif level.player.spell_ready:
			hint = "Left  Channel      ·      Right  Cancel"
		Style.text(self, hint, 38, 86, 380, 15, Style.DIM)
	var banner := _message if _left > 0.0 else ""
	var color := Style.RED if banner.begins_with("-") else Style.GOLD
	if level.player.health <= 0:
		banner = "Defeated   ·   R to retry"
		color = Style.RED
	elif level.won:
		banner = "Gauntlet cleared" if gauntlet else "Duel won"
		color = Style.GOLD
	elif level.intermission > 1.2:
		banner = "Next round in %d" % ceili(level.INTERVAL - level.intermission)
		if level.recovered > 0:
			banner = "+%d HP   ·   " % level.recovered + banner
	if banner:
		draw_set_transform(Vector2(640, 0) * (Vector2.ONE - factor), 0, factor)
		var width := Style.TITLE.get_string_size(banner, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x + 48
		var box := Rect2(640 - width / 2.0, 38, width, 48)
		Style.panel(self, box, color)
		Style.text(self, banner, box.position.x, 62, width, 21, color, HORIZONTAL_ALIGNMENT_CENTER, Style.TITLE)
