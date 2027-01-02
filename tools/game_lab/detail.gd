extends "res://tools/game_lab/motion_editor.gd"
const ManualGroups := preload("res://tools/game_lab/manual_groups.gd")

var choice := AcceptDialog.new()
var chooser: OptionButton
var sample_health := 100
var ref_list: Array = []
var edit_link: Callable
var move_badge: Label
var technical_open := false
var tag_editor := preload("res://tools/game_lab/tag_editor.gd").new()
var show_tags := false
var stat_editor := preload("res://tools/game_lab/stat_editor.gd").new()


func _ready() -> void:
	super._ready()
	add_child(choice)
	choice.confirmed.connect(func():
		if chooser.selected >= 0: edit_link.call(ref_list[chooser.selected]))
	chooser = options(choice, Rect2(10, 8, 400, 40), [""], 0, func(_i): pass)
	chooser.custom_minimum_size = Vector2(390, 40)


func _process(_delta: float) -> void:
	if not is_visible_in_tree() or view_mode == 0: return
	var hovered := get_viewport().gui_get_hovered_control()
	if not hovered or not body.is_ancestor_of(hovered): return
	var at := body.get_local_mouse_position().y
	for child in body.get_children():
		if child is Panel and at >= child.position.y and at < child.position.y + child.size.y:
			focused.text = child.tooltip_text
			return


func pick(label_text: String, candidates: Array, change: Callable) -> void:
	if not candidates:
		refresh_status("No available definitions. Create one first.")
		return
	ref_list = candidates.duplicate()
	edit_link = change
	choice.title = label_text
	chooser.clear()
	for id in candidates: chooser.add_item(book.title(id))
	chooser.select(0)
	choice.popup_centered(Vector2i(430, 125))


func details() -> void:
	guide.hide()
	save_entry = null
	empty(nav)
	empty(body)
	move_badge = null
	y = 0
	if category == "Formulas" and not selected:
		label(nav, Rect2(22, 12, 716, 40), "Formula library", 19)
		formulas.catalogue(self)
		body.custom_minimum_size = Vector2(780, y + 15)
		return
	if not selected:
		var empty_text := "No entries in " + category + " yet. Choose " + create_button.text + " to create one."
		if category in ["Weapons", "Weapon types", "Armour"]: empty_text = "No matches. Try another filter or search."
		label(nav, Rect2(22, 12, 716, 40), empty_text, 19)
		return
	var row: Dictionary = book.rows[selected]
	var tabs := ["Properties"]
	if category == "Characters": tabs.append("Proficiency")
	if category in POOL: tabs.append("Moveset")
	if category in ["Characters", "Weapons", "Skills", "Effects", "Traits", "Consumables", "Stat sets"]: tabs.append("Inspect")
	tabs.append("References")
	if category == "Stats": tabs.append("Stat rules")
	elif category in Book.Owners.OWNERS: tabs.append("Stats")
	if category == "Modifiers" or book.properties(category).has("modifiers"): tabs.append("Modifiers")
	if category not in ["Groups","Modifiers"] and not characters and not category in ["Weapons","Weapon types","Armour","Armour types","Materials"] and tabs.size()<7: tabs.append("Groups")
	if not section in tabs: section = "Properties"
	var flags := Book.Work.list(book, selected)
	var badge := button(nav, Rect2(125, 11, 51, 32), "• " + str(flags.size()) if flags else "Flag", func():
		if flags: work_board.open(self, selected)
		else: work_board.edit(selected))
	badge.tooltip_text = "Reminders and prerequisites on " + row.title
	tint(badge, not flags.is_empty())
	var title := label(nav, Rect2(17, 4, 105, 48), row.title, 22)
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.tooltip_text = row.title
	save_entry = button(nav, Rect2(345, 11, 112, 32), "Save as draft", func():
		if save_edits([selected]): details())
	var confirm_values := button(nav, Rect2(181, 11, 157, 32), "Save and confirm…", func():
		if save_edits([selected], false, false, true): details())
	confirm_values.tooltip_text = "Save the draft, then choose which values to confirm."
	if workspace and not characters:
		save_entry.hide()
		confirm_values.hide()
		title.size.x = 365
		badge.position.x = 394
	_entry_state()
	if previous_path and book.rows.has(previous_path[0]): button(nav, Rect2(465, 11, 69, 32), "‹ Back", back)
	if not workspace or characters:
		button(nav, Rect2(542, 11, 86, 32), "Rename", prompt.bind("Rename"))
		button(nav, Rect2(636, 11, 78, 32), "Delete", erase_record)
	button(nav, Rect2(722, 11, 74, 32), "Reset", reset_record)
	for i in tabs.size():
		var tab: String = tabs[i]
		var space := 80 if category == "Weapon types" else (87 if tabs.size() > 5 else 100)
		var item := button(nav, Rect2(16 + space * i, 57, space - 4, 33), tab, func():
			section = tab
			scroll.scroll_vertical = 0
			details())
		if space < 100: item.add_theme_font_size_override("font_size", 12)
		tint(item, tab == section)
	if category in Layout.Armour.KINDS:
		var edit := button(nav, Rect2(563, 57, 233, 33), "Edit " + Layout.Armour.SINGULAR[category], build_armour.emit.bind(category, selected))
		edit.name = "EditArmour"
		tint(edit, true)
	if category in ["Weapons", "Weapon types"]:
		var type_page := category == "Weapon types"
		var edit := button(nav, Rect2(417 if type_page else 550, 57, 196 if type_page else 116, 33),
			"Edit weapon type" if type_page else "Edit weapon", build_weapon.emit.bind(category, selected))
		edit.name = "EditWeapon"
		tint(edit, true)
	if category == "Weapons":
		var linked := selected == book.bound
		var b := button(nav, Rect2(674, 57, 121, 33), "Unbind axe" if linked else "Bind to axe", func():
			book.checkpoint()
			book.bound = "" if linked else selected
			details()
			refresh_status("Save and publish this weapon to update the link to the playable axe."))
		tint(b, linked)
		b.tooltip_text = ("Stop using these settings for the playable axe." if linked else "Use this weapon’s damage and timing for the playable axe.") + " Save and publish to update the game."
	match section:
		"Properties":
			if category == "Formulas": formulas.catalogue(self)
			else: properties(row)
		"Proficiency": _character_scores()
		"Moveset": moveset(row)
		"Groups": ManualGroups.memberships(self)
		"References": references()
		"Inspect": inspect()
		"Stats", "Stat rules": stat_editor.draw(self)
		"Modifiers": modifiers.listing(self)
	body.custom_minimum_size = Vector2(780, y + 15)


