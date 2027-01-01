extends RefCounted
## Detail tab shared by character, equipment, skill and definition editors.
const Book := preload("res://game_data/library.gd")
const Owners := Book.Owners
const Stats := preload("res://game_data/character_stats.gd")
var inspector := preload("res://tools/game_lab/calculation_inspector.gd").new()
var actor := ""
var slot := "heavy"
var show_inactive := false
var show_contributions := false
var disabled_grants := []
var all_kinds := false
var show_users := false
var advanced := false
var factor := 1.0


func _label(d, x: int, width: int, caption: String, color: Color) -> void:
	d.label(d.body, Rect2(x, d.y, width, 33), caption, 14, color).tooltip_text = caption


func _number(d, x: int, value: float, step: float, changed: Callable) -> SpinBox:
	var field := SpinBox.new()
	field.allow_greater = true
	field.allow_lesser = true
	field.step = minf(0.000001, step)
	field.custom_arrow_step = step
	field.value = value
	field.update_on_text_changed = false
	d.put(d.body, field, Rect2(x, d.y, 126, 33))
	field.value_changed.connect(changed)
	return field


func _refresh(d) -> void:
	d.refresh_status()
	d.call_deferred("details")


func _assign(d, stat: String, patch: Dictionary) -> void:
	d.book.checkpoint()
	Owners.assign(d.book, d.selected, stat, patch)
	_refresh(d)


func _config(d, patch: Dictionary) -> void:
	d.book.checkpoint()
	Owners.configure(d.book, d.selected, patch)
	_refresh(d)


func _mode(d, kind: String, cfg: Dictionary, x: int) -> void:
	var value: String = cfg.modes.get(kind, "Incompatible")
	_label(d, x, 178, kind, d.MINT if value != "Incompatible" else d.DIM)
	var choice = d.options(d.body, Rect2(x + 181, d.y, 176, 33), Owners.MODES, Owners.MODES.find(value), func(i):
		var modes: Dictionary = cfg.modes.duplicate()
		if i == 0: modes.erase(kind)
		else: modes[kind] = Owners.MODES[i]
		_config(d, {"modes": modes}))
	choice.tooltip_text = "Incompatible excludes this type. Universal gives every entry the stat. Optional lets you add it individually. Granted requires another entry to supply it."
	choice.disabled = Owners.builtin(d.book, d.selected) and kind == "Characters"


