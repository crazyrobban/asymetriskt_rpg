extends ColorRect
## A shared reference for the main and Escape menus, including current bindings.

const Style := preload("res://interface/style.gd")
const Slots := preload("res://characters/slots.gd")
const Skills := preload("res://characters/skill_slots.gd")
const MOVEMENT := [
	["W A S D", "Move"], ["Mouse", "Look around"], ["V", "Toggle walk"],
	["Shift", "Hold to sprint"], ["C", "Toggle sneak"], ["Space", "Vault fence / Rogue jump"],
	["A / D × 2", "Dodge left or right"],
	["Space", "Pull up as a Rogue"], ["A / D", "Move along a ledge"],
	["Ctrl", "Lower from edge or let go"],
	["Away + Space", "Wall jump on contact"],
]
const COMBAT := [
	["Left click", "Attack"], ["Right click", "Hold to block"],
	["H", "Draw or sheathe"], ["Tab", "Target or cycle"], ["Middle click", "Release target"],
	["W + click", "Overhead"], ["A / D + click", "Side swing"], ["S + click", "Stab"],
]
const EXPLORATION := [
	["P", "Character and subclasses"], ["I", "Inventory"], ["K", "Skills"], ["B", "Spell Book"],
	["1", "Dimension Door (Mage)"], ["2", "Stasis (Mage)"],
	["F", "Interact or pick up"], ["M", "Hold for North Road map"],
	["R", "Reroll or retry in practice"], ["Esc", "Close page or game menu"],
]
var _bindings: Skills
var _online := false


func _ready() -> void:
	get_node("/root/Preferences").fit_window(self)
	theme = Theme.new()
	theme.default_font = ThemeDB.fallback_font


func open(bindings: Skills = null, online := false) -> void:
	_bindings = bindings if bindings else Skills.new(Slots.active)
	_online = online
	show()
	queue_redraw()
	$Back.grab_focus()


func _draw() -> void:
	if not _bindings:
		return
	draw_texture_rect(Style.SIGIL, Rect2(486, 34, 57, 57), false)
	Style.text(self, "Controls", 560, 63, 310, 43, Style.PAPER, HORIZONTAL_ALIGNMENT_LEFT, Style.TITLE)
	_column(69, Style.Mark.STEP, "Movement", MOVEMENT)
	_column(462, Style.Mark.SWORDS, "Combat", COMBAT)
	_column(853, Style.Mark.BAG, "Adventure", EXPLORATION)
	Style.rule(self, 69, 518, 1142)
	Style.text(self, "Skill slots", 69, 562, 183, 21, Style.GOLD, HORIZONTAL_ALIGNMENT_LEFT, Style.TITLE)
	for i in Skills.KEYS.size():
		var skill := _bindings.at(i)
		var x := 246 + 254 * i
		Style.key(self, OS.get_keycode_string(Skills.KEYS[i]), x, 562, 25, true)
		if skill:
			Style.mark(self, Style.skill_mark(skill), Vector2(x + 54, 562), 32)
		Style.text(self, Skills.NAMES.get(skill, "Empty"), x + 80, 562, 161, 17)
	Style.text(self, "Press K in play to assign or swap skills.", 797, 562, 414, 17,
			Style.DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	if _online:
		Style.text(self, "Co-op is live. Play continues while you read.", 0, 605, 1280, 16,
				Style.GOLD, HORIZONTAL_ALIGNMENT_CENTER)


func _column(x: int, icon: int, title: String, rows: Array) -> void:
	Style.mark(self, icon, Vector2(x + 18, 147), 35)
	Style.text(self, title, x + 47, 147, 300, 23, Style.GOLD, HORIZONTAL_ALIGNMENT_LEFT, Style.TITLE)
	Style.rule(self, x, 181, 357)
	for i in rows.size():
		var label: String = rows[i][1]
		var y := 213 + i * (288.0 / (rows.size() - 1))
		Style.key(self, rows[i][0], x, y, 105)
		var pixels := Style.fit(get_theme_default_font(), label, 232, 17)
		Style.text(self, label, x + 125, y, 232, pixels)