func erase_record() -> void:
	var refs := book.references(selected)
	if refs or selected in [book.bound, "hero"]:
		section = "References"
		details()
		refresh_status("Check References and replace any links first. The default character must stay in the library.")
		return
	ask("Delete " + book.title(selected) + "?", "Delete this definition from the project? To recover it, choose Undo and then Save all.", func():
		if not book.remove(selected):
			refresh_status("Another entry or a default setting needs this definition. Check References before deleting it.")
			return
		if not persist({}, false, selected):
			book.travel(true)
			book.future.clear()
			refresh_status(book.error)
			return
		redraw_all())


func reset_record() -> void:
	if category == "Animations":
		var fields := book.values(selected)
		var clip: String = fields.clip
		if clip == "Unassigned": return
		ask("Reset animation settings?", "Restore the controller timings and clear shared tuning? The animation and its links stay in place.", func():
			book.checkpoint()
			var times := Book.Defaults.style_times(clip, Motions.style(fields))
			for i in times.size(): book.rows[selected].fields[S.PHASES[i]] = times[i]
			book.rows[selected].erase("tuning")
			redraw_all())
		return
	ask("Reset " + book.title(selected) + "?", "Reset local settings, links and moves on this entry? It keeps its parent. You can undo this reset.", func():
		book.checkpoint()
		var keep := {}
		if category=="Weapon types": keep["training"] = book.training_for(selected)
		if category=="Characters" and not book.rows[selected].parent: keep["weapon"] = book.values(selected).weapon
		if category == "Armour":
			for key in ["slot", "armour_type", "material"]:
				if book.rows[selected].fields.has(key): keep[key] = book.rows[selected].fields[key]
		book.rows[selected].fields = keep
		book.rows[selected].erase("entries")
		book.rows[selected].erase("stat_entries")
		Book.Local.prune(book, book.rows[selected])
		if category == "Characters": book.rows[selected].erase("scores")
		if category == "Proficiency": book.rows[selected].levels = Book.Rewards.START.duplicate(true)
		elif category in ["Weapons", "Weapon types"]: book.rows[selected].erase("levels")
		elif category == "Skill pools":
			book.rows[selected].erase("weights")
			_clean_pool_weights()
		if category == "Skills" and selected in Book.Defaults.SKILLS and book.rows.has(selected + "_motion"):
			book.rows[selected].fields.animation = selected + "_motion"
		book.rows[selected].moves = {}
		book.rows[selected].erase("action_settings")
		book.rows[selected].erase("tuning")
		redraw_all())


func field_name(k: String) -> String:
	return Layout.field_name(k,category)


func _weapon_overview(row: Dictionary) -> void:
	var type_page := category == "Weapon types"
	var data := book.values(selected)
	label(body, Rect2(16, 0, 745, 30), "  ›  ".join(book.lineage(selected).map(book.title)), 14, MINT)
	y = 36
	info("A type is a reusable blueprint. Create Sword for a family, or Scimitar if several curved swords share settings. Use Weapons for an individual Iron Scimitar." if type_page else "This is an individual weapon. Edit a value here to customise this item, or edit the type to change its shared defaults.", DIM, 50)
	if row.note: info(row.note, INK, 54)
	var grip := Layout.Weapon.summary(data, Layout.Weapon.GRIPS)
	var method := Layout.Weapon.summary(data, Layout.Weapon.METHODS)
	var groups := ["Identity","Physical properties","Damage","Impact","Defence","Requirements"]
	if Layout.Weapon.active(book,selected,"Ammunition"): groups.append("Ammunition")
	label(body, Rect2(16, y, 745, 35), grip + "     /     " + method, 16, GOLD)
	y += 42
	for pair in [["Weight", str(data.mass) + " kg"], ["Reach", str(data.reach) + " cm"], ["Base damage", str(data.base_damage)+"  ·  "+data.get("primary_damage","Slashing")], ["Skills", str(book.slots(selected).size())]]:
		label(body, Rect2(18, y, 241, 30), pair[0], 14, DIM)
		label(body, Rect2(270, y, 450, 30), pair[1], 15, INK)
		y += 33
	y += 10
	info("Property groups    /    " + "   ·   ".join(groups), DIM, 54)
	tint(btn(16, 252, "Open weapon editor  ›", build_weapon.emit.bind(category, selected)), true)
	if row.parent: btn(279, 293, "Open parent   ·   " + book.title(row.parent), jump.bind(row.parent))
	y += 56


func _edit_profile() -> void:
	var editor := preload("res://tools/game_lab/proficiency_editor.gd").new()
	editor.name = "RulesEditor"
	editor.persist = persist
	put(get_parent(), editor, Rect2(0, 0, 1280, 720))
	editor.saved.connect(redraw_all)
	editor.start(book, selected)


