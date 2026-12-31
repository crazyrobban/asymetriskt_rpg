extends "res://tools/combat_lab_beta/chrome.gd"
## A private working copy keeps field registration, preview and cancel independent
## of the open draft. Apply is one undo operation, never a project save.
const Book := preload("res://game_data/library.gd")
const Stats := preload("res://game_data/character_stats.gd")
const T := Book.Targets
const RED := Color("ffac8f")
const OPS := ["Add", "Subtract", "Percent", "Percent", "Multiply", "Override", "Minimum", "Maximum", "Set base"]
const Calc := Book.S.Calc
var d
var work: Book
var host_id := ""
var grant := {}
var shared := false
var mod := {}
var restored_mode := {}
var inherited := {}
var cfg := {}
var selected := []
var folded := {}
var actor := ""
var weapon := ""
var preview_on := true
var using_weapon := true
var incoming := false
var show_planned := false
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
	label(self, Rect2(24, 0, 220, 65), "Modifier editor", 22)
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
	apply.name = "ApplyModifier"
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


func start(desk, use := {}) -> void:
	d = desk
	move_to_front()
	work = Book.new(false)
	work.install(d.book.snapshot())
	host_id = d.selected
	grant = use
	shared = d.category == "Modifiers"
	inherited = {}
	selected = []
	folded = {}
	tag_list = []
	restored_mode = {}
	preview_on = true
	using_weapon = true
	incoming = false
	actor = host_id if d.category == "Characters" else d.actor
	weapon = host_id if d.category == "Weapons" else d.weapon
	var raw := {}
	if shared:
		mod = work.values(host_id).duplicate(true)
		var parent: String = work.rows[host_id].parent
		if parent: inherited = work.values(parent)
		raw = work.rows[host_id].fields
	elif grant:
		var record := work.record(grant.id)
		mod = T.merge(work.values(grant.id), grant.params).duplicate(true)
		if grant.source == host_id and grant.id.begins_with("@"):
			raw = record.fields
			if record.shared: inherited = work.values(record.shared)
		else:
			inherited = work.values(grant.id)
			if grant.source != host_id:
				for origin in Book.Entries.resolve(work, host_id, "modifiers", true).active:
					if origin.id == grant.id and origin.source == grant.source: inherited = T.merge(inherited, origin.params)
			var key: String = "local" if grant.source == host_id else work.rows[grant.source].uuid
			raw = Book.Entries.rule(work.rows[host_id], "modifiers").get("patches", {}).get(grant.id, {}).get(key, {})
	else:
		mod = {"timing":"Automatic", "condition": "", "scope": "", "recipient": "Wielder", "operation": "Percent", "amount": 20.0,
			"stat": Book.Owners.register_field(work, "Skills", "damage_scale"), "targeting": T.rule("Skills")}
		mod.targeting.mode = "Specific"
	for key in ["scale_stat", "scale_owner", "read_value", "stage", "force_base", "polarity", "formula", "arguments"]:
		if not mod.has(key): mod[key] = work.properties("Modifiers")[key].default_value
	cfg = mod.targeting
	if not cfg:
		var kind: String = d.category if mod.recipient == "Item" else "Characters"
		if kind not in T.KINDS: kind = "Characters"
		cfg = T.rule(kind)
		mod.targeting = cfg
	for key in T.LISTS:
		if raw.get("targeting", {}).get(key, {}) is Dictionary and raw.get("targeting", {}).get(key, {}).has("only"):
			selected.append(key)
	heading.text = work.title(host_id) + ("    /    Shared definition" if shared else ("    /    Local overrides" if inherited else "    /    Local modifier"))
	scroll.scroll_vertical = 0
	show()
	draw()


