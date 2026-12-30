extends "res://tools/combat_lab_beta/chrome.gd"
## Shared player setup and the original sparring opponent's actual tuning.
signal changed
const Chrome := preload("res://tools/combat_lab_beta/chrome.gd")
const Tune := preload("res://tools/combat_lab/tuning.gd")
const GEAR := ["Great axe", "Greatsword"]
var values := {"bot_weapon": 0, "player_weapon": 0, "bot_armour": 1, "player_armour": 0,
	"gap": 2.5, "player_stamina": 100, "sword_sweep": 60, "sword_high": 40}
var tab := 0
var pane: Chrome
var fields := {}
var rig
var player_side := false


func _ready() -> void:
	for key in Tune.SPARRING + Tune.BOT_DEFENCE:
		values[key] = Tune.BASE[key]
	surface(Rect2(0, 0, 256, 548))


func show_setup(player: bool, page := 0) -> void:
	player_side = player
	tab = page
	if pane:
		pane.hide()
		pane.queue_free()
	pane = Chrome.new()
	put(self, pane, Rect2(0, 0, 256, 548))
	fields.clear()
	label(pane, Rect2(14, 6, 148, 32), "PLAYER  /  Warrior" if player else "KNIGHT  /  AI", 14, MINT)
	button(pane, Rect2(173, 7, 70, 28), "Reset", _defaults)
	if player:
		_gear("player", 46)
		_number("player_hp", "Health", 132, "HP")
		_number("player_stamina", "Stamina", 174, "pts")
		_toggle("endless", "Unlimited health", 218)
		_toggle("unlimited", "Unlimited stamina", 254)
		_info(314, "Left click for a sweeping cut. Press F or W + click for an overhead. The greatsword uses the original knight's two sword moves." if values.player_weapon else "Left click for a light attack, F for a heavy attack and Q for an underhand. Hold W or S while clicking for an overhead or bash.")
		_info(448, "Outfits change appearance. Test armour and carried weight in Test settings.", DIM)
		return
	for i in 3:
		var b := button(pane, Rect2(10 + 79 * i, 45, 76, 31), ["Setup", "Attacks", "Defence"][i], show_setup.bind(false, i))
		b.add_theme_font_size_override("font_size", 13)
		tint(b, i == tab)
	match tab:
		0:
			_gear("bot", 86)
			_number("bot_hp", "Health", 166, "HP")
			_number("gap", "Starting gap", 206, "m")
			_number("bot_range", "Desired range", 246, "cm")
			_number("bot_speed", "Footwork", 286, "%")
			_number("bot_seed", "Random seed", 326, "")
			_toggle("dummy_endless", "Unlimited knight health", 365)
			_info(413, "Greatsword · Beta\nThe active AI uses the original drill's sweep and overhead. Keep the seed to repeat its choices." if values.bot_weapon else "Great axe · Original AI\nThe knight reads your weapon, chooses attacks and can chain them. Keep the seed to repeat its choices.")
		1:
			_number("bot_pressure", "Aggression", 86, "%")
			_number("bot_reaction", "Reaction", 125, "ms")
			_number("bot_retreat", "Retreat", 164, "%")
			_number("bot_min", "Shortest rest", 203, "ms")
			_number("bot_max", "Longest rest", 242, "ms")
			if values.bot_weapon:
				_number("sword_sweep", "Sweep weight", 281, "")
				_number("sword_high", "Overhead weight", 320, "")
			else:
				_number("bot_light", "Light weight", 281, "")
				_number("bot_heavy", "Heavy weight", 320, "")
				_number("bot_overhead", "Overhead weight", 359, "")
				_number("bot_chain", "Follow-up", 398, "%")
			_number("bot_right", "From your right", 437, "%")
			_info(480, "Higher weights make a move more likely. Zero removes it.", DIM)
		2:
			_toggle("bot_defend", "Read incoming attacks", 88)
			_number("bot_notice", "Notice chance", 127, "%")
			_number("bot_accuracy", "Read accuracy", 166, "%")
			_number("bot_parry", "Prefer parry", 205, "%")
			_number("bot_redirect", "Cancel to defend", 244, "%")
			_number("bot_read_min", "Fastest read", 283, "ms")
			_number("bot_read_max", "Slowest read", 322, "ms")
			_number("bot_error", "Timing error", 361, "ms")
			_info(411, "The knight watches your weapon. Longer reads give it less time to react. Higher timing error makes it more likely to defend too early or too late.")