func _profile_page() -> void:
	var rule := Book.Rewards.resolve(book, selected)
	var edit := button(body, Rect2(16, 5, 194, 39), "Edit profile", _edit_profile)
	edit.name = "EditProfile"
	tint(edit, true)
	var pool := button(body, Rect2(222, 5, 292, 39), "Pool   ·   " + book.title(rule.pool), jump.bind(rule.pool))
	pool.clip_text = true
	pool.disabled = not rule.pool
	button(body, Rect2(526, 5, 250, 39), "Browse skill pools  ›", library_nav.category.bind("Skill pools"))
	y = 57
	info("A profile sets the rewards for each score. Edit it once to update every weapon that follows it. A weapon can supply its own pool or use local levels.", DIM, 54)
	var box := backdrop(body, Rect2(16, y, 761, 182), Color("182838"))
	var example := preload("res://tools/game_lab/proficiency_example.gd").new()
	example.name = "Example"
	put(box, example, Rect2(16, 10, 727, 164))
	example.setup(book, rule)
	y += 198
	for pair in [[18, "Level"], [245, "Min. score"], [350, "Random"], [451, "Guaranteed skills"], [637, "Extra pools"]]:
		label(body, Rect2(pair[0], y, 153, 27), pair[1], 13, GOLD)
	y += 30
	for level in rule.levels:
		for pair in [[18, 220, level.name], [245, 90, str(int(level.score))], [350, 91, str(int(level.count))],
				[451, 177, ", ".join(level.always.map(book.title))], [637, 142, ", ".join(level.pools.map(book.title))]]:
			var cell := label(body, Rect2(pair[0], y, pair[1], 28), pair[2] if pair[2] else "—", 14)
			cell.tooltip_text = cell.text
		y += 29


func _armour_overview(row: Dictionary) -> void:
	var data := book.values(selected)
	var piece := category == "Armour"
	if piece:
		label(body, Rect2(18, y, 132, 38), data.slot if data.slot else "Choose slot", 16, GOLD)
		for pair in [[155, data.armour_type, "Type"], [468, data.material, "Material"]]:
			var link := btn(pair[0], 300, pair[2] + "   ·   " + book.title(pair[1]), jump.bind(pair[1]))
			link.disabled = not pair[1]
			link.clip_text = true
		y += 52
	elif category == "Materials":
		info("Materials share resistances, traits and tags across pieces. Weight is set on each finished piece.", DIM, 54)
	else:
		info("Construction sets how well a piece protects against each kind of hit. The example uses 100 base points.", DIM, 54)
	if category != "Materials":
		if piece: info("Weight    %s kg          Base protection    %s          Durability    %s" % [data.weight, data.base_protection, data.durability], INK, 39)
		for i in Layout.Armour.FACTORS.size():
			var key: String = Layout.Armour.FACTORS[i]
			var box := backdrop(body, Rect2(16 + 256 * i, y, 246, 85), Color("192b3b"))
			label(box, Rect2(14, 8, 217, 25), Layout.Armour.caption(key), 14, DIM)
			label(box, Rect2(14, 36, 217, 38), "%s pts    ·    %d%%" % [String.num(Layout.Armour.protection(data, key), 2), data[key]], 17, MINT)
		y += 95
		info("Mobility restriction    %d          Movement noise    %d" % [data.restriction, data.noise], DIM, 38)
	if category != "Armour types":
		var resists := []
		for key in Layout.Armour.RESISTS:
			if data[key]: resists.append("%s   %d%%" % [Layout.Armour.caption(key), data[key]])
		info("    /    ".join(resists) if resists else "No additional resistances", DIM, 45)
	for group in Layout.Armour.LINKS:
		var links: Array = data[Layout.Armour.LINKS[group]]
		if links: info(group + "    ·    " + ", ".join(links.map(book.title)), INK, 44)
	if row.note: info(row.note, DIM, 53)
	if row.parent:
		btn(16, 410, "Parent   ·   " + book.title(row.parent), jump.bind(row.parent))
		y += 45


