extends "res://tools/combat_lab_beta/chrome.gd"
## Live controls use the Actions draft. Illustrative combat data is read-only.
signal changed
signal save_requested
signal cancel_requested
signal view_action(id: int)

const Chrome := preload("res://tools/combat_lab_beta/chrome.gd")
const Preview := preload("res://tools/combat_lab_beta/preview.gd")
const Rules := Preview.Tuning.Rules
const Settings := preload("res://tools/combat_lab_beta/action_settings.gd")
const Rows := preload("res://tools/combat_lab_beta/setting_rows.gd")
const Examples := preload("res://tools/combat_lab_beta/config_examples.gd")
const A := Preview.Action
const BLUE := Color("90caff")
enum Page { GENERAL, WEAPONS, ATTACKS, EFFECTS, RULES }
const TABS := ["General", "Weapons", "Attacks & skills", "Status effects", "Combat rules"]
const GENERAL := ["Input timing", "Movement", "Stamina", "Targeting", "Impact feedback"]
const RULE_PAGES := ["Cancellation", "Global permissions", "Parry", "Dodge", "Combo compatibility", "Hit and miss"]
const ATTACK_SECTIONS := ["Damage", "Stamina", "Physical effects", "Status effects", "Combo effects", "Hit conditions"]
const PERMISSIONS := ["cancels", "cancel_attacks", "cancel_parry", "cancel_dodge", "cancel_light", "cancel_bash", "cancel_heavy"]
const TARGETS := ["light", "heavy", "parry", "dodge", "bash"]

var rig: Preview
var page := Page.ATTACKS
var selection := [0, 0, 1, 0, 0]
var section := 0
var moveset_open := false
var moveset_button: Button
var tabs: Array[Button] = []
var navigation: Array[Button] = []
var action_links := {}
var cells := {}
var group: Rows
var body: Chrome
var status: Label
var save_button: Button
var cancel_button: Button
var reset: Button
var help_title: Label
var badge: Label
var description: Label
var advice: Label
var note: Label
var live_section := ""
var reset_keys := []
var category: String


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	label(self, Rect2(685, 0, 573, 54), "CONFIG    /    Local beta settings only", 14, DIM).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	surface(Rect2(0, 54, 1280, 666), Color("080f17"))
	surface(Rect2(0, 56, 1280, 48), Color("142332"))
	for i in TABS.size():
		tabs.append(button(self, Rect2(12 + i * 152, 63, 146, 34), TABS[i], open_page.bind(i)))
	for i in 3:
		label(self, Rect2(848 + i * 139, 56, 136, 48), ["●  Active", "●  Inherited", "●  Example"][i],
			13, [MINT, BLUE, GOLD][i]).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	surface(Rect2(0, 106, 228, 551))
	surface(Rect2(230, 106, 700, 551), Color("0d1823"))
	surface(Rect2(932, 106, 348, 551))
	label(self, Rect2(954, 122, 300, 24), "SETTING GUIDE", 12, DIM)
	badge = label(self, Rect2(954, 158, 304, 24), "", 13)
	help_title = _text(self, Rect2(954, 191, 304, 66), "", 20, INK)
	description = _text(self, Rect2(954, 263, 304, 110), "", 15, INK)
	advice = _text(self, Rect2(954, 376, 304, 155), "", 14, DIM)
	surface(Rect2(954, 546, 304, 1), RAISED)
	note = _text(self, Rect2(954, 564, 304, 84), "", 13, DIM)
	surface(Rect2(0, 659, 1280, 61))
	reset = button(self, Rect2(14, 672, 146, 35), "Reset section", _reset_section)
	status = label(self, Rect2(181, 665, 781, 50), "", 14, DIM)
	cancel_button = button(self, Rect2(984, 672, 116, 35), "Cancel", cancel_requested.emit)
	save_button = button(self, Rect2(1109, 672, 157, 35), "Save changes", save_requested.emit)
	tint(save_button, true)