func _rules(d) -> void:
	var stat: String = d.selected
	var cfg := Owners.policy(d.book, stat)
	var data: Dictionary = d.book.values(stat)
	var issue := Owners.rule_error(d.book, stat)
	if issue: d.info(issue, d.RED, 30)
	var caption: String = "Built-in  ·  " + (cfg.field if cfg.field else "Character") if Owners.builtin(d.book, stat) else "Custom  ·  No automatic gameplay effect"
	d.info("%s      /      Default %s %s      /      Base range %s … %s" % [caption, data.base, data.unit, data.minimum, data.maximum], d.MINT, 33)
	d.info("Edit the category, unit, base range, default and modifier permission in Properties.", d.DIM, 26)
	d.btn(18, 225, "Number and inheritance  " + ("−" if advanced else "+"), func():
		advanced = not advanced
		d.details())
	_label(d, 260, 500, "Step %s    ·    %d decimal places    ·    Rounding %s" % [cfg.increment, cfg.decimals, cfg.rounding], d.INK)
	d.y += 39
	if advanced:
		d.options(d.body, Rect2(18, d.y, 167, 33), ["Decimal", "Whole number"], int(cfg.whole), func(i):
			_config(d, {"whole": i == 1, "rounding": "Nearest" if i and cfg.rounding == "None" else cfg.rounding}))
		_label(d, 199, 72, "Step", d.DIM)
		_number(d, 259, cfg.increment, 0.0001, func(n): _config(d, {"increment": maxf(0.0001, n)}))
		_label(d, 401, 75, "Decimals", d.DIM)
		_number(d, 482, cfg.decimals, 1, func(n): _config(d, {"decimals": clampi(int(n), 0, 8)}))
		d.options(d.body, Rect2(620, d.y, 146, 33), Owners.ROUNDING, Owners.ROUNDING.find(cfg.rounding), func(i):
			_config(d, {"rounding": Owners.ROUNDING[i]}))
		d.y += 39
		_label(d, 18, 188, "Which is better?", d.DIM)
		d.btn(205, 197, "Higher is better" if cfg.higher else "Lower is better", func(): _config(d, {"higher": not cfg.higher}))
		_label(d, 420, 345, "Decimals change the display. Rounding affects play.", d.DIM)
		d.y += 39
		for k in ["floor", "ceiling"]:
			var x := 18 if k == "floor" else 400
			var enabled: bool = cfg[k] != null
			d.btn(x, 201, ("Remove " if enabled else "Set ") + ("final minimum" if k == "floor" else "final maximum"), func():
				_config(d, {k: null if enabled else (data.minimum if k == "floor" else data.maximum)}))
			if enabled: _number(d, x + 215, cfg[k], cfg.increment, func(n): _config(d, {k: n}))
		d.y += 39
		for k in ["inherit", "overrides"]:
			var b = d.btn(18 if k == "inherit" else 400, 355, ("Inheritance" if k == "inherit" else "Local overrides") + ("  ·  On" if cfg[k] else "  ·  Off"), func(): _config(d, {k: not cfg[k]}))
			d.tint(b, cfg[k])
		d.y += 41
	_impact(d, stat)
	if cfg.field:
		d.info("Required on " + ", ".join(cfg.modes.keys()) + ". The linked property and this stat share one value.", d.GOLD)
		return
	d.btn(18, 227, "Who can use this stat?  " + ("−" if all_kinds else "+"), func():
		all_kinds = not all_kinds
		d.details())
	_label(d, 259, 510, "Universal for all   ·   Optional by choice   ·   Granted by another entry", d.DIM)
	d.y += 39
	var i := 0
	for kind in Owners.OWNERS:
		if not all_kinds and not cfg.modes.has(kind) and kind not in ["Weapons", "Characters", "Weapon types", "Skills"]: continue
		_mode(d, kind, cfg, 18 + (i % 2) * 382)
		i += 1
		if i % 2 == 0: d.y += 39
	if i % 2: d.y += 39


func _fix(d, stat: String, users: Array, scale: float) -> void:
	var selected := users.filter(func(u): return u.item.local and u.item.error == "Base value outside permitted limits")
	var changes := PackedStringArray()
	for u in selected:
		changes.append("%s   %s → %s" % [d.book.title(u.id), u.item.base, Owners.correction(d.book, stat, u.item.base, scale)])
	d.ask("Update %d local values?" % selected.size(), "\n".join(changes.slice(0, 8)) + "\nChoose Save all to keep these corrections.", func():
		d.book.checkpoint()
		Owners.correct(d.book, stat, selected, scale)
		_refresh(d))


func _impact(d, stat: String) -> void:
	var users := Owners.impact(d.book, stat)
	var invalid := users.filter(func(user): return user.item.error != "")
	d.btn(18, 225, "Affected entries  ·  %d   %s" % [users.size(), "−" if show_users else "+"], func():
		show_users = not show_users
		d.details())
	_label(d, 260, 490, "%d need correction before publication" % invalid.size(), d.RED if invalid else d.MINT)
	d.y += 40
	if invalid.any(func(u): return u.item.local and u.item.error == "Base value outside permitted limits"):
		d.btn(18, 184, "Fit values to limits…", _fix.bind(d, stat, invalid, 1.0))
		_label(d, 220, 95, "Scale by", d.DIM)
		_number(d, 310, factor, 0.01, func(n): factor = n)
		d.btn(452, 250, "Scale, then fit to limits…", func(): _fix(d, stat, invalid, factor))
		d.y += 40
	for user in (users if show_users else invalid):
		var item: Dictionary = user.item
		d.btn(18, 198, d.book.title(user.id) + "  ›", d.jump.bind(user.id, "Stats"))
		_label(d, 232, 396, "%s   ·   %s" % [item.base, item.error if item.error else item.mode], d.RED if item.error else d.DIM)
		if item.local and item.error == "Base value outside permitted limits":
			d.btn(635, 126, "Fit to limits…", _fix.bind(d, stat, [user], 1.0))
		d.y += 38