func _store() -> void:
	var book: Book = d.book
	book.checkpoint()
	var bindings := [mod.stat, mod.scale_stat, mod.formula]
	if mod.formula in work.rows[host_id].get("local_entries", {}):
		book.rows[host_id].get_or_add("local_entries", {})[mod.formula] = work.record(mod.formula).duplicate(true)
	for old in cfg.get("parked", {}).values(): bindings.append(T.name_for(work, old.stat))
	for key in bindings:
		if not book.rows.has(key) and work.rows.has(key): book.rows[key] = work.rows[key].duplicate(true)
	# Attach the new formula before any field edit can prune unused local entries.
	var changes := {"formula":mod.formula}.merged(mod.duplicate(true),true)
	if inherited and inherited.targeting:
		var delta := T.override_rule(inherited.targeting, cfg, selected)
		changes.targeting = delta if delta else inherited.targeting
	if shared:
		for key in changes:
			if inherited and Book.Store._equivalent(changes[key], inherited[key]): book.reset_field(host_id, key)
			else: book.rows[host_id].fields[key] = changes[key]
	elif not grant:
		Book.Local.add(book, host_id, "modifiers", changes, book.title(mod.stat).left(49) + " bonus")
	elif grant.source == host_id and grant.id.begins_with("@"):
		for key in changes: Book.Local.edit(book, grant.id, key, changes[key])
	else:
		for key in changes:
			if not Book.Entries.override_value(book, host_id, "modifiers", grant.source, grant.id, key, changes[key]):
				book.travel(true)
				summary.text = "Could not apply " + key + ". Check the source and value."
				return
	Book.Local.prune(book, book.rows[host_id])
	Book.Work.reconcile(book, host_id)
	close()
	d.redraw_all()


func commit() -> void:
	get_viewport().gui_release_focus()
	if not work.properties("Modifiers").amount.accepts(mod.amount):
		summary.text = "Enter an amount between −10000 and 10000."
		return
	if shared:
		var count := work.references(host_id).size()
		if count:
			_ask("Change shared modifier?", "%s has %d references. Their inherited settings will follow this draft.\nReview the changes again when saving." % [work.title(host_id), count], _store)
			return
	_store()


func _change_kind(kind: String) -> void:
	var parked: Dictionary = cfg.get("parked", {}).duplicate(true)
	var prior := cfg.duplicate(true)
	prior.erase("parked")
	parked[cfg.kind] = {"stat": work.rows[mod.stat].uuid, "rule": prior}
	cfg = T.rule(kind)
	var restored := ""
	if parked.has(kind):
		restored = T.name_for(work, parked[kind].stat)
		if restored:
			cfg = parked[kind].rule
			parked.erase(kind)
	if not restored:
		var field: String = {"Weapons": "base_damage", "Skills": "damage_scale", "Effects": "duration", "Armour": "base_protection"}.get(kind, "")
		restored = Book.Owners.register_field(work, kind, field) if field else "strength"
		cfg.mode = "Specific" if kind == "Skills" or prior.mode != "All" else "All"
		for key in ["include", "exclude"]:
			for entry in prior[key]:
				if entry.has("tags") and work.properties(kind).has("tags"): cfg[key].append(entry)
		if cfg.include: cfg.mode = "Tags"
	cfg.parked = parked
	mod.stat = restored
	mod.targeting = cfg
	selected.clear()
	draw()


func _button(x: int, width: int, words: String, task: Callable) -> Button:
	var b := button(body, Rect2(x, y, width, 33), words, task)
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
		if key == "formula": mod.arguments = base.get("arguments","")
		selected.erase(key)
		draw())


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
		_ask("Apply to all compatible targets?", "This broadens the selection. Existing exclusions still apply.", func():
			cfg.mode = mode
			draw())
		return
	if mode == "Specific" and cfg.include.any(func(v): return v.has("tags")) or mode == "Tags" and cfg.include.any(func(v): return not v.has("tags")):
		_ask("Change selection?", "Only compatible selectors will remain active. You can restore the\nprevious selection before applying. Custom keeps all selectors.", func():
			restored_mode = {"kind": cfg.kind, "mode": cfg.mode, "include": cfg.include.duplicate(true)}
			cfg.mode = mode
			cfg.include = cfg.include.filter(func(v): return v.has("tags") == (mode == "Tags"))
			draw())
		return
	cfg.mode = mode
	draw()