func properties(row: Dictionary) -> void:
	if category=="Groups":
		ManualGroups.page(self)
		return
	if book.properties(category).has("tags"):
		btn(16, 750, ("− " if show_tags else "+ ") + "Tag sources and inheritance" + (" · Material" if category in ["Weapons","Weapon types"] else ""), func():
			show_tags = not show_tags
			details()).name = "TagSources"
		y += 41
		if show_tags:
			tag_editor.assignments(self)
			return
	if category in Layout.Armour.KINDS:
		_armour_overview(row)
		return
	if category == "Proficiency":
		_profile_page()
		return
	if category in ["Weapons", "Weapon types"]:
		_weapon_overview(row)
		return
	if category == "Animations":
		motion_page()
		var motion := book.values(selected)
		if motion.clip in S.CLIPS.slice(0, 4):
			for k in S.PHASES:
				var spec: S.Property = book.properties(category)[k]
				var stock := Book.Defaults.style_times(motion.clip, Motions.style(motion))
				var base = book.values(row.parent).get(k, stock[S.PHASES.find(k)])
				field(k, spec, motion[k], base, motion[k] != base or (row.parent != "" and book.customised(selected, k)))
		return
	if category == "Skills": motion_assignment(selected)
	if category not in ["Combat rules","Tags","Weapon types","Weapon proficiencies","Movesets"]:
		label(body, Rect2(18, y, 164, 34), "Inherit from", 14, MINT)
		var parents := [] if category=="Weapons" else [""]
		for k in book.rows:
			if book.compatible(category, k) and selected not in book.lineage(k): parents.append(k)
		options(body, Rect2(188, y, 332, 34), parents.map(book.title), parents.find(row.parent), func(i):
			book.checkpoint()
			row.parent = parents[i]
			if category == "Skill pools": _clean_pool_weights()
			if book.validate() != "":
				book.travel(true)
				book.future.clear()
				redraw_all()
				refresh_status("Check the formula and local changes before choosing this parent. The previous parent is still in use.")
				return
			redraw_all())
		if row.parent: btn(532, 246, "Edit base   ›   " + book.title(row.parent), jump.bind(row.parent))
		y += 43
	var note := LineEdit.new()
	note.placeholder_text = "Add a design note…"
	note.text = row.note
	note.max_length = 240
	note.text_submitted.connect(func(_text): note.release_focus())
	note.focus_exited.connect(func():
		if is_instance_valid(note) and row.note != note.text:
			book.checkpoint()
			row.note = note.text
			refresh_status())
	put(body, note, Rect2(16, y, 762, 34))
	y += 40
	if category == Book.Groups.KIND:
		var data := book.values(selected)
		var matches := Book.Groups.affected(book,selected)
		btn(16,370,"Edit rules and preview",stacking.open.bind(self,selected)).name = "EditStackGroup"
		btn(397,370,"References",jump.bind(selected,"References"))
		y += 42
		info(book.title(data.stat) + "   ·   " + data.direction + "   ·   " + data.method,MINT)
		info(Layout.stacking_hint(data.method))
		info("Affected effects and conflicts   ·   " + str(matches.size()),MINT)
		for entry in matches:
			btn(16,752,book.title(entry.id) + "    /    " + entry.reason,jump.bind(entry.id))
			y += 38
		return
	if category == "Effects": _effect_group()
	if category == "Selections":
		var data := book.values(selected)
		var matches := Book.Selections.evaluate(book, data, book.ids(data.targeting.kind))
		btn(16, 362, "Edit and preview", selections.open.bind(self, selected))
		btn(396, 370, "Used by %d definitions" % book.references(selected).size(), jump.bind(selected,"References"))
		y += 42
		info(matches.problem if matches.problem else "%s · %d selected · %s" % [data.targeting.kind, matches.ids.size(), "Limit " + str(data.limit) if data.limit else "Unlimited"], MINT)
		for entry in matches.ids: info(book.title(entry) + "   ·   " + matches.details[entry].reason, INK, 48)
		return
	if category == "Conditions":
		var tree := Book.Conditions.expression(book,selected)
		btn(16, 362, "Edit condition…", conditions.start.bind(self)).name = "EditCondition"
		btn(396, 370, "Used by %d definitions" % book.references(selected).size(), jump.bind(selected,"References"))
		y += 42
		info(Book.Conditions.summary(book,tree),MINT,70)
		for warning in Book.Conditions.warnings(book,tree): info(warning,GOLD)
		return
	if category == "Tags":
		tag_editor.library(self)
		return
	var hint: String = {
		"Skills": "This skill is shared. To change one weapon, open that weapon’s Moveset and type the new value there.",
		"Characters": "A character has one score per proficiency. Open Proficiency to edit them all. Generate fighter uses the equipped weapon’s rules.",
		"Skill pools": "Higher weight makes a skill more likely to be drawn. Zero skips it. Reset follows the parent pool or the skill’s AI weight.",
		"Animations": "The six phases drive the four axe swings. Bash, kick, parry and dodge use their dedicated controllers.",
		"Modifiers": "Set base lets bonuses change the value. Override replaces the calculated result. Open the editor to scale a bonus with another stat.",
		"Effects": "Use Inspect to preview this effect. Playtest supports health, stamina, stagger, movement, speed and damage. Other changes are saved for later.",
		"Stats": "To use another stat, choose it under Derived From. Each point adds the multiplier to the base before bonuses and limits.",
		"Combat rules": "Axe combat controls how long a parry staggers an opponent, how early a button press counts and how long a hit pauses the action.",
		"Behaviour": "These settings guide the knight in Sparring. A personality can vary those preferences.",
		"Personalities": "A personality can vary how a character behaves. Check References before editing one used by several characters.",
		"Strategies": "Describe how a character should fight. Check References to see which entries use this strategy.",
		"Perception": "Describe how characters should notice their surroundings. Check References to see who uses these settings.",
		"Resource pools": "Choose the stat that sets the maximum, how quickly the resource recovers and how long recovery waits.",
		"Progression": "Set the experience needed to level up and how it grows. The maximum level limits how far characters can progress.",
		"Triggers": "Choose the event that starts a check. On each effect, set who it affects and which conditions must pass.",
		"Traits": "Use a trait to share skills, modifiers or effects. Check References before changing a trait used by several entries.",
		"Perks": "Choose what the perk grants. Edit a linked skill or effect only if the change should apply to its other uses too.",
		"Stat sets": "Choose the stats characters start with. Edit one character to change that character’s values.",
		"Consumables": "Link an effect with the On use trigger. Equip the consumable on a character and press U in Playtest to try it.",
		"Accessories": "Choose what this accessory gives its wearer. Use a condition to limit when a bonus applies.",
		"Classes": "Choose skills and traits characters share through this class. Check References to see who uses it.",
		"Subclasses": "Choose the skills and traits this subclass adds. Check References before changing shared settings.",
		"Races": "Set the traits and skills characters share through this race. Open an individual character to customise its own settings."
	}.get(category, "Open References to see where this entry is used. Hover over a setting to see what it changes.")
	info(hint)
	if category == "Modifiers":
		modifiers.listing(self)
		return
	var fields := book.values(selected)
	var definitions := book.properties(category)
	for keys in Layout.groups(category, definitions).values():
		for k in keys:
			if k in ["modifiers", "assignment", "stack_group", "stack_priority", "targeting", "selection", "tags", "logic", "timing", "scale_stat", "scale_owner", "read_value", "formula", "arguments"] or (category == "Skills" and k == "animation"): continue
			if category in ["Modifiers", "Effects"]:
				if k in ["polarity", "force_base"] and fields.operation != "Set base": continue
				if k == "stage" and fields.operation not in ["Add", "Subtract"]: continue
			var spec: S.Property = definitions[k]
			var inherited = book.values(row.parent).get(k, spec.default_value)
			field(k, spec, fields[k], inherited, book.customised(selected, k))
			if category == "Characters" and k == "weapon":
				var direct := book.training_for(fields.weapon)
				if direct: _score_row(direct, true)


func _assign_group(mode: String, key: String) -> void:
	book.checkpoint()
	book.edit_field(selected,"assignment",mode)
	book.edit_field(selected,"stack_group",key)
	redraw_all()