func _attack(d, stats: Stats) -> void:
	var ids: Array = [""] + d.book.ids("Characters")
	if actor not in ids: actor = ""
	var slots: Array = d.book.slots(d.selected).keys()
	if not slots: return
	if slot not in slots: slot = slots[0]
	_label(d, 18, 166, "Attack preview", d.MINT)
	d.options(d.body, Rect2(188, d.y, 218, 33), ids.map(func(k): return d.book.title(k) if k else "Weapon only"), ids.find(actor), func(i):
		actor = ids[i]
		d.details())
	d.options(d.body, Rect2(417, d.y, 345, 33), slots.map(func(k): return k.capitalize() + "  ·  " + d.book.title(d.book.slots(d.selected)[k].skill)), slots.find(slot), func(i):
		slot = slots[i]
		d.details())
	d.y += 40
	stats.disabled_grants = disabled_grants
	var value := stats.attack(actor, d.selected, slot)
	d.info("Weapon %s    ·    %s bonus %s%%    →    %s    ×    skill %s%%    =    %s damage      /      Cost %s" % [
		value.weapon, d.book.title(actor) if actor else "No", value.bonus, value.actor_damage, value.scale, value.damage, value.cost], d.GOLD, 31)
	for result in value.calculations.values(): inspector.draw(d, result, stats.graph, slot.capitalize() + "   /   ")
	if actor: d.info("Bonus Damage   ·   " + stats.sources.get("bonus_damage", "Unavailable"), d.DIM, 26)
	for note in stats.inactive: d.info("Inactive   ·   " + note, d.RED, 25)
	if value.trace:
		d.btn(18, 336, "How modifiers change this stat   ·   %d   %s" % [value.trace.size(), "−" if show_contributions else "+"], func():
			show_contributions = not show_contributions
			d.details())
		if disabled_grants:
			d.btn(370, 265, "Restore preview modifiers", func():
				disabled_grants.clear()
				d.details())
		d.y += 39
		if show_contributions:
			for line in value.trace:
				var active: bool = line.token not in disabled_grants
				_label(d, 18, 560, "%s   ·   %s %s   ·   %s" % [line.source, line.operation, line.amount, line.reason], d.MINT if line.state == "Applied" else d.DIM)
				d.btn(591, 170, "Disable in preview" if active else "Restore", func():
					if active: disabled_grants.append(line.token)
					else: disabled_grants.erase(line.token)
					d.details())
				d.y += 38