func _stat_options() -> void:
	var ids := work.stat_ids().filter(func(k): return Book.Owners.mode(work, k, cfg.kind) != "Incompatible" and work.values(k).modifiable)
	var names := ids.map(work.title)
	var native := []
	var props := work.properties(cfg.kind)
	for field in props:
		if not props[field].numeric: continue
		if ids.any(func(k): return Book.Owners.policy(work, k).field == field): continue
		native.append(field)
		names.append(field.capitalize() + "   ·   Define stat")
	_choice(163, 381, names, ids.find(mod.stat), func(i):
		mod.stat = ids[i] if i < ids.size() else Book.Owners.register_field(work, cfg.kind, native[i - ids.size()])
		draw())
	_restore("stat", mod, inherited)
	y += 39


func _calculation_option(key: String, caption: String, options_list: Array) -> void:
	_label(caption)
	_choice(163, 381, options_list, options_list.find(mod[key]), func(i):
		mod[key] = options_list[i]
		draw())
	_restore(key, mod, inherited)
	y += 39


func _calculation() -> void:
	var hint: String = Calc.stage(mod)
	if mod.formula:
		hint += "   ·   " + work.title(mod.formula)
		if mod.arguments: hint += "   ·   Modified"
	elif mod.scale_stat: hint += "   ·   " + work.title(mod.scale_stat) + " × " + str(mod.amount)
	if mod.operation == "Set base" and mod.force_base: hint += "   ·   Forced"
	if not _fold("calculation", "Calculation   ·   " + hint): return
	if mod.operation in ["Add", "Subtract"]:
		_calculation_option("stage", "Apply during", Calc.STAGES)
		_label("Flat points go before percentages. Final points go after multipliers.", DIM, 23, 588)
		y += 34
	if mod.operation == "Set base":
		_calculation_option("polarity", "Type", Calc.TYPES)
		_button(163, 381, "Force within this type   ·   " + ("On" if mod.force_base else "Off"), func():
			mod.force_base = not mod.force_base
			draw())
		_restore("force_base", mod, inherited)
		y += 39
		_label("Negative wins. Automatic uses the original base and stat direction.", DIM, 23, 588)
		y += 34
	_calculation_option("scale_owner", "Read from", Calc.SOURCES)
	var kind: String = {"Same owner": cfg.kind, "Wielder": "Characters", "Weapon": "Weapons"}[mod.scale_owner]
	var ids := [""] + work.stat_ids().filter(func(k): return Book.Owners.mode(work, k, kind) != "Incompatible")
	if mod.scale_stat and mod.scale_stat not in ids: ids.append(mod.scale_stat)
	_label("Scale from")
	_choice(163, 381, ids.map(func(k): return work.title(k) if k else "Fixed amount"), ids.find(mod.scale_stat), func(i):
		mod.scale_stat = ids[i]
		draw())
	_restore("scale_stat", mod, inherited)
	y += 39
	if mod.scale_stat:
		_calculation_option("read_value", "Value source", Calc.READS)
		_label("Base is unmodified. Persistent excludes temporary effects.", DIM, 23, 588)
		y += 34
	_formulas()


func _formulas() -> void:
	var ids := [""] + work.ids("Formulas")
	if mod.formula not in ids: ids.append(mod.formula)
	_label("Formula")
	_choice(163,381,ids.map(func(k): return work.title(k) + ("   ·   Local" if k.begins_with("@") else "   ·   Shared") if k else "Standard calculation"),ids.find(mod.formula),func(i):
		if mod.formula != ids[i]: mod.arguments = ""
		mod.formula = ids[i]
		draw())
	_restore("formula",mod,inherited)
	y += 39
	var preset := 0
	var stat := work.title(mod.stat).to_lower()
	if stat.contains("cooldown") and mod.operation == "Percent": preset = 3
	elif stat.contains("resistance") or stat.contains("reduction"): preset = 7
	_button(163,183,"Choose template…",d.formulas.start.bind(d,"",preset,self))
	var valid: bool = work.record(mod.formula).get("kind") == "Formulas" if mod.formula else false
	if valid: _button(356,188,"Customize copy",d.formulas.start.bind(d,mod.formula,-1,self))
	y += 39
	if not valid: return
	var defaults := Book.Formulas.Math.parameters(work.values(mod.formula).parameters)
	var args := Book.Formulas.Math.parameters(mod.arguments)
	if mod.arguments:
		_button(163,381,"Reset local values   ·   " + mod.arguments,func():
			mod.arguments = ""
			draw())
		_restore("arguments",mod,inherited)
		y += 39
	if defaults.error or args.error: return
	for key in defaults.values:
		_label(key.capitalize(),GOLD if key in args.values else DIM)
		var field := SpinBox.new()
		field.min_value = -1e12
		field.max_value = 1e12
		field.step = 0.000001
		field.custom_arrow_step = 1
		field.value = args.values.get(key,defaults.values[key])
		field.value_changed.connect(func(n):
			if n == defaults.values[key]: args.values.erase(key)
			else: args.values[key] = n
			mod.arguments = Book.Formulas.Math.settings(args.values)
			draw())
		put(body,field,Rect2(163,y,226,33))
		_button(400,144,"Reset   " + str(defaults.values[key]),func():
			args.values.erase(key)
			mod.arguments = Book.Formulas.Math.settings(args.values)
			draw())
		y += 39