func _effect_group() -> void:
	var fx := book.values(selected)
	var membership := Book.Groups.find_group(book,selected,fx)
	info("Stacking group   ·   " + fx.assignment + ("   ·   Modified" if fx.assignment != "Automatic" else ""),MINT)
	var ids := book.ids(Book.Groups.KIND).filter(func(k): return Book.Groups.compatible(book.values(k),fx))
	var choices := ["Automatic","Excluded"]
	for k in ids: choices.append("Manual   /   " + book.title(k))
	var current := choices.find(fx.assignment) if fx.assignment != "Manual" else (2+ids.find(fx.stack_group) if fx.stack_group in ids else -1)
	options(body,Rect2(16,y,378,34),choices,current,func(i):
		_assign_group(choices[i] if i < 2 else "Manual","" if i < 2 else ids[i-2]))
	btn(402,124,"Automatic",_assign_group.bind("Automatic",""))
	var suggested := Book.Groups.signature(fx)
	var caption: String = "Movement Slows" if Book.Groups.is_slow(suggested) else book.title(fx.stat) + " " + suggested.direction
	btn(536,232,"Create separate group" if membership.id else "+ Create group",stacking.open.bind(self,"",caption,selected)).disabled = not Book.Groups.compatible(suggested,fx)
	y += 40
	if membership.id:
		btn(16,752,"View stacking rules and compare   /   " + book.title(membership.id),stacking.open.bind(self,membership.id))
		y += 39
		info(membership.reason + ". Keep this group to share its rules. Create another to set a separate combined limit.")
	elif membership.error: info(membership.error,GOLD)
	elif not Book.Groups.compatible(suggested,fx):
		info("Use a timed stat change with Add, Subtract or Percent and a repeat interval of 0.")
	else: info(membership.reason + ". Create a group to decide which changes count and how they combine.")
	if ids or fx.stack_priority:
		var spec: S.Property = book.properties("Effects").stack_priority
		field("stack_priority",spec,fx.stack_priority,book.inherited(selected,"stack_priority"),book.customised(selected,"stack_priority"))


func _character_scores() -> void:
	var item: String = book.values(selected).weapon
	var direct := book.training_for(item)
	label(body, Rect2(17, 0, 751, 35), "Equipped    /    " + book.title(item), 17, MINT)
	y = 41
	info("Weapons that use the same proficiency share one score. The weapon type decides which proficiency you train.", DIM, 53)
	for pair in [[19, "Proficiency"], [265, "Score   /   100"], [398, "Reward level"]]:
		label(body, Rect2(pair[0], y, 212, 30), pair[1], 13, GOLD)
	y += 36
	if direct: _score_row(direct)
	for type_id in book.ids("Weapon proficiencies"):
		if type_id != direct: _score_row(type_id)
	info("The equipped row shows the weapon’s own reward level. Other proficiencies show their scores without weapon rewards. Generate fighter rolls extra skills once.", DIM, 58)


func _score_row(type_id: String, compact := false) -> void:
	var row: Dictionary = book.rows[selected]
	var item: String = book.values(selected).weapon
	var equipped := type_id == book.training_for(item)
	var rule := Book.Rewards.resolve(book, item if equipped else type_id)
	var base := book.proficiency(row.parent, type_id)
	var caption := book.title(type_id)
	var box := backdrop(body, Rect2(12, y, 771, 49), ACTIVE if equipped else Color("162636"))
	box.tooltip_text = "Training with " + caption + " applies to every weapon using this proficiency. Reset follows the parent character or zero."
	var title := label(body, Rect2(22, y, 229, 49), ("Score   ·   " if compact else "") + caption, 14, MINT if equipped else INK)
	title.tooltip_text = box.tooltip_text
	var spin := SpinBox.new()
	spin.name = "Score_" + type_id
	spin.value = book.proficiency(selected, type_id)
	spin.get_line_edit().select_all_on_focus = true
	put(body, spin, Rect2(263, y + 6, 116, 37))
	var badge := label(body, Rect2(399, y, 207, 49), "", 14, INK)
	var update := func():
		badge.text = Book.Rewards.level_at(rule.levels, int(spin.value)).get("name", "No rules")
		badge.tooltip_text = book.title(rule.source) if rule.source else "Assign a profile or local rules to enable rewards."
	update.call()
	var reset := btn(623, 143, "Reset   " + str(base), func():
		book.checkpoint()
		row.scores.erase(type_id)
		if not row.scores: row.erase("scores")
		redraw_all(), y + 8)
	reset.name = "ResetScore_" + type_id
	reset.disabled = type_id not in row.get("scores", {})
	spin.value_changed.connect(func(value):
		book.checkpoint()
		if int(value) == base:
			if row.has("scores"):
				row.scores.erase(type_id)
				if not row.scores: row.erase("scores")
		else: row.get_or_add("scores", {})[type_id] = int(value)
		reset.disabled = int(value) == base
		update.call()
		refresh_status())
	y += 54


func _clean_pool_weights() -> void:
	for pool in book.ids("Skill pools"):
		var row: Dictionary = book.rows[pool]
		if not row.has("weights"): continue
		var active: Array = book.values(pool).skills
		for skill in row.weights.keys():
			if skill not in active: row.weights.erase(skill)
		if not row.weights: row.erase("weights")


func _pool_weight(skill: String) -> void:
	var row: Dictionary = book.rows[selected]
	var weight := SpinBox.new()
	weight.value = Book.Rewards.weight(book, selected, skill)
	weight.get_line_edit().select_all_on_focus = true
	weight.name = "Weight_" + skill
	weight.tooltip_text = "Only affects draws from this pool and its children."
	put(body, weight, Rect2(367, y, 102, 33))
	var base := Book.Rewards.weight(book, row.parent, skill)
	var reset := btn(477, 128, "Reset   " + str(int(base)), func():
		book.checkpoint()
		row.weights.erase(skill)
		_clean_pool_weights()
		redraw_all())
	reset.name = "Reset_" + skill
	reset.disabled = skill not in row.get("weights", {})
	weight.value_changed.connect(func(value):
		book.checkpoint()
		row.get_or_add("weights", {})[skill] = int(value)
		reset.disabled = false
		refresh_status())