func _base(d, stat: String, item: Dictionary) -> void:
	var id: String = d.selected
	var cfg := Owners.policy(d.book, stat)
	var data: Dictionary = d.book.values(stat)
	var entry: Dictionary = d.book.rows[id].get("stat_entries", {}).get(stat, {})
	d.btn(18, 166, d.book.title(stat) + "  ›", d.jump.bind(stat, "Stat rules"))
	var value := _number(d, 194, item.base, cfg.increment, func(n):
		d.book.checkpoint()
		Owners.edit(d.book, id, stat, n)
		_refresh(d))
	value.editable = cfg.overrides or entry.get("add", false)
	_label(d, 332, 130, item.display + " " + data.unit, d.MINT)
	_label(d, 462, 114, "Required" if item.required else item.mode, d.DIM)
	if item.local or entry.has("source"):
		d.btn(571, 76, "Reset", func():
			d.book.checkpoint()
			if cfg.field: d.book.reset_field(id, cfg.field)
			Owners.assign(d.book, id, stat, {"value": null, "source": null})
			_refresh(d))
	if entry.get("disabled", false):
		d.btn(654, 111, "Restore", _assign.bind(d, stat, {"disabled": false}))
	elif entry.get("required", false):
		d.btn(654, 111, "Optional", _assign.bind(d, stat, {"required": false, "add": true}))
	elif not item.required:
		if entry.get("add", false):
			d.btn(654, 111, "Remove", _assign.bind(d, stat, {"add": false}))
		else: d.btn(654, 111, "Disable", _assign.bind(d, stat, {"disabled": true}))
	d.y += 35
	var note: String = "Local override" if item.local else "From " + d.book.title(item.origin)
	if item.get("grants", []): note += "   ·   Granted by " + ", ".join(item.grants.map(d.book.title))
	if cfg.field and item.origin == stat and d.book.rows[id].parent:
		note = "From " + d.book.title(d.book.rows[id].parent) + "   ·   shared default"
	if item.trace: note += "   ·   " + "   ·   ".join(item.trace)
	if item.excess: note += "   ·   %s before limit (%s unused)" % [item.rounded, item.excess]
	if item.error: note += "   ·   " + item.error
	_label(d, 24, 605, note, d.RED if item.error else (d.GOLD if item.local else d.DIM))
	if d.category == "Weapon types" and item.mode == "Optional" and not item.required:
		d.btn(654, 111, "Require", _assign.bind(d, stat, {"required": true}))
	d.y += 36
	if item.sources.size() > 1 or entry.has("source") or item.error == "Choose an available base source":
		for source in item.sources:
			d.btn(192, 400, "Use %s   ·   %s" % [d.book.title(source), item.sources[source]], _assign.bind(d, stat, {"source": d.book.rows[source].uuid, "value": null}))
			d.y += 37


func _inactive(d, stat: String, item: Dictionary) -> void:
	var entry: Dictionary = d.book.rows[d.selected].stat_entries.get(stat, {}) if d.book.rows[d.selected].has("stat_entries") else {}
	_label(d, 18, 185, d.book.title(stat), d.GOLD)
	_label(d, 210, 252, "%s  %s" % [entry.get("value", ""), item.error if item.error else ("Disabled" if item.disabled else "Source removed")], d.DIM)
	if item.disabled:
		d.btn(465, 141, "Restore", _assign.bind(d, stat, {"disabled": false}))
	elif item.mode == "Optional":
		d.btn(465, 141, "Keep locally", _assign.bind(d, stat, {"add": true, "source": null}))
	if entry:
		d.btn(624, 138, "Discard…", func():
			d.ask("Discard local settings?", "Restore the inherited or default settings for " + d.book.title(stat) + " on this entry?", _assign.bind(d, stat, {"value": null, "source": null, "add": null, "required": null, "disabled": null})))
	d.y += 39


func _grants(d) -> void:
	var id: String = d.selected
	var entries: Dictionary = d.book.rows[id].get("stat_entries", {})
	var choices: Array = d.book.stat_ids().filter(func(k): return not entries.has(k) and not Owners.policy(d.book, k).field)
	d.btn(18, 210, "+ Grant a stat", d.pick.bind("Which stat should this grant?", choices, func(k): _assign(d, k, {"grant": true})))
	_label(d, 243, 520, "This stat is available to compatible entries that have this trait or perk.", d.DIM)
	d.y += 39
	for stat in entries:
		if not entries[stat].get("grant", false): continue
		_label(d, 18, 166, d.book.title(stat), d.MINT)
		if entries[stat].has("value"):
			_number(d, 194, entries[stat].value, Owners.policy(d.book, stat).increment, func(n): _assign(d, stat, {"value": n}))
			d.btn(335, 125, "Clear base", _assign.bind(d, stat, {"value": null}))
		else: d.btn(194, 126, "Set base", _assign.bind(d, stat, {"value": d.book.values(stat).base}))
		d.btn(475, 139, "Required" if entries[stat].get("required", false) else "Optional", _assign.bind(d, stat, {"required": not entries[stat].get("required", false)}))
		d.btn(627, 135, "Remove grant", _assign.bind(d, stat, {"grant": null, "required": null, "value": null}))
		d.y += 39


