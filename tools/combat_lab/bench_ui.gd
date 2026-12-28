extends Control
## Stable chrome around the 3D stage. Keep the inspector available while paused.
const Track := preload("res://tools/combat_lab/chain_track.gd")
const Tune := preload("res://tools/combat_lab/tuning.gd")
const INK := Color("e6eff5")
const MUTED := Color("a6baca")
const GOLD := Color("f4c27a")
const MINT := Color("71e4c4")
const BG := Color("101b27")
const WELL := Color("162432")
const MOVES := ["Combat idle", "Light cut", "Heavy", "Overhead", "Underhand", "Shaft bash",
		"Parry", "Grip change", "Light  →  Heavy", "Light  →  Backhand", "Heavy  →  Underhand", "Rising  →  Finisher",
		"Front kick", "Dodge", "Jumping overhead", "Grip change → Heavy", "Grip change → Light", "Heavy → Grip change",
		"Underhand → Grip change", "Light hit → Grip change", "Light miss → Grip change",
		"Overhead → Grip change"]
const KICK_PREVIEW := 12
const DODGE_PREVIEW := 13
const JUMP_PREVIEW := 14
const TRANSFER_PREVIEW := 15
const LIGHT_TRANSFER_PREVIEW := 16
const LOW_PREVIEW := 17
const HIGH_PREVIEW := 18
const RECOIL_PREVIEW := 19
const MISS_PREVIEW := 20
const OVERHEAD_PREVIEW := 21
var overhead_live: CheckBox
var previous_overhead: CheckBox
var previous_recovery: CheckBox
var miss_live: CheckBox
var recoil_live: CheckBox
var high_live: CheckBox
const TRANSFER_PREVIEWS := [TRANSFER_PREVIEW, LIGHT_TRANSFER_PREVIEW, LOW_PREVIEW, HIGH_PREVIEW, RECOIL_PREVIEW, MISS_PREVIEW, OVERHEAD_PREVIEW]
var low_live: CheckBox
var transfer_hint: Label
var regular_timing := Control.new()
var transfer_timing := Control.new()
var hide_partner: CheckBox
const MOVE_ORDER := [0, 1, 2, 4, 3, 5, 6, KICK_PREVIEW, DODGE_PREVIEW, JUMP_PREVIEW, TRANSFER_PREVIEW, LIGHT_TRANSFER_PREVIEW, LOW_PREVIEW, HIGH_PREVIEW, RECOIL_PREVIEW, MISS_PREVIEW, OVERHEAD_PREVIEW]
const BINDINGS := ["WASD", "LMB", "F", "Q", "W + LMB", "S + LMB", "WASD + RMB", "RMB again", "WASD + Space"]
var comparisons := OS.get_cmdline_user_args().has("--studies")
var follow: CheckBox
var fixed_title: Label
const STUDIES := ["1   Compact", "2   Extended", "3   Rotational", "4   Body only", "5   Finish", "6   Slash",
		"7   End grip", "8   Original combo", "9   Triple", "0   High leap", "J   Landing drive", "Light → Heavy on miss",
		"Original backhand", "Deep backhand", "Steep backhand", "Original bash", "Power bash", "Rear landing",
		"Original guard", "Gameplay left", "Gameplay right", "Gameplay overhead", "Gameplay stab"]
const PARRIES := ["Front kick", "Simple sweep", "Downward guide", "Counter-sweep", "Original parry"]
var canvas := Control.new()
var screen := Control.new()
var timeline := Track.new()
var cancels := preload("res://tools/combat_lab/cancel_panel.gd").new()
var tuning_button: Button
var solo_idle: CheckBox
var grip_picker: OptionButton
var parry_title: Label
var picker: OptionButton
var studies: OptionButton
var parries: OptionButton
var opponent: OptionButton
var parry_side: OptionButton
var rivals := {}
var rival_hint: Label
var slot: OptionButton
var speed: HSlider
var speed_text: Label
var section: Label
var notice: Label
var status: Label
var phase: Label
var clock: Label
var window_label: Label
var queue_mode: OptionButton
var light_style: OptionButton
var heavy_style: OptionButton
var rise_style: OptionButton
var bash_style: OptionButton
var bash_help: Label
var finish_chain: CheckBox
var finisher: OptionButton
var window_help: Label
var controls: Label
var keys: Label
var loop: CheckBox
var guide: CheckBox
var trail: CheckBox
var transport: Button
var resume: Button
var library := []
var tabs := []
var pages := []
var modes := []
var config_button: Button
var knobs := {}
var tuning := Tune.new()
var profile := 1
var _updating := false