func _text(parent: Control, rect: Rect2, text: String, px := 14, color := DIM) -> Label:
	var item := label(parent, rect, text, px, color)
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	return item


func _explain(title: String, meaning: String, effect: String, state := "Example") -> void:
	badge.text = state.to_upper()
	badge.add_theme_color_override("font_color", {"Active": MINT, "Inherited": BLUE}.get(state, GOLD))
	help_title.text = title
	description.text = meaning
	advice.text = effect
	match state:
		"Active": note.text = "Shared with Actions. Save changes stores the whole draft in your local beta preset."
		"Inherited": note.text = "This example takes its value from the weapon. It does not change the simulation."
		_: note.text = "Design example only. These values do not change gameplay or your saved settings."


func _watch(item: Control, info: Array) -> void:
	var show_info := _explain.bind(info[0], info[2], info[3], info[4] if info.size() > 4 else "Example")
	item.mouse_entered.connect(show_info)
	item.focus_entered.connect(show_info)
	if item is Button:
		item.pressed.connect(show_info)


func update_status(dirty: bool, notice := "") -> void:
	status.text = notice if not notice.is_empty() else ("Unsaved changes in Actions or Config" if dirty else "Actions and Config share one local draft.")
	status.add_theme_color_override("font_color", GOLD if dirty else DIM)
	save_button.disabled = not dirty
	cancel_button.disabled = not dirty


func open_page(index: int) -> void:
	page = index as Page
	moveset_open = false
	refresh()


func _select(index: int) -> void:
	selection[page] = index
	moveset_open = false
	refresh()


func refresh() -> void:
	if body:
		body.hide()
		body.queue_free()
	body = Chrome.new()
	body.mouse_filter = MOUSE_FILTER_IGNORE
	put(self, body, Rect2(0, 106, 1280, 551))
	cells.clear()
	navigation.clear()
	action_links.clear()
	reset_keys.clear()
	live_section = ""
	group = null
	for i in tabs.size():
		tint(tabs[i], i == page)
	var items := []
	match page:
		Page.GENERAL: items = GENERAL
		Page.WEAPONS:
			for weapon in Examples.WEAPONS:
				items.append(weapon[0])
		Page.ATTACKS:
			for id in Examples.ATTACKS:
				items.append(Preview.action_title(id))
		Page.EFFECTS: items = Examples.EFFECTS.keys()
		Page.RULES: items = RULE_PAGES
	var index: int = selection[page]
	category = items[index]
	label(body, Rect2(15, 15, 200, 26), TABS[page].to_upper(), 13, DIM)
	for i in items.size():
		var entry := button(body, Rect2(12, 54 + i * 44, 204, 39), "  " + items[i], _select.bind(i))
		entry.alignment = HORIZONTAL_ALIGNMENT_LEFT
		tint(entry, i == index)
		navigation.append(entry)
	label(body, Rect2(251, 11, 455, 44), category, 23)
	match page:
		Page.WEAPONS: _weapon(index)
		Page.ATTACKS: _attack(Examples.ATTACKS.keys()[index])
		Page.EFFECTS: _effect()
		_:
			match category:
				"Cancellation": _matrix()
				"Global permissions": _permissions()
				"Input timing", "Movement", "Parry", "Dodge": _live()
				_:
					_intro("Example settings for a future combat system.")
					_rows(Examples.IDEAS[category], 114, 55)
	reset.disabled = reset_keys.is_empty() and live_section.is_empty()
	reset.tooltip_text = "Restore the active settings on this page." if not reset.disabled else "Read-only design example"


func _intro(text: String) -> void:
	_text(body, Rect2(252, 60, 656, 51), text)


