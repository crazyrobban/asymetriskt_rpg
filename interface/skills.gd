extends Control
## Two temporary combat skills let players use the slots before skills can be learned.

signal preview_changed

const Style := preload("res://interface/style.gd")
const Preview := preload("res://interface/move_preview.gd")
const Move := Preview.Action
const Gear := preload("res://inventory/gear.gd")
const Blade := preload("res://player/one_handed_blade.gd")
const Melee := preload("res://player/melee.gd")
const Dodge := preload("res://player/dodge.gd")
const Skills := preload("res://characters/skill_slots.gd")
const Slot := preload("res://interface/skill_slot.gd")
const EMPTY := "No skills learned yet"
const DODGES := ["", "Side hop", "Combat roll", "Sidestep", "Teleport dodge"]
const PLACEHOLDERS := {Move.SWEEP: Skills.SWEEP, Move.TRAUMA: Skills.TRAUMA}
const BASICS := [Move.DODGE, Move.GUARD, Move.SWING, Move.OVERHEAD, Move.STAB, Move.SNEAK, Move.JUMP]
# Name, mark, control or requirement, and explanation.
const MOVES := {
	Move.SWEEP: ["Sweep", Style.Mark.SWEEP, "Requires a drawn weapon",
		"Knock an enemy down. Follow with an overhead attack or stab before it gets up."],
	Move.TRAUMA: ["Trauma Attack", Style.Mark.TRAUMA, "Dagger  ·  Exposed head",
		"Face a nearby unhelmeted raider. A hit turns 65% of direct damage into Trauma for five seconds."],
	Move.DODGE: ["Dodge", Style.Mark.STEP, "A × 2   or   D × 2",
		"Double-tap left or right to evade. Start on the ground with your guard down."],
	Move.GUARD: ["Block", Style.Mark.GUARD, "Hold right mouse",
		"Reduce incoming damage after armor. Lower your guard to strike or dodge."],
	Move.SWING: ["Side swing", Style.Mark.SWORDS, "A or D + left mouse",
		"Choose a side with A or D. You stay in place until the swing finishes."],
	Move.OVERHEAD: ["Overhead", Style.Mark.BLADE, "W + left mouse",
		"Strike from above. Use a mace to knock the helmet off a prone raider."],
	Move.STAB: ["Stab", Style.Mark.TARGET, "S + left mouse",
		"Thrust forward. Stab a prone enemy with a blade to open a bleeding wound."],
	Move.SNEAK: ["Sneak", Style.Mark.EYE, "C",
		"Toggle a quieter, lower stance to pass closer to enemies without alerting them."],
	Move.JUMP: ["Jump", Style.Mark.JUMP, "Space",
		"Leap from the ground. Jumping while sneaking returns you to a crouch on landing."],
}


class Choice extends BaseButton:
	var action: Move
	var title: String
	var selected := false
	var skill: String
	var binding: String

	func _init(id: Move) -> void:
		action = id
		name = Preview.Action.keys()[id].to_pascal_case()
		skill = PLACEHOLDERS.get(id, "")
		size = Vector2(310, 52 if skill else 41)
		focus_mode = FOCUS_ALL
		mouse_default_cursor_shape = CURSOR_POINTING_HAND

	func _get_drag_data(_at: Vector2) -> Variant:
		return Slot.drag(self, skill)

	func _draw() -> void:
		var color := Style.GOLD if selected else Style.PAPER
		if selected or is_hovered() or has_focus():
			draw_rect(Rect2(Vector2.ZERO, size), Color("e6c17d24" if selected else "e6c17d13"))
			draw_rect(Rect2(0, 3, 2, size.y - 6), color)
		if has_focus():
			draw_rect(Rect2(Vector2.ZERO, size), Style.BRASS, false)
		var y := size.y * 0.5
		var mark := Style.RED if action == Move.TRAUMA else (Style.GOLD if skill or selected else Style.DIM)
		Style.mark(self, MOVES[action][1], Vector2(28, y), 34 if skill else 24, mark)
		Style.text(self, title, 58, 16 if skill else y, 208, 18, color)
		if skill:
			Style.text(self, "Placeholder", 58, 37, 196, 13, Style.DIM)
			if binding:
				Style.key(self, binding, 271, y, 25, selected)
		elif selected:
			Style.diamond(self, Vector2(284, y), 5, Style.GOLD)
		draw_line(Vector2(0, size.y), Vector2(310, size.y), Color("cba1613b"))


var demo := Preview.new()
var _choices: Array[Choice] = []
var _slots: Array[Slot] = []
var _description := Label.new()
var _pause := Button.new()
var _speed := Button.new()
var _player: CharacterBody3D
var _model: Node3D
var _bindings: Skills
var _message := ""