func field(k: String, spec: S.Property, value: Variant, base: Variant, local: bool, slot: String = "") -> void:
	var help_text: String = Layout.HINTS.get(k, "Restore base removes this change and follows the parent or default again.")
	if category == "Resource pools" and k == "maximum":
		help_text = "Which stat sets how much of this resource the character can hold?"
	var source := book.origin(book.rows[selected].parent, k)
	if slot:
		var entry: Dictionary = book.slots(selected, true, slot)[slot]
		var owner: String = entry.fields.animation if k in S.PHASES else entry.skill
		source = entry.from.get(k, book.origin(owner, k))
	var source_name := book.title(source) if source else "Default"
	help_text += "\nBase from " + source_name
	if category in POOL:
		var affected := book.affected_weapons(selected, slot, k)
		help_text += "\nOther weapons following this field: " + (", ".join(affected.map(book.title)) if affected else "None")
	var rule: Array = book.rows[selected].get("action_settings",{}).get(slot, {}).get("patch", {}).get(k, ["Override", value])
	var op: String = rule[0]
	if spec.numeric and op != "Override":
		help_text += "\nSaved rule: %s %s. Typing a new value replaces this rule with a fixed value here." % rule
	var row := backdrop(body, Rect2(12, y, 771, 46), Color("162636"))
	row.tooltip_text = field_name(k) + "\n\n" + help_text + "\n\nBase   ·   " + str(base).left(46)
	row.set_meta("field", k)
	var flagged := 0
	if not slot:
		for item in Book.Work.list(book, selected):
			if item.flag.field == k and not item.flag.token: flagged += 1
		var b := btn(147, 36, str(flagged) if flagged else "+", func():
			if flagged: work_board.open(self, selected)
			else: work_board.edit(selected, k), y + 6)
		b.tooltip_text = "Reminders and missing requirements for " + field_name(k)
		tint(b, flagged > 0)
	var caption := label(body, Rect2(22, y, 165 if slot else 124, 44), field_name(k), 14)
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.tooltip_text = field_name(k) + "\n" + help_text
	if spec.multiple:
		var kind: String = spec.target_kind
		var links: Array = value
		label(body, Rect2(194, y, 280, 44), "%d linked   ·   %s" % [links.size(), kind], 13, DIM)
		btn(480, 113, "+ Link", func():
			pick("Link " + kind, book.ids(kind).filter(func(candidate): return not candidate in links and candidate != selected), func(id):
				if slot and (not local or op == "Add"):
					write(k, (rule[1] if local else []) + [id], slot, "Add")
				else: write(k, links + [id], slot)), y + 6)
		reset_field(k, slot, local, base, y + 6)
		y += 49
		for link in links:
			if category == "Skill pools":
				btn(17, 337, "›  " + book.title(link), jump.bind(link)).clip_text = true
				_pool_weight(link)
			else: btn(188, 332, "›  " + book.title(link), jump.bind(link))
			btn(626 if category == "Skill pools" else 527, 117, "Remove", func():
				if slot and op == "Add" and link in rule[1] and not link in base:
					var added: Array = rule[1].duplicate()
					added.erase(link)
					write(k, added, slot, "Add" if added else "")
				else:
					var next := links.duplicate()
					next.erase(link)
					write(k, next, slot))
			y += 39
		return
	var offset := 188
	if spec.numeric:
		var spin := SpinBox.new()
		spin.min_value = spec.minimum
		spin.max_value = spec.maximum
		spin.step = spec.step
		spin.suffix = spec.unit
		spin.value = value
		spin.tooltip_text = help_text
		spin.get_line_edit().tooltip_text = help_text
		spin.get_line_edit().select_all_on_focus = true
		spin.get_line_edit().add_theme_color_override("font_color", MINT)
		put(body, spin, Rect2(offset, y + 5, 151, 36))
		var badge := label(row, Rect2(342, 0, 248, 45), "", 12)
		badge.name = "Value"
		badge.mouse_filter = MOUSE_FILTER_IGNORE
		var reset := reset_field(k, slot, local, base, y + 6)
		present(badge, base, spec.unit, source_name, local, op)
		spin.value_changed.connect(func(n):
			write(k, n, slot, "Override", false)
			var changed: bool = book.customised(selected, k) if not slot else book.rows[selected].get("action_settings",{}).get(slot, {}).get("patch", {}).has(k)
			present(badge, base, spec.unit, source_name, changed, "Override")
			reset.disabled = not changed
			reset.text = "Restore base" if changed else "Using base"
			if slot and move_badge and move_badge.text == "Inherited":
				move_badge.text = "Changed"
				move_badge.add_theme_color_override("font_color", BLUE)
			if op != "Override":
				row.tooltip_text = row.tooltip_text.split("\nSaved rule")[0]
				spin.tooltip_text = row.tooltip_text
				spin.get_line_edit().tooltip_text = row.tooltip_text
				caption.tooltip_text = row.tooltip_text)
		y += 50
		return
	elif value is bool:
		var check := CheckBox.new()
		check.button_pressed = value
		check.text = "Enabled"
		check.toggled.connect(func(on): write(k, on, slot))
		put(body, check, Rect2(offset, y + 5, 184, 35))
	elif spec.choices:
		options(body, Rect2(offset, y + 6, 290, 33), spec.choices, spec.choices.find(value), func(i): write(k, spec.choices[i], slot))
	elif not spec.target_kind:
		var box := LineEdit.new()
		box.text = value
		box.max_length = 80
		box.text_submitted.connect(func(_s): box.release_focus())
		box.focus_exited.connect(func():
			if box.text != value: write(k, box.text, slot, "Override", false))
		put(body, box, Rect2(offset, y + 6, 290, 33))
	else:
		var ids := book.ids(spec.target_kind)
		if not spec.requires_link: ids.push_front("")
		if k in ["derived_from", "strategy", "perception"]: ids.erase(selected)
		if value and value not in ids: ids.append(value)
		var select := options(body, Rect2(offset, y + 6, 299, 33), ids.map(book.title), ids.find(value), func(i): write(k, ids[i], slot))
		select.tooltip_text = help_text
		if spec.target_kind == "Conditions" and not slot:
			btn(498, 100, "Edit…" if value else "+ Local", conditions.start.bind(self,k), y + 6)
		elif value: btn(498, 86, "Open ›", jump.bind(value), y + 6)
	reset_field(k, slot, local, base, y + 6)
	y += 50


func present(badge: Label, base: float, unit: String, source: String, local: bool, op: String) -> void:
	var state := "Inherited" if source != "Default" else "Default"
	if local: state = "Local" if op == "Override" else "Saved rule"
	badge.text = "%s   ·   Base %s %s\n%s" % [state, String.num(base, 3).trim_suffix(".0"), unit, source]
	badge.add_theme_color_override("font_color", BLUE if local else DIM)