func _rows(rows: Array, start: int, step: int, focus := 0) -> void:
	for i in rows.size():
		var row: Array = rows[i]
		var item := button(body, Rect2(251, start + i * step, 658, step - 4), "   " + row[0], func(): pass)
		item.alignment = HORIZONTAL_ALIGNMENT_LEFT
		item.add_theme_stylebox_override("normal", style(Color("182838"), 4, 6))
		item.focus_mode = Control.FOCUS_ALL
		var text := label(item, Rect2(258, 0, 383, step - 4), str(row[1]), 14, BLUE if row.size() > 4 else GOLD)
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_watch(item, row)
	var first: Array = rows[focus]
	_explain(first[0], first[2], first[3], first[4] if first.size() > 4 else "Example")


func _link(id: int, rect: Rect2) -> void:
	action_links[id] = button(body, rect, "View action", view_action.emit.bind(id))
	tint(action_links[id], true)


func _attack(id: int) -> void:
	_link(id, Rect2(779, 15, 130, 35))
	_intro("Great axe   /   Example attributes and effects. Select a row to see how it could work.")
	if section < 0:
		_explain(category, "Choose a section to inspect this attack.", "View action opens the animation and timing editor.")
	var y := 100
	for i in ATTACK_SECTIONS.size():
		var name: String = ATTACK_SECTIONS[i]
		var header := button(body, Rect2(251, y, 658, 36), ("  −    " if section == i else "  +    ") + name, _section.bind(i))
		header.alignment = HORIZONTAL_ALIGNMENT_LEFT
		tint(header, section == i)
		y += 41
		if section == i:
			var rows := Examples.attack_rows(id, name)
			_rows(rows, y, 40, 1 if i == 0 else 0)
			y += rows.size() * 40 + 4


func _section(index: int) -> void:
	section = -1 if index == section else index
	refresh()


func _weapon(index: int) -> void:
	var data: Array = Examples.WEAPONS[index]
	var icon := TextureRect.new()
	icon.texture = data[1]
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	put(body, icon, Rect2(35, 229, 155, 175))
	_text(body, Rect2(18, 419, 192, 106), "A sword could have a thrust. A great sword could unlock a sweeping cut. Each needs its own animation and hit timing.", 13)
	_intro("Example weapon attributes. Select a value for an explanation.")
	var rows := []
	for i in Examples.WEAPON_INFO.size():
		var item: Array = Examples.WEAPON_INFO[i]
		rows.append([item[0], str(data[i + 2]), item[1], item[2]])
	if not moveset_open:
		_rows(rows, 98, 51)
	var y := 98 if moveset_open else 469
	moveset_button = button(body, Rect2(251, y, 658, 41),
		("  −    " if moveset_open else "  +    ") + "Weapon moveset", _toggle_moveset)
	moveset_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	tint(moveset_button, moveset_open)
	label(moveset_button, Rect2(407, 0, 233, 41), "6 attacks   ·   View only" if not index else "Future example", 13, DIM).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if not moveset_open:
		return
	_explain("Weapon moveset", "These are the attacks a weapon supports. View action opens its animation in the lab.",
		"Later, a character could learn a unique technique such as a sword thrust. The weapon would support it before the character learns or equips it.")
	if index:
		_text(body, Rect2(255, 170, 628, 143), "This weapon has no playable moveset in the beta yet. A sword might have quick and lunging thrusts. A great sword might have a wide two-handed sweep. Choose Great axe to view the six current attacks.", 16, INK)
		return
	for i in 3:
		var top := 150 + 127 * i
		label(body, Rect2(254, top, 635, 24), ["BASIC ATTACKS", "SPECIAL ATTACKS", "UTILITY"][i], 12, DIM)
		for j in 2:
			var id: int = Examples.ATTACKS.keys()[i * 2 + j]
			var row_y := top + 26 + j * 44
			body.surface(Rect2(251, row_y, 658, 41), Color("182838"))
			label(body, Rect2(268, row_y, 364, 41), Preview.action_title(id), 15)
			_link(id, Rect2(776, row_y + 4, 124, 33))


func _toggle_moveset() -> void:
	moveset_open = not moveset_open
	refresh()