func _ready() -> void:
	demo.action = Move.SWEEP
	for i in PLACEHOLDERS.keys() + BASICS:
		var choice := Choice.new(i)
		add_child(choice)
		_choices.append(choice)
		choice.pressed.connect(select.bind(i))
	_description.position = Vector2(910, 226)
	_description.size = Vector2(316, 100)
	_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_description.add_theme_constant_override("line_spacing", 3)
	_description.add_theme_font_size_override("font_size", 17)
	_description.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_description)
	_pause.name = "Playback"
	_speed.name = "Speed"
	for button in [_pause, _speed]:
		button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		button.position = Vector2(910 if button == _pause else 1074, 403)
		button.size = Vector2(150, 43)
		add_child(button)
	_pause.pressed.connect(func():
		demo.playing = not demo.playing
		_controls())
	_speed.pressed.connect(func():
		demo.slow = not demo.slow
		_controls())
	for i in Skills.KEYS.size():
		var slot := Slot.new(i)
		slot.position = Vector2(910 + i * 163, 522)
		slot.placed.connect(_assign)
		slot.pressed.connect(assign_selected.bind(i))
		_slots.append(slot)
		add_child(slot)


func display(player: CharacterBody3D, model: Node3D) -> void:
	_player = player
	_model = model
	_bindings = player.skill_slots
	demo.setup(player)
	var y := 178
	for choice in _choices:
		choice.visible = _available(choice.action)
		if choice.visible:
			if choice.action == Move.DODGE:
				y = 349
			choice.position = Vector2(56, y)
			choice.title = _title(choice.action)
			choice.accessibility_name = choice.title + (", placeholder" if choice.skill else "")
			y += int(choice.size.y) + 2
	_sync_slots()
	select(demo.action if _available(demo.action) else Move.SWEEP)


func _available(action: Move) -> bool:
	if action == Move.JUMP:
		return demo.kind == Dodge.Kind.ROLL
	if action in [Move.OVERHEAD, Move.STAB]:
		return Gear.main_hand(demo.equipped) != 0
	return true


func _title(action: Move) -> String:
	if action == Move.DODGE:
		return DODGES[demo.kind]
	if action == Move.SWING and not Gear.main_hand(demo.equipped):
		return "Punch"
	return MOVES[action][0]


func select(action: Move) -> void:
	demo.select(action, _model)
	preview_changed.emit()
	_message = ""
	for choice in _choices:
		choice.selected = choice.action == action
		choice.queue_redraw()
	_description.text = MOVES[action][3]
	if action == Move.SWING and not demo.weapon:
		_description.text = "Punch with empty hands. Stow your weapon with H to fight unarmed."
	if action == Move.GUARD and _shield_broken():
		_description.text = "Your shield has broken. Replace it or put it away before blocking."
	_controls()


func _controls() -> void:
	_pause.text = "Pause" if demo.playing else "Resume"
	_speed.text = "Full speed" if demo.slow else "Half speed"
	queue_redraw()


func assign_selected(index: int) -> void:
	if get_viewport().gui_is_dragging():
		get_viewport().gui_cancel_drag()
	if demo.action in PLACEHOLDERS:
		_assign(index, PLACEHOLDERS[demo.action])
	else:
		_message = "Select Sweep or Trauma Attack first."
		queue_redraw()


func _assign(index: int, skill: String) -> void:
	if _bindings.assign(index, skill):
		_sync_slots()
		if skill and PLACEHOLDERS.get(demo.action, "") != skill:
			select(PLACEHOLDERS.find_key(skill))
		var key := OS.get_keycode_string(Skills.KEYS[index])
		_message = key + "   ·   " + Skills.NAMES.get(skill, "Slot cleared")
	queue_redraw()


func _sync_slots() -> void:
	for slot in _slots:
		slot.display(_bindings.at(slot.index))
	for choice in _choices:
		if choice.skill:
			choice.binding = _bindings.key_for(choice.skill)
			choice.queue_redraw()


func _shield_broken() -> bool:
	return demo.offhand & Gear.SHIELDS and not _player.gear.durability[Gear.ITEMS.find_key(demo.offhand)]


func _notification(what: int) -> void:
	if what in [NOTIFICATION_DRAG_BEGIN, NOTIFICATION_DRAG_END]:
		queue_redraw()


