extends Control
## Context actions stack above the equipment panel. Keep both target and item
## controls available when the player drops something in the middle of a fight.

const Style := preload("res://interface/style.gd")
const Skills := preload("res://characters/skill_slots.gd")
const Gear := preload("res://inventory/gear.gd")
const ROW := 32

var text := ""
var _target := ""
var _trauma := ""
var _pickup := ""
var _feedback := ""
var _shield := ""
var _broken := false


func display(player: CharacterBody3D, title: String, feedback: String) -> void:
	var lines := PackedStringArray()
	_target = ""
	if player.target_lock.target:
		_target = "Next target"
		lines.append("[Tab]   Next target    ·    [MMB]   Unlock")
	elif player.target_lock.has_candidate():
		_target = "Lock target"
		lines.append("[Tab]   Lock target")
	_trauma = player.skill_slots.key_for(Skills.TRAUMA) if player.hud.trauma_ready else ""
	if _trauma:
		lines.append("[%s]   Trauma Attack" % _trauma)
	_shield = ""
	_broken = false
	var shield: String = player.drawn_shield
	if shield:
		var remaining: int = player.gear.durability[shield]
		_broken = remaining == 0
		if _broken:
			_shield = "Shield broken"
			lines.append(_shield + "    ·    [I]   Change gear")
		elif player.is_blocking:
			var rating: int = Gear.SHIELD_STATS[shield].rating
			_shield = "Blocking   %d%%    ·    Shield   %d / %d" % [rating, remaining, Gear.MAX_DURABILITY]
			lines.append(_shield)
	_feedback = feedback
	_pickup = ""
	if feedback:
		lines.append(feedback)
	if title:
		_pickup = "Pick up " + title.to_lower()
		lines.append("[F]   " + _pickup)

	visible = not lines.is_empty()
	var summary := "\n".join(lines)
	if text != summary:
		text = summary
		accessibility_name = text
		size = Vector2(416, ROW * lines.size() + 12)
		queue_redraw()
	if visible:
		position = player.hud.size - size - Vector2(20, 32 + player.hud.loadout_height)


func _draw() -> void:
	Style.panel(self, Rect2(Vector2.ZERO, size))
	var y := 6 + ROW / 2
	if _target:
		Style.mark(self, Style.Mark.TARGET, Vector2(29, y), 24)
		Style.key(self, "Tab", 53, y, 42)
		Style.text(self, _target, 107, y, 118)
		if _target == "Next target":
			Style.key(self, "MMB", 232, y, 52)
			Style.text(self, "Unlock", 296, y, 105)
		y += ROW
	if _trauma:
		Style.mark(self, Style.Mark.TRAUMA, Vector2(29, y), 24, Style.RED)
		Style.key(self, _trauma, 53, y, 42, true)
		Style.text(self, Skills.NAMES[Skills.TRAUMA], 107, y, 286, 16, Style.RED)
		y += ROW
	if _shield:
		Style.mark(self, Style.Mark.GUARD, Vector2(29, y), 24, Style.RED if _broken else Style.GOLD)
		Style.text(self, _shield, 53, y, 340, 16, Style.RED if _broken else Style.PAPER)
		if _broken:
			Style.key(self, "I", 232, y, 29)
			Style.text(self, "Change gear", 273, y, 128)
		y += ROW
	if _feedback:
		Style.mark(self, Style.Mark.BAG, Vector2(29, y), 24)
		Style.text(self, _feedback, 53, y, 345, Style.fit(get_theme_default_font(), _feedback, 345, 16), Style.GOLD)
		y += ROW
	if _pickup:
		Style.mark(self, Style.Mark.BAG, Vector2(29, y), 24)
		Style.key(self, "F", 53, y, 42, true)
		Style.text(self, _pickup, 107, y, 293, Style.fit(get_theme_default_font(), _pickup, 293, 16))
