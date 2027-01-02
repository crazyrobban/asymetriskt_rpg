extends "res://tools/combat_lab_beta/chrome.gd"
## Preview on a private RNG. No equipment, skill list or undo history is changed.
const Rules := preload("res://game_data/proficiency.gd")
var book
var rule: Dictionary
var weapon: String
var score := SpinBox.new()
var result: Label
var heading: Label
var generate: Button
var rng := RandomNumberGenerator.new()
var last := {}


func setup(source, settings: Dictionary, item := "", points := 90) -> void:
	book = source
	weapon = item
	rule = settings
	label(self, Rect2(0, 0, 100, 26), "Test score", 13, DIM)
	heading = label(self, Rect2(108, 0, size.x - 108, 26), "", 14, MINT)
	score.value = points
	score.get_line_edit().select_all_on_focus = true
	put(self, score, Rect2(0, 33, 96, 38))
	generate = button(self, Rect2(108, 33, size.x - 108, 38), "Generate example", roll)
	tint(generate, true)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	put(self, scroll, Rect2(0, 82, size.x, size.y - 82))
	result = Label.new()
	result.custom_minimum_size.x = size.x - 18
	result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result.add_theme_color_override("font_color", INK)
	result.add_theme_font_size_override("font_size", 14)
	scroll.add_child(result)
	score.value_changed.connect(func(_value): update_score())
	update_score()


func update_score() -> void:
	last.clear()
	var issue := Rules.validate(book, rule.levels)
	generate.disabled = not issue.is_empty()
	if issue:
		heading.text = "Check levels"
		result.text = issue
		return
	var level := Rules.level_at(rule.levels, int(score.value))
	heading.text = level.name
	result.text = "%d guaranteed   ·   %d random\n" % [level.always.size(), level.count]
	result.text += "Try another score or draw skills for this level."


func roll() -> void:
	if score.get_line_edit().has_focus(): score.apply()
	if generate.disabled: return
	last = Rules.draw(book, rule, int(score.value), rng, weapon)
	var lines := []
	if last.missing:
		lines.append("Missing %d skills. Add more choices with a weight above zero." % last.missing)
	if last.always: lines.append("Guaranteed   ·   " + ", ".join(last.always.map(book.title)))
	if last.random: lines.append("Random   ·   " + ", ".join(last.random.map(book.title)))
	if not lines: lines.append("No additional skills at this level.")
	result.text = "\n".join(lines)
	result.get_parent().scroll_vertical = 0