func _effect() -> void:
	var effect: Array = Examples.EFFECTS[category]
	_intro(effect[0])
	_rows([
		["Trigger", effect[1], "What starts this effect.", "Use a condition that players can recognise, such as a blade cutting exposed skin."],
		["Duration", effect[2], "How long the effect lasts.", "Longer effects give the player more time to react, but can keep an enemy weakened for longer."],
		["Effect", effect[3], effect[0], "Compare a single hit with several hits in quick succession."],
		["Repeated hits", effect[4], "What happens if the same effect lands again.", "Refreshing starts the timer again. Stacking adds another dose."],
		["How it ends", effect[5], "What can remove the effect.", "An obvious way to recover makes a dangerous effect easier to understand."]
	], 111, 56, 2)
	label(body, Rect2(254, 417, 629, 26), "USED BY   /   EXAMPLE", 12, DIM)
	var sources := PackedStringArray()
	for id in Examples.ATTACKS:
		if Examples.ATTACKS[id][4] == category:
			sources.append(Preview.action_title(id))
	_text(body, Rect2(254, 452, 636, 55), "No great axe attacks use this example." if sources.is_empty() else "     ·     ".join(sources), 16, INK)


func _live() -> void:
	live_section = category
	var detail: String = {
		"Input timing": "The input buffer remembers an early button press. This is the same control as Recovery in Actions.",
		"Movement": "Light attack and Heavy attack share one step distance. Test it in Actions with the dummy just out of reach.",
		"Parry": "These timings also appear in Actions. One frame is about 17 milliseconds.",
		"Dodge": "These values also appear in Actions. One frame is about 17 milliseconds."
	}[category]
	_intro(detail)
	if category in ["Parry", "Dodge"]:
		_link(A.PARRY if category == "Parry" else A.DODGE, Rect2(779, 15, 130, 35))
	group = Rows.new()
	put(body, group, Rect2(251, 128, 658, 0))
	group.populate(rig, category, false)
	group.changed.connect(changed.emit)
	group.focused.connect(_field_info)
	_field_info(group.controls.keys()[0])
	var y := 152 + int(group.size.y)
	body.surface(Rect2(251, y, 658, 111), Color("182838"))
	label(body, Rect2(267, y + 9, 625, 27), "TRY IT IN ACTIONS", 12, MINT)
	_text(body, Rect2(267, y + 39, 625, 68), {
		"Input timing": "Compare 0 ms with 200 ms. Watch the blue Input buffer bar near the end of Heavy attack to see how early the next press can be remembered.",
		"Movement": "Choose Heavy attack. Increase the dummy gap in Preview setup until the axe misses. Add a small step and look for the white contact dot.",
		"Parry": "Lengthen Catch a blow to give yourself more time to catch a hit. Watch the gold Parry bar grow.",
		"Dodge": "Shorten Startup to be able to dodge later. Check where the purple Evade bar begins."
	}[category], 14, INK)


func _field_info(key: String) -> void:
	var info := Settings.info(key)
	_explain(info[0], info[1], info[2] + "\n\nDefault   " + Settings.formatted(key, Settings.value(rig, key, true)), "Active")


func _permissions() -> void:
	_intro("These switches control whole columns in Cancellation. Turning one off keeps each attack’s individual permission for later.")
	var labels := ["Allow cancellations", "Allow switching to another attack", "Switch to Parry", "Switch to Dodge",
		"Switch to Light attack", "Switch to Shaft bash", "Switch to Heavy attack"]
	for i in PERMISSIONS.size():
		var key: String = PERMISSIONS[i]
		var y := 117 + 55 * i
		body.surface(Rect2(251, y, 658, 50), Color("182838"))
		var check := _checkbox(key, Rect2(263, y + 6, 452, 38), false)
		check.text = labels[i]
		var stock := "On" if rig.cancel_defaults[key] else "Off"
		var restore := button(body, Rect2(782, y + 8, 116, 34), "Reset " + stock, _restore.bind(key))
		var help := [labels[i], "", "Turn this off to block the matching switches in Actions and Combat rules.",
			"Individual permissions and timing windows stay in the draft. Re-enable this switch to use them again.\n\nDefault   " + stock, "Active"]
		_watch(check, help)
		_watch(restore, help)
	_explain("Global permissions", "Set which actions can interrupt an attack across the beta.", "For example, enable switching to Heavy attack to unlock that column. Then choose individual pairs in Cancellation.", "Active")