func _draw() -> void:
	if not _player:
		return
	var title := Style.TITLE
	Style.text(self, "Skills", 56, 114, 316, 32, Style.PAPER, HORIZONTAL_ALIGNMENT_LEFT, title)
	var unlocked := demo.kind == Dodge.Kind.BLINK
	var learned := "Teleport dodge learned" if unlocked else EMPTY
	Style.mark(self, Style.Mark.STAR, Vector2(68, 151), 22, Style.GOLD if unlocked else Style.DIM)
	Style.text(self, learned, 88, 151, 290, 17, Style.GOLD if unlocked else Style.DIM)
	Style.text(self, "Basic moves", 56, 316, 316, 21, Style.GOLD, HORIZONTAL_ALIGNMENT_LEFT, title)
	Style.rule(self, 56, 339, 310)
	_preview()
	Style.text(self, "Skill slots", 910, 477, 314, 22, Style.GOLD, HORIZONTAL_ALIGNMENT_LEFT, title)
	Style.rule(self, 910, 501, 314)
	if _bindings.save_error != OK:
		var error := "Cannot read slots. Using defaults." if _bindings.save_error == ERR_FILE_CORRUPT else "Could not save this change."
		Style.text(self, error, 910, 620, 316, 16, Style.RED)
	else:
		var hint := "Drag a skill here or select it and press Q or E."
		if not demo.action in PLACEHOLDERS:
			hint = "Basic moves are for preview only."
		var text := _message if _message else hint
		if get_viewport().gui_is_dragging():
			text = "Drop on Q or E to move or swap skills."
		Style.text(self, text, 910, 619, 316, Style.fit(get_theme_default_font(), text, 316, 16), Style.PAPER)
	if _bindings.save_error != ERR_FILE_CORRUPT:
		Style.text(self, "Right-click or press Delete to clear.", 910, 644, 316, 15, Style.DIM)
	else:
		Style.text(self, "These bindings are read-only.", 910, 644, 316, 15, Style.DIM)


func _preview() -> void:
	var action := demo.action
	var data: Array = MOVES[action]
	var label := "Preview"
	if demo.sample:
		label = "Sample " + ("dagger" if action == Move.TRAUMA else "sword")
	Style.mark(self, data[1], Vector2(929, 115), 39, Style.RED if action == Move.TRAUMA else Style.GOLD)
	Style.text(self, _player.model.base_class + "   ·   " + label, 960, 115, 264, 17, Style.GOLD)
	var heading := _title(action)
	var pixels := Style.fit(Style.TITLE, heading, 316, 29)
	Style.text(self, heading, 910, 162, 316, pixels, Style.PAPER, HORIZONTAL_ALIGNMENT_LEFT, Style.TITLE)
	var binding: String = "Left mouse" if action == Move.SWING and not demo.weapon else data[2]
	Style.text(self, binding, 910, 201, 314, 17, Style.GOLD)
	Style.rule(self, 910, 334, 314)
	match action:
		Move.DODGE:
			_stat(0, "Cost", "%d stamina" % Dodge.COST)
			_stat(1, "Distance", "%.2f m" % Dodge.DISTANCE[demo.kind])
		Move.GUARD:
			var reduction: int = _player.ORDINARY_BLOCK
			if demo.offhand & Gear.SHIELDS:
				var shield: String = Gear.ITEMS.find_key(demo.offhand)
				reduction = 0 if _shield_broken() else Gear.SHIELD_STATS[shield].rating
				_stat(1, "Durability", "%d / %d" % [_player.gear.durability[shield], Gear.MAX_DURABILITY])
			_stat(0, "Block reduction", "%d%%" % reduction)
		Move.SNEAK:
			_stat(0, "Speed", "%.2f m/s" % _player.sneak_speed)
		Move.JUMP:
			_stat(0, "Takeoff speed", "%.1f m/s" % _player.jump_speed)
		_:
			if action == Move.SWEEP:
				_stat(0, "Effect", "Knockdown")
			elif action == Move.TRAUMA:
				_stat(0, "Base damage", str(Blade.TRAUMA_DAMAGE))
			else:
				var finish: int = _model.human.tailoring
				var grade := Gear.Tailoring.hand_grade(finish, false)
				var damage := Blade.base_damage(demo.weapon, grade) if demo.weapon else Melee.DAMAGE
				if Gear.WEAPON_DAMAGE.has(demo.offhand):
					var other := Blade.base_damage(demo.offhand, Gear.Tailoring.hand_grade(finish, true))
					_stat(0, "Main / off hand", "%d / %d dmg" % [damage, other])
				else:
					_stat(0, "Base damage", str(damage))
			_stat(1, "Cooldown", "%.2f s" % demo.cooldown)


func _stat(column: int, label: String, value: String) -> void:
	var x := 910 + 164 * column
	Style.text(self, label, x, 354, 150, 15, Style.DIM)
	Style.text(self, value, x, 378, 150, 18, Style.PAPER)