func box(color: Color, radius := 6, pad := 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	style.set_content_margin_all(pad)
	return style


func place(parent: Node, child: Control, rect: Rect2) -> void:
	parent.add_child(child)
	child.position = rect.position
	child.size = rect.size


func surface(rect: Rect2, color: Color) -> Panel:
	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel", box(color, 0))
	place(canvas, panel, rect)
	return panel


func text_at(parent: Node, rect: Rect2, message: String, px := 14, color := INK) -> Label:
	var label := Label.new()
	label.text = message
	label.add_theme_font_size_override("font_size", px)
	label.add_theme_color_override("font_color", color)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.clip_text = true
	place(parent, label, rect)
	return label


func tint(button: Button, active: bool) -> void:
	button.add_theme_stylebox_override("normal", box(Color("215148") if active else Color("203242"), 5, 6))
	button.add_theme_color_override("font_color", MINT if active else INK)


func button_at(parent: Node, rect: Rect2, title: String, callback: Callable) -> Button:
	var btn := Button.new()
	btn.text = title
	btn.add_theme_font_size_override("font_size", 14)
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_stylebox_override("hover", box(Color("335064"), 5, 6))
	btn.add_theme_stylebox_override("pressed", box(Color("2f655c"), 5, 6))
	btn.pressed.connect(callback)
	tint(btn, false)
	place(parent, btn, rect)
	return btn


func options(parent: Node, rect: Rect2, items: Array, callback: Callable) -> OptionButton:
	var option := OptionButton.new()
	option.fit_to_longest_item = false
	option.clip_text = true
	option.focus_mode = Control.FOCUS_NONE
	option.add_theme_font_size_override("font_size", 14)
	option.get_popup().add_theme_font_size_override("font_size", 14)
	for item in items:
		option.add_item(item)
	tint(option, false)
	option.item_selected.connect(callback)
	place(parent, option, rect)
	return option


func check(parent: Node, rect: Rect2, message: String, enabled: bool) -> CheckBox:
	var field := CheckBox.new()
	field.add_theme_font_size_override("font_size", 14)
	field.text = message
	field.focus_mode = Control.FOCUS_NONE
	field.button_pressed = enabled
	# Keep unchecked boxes legible against either dark inspector surface.
	field.draw.connect(func():
		if not field.button_pressed:
			var mark := Rect2(4, floorf((field.size.y - 14) * 0.5), 14, 14)
			field.draw_rect(mark, Color("61788c") if field.disabled else MUTED, false, 1.0))
	place(parent, field, rect)
	return field


func slider(parent: Node, rect: Rect2, lo: float, hi: float, step: float) -> HSlider:
	var field := HSlider.new()
	field.focus_mode = Control.FOCUS_NONE
	field.min_value = lo
	field.max_value = hi
	field.step = step
	field.add_theme_stylebox_override("slider", box(Color("304456"), 3, 3))
	field.add_theme_stylebox_override("grabber_area", box(Color("51ae9e"), 3, 3))
	field.add_theme_stylebox_override("grabber_area_highlight", box(MINT, 3, 3))
	place(parent, field, rect)
	return field


func parameter(parent: Control, y: int, key: String, name_text: String, low: float, high: float,
		increment: float, suffix: String) -> void:
	var row := Control.new()
	place(parent, row, Rect2(0, y, 246, 48))
	var title := text_at(row, Rect2(0, 0, 163, 20), name_text)
	var value := text_at(row, Rect2(160, 0, 86, 20), "", 14, MINT)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var field := slider(row, Rect2(0, 21, 246, 21), low, high, increment)
	knobs[key] = [field, value, suffix, title]
	field.value_changed.connect(func(number):
		value.text = ("%.2f" % number if increment < 1 else "%d" % roundi(number)) + suffix
		if not _updating:
			call("adjust", key, number))


func show_tab(index: int) -> void:
	for i in tabs.size():
		tint(tabs[i], i == index)
		pages[i].visible = i == index
	tint(tuning_button, index < 4)
	if index == 5:
		cancels.rebuild()
	if transport != null:
		call("_refresh")


func build() -> void:
	var back := ColorRect.new()
	back.color = Color("0a141e")
	add_child(back)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(canvas)
	canvas.size = Vector2(1280, 720)
	resized.connect(_fit)
	_fit()
	var top := surface(Rect2(0, 0, 1280, 58), BG)
	text_at(top, Rect2(20, 0, 155, 58), "COMBAT LAB", 20, GOLD)
	text_at(top, Rect2(160, 0, 110, 58), "/  Great axe", 17)
	grip_picker = options(top, Rect2(270, 10, 118, 38), ["Right grip", "Left grip"], Callable(self, "select_grip"))
	grip_picker.tooltip_text = "Starting grip. A or D with LMB or F selects a side in Playtest. R restores this grip."
	for i in 2:
		modes.append(button_at(top, Rect2(406 + i * 143, 10, 138, 38), ["Playback", "Playtest"][i], Callable(self, "mode").bind(i == 1)))
	config_button = button_at(top, Rect2(692, 10, 155, 38), "Configuration   F3", Callable(self, "configure"))
	modes[1].tooltip_text = "Switch Playback / Playtest   F2"
	slot = options(top, Rect2(863, 12, 118, 34), ["Preset A", "Preset B", "Preset C"], func(_i): pass)
	button_at(top, Rect2(989, 12, 72, 34), "Save", Callable(self, "preset").bind(0))
	button_at(top, Rect2(1068, 12, 72, 34), "Load", Callable(self, "preset").bind(1))
	button_at(top, Rect2(1147, 12, 113, 34), "Reset tuning", Callable(self, "preset").bind(2))
	_library()
	_inspector()
	place(canvas, screen, Rect2(222, 62, 772, 486))
	screen.clip_contents = true
	screen.mouse_filter = Control.MOUSE_FILTER_STOP
	screen.gui_input.connect(Callable(self, "stage_input"))
	_transport()
	resume = button_at(canvas, Rect2(467, 436, 282, 38), "Resume playtest    /    Click arena", Callable(self, "capture"))
	resume.hide()


func _fit() -> void:
	var factor := minf(size.x / 1280.0, size.y / 720.0)
	canvas.scale = Vector2.ONE * factor
	canvas.position = (size - canvas.size * factor) * 0.5


func _library() -> void:
	var side := surface(Rect2(0, 62, 218, 658), BG)
	text_at(side, Rect2(18, 12, 185, 24), "MOVESET", 13, GOLD)
	for i in MOVES.size():
		var y := 42 + i * 34 + (34 if i >= 8 else 0)
		var btn := button_at(side, Rect2(12, y, 194, 31), "  " + MOVES[i], Callable(self, "choose").bind(i))
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		library.append(btn)
		btn.visible = i < 12 if comparisons else i in MOVE_ORDER
		if not comparisons and btn.visible:
			var row := MOVE_ORDER.find(i)
			btn.position.y = 35 + 32 * row if row < BINDINGS.size() else 348 + 29 * (row - BINDINGS.size())
			btn.size.y = 30 if row < BINDINGS.size() else 28
			if i in [HIGH_PREVIEW, RECOIL_PREVIEW, MISS_PREVIEW, OVERHEAD_PREVIEW]:
				btn.add_theme_font_size_override("font_size", 13)
			if row < BINDINGS.size():
				var hint := text_at(btn, Rect2(90, 0, 94, 34), BINDINGS[row], 12, MUTED)
				hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
				hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	studies = options(side, Rect2(12, 521, 194, 34), ["Attack variants"] + STUDIES, Callable(self, "select_study"))
	parries = options(side, Rect2(12, 563, 194, 34), ["Paired parries"] + PARRIES, Callable(self, "select_parry"))
	studies.visible = comparisons
	parries.visible = comparisons
	if comparisons:
		text_at(side, Rect2(18, 316, 180, 28), "TRANSITIONS", 13, GOLD)
		text_at(side, Rect2(18, 492, 180, 25), "ANIMATION STUDIES", 13, GOLD)
	else:
		text_at(side, Rect2(18, 324, 185, 24), "PLAYBACK PREVIEWS", 13, GOLD)
		text_at(side, Rect2(18, 582, 186, 42), "After a successful parry,\nright-click again to kick.", 12, MUTED)
	notice = text_at(side, Rect2(16, 606 if comparisons else 619, 190, 39), "Local settings", 13, MUTED)
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _inspector() -> void:
	var side := surface(Rect2(998, 62, 282, 658), BG)
	tuning_button = button_at(side, Rect2(12, 6, 74, 30), "Tuning", func(): show_tab(2 if tabs[0].disabled else 0))
	picker = options(side, Rect2(18, 42, 246, 33), Tune.PROFILES if comparisons else Tune.PROFILES.slice(0, 4), Callable(self, "inspect_profile"))
	for i in 4:
		var rect := Rect2(18 + [0, 60, 113, 170][i], 87, [58, 51, 55, 76][i], 31)
		var tab := button_at(side, rect, ["Timing", "Chain", "Target", "Opponent"][i], show_tab.bind(i))
		tab.add_theme_font_size_override("font_size", 12)
		tabs.append(tab)
		var page := Control.new()
		place(side, page, Rect2(18, 134, 246, 407))
		pages.append(page)
	tabs.append(button_at(side, Rect2(90, 6, 95, 30), "Recovery", show_tab.bind(4)))
	var recovery := Control.new()
	place(side, recovery, Rect2(18, 134, 246, 407))
	pages.append(recovery)
	text_at(recovery, Rect2(0, 0, 246, 20), "QUEUE BEFORE READY", 12, Track.BUFFER)
	parameter(recovery, 23, "buffer_ms", "Input buffer", 0, 350, 25, " ms")
	text_at(recovery, Rect2(0, 75, 246, 20), "MOVE BEFORE READY", 12, Track.MOVE)
	var moves := ["Light cut", "Heavy diagonal", "Underhand", "Overhead", "Front kick", "Shaft bash"]
	for i in moves.size():
		var key: String = Tune.RECOVERY[i + 1]
		parameter(recovery, 98 + 44 * i, key, moves[i], 0, Tune.BOUNDS[key].y, 25, " ms")
	var help := text_at(recovery, Rect2(0, 362, 246, 44), "Larger values open earlier. Set to 0 ms to wait for full recovery.", 13, MUTED)
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	place(pages[0], regular_timing, Rect2(0, 0, 246, 407))
	place(pages[0], transfer_timing, Rect2(0, 0, 246, 407))
	text_at(transfer_timing, Rect2(0, 0, 246, 24), "GRIP CHANGE", 13, GOLD)
	parameter(transfer_timing, 36, "transfer_ms", "Transfer duration", 400, 800, 25, " ms")
	parameter(transfer_timing, 97, "overlap_ms", "Windup overlap", 50, 250, 25, " ms")
	parameter(transfer_timing, 158, "advance", "Step forward", 0.20, 0.50, 0.01, " m")
	parameter(transfer_timing, 36, "light_transfer_ms", "Transfer duration", 350, 600, 25, " ms")
	parameter(transfer_timing, 97, "light_overlap_ms", "Windup overlap", 75, 300, 25, " ms")
	parameter(transfer_timing, 158, "light_advance", "Step forward", 0.15, 0.35, 0.01, " m")
	parameter(transfer_timing, 36, "low_ms", "Low recovery", 650, 1150, 25, " ms")
	parameter(transfer_timing, 36, "high_ms", "High recovery", 750, 1250, 25, " ms")
	parameter(transfer_timing, 97, "high_miss", "Extra on miss", 50, 500, 25, " ms")
	parameter(transfer_timing, 36, "recoil_ms", "Recoil recovery", 425, 800, 25, " ms")
	parameter(transfer_timing, 36, "miss_switch_ms", "Miss recovery", 550, 950, 25, " ms")
	parameter(transfer_timing, 36, "overhead_switch_ms", "Overhead recovery", 650, 1150, 25, " ms")
	previous_recovery = check(pages[0], Rect2(0, 183, 246, 34), "Previous recovery", false)
	previous_overhead = check(pages[0], Rect2(0, 150, 246, 34), "Previous overhead", false)
	overhead_live = check(pages[0], Rect2(0, 100, 246, 34), "Overhead switch in Playtest", false)
	miss_live = check(pages[0], Rect2(0, 100, 246, 34), "Miss switch in Playtest", false)
	recoil_live = check(pages[0], Rect2(0, 100, 246, 34), "Hit switch in Playtest", false)
	high_live = check(pages[0], Rect2(0, 160, 246, 34), "High switch in Playtest", false)
	low_live = check(pages[0], Rect2(0, 100, 246, 34), "Low switch in Playtest", false)
	transfer_hint = text_at(transfer_timing, Rect2(0, 224, 246, 132), "", 14, MUTED)
	transfer_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hide_partner = check(transfer_timing, Rect2(0, 360, 246, 34), "Hide target for close-up", false)
	for i in 6:
		parameter(regular_timing, i * 49, "phase%d" % i, Tune.Timing.PHASES[i], 40, 1000, 5, " ms")
	light_style = options(regular_timing, Rect2(0, 306, 246, 34), ["Previous light cut", "Weighted light cut", "Explosive light cut"], Callable(self, "select_light"))
	rise_style = options(regular_timing, Rect2(0, 300, 246, 32), ["Previous underhand", "Two-step underhand", "Grounded long step", "Weighted long step"], Callable(self, "select_rise"))
	finisher = options(regular_timing, Rect2(0, 341, 246, 32), ["Jumping overhead", "Grounded overhead"],
			func(index): call("adjust", "finisher", index))
	finish_chain = check(regular_timing, Rect2(0, 374, 246, 30), "Finish on underhand hit", false)
	follow = check(regular_timing, Rect2(0, 359, 246, 30), "Chain into underhand", false)
	follow.toggled.connect(func(_on): call("restart"))
	finish_chain.toggled.connect(func(_on): call("restart"))
	heavy_style = options(regular_timing, Rect2(0, 364, 246, 34), ["Previous diagonal", "Explosive diagonal", "Extended follow-through"], Callable(self, "select_heavy"))
	parameter(regular_timing, 294, "hold", "Slow pull", 0, 400, 10, " ms")
	parameter(regular_timing, 343, "miss", "Extra on heavy miss", 0, 600, 10, " ms")
	text_at(pages[1], Rect2(0, 0, 246, 22), "FOLLOW-UP INPUT", 13, GOLD)
	window_label = text_at(pages[1], Rect2(0, 29, 246, 30), "", 17)
	queue_mode = options(pages[1], Rect2(0, 29, 246, 34), ["React after hit or miss", "Early queue"],
			func(index): call("adjust", "early", float(index)))
	parameter(pages[1], 77, "hit_ms", "Hit  /  Heavy", 50, 600, 50, " ms")
	parameter(pages[1], 138, "miss_ms", "Miss  /  Underhand", 50, 600, 50, " ms")
	parameter(pages[1], 77, "open", "Accept input from", 0, 99, 1, "%")
	parameter(pages[1], 138, "close", "Accept until", 1, 100, 1, "%")
	button_at(pages[1], Rect2(0, 205, 246, 34), "Restore window", Callable(self, "restore_window"))
	window_help = text_at(pages[1], Rect2(0, 250, 246, 135),
			"", 14, MUTED)
	window_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for i in Tune.OPPONENT.size():
		var key: String = Tune.OPPONENT[i]
		var y := 65 * i
		var title := text_at(pages[3], Rect2(0, y, 246, 22), ["PARTNER", "WEAPON", "ATTACK", "INCOMING DIRECTION", "RIGHT PARRY"][i], 12, GOLD)
		if key == "right_parry":
			parry_title = title
		rivals[key] = options(pages[3], Rect2(0, y + 22, 246, 33), [],
				Callable(self, "select_opponent").bind(key))
	rival_hint = text_at(pages[3], Rect2(0, 327, 246, 73), "", 13, MINT)
	rival_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	opponent = options(pages[2], Rect2(0, 0, 246, 34), ["Stationary", "Retreating", "Parry drill", "Active sparring"], Callable(self, "target_changed"))
	parameter(pages[2], 48, "range", "Starting distance", 0.9, 3.5, 0.05, " m")
	var sides := ["From right   ·   A + RMB", "From left   ·   D + RMB"]
	if comparisons:
		sides.append("From right   ·   Previous")
	solo_idle = check(pages[2], Rect2(0, 105, 246, 34), "Solo stance view", true)
	parry_side = options(pages[2], Rect2(0, 106, 246, 34), sides, Callable(self, "select_parry_side"))
	parameter(pages[2], 102, "step", "Forward travel", 0, 0.6, 0.01, " m")
	parameter(pages[2], 156, "resistance", "Resistance", 0, 100, 5, "%")
	parameter(pages[2], 210, "hitstop", "Hitstop", 0, 200, 5, " ms")
	parameter(pages[2], 264, "height", "Height", 60, 150, 5, "%")
	parameter(pages[2], 318, "width", "Width", 55, 160, 5, "%")
	fixed_title = text_at(side, picker.get_rect(), "", 16, MINT)
	bash_style = options(side, picker.get_rect(), ["Bash  ·  Previous hop", "Bash  ·  Explosive drive"], Callable(self, "select_bash"))
	bash_help = text_at(pages[2], Rect2(0, 101, 246, 46), "", 14, MINT)
	guide = check(side, Rect2(12, 540, 138, 32), "Input guide", true)
	trail = check(side, Rect2(146, 540, 124, 32), "Tip trail", false)
	keys = text_at(side, Rect2(18, 575, 250, 80), "", 12, MUTED)
	keys.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tabs.append(button_at(side, Rect2(189, 6, 81, 30), "Cancels", show_tab.bind(5)))
	place(side, cancels, Rect2(14, 42, 256, 497))
	cancels.setup(self)
	pages.append(cancels)
	show_tab(0)


func _transport() -> void:
	var area := surface(Rect2(222, 552, 772, 168), WELL)
	section = text_at(area, Rect2(15, 5, 194, 29), "", 17)
	phase = text_at(area, Rect2(213, 6, 154, 28), "", 14, MINT)
	status = text_at(area, Rect2(363, 6, 180, 28), "", 13, GOLD)
	clock = text_at(area, Rect2(541, 6, 216, 28), "", 14, MUTED)
	clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	place(area, timeline, Rect2(10, 34, 752, 76))
	timeline.seek.connect(Callable(self, "seek"))
	timeline.edited.connect(Callable(self, "edit_bounds"))
	transport = button_at(area, Rect2(14, 118, 87, 35), "Pause", Callable(self, "toggle"))
	button_at(area, Rect2(107, 118, 79, 35), "Restart", Callable(self, "restart"))
	button_at(area, Rect2(192, 118, 70, 35), "Step", Callable(self, "step"))
	loop = check(area, Rect2(276, 119, 88, 34), "Loop", true)
	text_at(area, Rect2(378, 117, 110, 36), "Combat speed", 14)
	speed = slider(area, Rect2(493, 123, 177, 24), 0.1, 2, 0.05)
	speed_text = text_at(area, Rect2(678, 117, 78, 36), "1.00×", 16, MINT)
	speed_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	speed.value_changed.connect(func(value):
		tuning.values.speed = value
		speed_text.text = "%.2f×" % value)
	speed.value = 1.0
