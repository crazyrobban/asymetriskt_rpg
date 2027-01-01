extends "res://tools/combat_lab_beta/chrome.gd"
## Shared selection dialog controls. Specialised editors own their working copy and apply logic.
const Book := preload("res://game_data/library.gd")
const T := Book.Targets
const RED := Color("ffac8f")
var for_modifier := false
var d
var work: Book
var host_id := ""
var restored_mode := {}
var inherited := {}
var cfg := {}
var selected := []
var folded := {}
var weapon := ""
var tag_list := []
var all_tags := false
var scroll := ScrollContainer.new()
var body := Control.new()
var preview := Control.new()
var results := Control.new()
var y := 0
var heading: Label
var summary: Label
var confirm := ConfirmationDialog.new()
var action: Callable


func _ready() -> void:
	hide()
	surface(Rect2(0, 0, 1280, 720), Color("09141e"))
	surface(Rect2(0, 0, 1280, 66))
	label(self, Rect2(24, 0, 220, 65), "Modifier editor" if for_modifier else "Selection editor", 22)
	heading = label(self, Rect2(252, 0, 976, 65), "", 16, MINT)
	surface(Rect2(15, 80, 663, 560))
	put(self, scroll, Rect2(15, 80, 663, 555))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(body)
	surface(Rect2(691, 80, 573, 560))
	put(self, preview, Rect2(691, 80, 573, 156))
	var right := ScrollContainer.new()
	put(self, right, Rect2(691, 240, 573, 395))
	right.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(results)
	surface(Rect2(0, 652, 1280, 68))
	summary = label(self, Rect2(22, 653, 879, 65), "", 15, GOLD)
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button(self, Rect2(910, 667, 135, 38), "Cancel", close)
	var apply := button(self, Rect2(1056, 667, 206, 38), "Apply to draft", commit)
	apply.name = "ApplyModifier" if for_modifier else "ApplySelection"
	tint(apply, true)
	add_child(confirm)
	confirm.confirmed.connect(func(): action.call())


func _ask(title_text: String, message: String, task: Callable) -> void:
	action = task
	confirm.title = title_text
	confirm.dialog_text = message
	confirm.popup_centered(Vector2i(565, 170))


func close() -> void:
	hide()
	work = null
	d.refresh_status()


func draw() -> void:
	pass


func commit() -> void:
	pass


func _button(x: int, width: int, words: String, task: Callable) -> Button:
	if for_modifier and x+width>554: x = maxi(12,554-width)
	var b := button(body, Rect2(x, y, mini(width,542) if for_modifier else width, 33), words, task)
	b.clip_text = true
	b.tooltip_text = words
	return b


func _label(words: String, color := DIM, x := 18, width := 144) -> void:
	var hint := label(body, Rect2(x, y, width, 33), words, 14, color)
	hint.tooltip_text = words


func _choice(x: int, w: int, names: Array, index: int, task: Callable) -> OptionButton:
	return options(body, Rect2(x, y, w, 33), names, index, task)


func _fold(key: String, caption: String) -> bool:
	var expanded: bool = folded.get(key, false)
	_button(18, 606, ("−   " if expanded else "+   ") + caption, func():
		folded[key] = not expanded
		draw()).alignment = HORIZONTAL_ALIGNMENT_LEFT
	y += 39
	return expanded


func _restore(key: String, target: Dictionary, base: Dictionary) -> void:
	if not base.has(key) or Book.Store._equivalent(target[key], base[key]): return
	_button(554, 70, "Reset", func():
		target[key] = base[key].duplicate(true) if base[key] is Array else base[key]
		_after_reset(key, base)
		selected.erase(key)
		draw())


func _after_reset(_key: String, _base: Dictionary) -> void:
	pass


func _setting(key: String, caption: String, choices: Array) -> void:
	_label(caption)
	_choice(163, 381, choices, choices.find(cfg[key]), func(i):
		cfg[key] = choices[i]
		draw())
	_restore(key, cfg, inherited.get("targeting", T.rule(cfg.kind)))
	y += 39


func _mode(mode: String) -> void:
	if mode == cfg.mode: return
	if mode == "All" and cfg.mode != "All":
		_ask("Apply to all compatible targets?", "All matching entries will qualify except those you excluded.", func():
			cfg.mode = mode
			draw())
		return
	if mode == "Specific" and cfg.include.any(func(v): return v.has("tags")) or mode == "Tags" and cfg.include.any(func(v): return not v.has("tags")):
		_ask("Change selection?", "Only compatible choices stay active. Restore the previous selection\nbefore applying, or choose Custom to keep all choices.", func():
			restored_mode = {"kind": cfg.kind, "mode": cfg.mode, "include": cfg.include.duplicate(true)}
			cfg.mode = mode
			cfg.include = cfg.include.filter(func(v): return v.has("tags") == (mode == "Tags"))
			draw())
		return
	cfg.mode = mode
	draw()