func reset_field(k: String, slot: String, local: bool, base: Variant, at: int) -> Button:
	var reset := btn(623, 143, "Restore base" if local else "Using base", func():
		book.checkpoint()
		if slot: book.patch(selected, slot, k, "", 0)
		elif category == "Animations" and not book.rows[selected].parent: book.rows[selected].fields[k] = base
		else: book.reset_field(selected, k)
		if category == "Skill pools": _clean_pool_weights()
		redraw_all(), at)
	reset.disabled = not local
	reset.tooltip_text = "Remove this change and follow the current base (" + str(base) + ")."
	return reset


func write(key: String, value: Variant, slot: String = "", op: String = "Override", rebuild := true) -> void:
	var check_match := category == "Effects" and key in ["amount","duration","interval"] and not rebuild
	var previous := book.values(selected).duplicate() if check_match else {}
	book.checkpoint()
	if slot:
		if op == "Override" and book.slots(selected, true, slot)[slot].fields[key] == value: op = ""
		book.patch(selected, slot, key, op, value)
	else: book.edit_field(selected, key, value)
	if check_match:
		var fx := book.values(selected)
		var signature := Book.Groups.signature(fx)
		if signature != Book.Groups.signature(previous) or Book.Groups.compatible(signature,previous) != Book.Groups.compatible(signature,fx):
			redraw_all.call_deferred()
	if category == "Skill pools": _clean_pool_weights()
	if category == "Characters" and key == "weapon": weapon = value
	if key == "derived_from" and book.validate() != "":
		book.travel(true)
		book.future.clear()
		redraw_all()
		refresh_status("Choose a different source. Formulas must not depend on themselves.")
		return
	if rebuild: redraw_all()
	else: refresh_status()



func moveset(row: Dictionary) -> void:
	var all := book.slots(selected, true)
	if not move in all: move = all.keys().front() if all else ""
	var line := PackedStringArray()
	for id in book.lineage(selected): line.append(book.title(id))
	label(body, Rect2(18, 0, 578, 31), "   ›   ".join(line), 13, DIM)
	tint(btn(619, 156, "+ Add attack", func():
		pick("Add an attack", book.ids("Skills").filter(func(k):
			return S.Gear.default_slot(k) not in all and not all.values().any(func(entry): return entry.skill == k)), replace_slot.bind(true))), true)
	y = 44
	var idx := 0
	for k in all:
		var entry: Dictionary = all[k]
		var x := 15 + int(idx % 3) * 256
		var b := btn(x, 247, "  " + book.title(entry.skill), func():
			move = k
			explicit_action = true
			scroll.scroll_vertical = 0
			details(), y)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size.y = 41
		b.size.y = 41
		tint(b, k == move)
		var badge: String = "Base" if category == "Movesets" else "Inherited"
		var ink := DIM
		if row.moves.has(k):
			badge = "Changed"
			ink = BLUE
			if row.moves[k].has("skill"):
				badge = "Local"
				ink = MINT
		if entry.removed:
			badge = "Removed"
			ink = GOLD
		b.text = ""
		var name_label := label(body, Rect2(x + 10, y, 152, 41), book.title(entry.skill), 14, MINT if k == move else INK)
		name_label.mouse_filter = MOUSE_FILTER_IGNORE
		var marker := label(body, Rect2(x + 166, y, 73, 41), badge, 11, ink)
		marker.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		marker.mouse_filter = MOUSE_FILTER_IGNORE
		if k == move: move_badge = marker
		b.tooltip_text = book.title(entry.skill) + "   ·   " + badge + "   ·   " + book.title(entry.source)
		idx += 1
		if idx % 3 == 0: y += 47
	if idx % 3: y += 47
	if not move:
		info("Add a skill or select a shared moveset under Properties.")
		return
	var current: Dictionary = all[move]
	var skill: String = current.skill
	var local: Dictionary = row.moves.get(move, {})
	var base: Dictionary = book.slots(selected, true, move).get(move, {})
	var f: Dictionary = current.fields
	y += 6
	btn(15, 131, "Edit skill  ›", jump.bind(skill))
	var parent: String = row.parent if row.parent else book.values(selected).get("moveset", "")
	btn(152, 118, "Edit base  ›", jump.bind(parent, "Moveset")).disabled = not parent
	btn(276, 105, "Replace", func(): pick("Replace " + book.title(skill), compatible_skills(f.clip), replace_slot.bind(false)))
	btn(387, 114, "Detach", func():
		book.detach(selected, move)
		redraw_all()
		refresh_status("Detached skill. Motion is still linked. Local phase times stay fixed.")).disabled = current.removed
	btn(507, 119, "Remove", func():
		book.checkpoint()
		if local.has("skill"):
			row.moves.erase(move)
			if book.slots(selected).has(move): row.moves[move] = {"removed": true}
		else: row.moves[move] = {"removed": true}
		redraw_all()).disabled = current.removed
	btn(632, 143, "Restore slot", func():
		book.checkpoint()
		row.moves.erase(move)
		redraw_all()).disabled = local.is_empty()
	y += 46
	if current.removed:
		info("Removed from this moveset. Restore the slot to follow its parent again.", GOLD)
		return
	label(body, Rect2(17, y, 330, 38), book.title(skill), 19, MINT)
	label(body, Rect2(344, y, 255, 38), Motions.group(f.clip), 14, DIM)
	if category in ["Weapons", "Weapon types"]:
		tint(btn(610, 165, "Open in Actions  ›", visit.emit.bind(8)), true)
	y += 40
	motion_assignment(skill, move)
	var users := book.affected_weapons(selected, move)
	var hint := "Type a value to change this weapon. Restore base follows its source again."
	if category != "Weapons" or users:
		hint = "Shared with %d other weapons. Local values stay fixed. Hover over a field to see who follows it." % users.size()
	info(hint + " Edit skill opens the shared definition.", GOLD if users else DIM, 39)
	var specs := book.properties("Skills").merged(book.properties("Animations"))
	var order := ["damage_scale", "cost", "effects", "stagger_scale", "push_scale", "pause_scale", "miss_fee", "cancel_fee"]
	if f.clip in S.CLIPS.slice(0, 4): order.append_array(S.PHASES)
	for k in order:
		field(k, specs[k], f[k], base.fields[k], row.get("action_settings",{}).get(move,{}).get("patch", {}).has(k), move)


