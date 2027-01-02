extends "res://tools/combat_lab_beta/chrome.gd"
## Only playback and inspection are live. Example values never enter tuning.
signal scrub(tick: int)
signal restart

const Transitions := preload("res://tools/combat_lab_beta/transitions.gd")
const Chrome := preload("res://tools/combat_lab_beta/chrome.gd")
var transitions := Transitions.new()
var builder := Chrome.new()
var subtabs: Array[Button] = []
var purpose: Label
var status: Label
var orbit_hint: Label
var showing_transitions := true
var speeds := [0.5, 1.0]
var span: Vector2i:
	get: return transitions.span if showing_transitions else Vector2i(0, rig.length)

const Chain := preload("res://tools/combat_lab_beta/chain_preview.gd")
const Stage := preload("res://tools/combat_lab_beta/chain_preview.tscn")
const POSES := [preload("res://tools/combat_lab_beta/heavy.png"),
	preload("res://tools/combat_lab_beta/underhand.png"), preload("res://tools/combat_lab_beta/overhead.png")]
const COLORS := [MINT, Color("85c8ff"), GOLD]
const DAMAGE := [100, 77, 150]
const BASE := [100, 70, 120]
const EFFECTS := ["Base damage", "Extra stagger", "Armour damage"]
const DETAILS := [
	"The axe cuts down at an angle. Watch where it stops to see which attack can come next.",
	"The axe swings up from below. A hit lets the fighter follow with an overhead chop.",
	"The fighter brings the raised axe down, then returns to guard. This ends the chain."
]
const Guide := preload("res://tools/combat_lab_beta/combo_guide.gd")
const Compare := preload("res://tools/combat_lab_beta/pose_compare.gd")
var guide: Guide
var comparison: Compare
var guide_button: Button
var expand_button: Button
var compare_button: Button
var expanded := false
var library := Chrome.new()
var instructions: Label
var holder := SubViewportContainer.new()
var rig: Chain
var inspector: Panel
var selectors: Array[Button] = []
var indicators: Array[Panel] = []
var selected := 1
var current := -1
var chart := Control.new()
var stage_label: Label
var game_lab_draft := {}
var fallback := false


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	holder.stretch = true
	put(self, holder, Rect2(214, 100, 764, 386))
	var view := SubViewport.new()
	view.own_world_3d = true
	view.gui_disable_input = true
	view.msaa_3d = Viewport.MSAA_2X
	holder.add_child(view)
	rig = Stage.instantiate()
	view.add_child(rig)
	var original := rig.snapshot()
	if game_lab_draft:
		rig.restore(game_lab_draft)
	rig.measure()
	if game_lab_draft and rig.starts.size() < 3:
		fallback = true
		rig.restore(original)
		rig.measure()
	guide_button = button(self, Rect2(688, 10, 178, 34), "Combo design guide", _open_guide)
	tint(guide_button, true)
	status = label(self, Rect2(870, 0, 220, 54), "", 14, DIM)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_badge(1108, 12, 156, "CONCEPT PREVIEW", GOLD)
	_library()
	stage_label = label(self, Rect2(232, 106, 300, 30), "", 14, MINT)
	instructions = label(self, Rect2(490, 106, 470, 30), "Select an attack or a diamond to inspect the link between attacks.", 13, DIM)
	instructions.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	orbit_hint = label(self, Rect2(924, 488, 220, 54), "Drag to orbit   ·   Scroll to zoom", 13, DIM)
	_builder()
	var bar := surface(Rect2(0, 56, 1280, 42), Color("142332"))
	for i in 2:
		var caption: String = ["Action design", "Chain builder"][i]
		subtabs.append(button(bar, Rect2(12 + i * 147, 5, 141, 32), caption, select_subtab.bind(i)))
	purpose = label(bar, Rect2(320, 0, 945, 42), "", 14, DIM)
	_inspect(1)
	rig.tuning.values.speed = speeds[0]
	transitions.rig = rig
	put(self, transitions, Rect2(0, 0, 1280, 720))
	transitions.compare.connect(_compare)
	transitions.scrub.connect(scrub.emit)
	transitions.clip_changed.connect(restart.emit)
	select_subtab(0)


