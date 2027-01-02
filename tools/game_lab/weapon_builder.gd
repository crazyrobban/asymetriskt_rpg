extends "res://tools/game_lab/weapon_skills.gd"
## Resource assignments use the same IDs and slot overrides as the Moveset editor.
const GUIDES := {
	"Traits": "Traits can come from the weapon type or this weapon. Disable an inherited trait here to remove it from this weapon only.",
	"Skills": "Start with a shared moveset, add individual skills, or do both. Each skill brings its default motion, damage, cost and effects.",
	"Animations": "Pick an existing motion for each skill. Restore removes only the local motion choice. Check hit timing and follow-ups in Actions after saving.",
	"AI behaviour": "Choose a fighting profile to influence how the sparring partner uses this weapon. The character can supply a more specific profile.",
	"Effects": "Inspect effects granted by traits and skills. New permanent effects belong to a trait.",
	"Tags": "Tags describe this weapon to other systems. A modifier can use a tag to apply only to matching equipment."
}


func _resources(title: String) -> void:
	if title == "Proficiency":
		_proficiency()
		return
	var note := "You can leave resources unassigned and link them later. Save them in Game Data before testing."
	if title in ["Skills", "Animations"]:
		note = "The current preview uses the humanoid great axe rig. Naming a type Sword does not create sword animations."
	var parent: String = work.rows[id].parent
	var context := "Parent    " + (work.title(parent) if parent else "None") + "\n\nLocal changes stay on this record and its descendants."
	_help(title, GUIDES[title], context, note)
	if title == "Skills":
		_moveset_source()
		_skills_page()
		if is_type: _skills()
	elif title == "Animations": _animations()
	else:
		for key in property_groups[title]:
			if work.properties(kind)[key].multiple: _links(key)
			else: _link(key)


func _link(key: String) -> void:
	var target: String = work.properties(kind)[key].target_kind
	var ids := [""] + work.ids(target)
	var box := _card(body, Rect2(5, y, 597, 101), Color("182838"))
	label(box, Rect2(15, 7, 275, 34), "Reward profile" if key == "profile" else Gear.caption(key), 15)
	var local: bool = work.rows[id].fields.has(key)
	var source := "Local" if local else _source(key)
	label(box, Rect2(316, 7, 263, 34), source, 13, MINT if local else DIM).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var names := ["Use profile pool" if key == "pool" else "Unassigned"] + ids.slice(1).map(work.title)
	fields[key] = options(box, Rect2(15, 46, 408, 37), names, ids.find(work.values(id)[key]), func(i):
		work.edit_field(id, key, ids[i])
		_refresh())
	var restore := button(box, Rect2(440, 46, 140, 37), "Restore base", _restore.bind(key))
	restore.disabled = not local
	if key == "profile" and work.rows[id].has("levels"):
		fields[key].disabled = true
		restore.disabled = true
	y += 112


func _skills() -> void:
	var all := work.slots(id, true)
	var used := all.values().map(func(entry): return entry.skill)
	var available := work.ids("Skills").filter(func(k): return Book.S.Gear.default_slot(k) not in all and k not in used)
	fields.add_skill = _pick_one(available, "+  Add an existing skill", func(key):
		work.rows[id].moves[Book.S.Gear.default_slot(key)] = {"skill": key}
		_refresh())
	if not all: _intro("No skills yet. Choose a moveset or add individual skills above.")
	for key in all:
		var entry: Dictionary = all[key]
		var box := _card(body, Rect2(6, y, 595, 65), Color("182838"))
		var state := "Local" if entry.source == id else "From " + work.title(entry.source)
		if entry.removed: state = "Removed"
		label(box, Rect2(12, 3, 425, 30), work.title(entry.skill), 15, DIM if entry.removed else INK)
		label(box, Rect2(12, 32, 427, 26), state + "    /    " + work.title(entry.fields.animation), 12, DIM)
		var toggle := button(box, Rect2(458, 15, 123, 35), "Restore" if entry.removed else "Remove", func():
			var moves: Dictionary = work.rows[id].moves
			if entry.removed:
				moves[key].erase("removed")
				if moves[key].is_empty(): moves.erase(key)
			elif moves.get(key, {}).has("skill"): moves.erase(key)
			else: moves.get_or_add(key, {}).removed = true
			_refresh())
		toggle.disabled = entry.removed and entry.source != id
		y += 72


