extends CanvasLayer

const GOLD := Color("efbd79")
const MINT := Color("73e4c9")
const INK := Color("dbe7ef")
const MUTED := Color("a6bac9")
var speed: HSlider
var _rate: Label
var _status: Label
var _angle: Label
var _readout: Label
var _time: Label
var _pause: Button
var _mode: Button
var _sweep: Button
var _axe: Button
var _sword: Button
var _bar: Control
var _tick := 0
var _hit := -1


func setup(lab) -> void:
	var top := _row(_strip(18, 68))
	_text(top, "COMBAT LAB    /    LEFT PARRY", 16, GOLD, 240)
	_axe = _button(top, "1   Great axe", lab.select.bind(false), true)
	_sword = _button(top, "2   Greatsword", lab.select.bind(true), true)
	_sweep = _button(top, "", lab.toggle_sweep, true)
	_mode = _button(top, "", lab.toggle_mode, true)
	_button(top, "Y   Attack lab", lab.leave)
	var rows := _strip(572, 130)
	var bottom := _row(rows)
	_status = _text(bottom, "", 20, MINT, 205)
	_readout = _text(bottom, "", 16, INK, 430)
	_angle = _text(bottom, "", 16, GOLD, 240)
	_time = _text(bottom, "", 15, MUTED, 165)
	_time.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_bar = Control.new()
	_bar.custom_minimum_size.y = 21
	_bar.draw.connect(_timeline.bind(lab))
	rows.add_child(_bar)
	var controls := HBoxContainer.new()
	rows.add_child(controls)
	controls.add_theme_constant_override("separation", 10)
	_pause = _button(controls, "", lab.toggle)
	_button(controls, "R   Replay", lab.restart)
	_button(controls, "→   Step", lab.step)
	_button(controls, "F   Parry", lab.manual)
	_rate = _text(controls, "", 16, INK, 55)
	speed = HSlider.new()
	speed.min_value = 0.1
	speed.max_value = 1.5
	speed.step = 0.05
	speed.value = 0.8
	speed.focus_mode = Control.FOCUS_NONE
	speed.custom_minimum_size.x = 150
	speed.value_changed.connect(func(value): _rate.text = "%.2fx" % value)
	_rate.text = "0.80x"
	controls.add_child(speed)
	_text(controls, "Drag LMB to orbit    /    Wheel to zoom", 14, MUTED, 266)


func refresh(lab) -> void:
	_tick = lab.tick
	_hit = lab.contact
	_pause.text = "Space   Pause" if lab.playing else "Space   Play"
	_mode.text = "M   Auto parry" if lab.automatic else "M   Manual timing"
	_axe.button_pressed = not lab.sword
	_sword.button_pressed = lab.sword
	_mode.button_pressed = lab.automatic
	_sweep.text = ["C   Front kick", "C   Simple", "C   Downward", "C   Counter-sweep", "C   Original"][lab.guard.style]
	_sweep.button_pressed = lab.guard.sweeping
	_angle.text = "Guard   %d° from vertical" % roundi(rad_to_deg(lab.guard.angle))
	_time.text = "Frame %03d   /   %d" % [_tick, lab.duration()]
	_status.text = "Horizontal swing" if lab.sword else "Diagonal strike"
	_readout.text = "Automatic timing    /    M to try it yourself" if lab.automatic else "Press D + Space or F in the green window"
	if lab.guard.style == lab.Guard.Style.KICK and not lab.automatic:
		_readout.text = "D + Space or F to parry, then Q to kick"
	if lab.input_tick >= 0:
		_status.text = "Intercept"
		_readout.text = "Committed on frame %d" % lab.input_tick
		if lab.guard.style == lab.Guard.Style.KICK and not lab.automatic:
			_readout.text = "Kick queued" if lab._queued else "Q   Queue front kick"
	elif not lab.automatic and lab.in_window(_tick):
		_status.text = "Parry now"
	if _hit >= 0:
		_status.text = "Deflected" if _tick - _hit < 19 else "Recover"
		if lab.guard.sweeping:
			var action := "Guide down" if lab.guard.downward else "Counter-sweep"
			_status.text = action if _tick - _hit < 13 else ("Finish" if _tick - _hit < 21 else "Recover")
		_readout.text = "Shaft contact   /   Frame %d" % _hit
		if lab.guard.simple:
			var remaining: int = lab.stagger_remaining()
			_status.text = "Short sweep" if _tick - _hit < 8 else "Recover"
			if remaining > 0:
				_readout.text = "Opponent staggered    /    %.2f s left" % (remaining * lab.STEP)
			else:
				_readout.text = "Opponent steady"
		if lab.guard.style == lab.Guard.Style.KICK:
			_kick_status(lab)
	elif _tick > lab.ARRIVAL + 5:
		_status.text = "Missed"
		_readout.text = "No input"
		if lab.in_window(lab.input_tick):
			_readout.text = "No shaft contact"
		elif lab.input_tick >= 0:
			_readout.text = "Too early" if lab.input_tick < lab.START else "Too late"
	_status.add_theme_color_override("font_color", Color("ffa888") if _status.text == "Missed" else MINT)
	_bar.queue_redraw()