func select_subtab(index: int) -> void:
	var previous := 0 if showing_transitions else 1
	speeds[previous] = rig.tuning.values.speed
	showing_transitions = index == 0
	rig.tuning.values.speed = speeds[index]
	for i in 2:
		tint(subtabs[i], i == index)
	transitions.visible = showing_transitions
	transitions.trail.visible = showing_transitions and transitions.show_trail
	builder.visible = not showing_transitions
	inspector.visible = builder.visible
	library.visible = builder.visible and not expanded
	orbit_hint.visible = builder.visible
	_layout_stage()
	restart.emit()


func _layout_stage() -> void:
	if showing_transitions:
		holder.position.x = 224
		holder.size.x = 714
		purpose.text = "Study how the fighter moves from one swing into the next."
		status.text = "Live poses and axe speed"
		instructions.text = "Drag to orbit   ·   Scroll to zoom"
	else:
		holder.position.x = 0 if expanded else 214
		holder.size.x = 764
		purpose.text = "Plan attack order, allowed follow-ups and combo effects."
		status.text = "Example settings and effects"
		instructions.text = "Select an attack or a diamond to inspect the link between attacks."
	if fallback:
		status.text = "Chain missed · stock preview"
		status.tooltip_text = "The draft could not complete all three moves at 2 m. Showing the original timings."
	stage_label.position.x = holder.position.x + 18
	instructions.position.x = holder.position.x + holder.size.x - 488


func _badge(x: int, y: int, w: int, title: String, color: Color) -> void:
	var bg := surface(Rect2(x, y, w, 30))
	bg.add_theme_stylebox_override("panel", style(PANEL.lerp(color, 0.13), 5, 0))
	label(bg, Rect2(0, 0, w, 30), title, 12, color).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _library() -> void:
	put(self, library, Rect2(0, 0, 212, 486))
	library.mouse_filter = MOUSE_FILTER_IGNORE
	var left := library.surface(Rect2(0, 100, 212, 386))
	label(left, Rect2(15, 5, 185, 34), "Great axe", 19)
	label(left, Rect2(15, 35, 185, 23), "COMBO LIBRARY", 12, DIM)
	var tile := library.surface(Rect2(10, 161, 192, 49), ACTIVE)
	var icon := TextureRect.new()
	icon.texture = preload("res://assets/inventory/greataxe.png")
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	put(tile, icon, Rect2(8, 4, 33, 41))
	label(tile, Rect2(47, 2, 140, 24), "Heavy chain", 15, MINT)
	label(tile, Rect2(47, 23, 140, 22), "3 attacks  ·  %.2f s" % (rig.length / 60.0), 12, INK)
	for i in 2:
		label(left, Rect2(20, 112 + i * 23, 172, 23), ["Light chain", "Bash chain"][i], 14, DIM)
	_disabled(left, Rect2(12, 164, 188, 29), "+  New combo")
	library.surface(Rect2(14, 303, 184, 1), RAISED)
	label(left, Rect2(15, 209, 185, 24), "AFTER HEAVY ATTACK", 12, DIM)
	var colors := [MINT, GOLD, Color("f49e96")]
	var rules := ["Swing up from below", "Lift the axe first", "Must reset to the same side"]
	var states := ["Direct", "Needs setup", "Blocked"]
	for i in 3:
		var y := 238 + 48 * i
		library.surface(Rect2(16, 100 + y + 3, 3, 37), colors[i])
		label(left, Rect2(28, y, 105, 22), ["Underhand", "Overhead", "Repeat heavy"][i], 14, INK)
		label(left, Rect2(115, y, 85, 22), states[i], 11, colors[i]).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		label(left, Rect2(28, y + 20, 182, 21), rules[i], 12, DIM)


func _disabled(parent: Control, rect: Rect2, title: String) -> void:
	var item := Button.new()
	item.disabled = true
	item.text = title
	item.add_theme_font_size_override("font_size", 13)
	item.add_theme_stylebox_override("disabled", style(RAISED))
	item.add_theme_color_override("font_disabled_color", DIM)
	item.tooltip_text = "Example only. Editing is unavailable in this prototype."
	put(parent, item, rect)