func compatible_skills(clip: String) -> Array:
	return book.ids("Skills").filter(func(id):
		var candidate: String = book.values(book.values(id).animation).clip
		return Motions.compatible(clip, candidate))


func replace_slot(id: String, add: bool) -> void:
	book.checkpoint()
	if add: move = S.Gear.default_slot(id)
	book.rows[selected].moves[move] = {"skill": id}
	redraw_all()


func references() -> void:
	if category not in ["Groups","Modifiers"]: ManualGroups.memberships(self)
	var row: Dictionary = book.rows[selected]
	var toggle := btn(17, 754, "Technical information   " + ("⌄" if technical_open else "›"), func():
		technical_open = not technical_open
		details())
	toggle.name = "TechnicalInfo"
	y += 39
	if technical_open:
		info("Internal name    " + selected, DIM, 28)
		label(body, Rect2(18, y, 580, 33), "Definition ID    " + row.uuid, 15, MINT)
		btn(628, 143, "Copy ID", DisplayServer.clipboard_set.bind(row.uuid))
		y += 39
		info("Created    %s      Last saved    %s" % [row.get("created", "Pre-existing"), row.get("modified", "Unchanged")], DIM, 32)
	var refs := book.references(selected)
	info("References and descendants    ·    %d      Open a row to inspect its local changes." % refs.size(), MINT)
	if category in POOL + ["Skills"]:
		var direct := 0
		var fixed := 0
		var replaced := 0
		for id in book.ids("Weapons"):
			var slots := book.slots(id, true)
			if not slots.has(move): continue
			var entry: Dictionary = slots[move]
			var chain := book.lineage(id) + book.lineage(book.values(id).moveset)
			if not selected in chain and not selected in book.lineage(entry.skill): continue
			if entry.removed or (entry.skill != move and selected != entry.skill): replaced += 1
			elif entry.from.has("damage_scale") and entry.from.damage_scale != selected: fixed += 1
			else: direct += 1
		info("Slot " + move + "   ·   %d follow base damage   ·   %d with local rules   ·   %d replaced or removed" % [direct, fixed, replaced], GOLD)
	for id in refs:
		btn(17, 544, book.title(id) + "   ›", jump.bind(id))
		label(body, Rect2(573, y, 200, 34), book.rows[id].kind, 13, DIM)
		y += 40
	if category == "Formulas":
		for entry in Book.Formulas.indirect(book,selected):
			btn(17, 740, book.title(entry.id) + "   via   " + book.title(entry.via), jump.bind(entry.id))
			y += 40
	info("Uses", MINT)
	for id in book.links(selected):
		btn(17, 544, book.title(id) + "   ›", jump.bind(id))
		label(body, Rect2(573, y, 200, 34), book.rows[id].kind, 13, DIM)
		y += 40


func inspect() -> void:
	var issue := book.validate()
	if issue:
		info(issue, GOLD)
		return
	var stats := Stats.new(book)
	var who := selected if characters else actor
	var unit := book.values(who)
	var item: String = selected if category == "Weapons" else (unit.weapon if characters else weapon)
	var extra := book.values(selected) if category in ["Skills", "Traits", "Consumables"] else {}
	if category != "Effects": stat_editor.inspector.sample_effect(self, stats)
	stats.compute(who, item, {"health": sample_health}, extra)
	if category == "Effects":
		var def := book.values(selected)
		var event: String = book.values(def.trigger).event
		info("%s   ·   %s   ·   %s%% chance" % [event, def.target, def.chance], MINT)
		var n := floori(def.duration / def.interval) if def.duration and def.interval else 1
		info("%s %s %s   ·   %d applications per successful trigger" % [def.operation, def.amount, book.title(def.stat), n])
		var initial: float = stats.stats.get(def.stat, 0.0)
		var final := initial
		for i in n: final = Book.change(final, def.operation, def.amount)
		info("Example before limits   ·   %s → %s. Stacking   ·   %s" % [initial, final, def.stacking], GOLD)
		info("Try health, stamina, poise, movement, speed and damage in Playtest. Other stat changes can be modelled here.", DIM)
		return
	label(body, Rect2(18, y, 455, 36), book.title(who) + "    /    " + book.title(item), 15, MINT)
	options(body, Rect2(496, y, 274, 35), ["At full health", "At half health", "At 20% health"], [100, 50, 20].find(sample_health), func(i):
		sample_health = [100, 50, 20][i]
		details())
	y += 42
	for value in stats.gear_details.values():
		stat_editor.inspector.draw(self, value, stats.graph, book.title(item) + "   /   ")
	var stats_to_show: Array = book.values(selected if category == "Stat sets" else unit.stat_set).get("stats", []).duplicate()
	for k in stats.sources:
		if stats.details[k].lines and not k in stats_to_show: stats_to_show.append(k)
	for k in stats_to_show:
		if not stats.stats.has(k): continue
		label(body, Rect2(18, y, 175, 40), book.title(k), 14)
		label(body, Rect2(199, y, 104, 40), stats.details[k].display + " " + book.values(k).unit, 15, MINT)
		var notes := label(body, Rect2(310, y, 450, 40), stats.sources[k], 13, DIM)
		notes.tooltip_text = stats.sources[k]
		y += 40
		stat_editor.inspector.draw(self, stats.details[k], stats.graph)
	info("Granted skills and effects", GOLD, 33)
	for id in stats.grants + stats.active_links:
		btn(17, 472, book.title(id) + "   ›", jump.bind(id))
		y += 39
	info("Available weapon actions", GOLD, 33)
	for entry in book.slots(item).values():
		btn(17, 472, book.title(entry.skill) + "   ›", jump.bind(entry.skill))
		y += 39
