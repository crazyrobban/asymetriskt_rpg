extends "res://tools/combat_lab_beta/chrome.gd"
## One editor for shared definitions and an explicit, private table on a weapon.
const Rules := preload("res://game_data/proficiency.gd")
const Example := preload("res://tools/game_lab/proficiency_example.gd")
signal saved
var book
var target_id: String
var shared: bool
var rule: Dictionary
var levels: Array
var current := 0
var menu := Control.new()
var form := Control.new()
var preview := Example.new()
var notice: Label
var apply_button: Button
var controls := {}
var level_buttons := []
var nested: bool
var persist: Callable


func start(source, target: String, inside_weapon := false) -> void:
	book = source
	target_id = target
	nested = inside_weapon
	shared = book.rows[target_id].kind == "Proficiency"
	rule = Rules.resolve(book, target_id).duplicate(true)
	if not rule.levels: rule.levels = Rules.START.duplicate(true)
	levels = rule.levels
	current = levels.size() - 1
	surface(Rect2(0, 0, 1280, 720), Color("09141f"))
	surface(Rect2(0, 0, 1280, 65))
	var scope := "SHARED PROFILE" if shared else "LOCAL RULES"
	label(self, Rect2(26, 0, 204, 65), "PROFICIENCY   /", 18)
	var shared_type: bool = book.rows[target_id].kind == "Weapon types"
	if shared_type: scope = "SHARED TYPE RULES"
	label(self, Rect2(193, 0, 230, 65), scope, 16, GOLD if shared or shared_type else MINT)
	label(self, Rect2(420, 0, 825, 65), book.title(target_id), 21)
	surface(Rect2(14, 80, 264, 558))
	label(self, Rect2(34, 96, 220, 32), "SCORE NEEDED PER LEVEL", 13, GOLD)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	put(self, scroll, Rect2(25, 143, 242, 419))
	scroll.add_child(menu)
	button(self, Rect2(30, 580, 228, 38), "+  Add level", _add).name = "AddLevel"
	surface(Rect2(291, 80, 611, 558))
	var center := ScrollContainer.new()
	center.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	put(self, center, Rect2(304, 90, 587, 539))
	center.add_child(form)
	surface(Rect2(915, 80, 350, 558))
	label(self, Rect2(935, 96, 303, 32), "TRY THE RULES", 13, GOLD)
	put(self, preview, Rect2(936, 142, 308, 237))
	preview.setup(book, rule, "" if shared else target_id, int(levels[current].score))
	label(self, Rect2(935, 390, 310, 29), "HOW REWARDS WORK", 13, GOLD)
	var tip := label(self, Rect2(936, 427, 305, 192),
		"Only the highest level reached gives rewards.\n\nGuaranteed skills come first. The rest are drawn from pools. Higher weight means a better chance. Zero skips the skill. If a skill appears in several pools, the first sets its weight.", 14, DIM)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	surface(Rect2(0, 652, 1280, 68))
	notice = label(self, Rect2(25, 655, 845, 61), "", 14, GOLD)
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button(self, Rect2(888, 666, 124, 40), "Cancel", queue_free).name = "CancelRules"
	var caption := "Apply shared edits" if nested else "Save profile"
	apply_button = button(self, Rect2(1023, 666, 228, 40), caption if shared else "Apply local rules", _save)
	tint(apply_button, true)
	_rebuild()


func _save() -> void:
	get_viewport().gui_release_focus()
	if Rules.validate(book, levels): return
	for level in levels: level.name = level.name.strip_edges()
	var row: Dictionary = book.rows[target_id].duplicate(true)
	if row.get("levels") != levels or (shared and book.values(target_id).pool != rule.pool):
		row.levels = levels
		if shared: row.fields.pool = rule.pool
	var changes := {target_id: row}
	if persist.is_valid() and not persist.call(changes):
		notice.text = book.error
		return
	if changes[target_id] != book.rows[target_id]:
		if not nested: book.checkpoint()
		book.rows[target_id] = changes[target_id]
	saved.emit()
	queue_free()


func _add() -> void:
	get_viewport().gui_release_focus()
	var at := current
	while at >= 0:
		var low := int(levels[at].score)
		var high := int(levels[at + 1].score) if at + 1 < levels.size() else 101
		if high > low + 1:
			current = at + 1
			var start := mini(low + 10, high - 1)
			levels.insert(current, {"name": "Level " + str(start), "score": start, "count": 1, "always": [], "pools": []})
			_rebuild()
			return
		at -= 1
	notice.text = "Make space between two scores or select a higher level first."