func _info(y: float, words: String, color := INK) -> void:
	var item := label(pane, Rect2(14, y, 229, minf(132, 546 - y)), words, 14, color)
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item.vertical_alignment = VERTICAL_ALIGNMENT_TOP


func _gear(side: String, y: int) -> void:
	for i in 2:
		var key := side + ("_weapon" if i == 0 else "_armour")
		label(pane, Rect2(14, y + i * 40, 85, 32), "Weapon" if i == 0 else "Outfit", 14)
		fields[key] = options(pane, Rect2(94, y + i * 40, 149, 32), GEAR if i == 0 else ["Light clothing", "Iron chain"], values[key], func(index):
			values[key] = index
			show_setup(player_side, tab)
			changed.emit())


func _number(key: String, caption: String, y: float, unit: String) -> void:
	label(pane, Rect2(14, y, 128, 32), caption, 13)
	var box := SpinBox.new()
	var bounds: Vector2 = Tune.BOUNDS.get(key, Vector2(0, 100))
	if key == "gap": bounds = Vector2(1, 7)
	if key == "player_stamina": bounds = Vector2(10, 500)
	box.min_value = bounds.x
	box.max_value = bounds.y
	box.step = 0.1 if key == "gap" else 1.0
	box.value = values[key]
	box.suffix = unit
	box.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	box.get_line_edit().select_all_on_focus = true
	box.get_line_edit().add_theme_font_size_override("font_size", 13)
	box.get_line_edit().add_theme_color_override("font_color", MINT)
	box.get_line_edit().add_theme_stylebox_override("normal", style(Color("091520")))
	put(pane, box, Rect2(139, y, 104, 32))
	fields[key] = box
	box.value_changed.connect(func(n):
		values[key] = n if key == "gap" else int(n)
		for pair in [["bot_min", "bot_max"], ["bot_read_min", "bot_read_max"]]:
			if values[pair[0]] > values[pair[1]]:
				var other: String = pair[1] if key == pair[0] else pair[0]
				values[other] = int(n)
				fields[other].set_value_no_signal(n)
		var total: int = values.sword_sweep + values.sword_high if values.bot_weapon else values.bot_light + values.bot_heavy + values.bot_overhead
		if total == 0:
			values[key] = 1
			box.set_value_no_signal(1)
		changed.emit())


func _toggle(key: String, caption: String, y: float) -> void:
	var box := CheckBox.new()
	box.text = caption
	box.button_pressed = values[key] if key == "bot_defend" else rig.opts[key]
	box.add_theme_font_size_override("font_size", 14)
	box.toggled.connect(func(on):
		box.release_focus()
		if key == "bot_defend": values[key] = int(on)
		else: rig.opts[key] = on
		changed.emit())
	put(pane, box, Rect2(10, y, 234, 33))
	fields[key] = box


func _defaults() -> void:
	var extra := {"bot_weapon": 0, "player_weapon": 0, "bot_armour": 1, "player_armour": 0,
		"gap": 2.5, "player_stamina": rig.balance.capacity, "sword_sweep": 60, "sword_high": 40}
	for key in fields:
		if key in ["endless", "unlimited", "dummy_endless"]:
			rig.opts[key] = key == "unlimited" or not rig.duelling
		else:
			values[key] = extra.get(key, Tune.BASE.get(key))
	show_setup(player_side, tab)
	changed.emit()