func _animations() -> void:
	var moves := work.slots(id)
	if not moves:
		_intro("Add a skill first. Its default animation will appear here automatically.")
		button(body, Rect2(10, y, 170, 37), "Choose skills  ›", open_group.bind("Skills"))
		y += 55
		return
	for key in moves:
		var entry: Dictionary = moves[key]
		var box := _card(body, Rect2(6, y, 595, 93), Color("182838"))
		label(box, Rect2(12, 3, 363, 34), work.title(entry.skill), 15)
		var local: bool = entry.from.get("animation") == id
		var text := "Local" if local else "Inherited from " + work.title(entry.from.get("animation", entry.skill))
		label(box, Rect2(300, 3, 280, 34), text, 12, MINT if local else DIM).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var variants := []
		var names := []
		for clip in Book.S.CLIPS:
			if not Book.S.Motions.compatible(entry.fields.clip, clip): continue
			for motion in work.variants(clip):
				variants.append(motion)
				names.append(Book.S.Motions.FAMILIES[clip] + "   /   " + work.title(motion))
		var choices := options(box, Rect2(12, 41, 414, 37), names, variants.find(entry.fields.animation), func(i):
			if variants[i] != entry.fields.animation:
				var extras: Array = entry.fields.variations.duplicate()
				extras.erase(variants[i])
				if extras: work.assign_pool(id,key,[variants[i]]+extras)
				else: work.assign_motion(id, key, variants[i])
				_refresh())
		fields[key] = choices
		choices.disabled = variants.size() < 2
		button(box, Rect2(438, 41, 142, 37), "Restore base", func():
			work.assign_motion(id, key, "")
			_refresh()).disabled = not local
		y += 102
		if variants.size()<2: continue
		var extra: Array = entry.fields.variations
		if not _fold("pool_"+key,"Additional animations   ("+str(extra.size())+")"): continue
		_line("The first animation plays in preview. Selection by chance or condition is planned.")
		for motion in variants:
			if motion==entry.fields.animation: continue
			var tick := CheckBox.new()
			tick.text = work.title(motion)
			tick.button_pressed = motion in extra
			tick.toggled.connect(func(on):
				var pool: Array = [entry.fields.animation]+extra
				if on: pool.append(motion)
				else: pool.erase(motion)
				work.assign_pool(id,key,pool)
				_refresh())
			put(body,tick,Rect2(14,y,560,34))
			fields["pool_"+key+"_"+motion] = tick
			y += 36


func _edit_rules(target: String) -> void:
	var editor := preload("res://tools/game_lab/proficiency_editor.gd").new()
	editor.name = "RulesEditor"
	put(self, editor, Rect2(0, 0, 1280, 720))
	editor.saved.connect(func():
		_refresh()
		var changed := _changed_profiles()
		notice.text = "Save also updates shared profiles   ·   " + ", ".join(changed.map(work.title)) if changed else "Save writes this definition to the project library.")
	editor.start(work, target, true)


func _proficiency() -> void:
	_line("Trains " + work.title(work.training_for(id)) + "   ·   Set on "+work.title(work.type_of(id)))
	var rule := Book.Rewards.resolve(work, id)
	var local: bool = work.rows[id].has("levels")
	_link("profile")
	_link("pool")
	var source := work.title(rule.source) if rule.source else "No rules yet"
	if local: source = "Local table"
	label(body, Rect2(11, y, 580, 35), "Levels from   ·   " + source, 15, MINT)
	y += 45
	scope.info(self,205,"Local copy")
	scope.info(self,480,"Restore inherited")
	var customise := button(body, Rect2(10, y, 184, 37), "Edit local rules" if local else "Customise locally", _edit_rules.bind(id))
	customise.name = "LocalRules"
	tint(customise, true)
	var restore := button(body, Rect2(255, y, 217, 37), "Restore inherited rules", func():
		work.rows[id].erase("levels")
		_refresh())
	restore.name = "RestoreRules"
	restore.disabled = not local
	y += 45
	var hint := "Customise locally copies the full table here. To inspect or change the original profile, open Shared definitions."
	if local: hint = "Only this record and its descendants use these levels. Restore inherited rules to follow the profile or parent again."
	_empty(guide)
	label(guide, Rect2(21, 17, 290, 25), "PROFICIENCY   /   FIELD GUIDE", 12, GOLD)
	_words(guide, Rect2(21, 56, 297, 141), hint, 15, INK)
	_words(guide, Rect2(21, 197, 297, 69), "Main pool    ·    " + work.title(rule.pool), 14, MINT)
	if not rule.levels:
		_intro("Choose a shared profile or customise levels here. Create profiles and pools in Game Data.")
		return
	var example := preload("res://tools/game_lab/proficiency_example.gd").new()
	put(guide, example, Rect2(21, 270, 297, 268))
	example.setup(work, rule, id)
	fields.example = example
	for pair in [[11, "Level"], [245, "Min. score"], [351, "Random"], [464, "Guaranteed"]]:
		label(body, Rect2(pair[0], y, 134, 30), pair[1], 13, GOLD)
	y += 32
	for level in rule.levels:
		label(body, Rect2(11, y, 225, 30), level.name, 14)
		for pair in [[245, level.score], [351, level.count], [464, level.always.size()]]:
			label(body, Rect2(pair[0], y, 100, 30), str(int(pair[1])), 14)
		y += 26