func _bonus(d, recipient: String, choices: Array) -> void:
	d.pick("Add a local bonus to " + recipient.to_lower(), choices, func(k):
		d.book.checkpoint()
		Book.Local.add(d.book, d.selected, "modifiers", {"stat": k, "recipient": recipient, "operation": "Add", "amount": 1.0}, d.book.title(k) + " bonus")
		_refresh(d))


func _local_edit(d, token: String, key: String, value: Variant) -> void:
	d.book.checkpoint()
	if Book.Local.edit(d.book, token, key, value): _refresh(d)
	else: d.refresh_status("Check the value range for " + key)


func _remove_bonus(d, token: String) -> void:
	var links: Array = d.book.values(d.selected).modifiers.duplicate()
	links.erase(token)
	d.book.checkpoint()
	d.book.edit_field(d.selected, "modifiers", links)
	_refresh(d)


func _bonuses(d, active: Dictionary) -> void:
	var book: Book = d.book
	var actor_stats := book.stat_ids().filter(func(k): return Owners.mode(book, k, "Characters") != "Incompatible" and book.values(k).modifiable)
	var own := active.keys().filter(func(k): return book.values(k).modifiable)
	d.btn(18, 180, "+ Wielder bonus", _bonus.bind(d, "Wielder", actor_stats))
	d.btn(207, 165, "+ Item bonus", _bonus.bind(d, "Item", own)).disabled = own.is_empty()
	_label(d, 389, 380, "Wielder affects the character. Item affects this item.", d.DIM)
	d.y += 40
	for grant in Book.Entries.resolve(book, d.selected, "modifiers").active:
		var mod := book.values(grant.id).merged(grant.params, true)
		if mod.get("targeting", {}): continue
		var missing: bool = mod.recipient == "Item" and not active.has(mod.stat)
		_label(d, 24, 239, "%s   ·   %s" % ["Inactive" if missing else mod.recipient, book.title(mod.stat)], d.RED if missing else d.BLUE)
		if grant.id.begins_with("@") and Book.Local.owner_of(book, grant.id) == d.selected:
			var ops := Book.S.OPS
			d.options(d.body, Rect2(265, d.y, 147, 33), ops, ops.find(mod.operation), func(i): _local_edit(d, grant.id, "operation", ops[i]))
			_number(d, 420, mod.amount, 0.1, func(n): _local_edit(d, grant.id, "amount", n))
			var conditions := [""] + book.ids("Conditions")
			d.options(d.body, Rect2(553, d.y, 151, 33), conditions.map(func(k): return book.title(k) if k else "Always"), conditions.find(mod.condition), func(i): _local_edit(d, grant.id, "condition", conditions[i]))
			d.btn(711, 53, "×", _remove_bonus.bind(d, grant.id)).tooltip_text = "Remove bonus"
		else:
			_label(d, 268, 270, "%s  %s" % [mod.operation, mod.amount], d.INK)
			d.btn(544, 217, book.title(grant.id) + "  ›", d.jump.bind(grant.id))
		d.y += 38


# Native values are already in the schema. Opening a tab must be read-only.
func _native(d, key: String, spec: Book.S.Property) -> void:
	var book: Book = d.book
	var id: String = d.selected
	var name_text := "Weight" if key == "mass" else key.capitalize()
	var origin := book.origin(id, key)
	var base = book.values(id)[key]
	d.btn(18, 166, name_text + "  ›", func():
		var stat := Owners.register_field(book, book.rows[id].kind, key)
		if stat: d.jump(stat, "Stat rules")).tooltip_text = "Create shared rules for " + name_text
	var number := _number(d, 194, base, spec.step, func(n):
		book.checkpoint()
		book.edit_field(id, key, roundf(n) if spec.step >= 1 else n)
		_refresh(d))
	number.allow_greater = false
	number.allow_lesser = false
	number.min_value = spec.minimum
	number.max_value = spec.maximum
	_label(d, 332, 130, str(base) + " " + spec.unit, d.MINT)
	_label(d, 462, 114, "Required", d.DIM)
	if origin == id:
		d.btn(571, 76, "Reset", func():
			book.checkpoint()
			book.reset_field(id, key)
			_refresh(d))
	d.y += 35
	if not origin: origin = book.rows[id].parent
	var note := "From " + book.title(origin) if origin else "Default"
	_label(d, 24, 605, "Local override" if origin == id else note, d.GOLD if origin == id else d.DIM)
	d.y += 36