func _builder() -> void:
	put(self, builder, Rect2(0, 0, 1280, 720))
	builder.mouse_filter = MOUSE_FILTER_IGNORE
	builder.surface(Rect2(0, 542, 1280, 178))
	for i in 3:
		var x := 14 + i * 315
		var card := button(builder, Rect2(x, 554, 257, 84), "", _choose.bind(i * 2))
		card.tooltip_text = "Inspect this attack and pause on contact"
		selectors.append(card)
		var pose := TextureRect.new()
		pose.texture = POSES[i]
		pose.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pose.mouse_filter = MOUSE_FILTER_IGNORE
		put(card, pose, Rect2(3, 2, 80, 80))
		label(card, Rect2(86, 5, 168, 26), "0%d   %s" % [i + 1, Chain.TITLES[i]], 15, COLORS[i])
		label(card, Rect2(86, 30, 160, 23), "%d damage" % DAMAGE[i], 14)
		label(card, Rect2(86, 52, 164, 23), EFFECTS[i], 13, DIM)
		var indicator := builder.surface(Rect2(x + 5, 635, 247, 3), COLORS[i])
		indicator.mouse_filter = MOUSE_FILTER_IGNORE
		indicators.append(indicator)
		if i == 2:
			break
		var join := button(builder, Rect2(x + 265, 575, 42, 42), "", _choose.bind(i * 2 + 1))
		join.tooltip_text = "Inspect the transition and pause where the attacks meet"
		join.draw.connect(_diamond.bind(join))
		selectors.append(join)
	_disabled(builder, Rect2(915, 575, 41, 42), "+")
	builder.surface(Rect2(974, 553, 1, 85), RAISED)
	label(builder, Rect2(994, 552, 269, 23), "CHAIN SUMMARY   /   EXAMPLE", 12, GOLD)
	var total := 0
	var bonus := 0
	for i in DAMAGE.size():
		total += DAMAGE[i]
		bonus += DAMAGE[i] - BASE[i]
	label(builder, Rect2(994, 576, 269, 29), "%d damage   (+%d)" % [total, bonus], 19)
	label(builder, Rect2(994, 607, 278, 23), "Extra stagger  ·  Armour damage", 14, DIM)
	put(builder, chart, Rect2(0, 645, 1280, 75))
	chart.draw.connect(_draw_chart)
	chart.gui_input.connect(_scrub_chart)
	chart.mouse_default_cursor_shape = CURSOR_HSIZE
	chart.tooltip_text = "Drag to scrub. White dots mark hits. The green bars show when you can request the next attack."


func _diamond(join: Button) -> void:
	var points := PackedVector2Array([Vector2(21, 9), Vector2(33, 21), Vector2(21, 33), Vector2(9, 21), Vector2(21, 9)])
	join.draw_polyline(points, MINT, 2, true)
	join.draw_polyline(PackedVector2Array([Vector2(19, 17), Vector2(23, 21), Vector2(19, 25)]), INK, 2, true)


func _choose(index: int) -> void:
	_inspect(index)
	var move := int(index / 2)
	var tick := rig.starts[move + 1] if index % 2 else maxi(rig.starts[move], rig.impacts[move])
	scrub.emit(tick)


func _inspect(index: int) -> void:
	selected = index
	for i in selectors.size():
		var box := style(ACTIVE if i == index else RAISED, 6, 0)
		if i == index:
			box.set_border_width_all(2)
			box.border_color = MINT
		selectors[i].add_theme_stylebox_override("normal", box)
	if inspector:
		inspector.hide()
		inspector.queue_free()
	if index % 2 == 0:
		expanded = false
	library.visible = not expanded
	_layout_stage()
	var left := 766 if expanded else 980
	inspector = surface(Rect2(left, 100, 1280 - left, 386))
	var move := int(index / 2)
	if expanded:
		_expanded(move)
	elif index % 2:
		_transition(move)
	else:
		_attack(move)


func _paragraph(y: int, body: String, height := 85) -> void:
	var line := label(inspector, Rect2(16, y, 268, height), body, 14, DIM)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.vertical_alignment = VERTICAL_ALIGNMENT_TOP