func _membership() -> void:
	_label("Further limit" if for_modifier else "Applies to")
	_choice(163, 381, T.MODES, T.MODES.find(cfg.mode), func(i):
		draw()
		_mode(T.MODES[i]))
	_restore("mode", cfg, inherited.get("targeting", {}))
	y += 40
	if restored_mode.get("kind") == cfg.kind:
		_button(18, 606, "Restore previous selection   ·   " + restored_mode.mode, func():
			cfg.mode = restored_mode.mode
			cfg.include = restored_mode.include
			restored_mode.clear()
			draw())
		y += 39
	if cfg.mode != "All": _list("include", "Include")
	if _fold("exclude", "Exclusions   ·   %d" % cfg.exclude.size()): _list("exclude", "Exclude")


func _add(key: String, entry: Dictionary) -> void:
	if entry not in cfg[key]: cfg[key].append(entry)
	draw()


func _pick_value(caption: String, ids: Array, task: Callable) -> void:
	if d.has_method("pick"):
		d.pick(caption,ids,task)
		return
	var menu := PopupMenu.new()
	add_child(menu)
	for id in ids: menu.add_item(work.title(id))
	menu.index_pressed.connect(func(i): task.call(ids[i]))
	menu.popup_hide.connect(menu.queue_free)
	menu.position = Vector2i(get_viewport().get_mouse_position())
	menu.popup()


func _list(key: String, caption: String) -> void:
	var entries: Array = cfg[key]
	var base: Array = inherited.get("targeting", {}).get(key, [])
	_label(caption, MINT)
	if (key != "sources" and (key != "include" or cfg.mode != "Tags")) or (key == "sources" and cfg.reach == "Sources"):
		var ids := []
		for kind in Book.S.KINDS:
			if key == "sources" or T.compatible(cfg.kind, kind): ids.append_array(work.ids(kind))
		_button(163, 131, "+ Definition", func():
			_pick_value("Choose a definition", ids, func(id): _add(key, T.one(work, id))))
		if for_modifier and cfg.kind == "Skills" and key != "sources":
			var slots := work.slots(weapon).keys()
			_choice(302, 119, ["+ Slot"] + slots.map(func(k): return k.capitalize()), 0, func(i):
				if i: _add(key, {"slot": slots[i - 1]}))
	if (key == "sources" and cfg.reach == "Source tags") or key == "exclude" or (key == "include" and cfg.mode != "Specific"):
		_button(429, 195, "+ Tag group", func():
			folded["tags"] = key
			tag_list = []
			all_tags = false
			draw())
	y += 39
	if key!="sources" and (key=="exclude" or cfg.mode=="Custom" and not for_modifier):
		var groups: Array = Book.Selections.groups_for(work,cfg.kind)
		if groups:
			_button(163,381,"+ Manual group",func():
				_pick_value("Choose a group",groups,func(id): _add(key,{"groups":[work.rows[id].uuid],"all":false})))
			y += 39
	if folded.get("tags") == key:
		_choice(18, 102, ["ANY", "ALL"], int(all_tags), func(i): all_tags = i == 1)
		_button(128, 178, "Add tag", func():
			_pick_value("Add a tag", work.ids("Tags"), func(id):
				if work.rows[id].uuid not in tag_list: tag_list.append(work.rows[id].uuid)
				draw()))
		_button(314, 151, "Use group", func():
			folded.erase("tags")
			_add(key, {"tags": tag_list.duplicate(), "all": all_tags})).disabled = tag_list.is_empty()
		_button(473, 151, "Cancel", func():
			folded.erase("tags")
			draw())
		y += 36
		_label(T.label(work, {"tags": tag_list, "all": all_tags}), GOLD, 18, 606)
		y += 37
	if base:
		_button(18, 240, "Inherit selected" if key in selected else "Inherit all", func():
			if key in selected: selected.erase(key)
			else: selected.append(key)
			draw()).tooltip_text = "Change mode and keep the current choices"
		_restore(key, cfg, inherited.targeting)
		y += 39
	for entry in entries:
		var from_base: bool = entry in base
		_label(T.label(work, entry), DIM if from_base else INK, 22, 303)
		if entry.has("id"):
			var toggle := _button(329, 163, "With descendants" if entry.children else "Exact only", func():
				entry.children = not entry.children
				draw())
			tint(toggle, entry.children)
		_button(504, 120, "Disable" if from_base else "Remove", func():
			var remove := func():
				entries.erase(entry)
				draw()
			if key == "exclude": _ask("Broaden coverage?", "Removing this exclusion could affect additional targets.", remove)
			else: remove.call())
		y += 38
	var off := base.filter(func(item): return item not in entries)
	if off and _fold("off" + key, "Disabled inherited selections   ·   %d" % off.size()):
		for item in off:
			_label(T.label(work, item), GOLD, 20, 458)
			_button(504, 120, "Restore", _add.bind(key, item.duplicate(true)))
			y += 38