func _remove() -> void:
	levels.remove_at(current)
	current -= 1
	_rebuild()


func _update() -> void:
	var issue := Rules.validate(book, levels)
	apply_button.disabled = not issue.is_empty()
	var impact := "Changes affect every weapon using this shared profile." if shared else "This table replaces inherited levels here and for entries that follow it. The original stays unchanged."
	if nested: impact += " Save the weapon or type to keep this edit."
	notice.text = issue if issue else impact
	for i in levels.size():
		level_buttons[i].text = "  %3d     %s" % [levels[i].score, levels[i].name]
	preview.score.value = levels[current].score
	preview.update_score()


func _spin(key: String, x: int, width: int) -> void:
	var field := SpinBox.new()
	field.value = levels[current][key]
	field.editable = key != "score" or current != 0
	field.get_line_edit().select_all_on_focus = true
	field.value_changed.connect(func(value):
		levels[current][key] = int(value)
		_update())
	put(form, field, Rect2(x, 101, width, 38))
	controls[key] = field


func _clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()


func _rebuild() -> void:
	get_viewport().gui_release_focus()
	_clear(menu)
	_clear(form)
	level_buttons.clear()
	controls.clear()
	for i in levels.size():
		var b := button(menu, Rect2(4, i * 49, 217, 42), "", func():
			current = i
			form.get_parent().scroll_vertical = 0
			_rebuild())
		b.clip_text = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		tint(b, i == current)
		level_buttons.append(b)
	menu.custom_minimum_size = Vector2(220, levels.size() * 49)
	menu.get_parent().set_deferred("scroll_vertical", maxi(0, (current + 1) * 49 - 419))
	var level: Dictionary = levels[current]
	label(form, Rect2(8, 3, 357, 44), "Level rewards", 23)
	button(form, Rect2(398, 8, 155, 34), "Remove level", _remove).disabled = current == 0
	for pair in [[8, "Level name"], [263, "Minimum score"], [409, "Random skills"]]:
		label(form, Rect2(pair[0], 61, 190, 31), pair[1], 14, DIM)
	var title := LineEdit.new()
	title.text = level.name
	title.max_length = 32
	title.text_changed.connect(func(value):
		level.name = value
		_update())
	put(form, title, Rect2(8, 101, 240, 38))
	controls.title = title
	_spin("score", 263, 130)
	_spin("count", 409, 144)
	label(form, Rect2(8, 148, 553, 32), "Raise the score to unlock this level later. The first level starts at 0.", 14, DIM)
	label(form, Rect2(8, 197, 553, 30), "Main skill pool    /    All levels", 15, MINT)
	if shared:
		var pools: Array = [""] + book.ids("Skill pools")
		controls.pool = options(form, Rect2(8, 236, 545, 37), pools.map(book.title), pools.find(rule.pool), func(i):
			rule.pool = pools[i]
			_update())
	else:
		label(form, Rect2(8, 236, 545, 37), book.title(rule.pool), 15)
	label(form, Rect2(8, 278, 552, 32), "A weapon’s own pool takes priority. Edit pools under Abilities → Skill pools.", 13, DIM)
	var y := 327
	for key in ["pools", "always"]:
		var extra: bool = key == "pools"
		var kinds := "Skill pools" if extra else "Skills"
		var selected: Array = level[key]
		var available: Array = book.ids(kinds).filter(func(k): return k not in selected)
		var caption := "Extra pools for this level" if extra else "Guaranteed skills for this level"
		label(form, Rect2(8, y, 305, 37), caption, 15, MINT)
		var add := "+  Add pool" if extra else "+  Add skill"
		controls[key] = options(form, Rect2(308, y, 245, 37), [add] + available.map(book.title), 0, func(i):
			if i == 0: return
			selected.append(available[i - 1])
			_rebuild())
		controls[key].disabled = available.is_empty()
		y += 46
		for link in selected:
			label(form, Rect2(12, y, 390, 33), book.title(link), 14)
			button(form, Rect2(425, y, 128, 33), "Remove", func():
				selected.erase(link)
				_rebuild())
			y += 39
		y += 18
	form.custom_minimum_size = Vector2(560, y)
	_update()