func draw() -> void:
	d.empty(body)
	y = 14
	_label("Target")
	_choice(163, 381, T.KINDS, T.KINDS.find(cfg.kind), func(i):
		draw()
		if cfg.kind != T.KINDS[i]:
			_ask("Change target to " + T.KINDS[i] + "?", "Keep the amount, operation and compatible tags. Store the old stat,\nselection and activation settings for a possible return.", _change_kind.bind(T.KINDS[i])))
	y += 39
	_label("Stat")
	_stat_options()
	var points: bool = work.values(mod.stat).get("unit") == "%"
	var unit := "percentage points" if points else "value"
	var ops := ["Increase by " + unit, "Decrease by " + unit, "Increase by percentage", "Decrease by percentage",
		"Advanced   ·   Multiply", "Advanced   ·   Set fixed value", "Advanced   ·   Set minimum", "Advanced   ·   Set maximum",
		"Set base value   ·   Bonuses still apply"]
	if mod.formula:
		ops[2] = "Percentage change from formula"
		ops.remove_at(3)
	var op := 3 if not mod.formula and mod.operation == "Percent" and mod.amount < 0 else OPS.find(mod.operation)
	_label("Operation")
	_choice(163, 381, ops, op - 1 if mod.formula and op > 3 else op, func(i):
		if mod.formula and i >= 3: i += 1
		mod.operation = OPS[i]
		if mod.operation not in ["Add", "Subtract"]: mod.stage = "Automatic"
		if mod.operation != "Set base":
			mod.force_base = false
			mod.polarity = "Automatic"
		if not mod.formula: mod.amount = absf(mod.amount) * (-1 if i == 3 else 1)
		draw())
	_restore("operation", mod, inherited)
	y += 39
	if mod.formula and mod.scale_stat:
		_label("Formula input")
		_label(work.title(mod.scale_stat) + "   ·   " + mod.read_value, MINT, 163, 381)
		y += 39
	else:
		_label("Input (x)" if mod.formula else ("Scale factor" if mod.scale_stat else "Amount"))
		var spin := SpinBox.new()
		spin.max_value = 10000
		spin.min_value = 0 if not mod.formula and not mod.scale_stat and op < 4 and (mod.amount >= 0 or op == 3) else -10000
		spin.step = 0.000001
		spin.custom_arrow_step = 1
		spin.value = -mod.amount if op == 3 else mod.amount
		spin.suffix = "%" if op in [2,3] else ("pp" if points and op in [0,1] else work.values(mod.stat).get("unit", ""))
		if mod.formula: spin.suffix = ""
		elif mod.scale_stat: spin.suffix = "×"
		spin.value_changed.connect(func(n):
			mod.amount = -n if op == 3 else n
			_preview())
		put(body, spin, Rect2(163, y, 381, 33))
		_restore("amount", mod, inherited)
		y += 39
	_calculation()
	_label("Applies to")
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
	var flags := T.defaults(work, cfg, host_id)
	var count := 0
	for key in ["reach", "activation", "direction"]:
		if cfg[key] != "Automatic": count += 1
	if _fold("advanced", "Scope and activation   ·   %s   /   %s%s" % [flags.reach, flags.activation, "   ·   %d modified" % count if count else ""]):
		_setting("reach", "Scope", T.REACH)
		if cfg.reach in ["Sources", "Source tags"]: _list("sources", "Source")
		_setting("activation", "Activation", T.WHEN)
		if cfg.kind == "Effects": _setting("direction", "Direction", T.DIRECTIONS)
		for key in ["condition", "scope"]:
			_label("Condition" if key == "condition" else "Equipment tag")
			var values := [""] + work.ids("Conditions" if key == "condition" else "Tags")
			if mod[key] not in values: values.append(mod[key])
			_choice(163, 381, values.map(work.title), values.find(mod[key]), func(i):
				mod[key] = values[i]
				draw())
			_restore(key, mod, inherited)
			y += 39
		if mod.condition:
			var timings := Book.Timing.choices(work,mod)
			if not mod.get("timing","Automatic") in timings: mod.timing = "Automatic"
			var labels := timings.duplicate()
			labels[0] = "Automatic · " + Book.Timing.automatic(work,mod)
			_label("Check timing" + (" *" if mod.get("timing","Automatic") != "Automatic" else ""))
			_choice(163,381,labels,timings.find(mod.get("timing","Automatic")),func(i):
				mod.timing = timings[i]
				draw())
			y += 39
		_button(18, 330, ("Hide" if show_planned else "Show") + " planned functionality", func():
			show_planned = not show_planned
			draw())
		y += 39
		if show_planned:
			_label("Planned    ·    Statuses, passive skills, drawn and inventory states", GOLD, 18, 610)
			y += 38
	if inherited:
		var changes := []
		for key in mod:
			if not Book.Store._equivalent(inherited[key], mod[key]): changes.append(key.capitalize())
		_label("Modified   ·   " + (", ".join(changes) if changes else "None"), GOLD, 18, 426)
		_button(450, 174, "Reset overrides", func():
			mod = inherited.duplicate(true)
			cfg = mod.targeting
			if not cfg: cfg = T.rule("Characters")
			mod.targeting = cfg
			selected.clear()
			draw())
		y += 40
	var parked: Dictionary = cfg.get("parked", {})
	if parked and _fold("inactive", "Inactive settings   ·   %d" % parked.size()):
		for kind in parked:
			_label(kind, GOLD)
			_button(163, 150, "Restore", _change_kind.bind(kind))
			_button(320, 150, "Discard…", func():
				_ask("Discard inactive settings?", kind, func():
					parked.erase(kind)
					draw()))
			y += 39
	body.custom_minimum_size = Vector2(634, y + 10)
	_preview()