func draw(d) -> void:
	if d.category == "Stats":
		_rules(d)
		return
	var book: Book = d.book
	var id: String = d.selected
	var kind: String = d.category
	var stats := Stats.new(book)
	if kind == "Weapons":
		_attack(d, stats)
		stats.details = stats.gear_details
	if kind in ["Traits", "Perks"]: _grants(d)
	var active := {}
	var inactive := {}
	var choices := []
	var properties := book.properties(kind)
	var numeric := properties.keys().filter(func(key): return properties[key].numeric)
	if kind == "Characters": stats.compute(id, book.values(id).weapon)
	if kind == "Armour":
		var ctx := Book.Targets.context(book, "", id)
		ctx.disabled = disabled_grants
		stats.graph = Book.Graph.new(book, "", id, disabled_grants)
		ctx.graph = stats.graph
		stats.details = Book.Targets.evaluate(book, ctx, id, kind, Owners.effective(book, id)).stats
	for stat in book.stat_ids():
		var cfg := Owners.policy(book, stat)
		if cfg.modes.has(kind): numeric.erase(cfg.field)
		if book.rows[id].get("stat_entries", {}).get(stat, {}).get("grant", false): continue
		var item := Owners.inspect(book, id, stat)
		if item.active:
			if stats.details.has(stat):
				item.merge(stats.details[stat], true)
			active[stat] = item
		elif item.inactive or item.disabled or item.error: inactive[stat] = item
		elif item.mode == "Optional": choices.append(stat)
	var native := []
	if kind in Owners.TYPES: native = ["base_damage", "mass"]
	elif kind == "Skills": native = ["damage_scale", "cost"]
	elif kind == "Effects": native = ["duration", "chance"]
	native = native.filter(func(k): return k in numeric)
	if kind == "Characters": d.info("Values with " + book.title(book.values(id).weapon) + " equipped. Open Inspect to see how each is calculated.", d.MINT, 32)
	if kind in ["Weapons", "Armour", "Accessories", "Consumables"] and properties.has("modifiers"):
		_bonuses(d, active)
	d.btn(18, 180, "+ Optional stat", d.pick.bind("Add a stat", choices, func(k): _assign(d, k, {"add": true}))).disabled = choices.is_empty()
	if numeric:
		var selector = d.options(d.body, Rect2(207, d.y, 350, 33), numeric.map(func(k): return k.capitalize() + "   ·   " + str(book.values(id)[k]) + " " + properties[k].unit), 0, func(_i): pass)
		d.btn(569, 195, "Define shared stat…", func():
			var stat := Owners.register_field(book, kind, numeric[selector.selected])
			if stat: d.jump(stat, "Stat rules"))
	d.y += 41
	if active or native:
		_label(d, 24, 154, "Stat", d.DIM)
		_label(d, 194, 110, "Base", d.DIM)
		_label(d, 332, 168, "Final value", d.DIM)
		_label(d, 462, 140, "Availability", d.DIM)
		d.y += 34
		for stat in active:
			_base(d, stat, active[stat])
			var graph = stats.graph
			if not graph or not stats.details.has(stat):
				graph = Book.Graph.new(book, "", id if kind == "Weapons" else "", disabled_grants)
			inspector.draw(d, active[stat], graph)
		for key in native: _native(d, key, properties[key])
	else: d.info("No shared stats assigned. Choose an optional stat or set availability in Stats → Stat rules.", d.DIM)
	d.btn(18, 290, "Disabled or inactive  ·  %d   %s" % [inactive.size(), "−" if show_inactive else "+"], func():
		show_inactive = not show_inactive
		d.details()).disabled = inactive.is_empty()
	d.y += 40
	if show_inactive:
		for stat in inactive: _inactive(d, stat, inactive[stat])