func _row(y: int, title: String, value: String) -> void:
	label(inspector, Rect2(16, y, 154, 30), title, 14, INK)
	label(inspector, Rect2(150, y, 134, 30), value, 14, MINT).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _transition(move: int) -> void:
	label(inspector, Rect2(16, 9, 107, 24), "TRANSITION  0%d" % (move + 1), 12, MINT)
	expand_button = button(inspector, Rect2(126, 6, 65, 29), "Expand", _toggle_expand)
	compare_button = button(inspector, Rect2(196, 6, 92, 29), "Full screen", _compare.bind(move))
	for item in [expand_button, compare_button]:
		tint(item, true)
		item.add_theme_font_size_override("font_size", 12)
	compare_button.tooltip_text = "Compare the ending and starting poses in 3D"
	label(inspector, Rect2(16, 33, 275, 31), Guide.NAMES[move], 19)
	_paragraph(66, Guide.EXAMPLES[move][0])
	var rule := ColorRect.new()
	rule.color = RAISED
	put(inspector, rule, Rect2(16, 139, 267, 1))
	label(inspector, Rect2(16, 143, 268, 22), "EXAMPLE SETTINGS", 12, GOLD)
	_row(164, "Keep momentum", ["80%", "65%"][move])
	var slider := HSlider.new()
	slider.value = [80, 65][move]
	slider.editable = false
	slider.focus_mode = Control.FOCUS_NONE
	put(inspector, slider, Rect2(16, 193, 169, 30))
	_disabled(inspector, Rect2(194, 192, 90, 31), "Reset 70%")
	_paragraph(227, "Raise this to keep more speed. Lower it to give the fighter more control.")
	_row(281, "Blend time", ["120 ms", "160 ms"][move])
	_row(304, "Grip", "Keep both hands")
	_row(327, "Footwork", ["Step forward", "Plant feet"][move])
	_row(350, "Requires a hit", ["No", "Yes"][move])


func _attack(move: int) -> void:
	label(inspector, Rect2(16, 10, 260, 22), "ATTACK   /   0%d" % (move + 1), 12, COLORS[move])
	label(inspector, Rect2(16, 33, 275, 34), Chain.TITLES[move], 20)
	_paragraph(72, DETAILS[move])
	_row(162, "Starts at", "%d ms" % roundi(rig.starts[move] / 0.06))
	_row(191, "Axe hits at", "%d ms" % roundi(rig.impacts[move] / 0.06) if rig.impacts[move] >= 0 else "Miss")
	label(inspector, Rect2(16, 215, 268, 22), "EXAMPLE EFFECTS", 12, GOLD)
	_row(239, "Used alone", "%d damage" % BASE[move])
	_row(266, "In this chain", "%d damage" % DAMAGE[move])
	_row(293, "Added effect", ["None", "Extra stagger", "Armour damage"][move])
	_paragraph(331, "Select a diamond between two attacks to inspect how they connect.", 52)


func refresh() -> String:
	if showing_transitions:
		var i := transitions.move if rig.cursor <= transitions.join_tick else transitions.move + 1
		stage_label.text = Chain.TITLES[i] + ("   /   Ending" if rig.cursor <= transitions.join_tick else "   /   Starting")
		stage_label.add_theme_color_override("font_color", MINT if rig.cursor <= transitions.join_tick else Transitions.BLUE)
		current = -1
		return transitions.refresh()
	chart.queue_redraw()
	var move := rig.current_move()
	if current != move:
		current = move
		for i in indicators.size():
			indicators[i].visible = i == move
		stage_label.text = "0%d   /   %s" % [move + 1, Chain.TITLES[move]]
		stage_label.add_theme_color_override("font_color", COLORS[move])
	if rig.cursor == rig.length:
		return "Chain complete"
	return "%s   ·   %s" % [Chain.TITLES[move], rig.phases[rig.cursor]]


func _x(tick: int) -> float:
	return 142.0 + 1120.0 * tick / rig.length