func _add(key: String, entry: Dictionary) -> void:
	if entry not in cfg[key]: cfg[key].append(entry)
	draw()


func _list(key: String, caption: String) -> void:
	var entries: Array = cfg[key]
	var base: Array = inherited.get("targeting", {}).get(key, [])
	_label(caption, MINT)
	if (key != "sources" and (key != "include" or cfg.mode != "Tags")) or (key == "sources" and cfg.reach == "Sources"):
		var ids := []
		for kind in Book.S.KINDS:
			if key == "sources" or T.compatible(cfg.kind, kind): ids.append_array(work.ids(kind))
		_button(163, 131, "+ Definition", func():
			d.pick("Choose a definition", ids, func(id): _add(key, T.one(work, id))))
		if cfg.kind == "Skills" and key != "sources":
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
	if folded.get("tags") == key:
		_choice(18, 102, ["ANY", "ALL"], int(all_tags), func(i): all_tags = i == 1)
		_button(128, 178, "Add tag", func():
			d.pick("Add a tag", work.ids("Tags"), func(id):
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
			draw()).tooltip_text = "Switch mode and keep all current selections"
		_restore(key, cfg, inherited.targeting)
		y += 39
	for entry in entries:
		var from_base: bool = entry in base
		_label(T.label(work, entry), DIM if from_base else INK, 22, 303)
		if entry.has("id"):
			var toggle := _button(329, 163, "With descendants" if entry.children else "Exact only", func():
				entry.children = not entry.children
				draw())
			d.tint(toggle, entry.children)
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


func _preview() -> void:
	d.empty(preview)
	d.empty(results)
	label(preview, Rect2(18, 7, 213, 33), "Target preview", 17, MINT)
	var toggle := button(preview, Rect2(353, 9, 198, 31), "Modifier on" if preview_on else "Modifier off", func():
		preview_on = not preview_on
		_preview())
	tint(toggle, preview_on)
	for kind in ["Characters", "Weapons"]:
		var ids := work.ids(kind)
		var who: bool = kind == "Characters"
		options(preview, Rect2(18 if who else 234, 49, 207 if who else 317, 34), ids.map(work.title), ids.find(actor if who else weapon), func(i):
			if who: actor = ids[i]
			else: weapon = ids[i]
			_preview())
	var ctx := T.context(work, actor, weapon)
	var stats := Stats.new(work)
	if actor:
		stats.compute(actor, weapon)
		ctx.inputs = stats.target_context.inputs
	else: stats.graph = Book.Graph.new(work, actor, weapon)
	ctx.using = using_weapon
	ctx.direction = "Incoming" if incoming else "Outgoing"
	ctx.equipped = shared or host_id in [actor, weapon] or (d.category != "Weapons" and d.category != "Characters")
	button(preview, Rect2(18, 91, 207, 32), "Using weapon" if using_weapon else "Weapon idle", func():
		using_weapon = not using_weapon
		_preview())
	if cfg.kind == "Effects":
		button(preview, Rect2(234, 91, 140, 32), ctx.direction, func():
			incoming = not incoming
			_preview())
	var problem := T.issue(work, mod)
	var unit: String = work.values(mod.stat).get("unit", "")
	var amount := str(mod.amount) + ("%" if mod.operation == "Percent" else (" pp" if unit == "%" and mod.operation in ["Add", "Subtract"] else " " + unit))
	var target: String = cfg.mode
	if cfg.include and cfg.mode != "All": target = ", ".join(cfg.include.map(func(e): return T.label(work, e)))
	var meaning := {"Add": "Add", "Subtract": "Subtract", "Percent": "Increase by" if mod.amount >= 0 else "Decrease by",
		"Multiply": "Multiply by", "Minimum": "Set minimum to", "Maximum": "Set maximum to", "Override": "Set fixed value to", "Set base": "Set base to"}
	if mod.operation == "Percent": amount = str(absf(mod.amount)) + "%"
	if mod.scale_stat: amount = "%s %s × %s" % [mod.read_value, work.title(mod.scale_stat), mod.amount]
	if mod.formula:
		if mod.operation == "Percent": meaning.Percent = "Change % using"
		amount = work.title(mod.formula) + " (" + (work.title(mod.scale_stat) if mod.scale_stat else str(mod.amount)) + ")"
	if mod.stage == "Final": amount += " after multipliers"
	summary.text = "%s   ·   %s %s   ·   %s   /   %s" % [work.title(mod.stat), meaning[mod.operation], amount, cfg.kind, target]
	if cfg.exclude: summary.text += "   except " + ", ".join(cfg.exclude.map(func(e): return T.label(work, e)))
	var effective := T.defaults(work, cfg, host_id)
	summary.text += "   ·   " + (effective.direction if cfg.kind == "Effects" else effective.reach)
	if problem:
		summary.text = "Incomplete draft    /    " + problem
		label(preview, Rect2(18, 126, 535, 29), "Resolve before publication", 14, RED)
		return
	var targets := []
	if cfg.kind == "Skills":
		var moves := work.slots(weapon)
		for slot in moves:
			targets.append({"id": moves[slot].skill, "slot": slot, "fields": moves[slot].fields})
	else:
		var ids := work.ids(cfg.kind)
		if cfg.kind == "Characters": ids = [actor]
		if cfg.kind == "Weapons": ids = [weapon]
		for id in ids:
			if id: targets.append({"id": id, "slot": "", "fields": work.values(id)})
	var applied := []
	var skipped := []
	var binding := Book.Owners.policy(work, mod.stat)
	for item in targets:
		var id: String = item.id
		ctx.slot = item.slot
		ctx.skill = id if item.slot else ""
		ctx.source = weapon if cfg.kind != "Armour" else id
		var via := weapon if shared else host_id
		var verdict := T.check(work, mod, via, id, ctx)
		var base = item.fields.get(binding.field)
		if not binding.field:
			var resolved := Book.Owners.resolve(work, id, mod.stat)
			if resolved.active: base = resolved.base
		if base == null: verdict = {"state": "Inactive", "reason": "Missing stat"}
		var line := {"name": work.title(id), "detail": verdict.state + "   ·   " + verdict.reason, "value": "—"}
		if item.slot: line.name += "   /   " + item.slot.capitalize()
		if verdict.state == "Applied":
			var scaled: Dictionary = stats.graph.scaled(id, mod)
			if scaled.has("unavailable"):
				line.detail = scaled.unavailable
				skipped.append(line)
				continue
			var calculated := Book.Owners.apply(work, mod.stat, base, [[scaled, work.title(host_id)]] if preview_on else [])
			line.value = "%s → %s %s" % [base, calculated.display, unit]
			line.detail += "   ·   " + (work.title(host_id) + "   ·   " + meaning[mod.operation] + " " + amount if preview_on else "Disabled in preview")
			applied.append(line)
		else: skipped.append(line)
	label(preview, Rect2(18, 126, 535, 29), "%d matching    /    %d skipped    ·    Selected modifier in isolation" % [applied.size(), skipped.size()], 14, MINT if applied else GOLD)
	var at := 2
	for key in ["Matching", "Skipped"]:
		var lines := applied if key == "Matching" else skipped
		var expanded: bool = folded.get(key, false)
		var b := button(results, Rect2(18, at, 514, 34), ("−   " if expanded else "+   ") + key + " targets    ·    " + str(lines.size()), func():
			folded[key] = not expanded
			_preview())
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		at += 39
		if expanded:
			for line in lines:
				label(results, Rect2(22, at, 316, 29), line.name, 14)
				label(results, Rect2(344, at, 188, 29), line.value, 15, MINT)
				var height := 47 if line.detail.length() > 66 else 26
				var note := label(results, Rect2(22, at + 27, 509, height), line.detail, 13, DIM)
				note.tooltip_text = line.detail
				note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				at += 33 + height
	var note := label(results, Rect2(22, at + 8, 504, 70), "Preview only changes this view. Playtest uses supported combat fields. Published gameplay uses bound axe damage and timing.", 13, DIM)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	results.custom_minimum_size = Vector2(539, at + 90)


func _enable(desk, use: Dictionary, enabled: bool) -> void:
	desk.book.checkpoint()
	if use.source == desk.selected:
		var ids: Array = desk.book.values(desk.selected).modifiers.duplicate()
		ids.erase(use.id)
		desk.book.edit_field(desk.selected, "modifiers", ids)
	else: Book.Entries.enable(desk.book, desk.selected, "modifiers", use.source, use.id, enabled)
	desk.redraw_all()


func _detach(desk, use: Dictionary) -> void:
	var book: Book = desk.book
	book.checkpoint()
	if use.id.begins_with("@"): Book.Local.make_local(book, desk.selected, use.id)
	else: Book.Local.detach_link(book, desk.selected, "modifiers", use.id)
	desk.redraw_all()


func promote(desk, token: String, caption: String) -> void:
	var copy := Book.new(false)
	copy.install(desk.book.snapshot())
	var id := Book.Local.promote(copy, desk.book, desk.selected, token, caption, desk.persist)
	if not id:
		desk.refresh_status("Could not save this shared definition. Check the name and references.")
		return
	desk.book.rows[desk.selected] = copy.rows[desk.selected]
	desk.redraw_all()
	desk.refresh_status("Shared modifier saved. Save this owner to keep its link.")


func _amount_label(book: Book, data: Dictionary) -> String:
	if data.formula:
		var scope := "local" if data.formula.begins_with("@") else "shared"
		if data.arguments: scope += ", modified"
		return book.title(data.formula) + " (" + scope + ")"
	return str(data.amount) + ("%" if data.operation == "Percent" else "")


func listing(desk) -> void:
	var book: Book = desk.book
	var id: String = desk.selected
	if desk.category == "Modifiers":
		desk.btn(18, 243, "Edit shared modifier…", start.bind(desk))
		desk.btn(508, 234, "Edit condition…",desk.conditions.start.bind(desk,"condition"))
		desk.btn(272, 225, "References   ·   %d" % book.references(id).size(), desk.jump.bind(id, "References"))
		desk.y += 42
		desk.info("Shared definition   ·   Edit from an item to override one use. Changes here apply to all inheriting uses.", desk.GOLD)
		var data := book.values(id)
		desk.info("%s   ·   %s %s   ·   %s" % [book.title(data.stat), data.operation, _amount_label(book,data), data.targeting.get("kind", data.recipient)], desk.MINT)
		return
	var current := Book.Entries.resolve(book, id, "modifiers")
	desk.btn(18, 172, "+ Add modifier", start.bind(desk))
	desk.btn(201, 202, "+ Link reusable", func():
		desk.pick("Link a modifier", book.ids("Modifiers").filter(func(k): return k not in current.ids), func(k):
			book.checkpoint()
			book.edit_field(id, "modifiers", current.ids + [k])
			desk.redraw_all()))
	var select: bool = Book.Entries.rule(book.rows[id], "modifiers").get("selected", false)
	if book.rows[id].parent and not book.rows[id].fields.has("modifiers"):
		desk.btn(420, 193, "Inherit selected" if select else "Inherit all", func():
			book.checkpoint()
			Book.Entries.set_selected(book, id, "modifiers", not select)
			desk.redraw_all())
	desk.y += 45
	desk.info("Bonuses and modifiers   ·   %d active grants" % current.active.size(), desk.MINT, 30)
	for use in current.active:
		var data := T.merge(book.values(use.id), use.params)
		var record := book.record(use.id)
		var link: String = record.get("shared", use.id)
		var origin: String = book.title(use.source)
		if use.params or (record.get("shared", "") and record.fields): origin += "   ·   Modified"
		desk.info("%s   /   %s   ·   %s %s   ·   %s   ·   %s" % [book.title(use.id), book.title(data.stat), data.operation,
			_amount_label(book,data), data.targeting.get("kind", data.recipient), origin], desk.INK, 55 if data.formula else 35)
		desk.btn(18, 158, "Edit locally", start.bind(desk, use))
		if link:
			desk.btn(186, 168, "Edit shared ›", desk.jump.bind(link, "Modifiers"))
			if use.source == id: desk.btn(358, 131, "Make local", _detach.bind(desk, use))
		elif use.source == id:
			desk.btn(186, 196, "Make reusable…", func():
				desk.intent = "Promote"
				desk.promote_token = use.id
				desk.input.text = book.title(use.id)
				desk.ask_name.title = "Save reusable modifier"
				desk.ask_name.popup_centered(Vector2i(430, 125)))
		desk.btn(491 if link else 394, 113 if link else 136, "Condition…" if data.condition else "+ Condition", desk.conditions.start.bind(desk,"condition",use))
		desk.btn(18, 83, "Flag", desk.work_board.edit.bind(id, "condition", use), desk.y+37)
		if data.condition:
			var summary_text := Book.Conditions.summary(book,Book.Conditions.expression(book,data.condition))
			desk.label(desk.body,Rect2(112,desk.y+37,655,33),summary_text,13,desk.DIM).tooltip_text = summary_text
		desk.btn(614, 150, "Remove" if use.source == id else "Disable", _enable.bind(desk, use, false))
		desk.y += 83
	desk.btn(18, 326, "Disabled inherited grants   ·   %d" % current.disabled.size(), func():
		folded.disabled = not folded.get("disabled", false)
		desk.details())
	desk.y += 41
	if folded.get("disabled", false):
		for use in current.disabled:
			desk.btn(18, 500, "Restore   ·   " + book.title(use.id), _enable.bind(desk, use, true))
			desk.y += 39