func _kick_status(lab) -> void:
	var kick = lab.guard.kick
	if kick.impact >= 0:
		_status.text = "Push back" if _tick - kick.impact < 33 else "Heavy range"
		_readout.text = "Kick connected    /    %.2f m apart" % (lab.defender.position.z - lab.attacker.position.z)
	elif kick.frame >= 0:
		_status.text = "Step in" if kick.frame < 12 else "Front kick"
		_readout.text = "Draw axe back" if kick.frame < 17 else "Extend"
		if kick.frame > 25:
			_readout.text = "Kick missed"
	elif not lab.automatic and _tick - _hit < lab.KICK_CLOSE:
		_readout.text = "Kick queued" if lab._queued else "Q   Front kick"


func _timeline(lab) -> void:
	var unit: float = _bar.size.x / lab.duration()
	_bar.draw_rect(Rect2(0, 7, _bar.size.x, 6), Color("33434d"))
	_bar.draw_rect(Rect2(0, 7, unit * _tick, 6), Color("697f90"))
	_bar.draw_rect(Rect2(unit * (lab.ARRIVAL - lab.Guard.END), 5, unit * (lab.Guard.END - lab.Guard.ACTIVE), 10), MINT)
	if lab.guard.simple and _hit >= 0:
		_bar.draw_rect(Rect2(unit * _hit, 5, unit * lab.STAGGER_FRAMES, 10), GOLD)
	if lab.guard.kick.impact >= 0:
		_bar.draw_rect(Rect2(unit * lab.guard.kick.impact, 1, 4, 18), MINT)
	_bar.draw_rect(Rect2(unit * lab.ARRIVAL, 3, 3, 14), GOLD)
	_bar.draw_rect(Rect2(unit * _tick - 2, 1, 4, 18), Color.WHITE)


func _box(color: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(6)
	return box


func _strip(y: int, height: int) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.position = Vector2(32, y)
	panel.size = Vector2(1216, height)
	var style := _box(Color("101923f2"))
	style.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)
	var column := VBoxContainer.new()
	panel.add_child(column)
	return column


func _row(column: VBoxContainer) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	column.add_child(row)
	return row


func _text(parent: Control, title: String, size: int, color: Color, width: int) -> Label:
	var label := Label.new()
	label.text = title
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.custom_minimum_size.x = width
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	parent.add_child(label)
	return label


func _button(parent: Control, title: String, action: Callable, toggle := false) -> Button:
	var button := Button.new()
	button.text = title
	button.focus_mode = Control.FOCUS_NONE
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size.y = 39
	button.toggle_mode = toggle
	button.add_theme_stylebox_override("normal", _box(Color("263745")))
	button.add_theme_stylebox_override("hover", _box(Color("345061")))
	button.add_theme_stylebox_override("pressed", _box(Color("206053")))
	button.pressed.connect(action)
	parent.add_child(button)
	return button