func _checkbox(key: String, rect: Rect2, blocked: bool) -> CheckBox:
	var check := CheckBox.new()
	check.disabled = blocked
	check.button_pressed = bool(rig.tuning.values[key]) and not blocked
	check.add_theme_font_size_override("font_size", 15)
	check.toggled.connect(func(on):
		rig.tuning.values[key] = int(on)
		changed.emit())
	put(body, check, rect)
	cells[key] = check
	reset_keys.append(key)
	return check


func _matrix() -> void:
	_intro("Read across a row. Check a box to let that action interrupt the attack on the left. Set the exact timing in Actions → Cancellation.")
	var x := 399
	label(body, Rect2(258, 111, 145, 44), "CURRENT ATTACK", 12, DIM)
	for i in TARGETS.size():
		var title := Preview.cancel_title(TARGETS[i])
		label(body, Rect2(x + 102 * i, 111, 102, 44), title, 13, MINT).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for row in Rules.SOURCES.size():
		var source: String = Rules.SOURCES[row]
		var source_name := Preview.action_title(Preview.SOURCES.find_key(source))
		var y := 157 + 55 * row
		body.surface(Rect2(251, y, 658, 51), Color("182838") if row % 2 == 0 else PANEL)
		label(body, Rect2(261, y, 142, 51), source_name, 14)
		for col in TARGETS.size():
			var target: String = TARGETS[col]
			var left := x + col * 102
			if source == target:
				label(body, Rect2(left, y, 102, 51), "—", 16, DIM).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				continue
			var key := Rules.key(source, target, "allow")
			var blocked := not rig.permitted(source, target)
			var box := _checkbox(key, Rect2(left + 33, y + 7, 37, 37), blocked)
			var title := source_name + " → " + Preview.cancel_title(target)
			var help := "Check to interrupt %s with %s while the timing window is open." % [source_name, Preview.cancel_title(target)]
			var tip := "Open Actions → Cancellation on the current attack to adjust how late you can switch."
			if blocked:
				box.hide()
				var off := label(body, Rect2(left, y, 102, 51), "Off", 13, DIM)
				off.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				off.mouse_filter = MOUSE_FILTER_STOP
				help = "This switch is disabled by a global permission."
				tip = "Open Global permissions and enable the destination. Your individual settings are kept."
				off.tooltip_text = help + " " + tip
				_watch(off, [title, "", help, tip, "Active"])
			box.tooltip_text = title + "\n" + help
			_watch(box, [title, "", help, tip + "\n\nDefault permission   " + ("On" if rig.cancel_defaults[key] else "Off"), "Active"])
	_text(body, Rect2(254, 450, 646, 76), "A dash marks the same action. Off means a global permission blocks that switch. Reset section restores individual permissions and keeps your timing windows." if rig.tuning.values.refined else "This preset uses the previous combat model. Cancellation is unavailable until you reset the beta defaults in Actions.", 14)
	_explain("Cancellation", "The row is the attack you started. Each column is an action you could switch to before it finishes.", "For example, uncheck Heavy attack → Parry to commit to the swing. Check it again to let the player react to an incoming blow.", "Active")


func _restore(key: String) -> void:
	rig.tuning.values[key] = rig.cancel_defaults[key]
	cells[key].set_pressed_no_signal(bool(rig.cancel_defaults[key]))
	changed.emit()


func _reset_section() -> void:
	get_viewport().gui_release_focus()
	if not live_section.is_empty():
		Settings.reset(rig, live_section)
	else:
		for key in reset_keys:
			rig.tuning.values[key] = rig.cancel_defaults[key]
	refresh()
	changed.emit()