func _draw_chart() -> void:
	var font := get_theme_default_font()
	chart.draw_string(font, Vector2(16, 27), "Attack  /  hit", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, INK)
	chart.draw_string(font, Vector2(16, 54), "Next input", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, MINT)
	chart.draw_rect(Rect2(142, 43, 1120, 10), RAISED)
	for i in rig.starts.size():
		var x := _x(rig.starts[i])
		var end := _x(rig.starts[i + 1]) if i + 1 < rig.starts.size() else _x(rig.length)
		chart.draw_rect(Rect2(x, 8, end - x - 2, 27), PANEL.lerp(COLORS[i], 0.32))
		chart.draw_string(font, Vector2(x + 8, 27), Chain.TITLES[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, INK)
		if rig.impacts[i] >= 0:
			chart.draw_circle(Vector2(_x(rig.impacts[i]), 21), 4, Color.WHITE)
		var span := rig.windows[i]
		if span.x >= 0:
			chart.draw_rect(Rect2(_x(span.x), 43, _x(span.y) - _x(span.x), 10), MINT)
	var cursor := _x(rig.cursor)
	chart.draw_line(Vector2(cursor, 3), Vector2(cursor, 62), Color.WHITE, 2)


func _scrub_chart(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT \
			or event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		scrub.emit(roundi((event.position.x - 142.0) / 1120.0 * rig.length))


func _toggle_expand() -> void:
	expanded = not expanded
	_inspect(selected)


func _expanded(move: int) -> void:
	label(inspector, Rect2(18, 8, 262, 37), Guide.NAMES[move], 19)
	expand_button = button(inspector, Rect2(283, 10, 92, 32), "Compact", _toggle_expand)
	compare_button = button(inspector, Rect2(382, 10, 114, 32), "Full screen", _compare.bind(move))
	tint(compare_button, true)
	compare_button.tooltip_text = "Compare the ending and starting poses in 3D"
	for i in 3:
		var y := 48 + i * 88
		label(inspector, Rect2(18, y, 460, 24), ["Why it works", "What to watch", "If it looks wrong"][i], 15, [MINT, INK, GOLD][i])
		var line := label(inspector, Rect2(18, y + 26, 478, 68), Guide.EXAMPLES[move][i], 14, DIM)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	label(inspector, Rect2(18, 310, 478, 24), "EXAMPLE SETTINGS", 12, GOLD)
	label(inspector, Rect2(18, 334, 478, 24), ["Keep 80% momentum   ·   Blend over 120 ms   ·   Step forward",
		"Keep 65% momentum   ·   Blend over 160 ms   ·   Plant feet"][move])
	label(inspector, Rect2(18, 357, 478, 24), "Open Full screen to compare both poses or replay this transition.", 13, DIM)


func viewing_guide() -> bool:
	return (guide != null and guide.visible) or (comparison != null and comparison.visible)


func _open_guide() -> void:
	if not guide:
		guide = Guide.new()
		put(self, guide, Rect2(0, 0, 1280, 720))
		guide.closed.connect(_back)
		guide.compare.connect(_compare)
	guide.move_to_front()
	if comparison:
		comparison.set_physics_process(false)
	guide.back.text = "Back to poses" if comparison and comparison.visible else "Back to combo"
	guide.show()


func _compare(move: int) -> void:
	if guide:
		guide.hide()
	if not comparison:
		var title := get_window().title
		comparison = Compare.new()
		put(self, comparison, Rect2(0, 0, 1280, 720))
		comparison.closed.connect(_back)
		comparison.guide_requested.connect(_open_guide)
		get_window().title = title
	comparison.move_to_front()
	comparison.set_physics_process(true)
	comparison.open(move)


func _back() -> void:
	if guide and guide.visible:
		guide.hide()
		if comparison:
			comparison.set_physics_process(true)
	elif comparison and comparison.visible:
		comparison.hide()
	elif expanded:
		_toggle_expand()


func handle_key(key: Key) -> bool:
	if key == KEY_ESCAPE and (viewing_guide() or (expanded and not showing_transitions)):
		_back()
		return true
	if not viewing_guide():
		return false
	if key == KEY_SPACE and comparison and comparison.visible and not (guide and guide.visible):
		comparison.set_mode(Compare.Mode.PAIR if comparison.mode == Compare.Mode.REPLAY else Compare.Mode.REPLAY)
	return true
