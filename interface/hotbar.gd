extends Control
## Keep slot assignments, availability and recovery visible outside the Skills page.

const Style := preload("res://interface/style.gd")
const Skills := preload("res://characters/skill_slots.gd")
const Gear := preload("res://inventory/gear.gd")
const PULSE := 0.32

var ids := PackedStringArray(["", ""])
var hints := PackedStringArray(["", ""])
var available := [false, false]
var _recovery := 1.0
var _recovering := [false, false]
var _pressed := [0.0, 0.0]


func sync(player: CharacterBody3D, trauma_ready: bool, delta: float) -> void:
	var human = player.model.human
	_recovery = player.attack.progress
	var remaining: float = (1.0 - _recovery) * player.attack.cooldown
	for i in Skills.KEYS.size():
		# Acknowledge a press even when its equipment or target is missing.
		if Input.is_action_just_pressed(Skills.ACTIONS[i]):
			_pressed[i] = PULSE
		if _pressed[i] > 0.0:
			_pressed[i] = maxf(0.0, _pressed[i] - delta)
			queue_redraw()
		var skill: String = player.skill_slots.at(i)
		var hint := ""
		var recovering := false
		if skill.is_empty():
			hint = "K to assign"
		elif skill == Skills.TRAUMA and human.weapon_id != Gear.ITEMS.Dagger:
			hint = "Equip dagger"
		elif not human.weapon_id:
			hint = "Equip weapon"
		elif human.sheathed:
			hint = "H to draw"
		elif player.dodge.active:
			hint = "Dodging"
		elif player.is_blocking:
			hint = "Lower guard"
		elif _recovery < 1.0:
			recovering = true
			hint = "%.1f s" % (ceilf(remaining * 10.0) / 10.0)
		elif skill == Skills.TRAUMA and not trauma_ready:
			hint = "Aim at bare head"
		if skill != ids[i] or hint != hints[i] or recovering:
			_recovering[i] = recovering
			ids[i] = skill
			hints[i] = hint
			available[i] = hint.is_empty()
			queue_redraw()


func _draw() -> void:
	for i in Skills.KEYS.size():
		draw_set_transform(Vector2(i * 193, 0))
		var skill := ids[i]
		var accent := Style.RED if skill == Skills.TRAUMA else Style.GOLD
		var active: bool = available[i]
		var color := accent if active else Color("8da1aa")
		Style.panel(self, Rect2(0, 0, 183, 68), color if active else Color("79694f"))
		var pulse: float = smoothstep(0.0, PULSE, _pressed[i])
		var glow := Style.GOLD if active or _recovering[i] else Style.RED
		if pulse > 0.0:
			draw_rect(Rect2(10, 2, 163, 64), Color(glow, pulse * 0.13))
			draw_rect(Rect2(12, 20, 28, 26), Color(glow, pulse), false, 2)
		Style.key(self, OS.get_keycode_string(Skills.KEYS[i]), 14, 33, 24, active)
		if skill:
			Style.mark(self, Style.skill_mark(skill), Vector2(55, 21), 24, color)
		Style.text(self, Skills.NAMES.get(skill, "Empty"), 70 if skill else 46, 21, 106,
				14, Style.PAPER if skill else Style.DIM)
		Style.text(self, "Ready" if active else hints[i], 46, 44, 127, 14,
				Style.AQUA if active else Style.DIM.lerp(glow, pulse))
		if _recovering[i]:
			draw_rect(Rect2(10, 62, 163, 2), Color("324653"))
			draw_rect(Rect2(10, 62, roundf(163 * _recovery), 2), accent)
