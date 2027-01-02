extends "res://tools/game_lab/desk.gd"
## Shared motion records and per-slot assignments use the same catalog.
const Motions := S.Motions
const Guide := preload("res://tools/game_lab/animation_guide.gd")
var guide := Guide.new()


func _ready() -> void:
	super._ready()
	add_child(guide)


func info(words: String, colour := DIM, height := 44) -> void:
	var item := label(body, Rect2(18, y, 754, height), words, 13, colour)
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item.tooltip_text = words
	y += height + 5


func btn(x: int, w: int, words: String, callback: Callable, at: int = -1) -> Button:
	var b := button(body, Rect2(x, y if at < 0 else at, w, 33), words, callback)
	b.clip_text = true
	b.tooltip_text = words
	return b


func motion_assignment(skill: String, slot := "") -> void:
	var local: bool = book.rows[selected].fields.has("animation")
	var id: String = book.values(skill).animation
	var owner := book.origin(skill, "animation")
	if slot:
		var entry: Dictionary = book.slots(selected)[slot]
		id = entry.fields.animation
		owner = entry.from.get("animation", owner)
		local = entry.from.get("animation") == selected
	var clip: String = book.values(id).clip
	var families := []
	for candidate in Motions.FAMILIES:
		if not book.accepts_motion(skill, candidate): continue
		if slot and not Motions.compatible(clip, candidate): continue
		if book.variants(candidate): families.append(candidate)
	var variants := book.variants(clip)
	var card := backdrop(body, Rect2(12, y, 771, 88), Color("172b39"))
	label(card, Rect2(12, 3, 244, 27), "Animation", 13, DIM)
	var family := options(card, Rect2(11, 33, 224, 36), families.map(func(c): return Motions.FAMILIES[c]), families.find(clip), func(i):
		if families[i] != clip: _assign(slot, book.variants(families[i]).front()))
	family.name = "MotionFamily"
	family.disabled = families.size() < 2
	family.tooltip_text = "Great axes  /  " + Motions.group(clip) + "\nChanging the motion keeps damage, cost and effects."
	if variants.size() > 1:
		label(card, Rect2(248, 3, 252, 27), "Animation variation", 13, DIM)
		var variation := options(card, Rect2(246, 33, 252, 36), variants.map(book.title), variants.find(id), func(i):
			if variants[i] != id: _assign(slot, variants[i]))
		variation.name = "MotionVariation"
		variation.tooltip_text = "This action always uses this animation. Open the library to see its settings."
	else:
		label(card, Rect2(248, 3, 245, 27), "One available motion", 13, DIM)
		label(card, Rect2(248, 33, 245, 36), book.title(id), 14, MINT)
	var source := "Local to " + book.title(selected) if local else "Inherited from " + book.title(owner)
	if not slot and not owner: source = "Choose a shared motion"
	elif not slot and local: source = "Shared skill default"
	var status := label(card, Rect2(511, 3, 248, 27), source, 12, GOLD if local else MINT)
	status.tooltip_text = source + "\n" + id
	button(card, Rect2(510, 33, 113, 36), "Library  ›", jump.bind(id))
	var restore := button(card, Rect2(630, 33, 129, 36), "Restore base", _assign.bind(slot, ""))
	restore.name = "RestoreMotion"
	restore.disabled = not local or (not slot and not book.rows[skill].parent and id == skill + "_motion")
	if restore.disabled: restore.text = "Using base"
	restore.tooltip_text = "Restore the inherited animation. Keep all other skill settings."
	y += 93


func _assign(slot: String, id: String) -> void:
	if not book.assign_motion(selected, slot, id):
		refresh_status("Choose a compatible motion for this action.")
		return
	redraw_all()
	refresh_status("Check the hit window, grip and next attack in Actions and Combos.")


func _motion_users(id: String) -> String:
	var skills := []
	var weapons := []
	for skill in book.ids("Skills"):
		if book.values(skill).animation == id: skills.append(book.title(skill))
	for weapon_id in book.ids("Weapons"):
		for entry in book.slots(weapon_id).values():
			if entry.fields.animation == id:
				weapons.append(book.title(weapon_id))
				break
	return "Skills    " + (", ".join(skills) if skills else "None") + "\nWeapons    " + (", ".join(weapons) if weapons else "None")


func _register(clip: String, index: int) -> void:
	book.checkpoint()
	var row: Dictionary = book.rows[selected]
	row.fields.clip = clip
	row.fields.style = index
	var times := Book.Defaults.style_times(clip, index)
	for i in times.size(): row.fields[S.PHASES[i]] = times[i]
	motion_filter.select(0)
	redraw_all()
	if save_edits([selected]): refresh_status("Animation registered. Select it on a skill or in a weapon’s moveset.")


func motion_page() -> void:
	var fields := book.values(selected)
	var clip: String = fields.clip
	var ready := clip != "Unassigned"
	var category_name := Motions.group(clip)
	label(body, Rect2(18, y, 755, 28), "HUMANOID    /    GREAT AXES    /    " + category_name.to_upper(), 12, MINT)
	y += 35
	var card := backdrop(body, Rect2(12, y, 771, 141), Color("172b39"))
	var family: String = Motions.FAMILIES.get(clip, "No animation assigned")
	label(card, Rect2(15, 8, 491, 34), family, 21)
	label(card, Rect2(15, 45, 490, 24), "Internal name    " + selected, 13, DIM).tooltip_text = selected
	if ready:
		var style: String = Motions.STYLES[clip][Motions.style(fields)]
		label(card, Rect2(15, 78, 492, 25), "Great axe controller    /    " + style, 14)
		var total := 0
		if clip in S.CLIPS.slice(0, 4):
			for phase in S.PHASES: total += int(fields[phase])
		var duration := str(total) + " ms before playback adjustments" if total else "Timing comes from the action controller"
		label(card, Rect2(15, 104, 495, 24), duration, 13, DIM)
		tint(button(card, Rect2(526, 18, 227, 39), "Preview in Actions  ›", visit.emit.bind(8)), true)
	else:
		label(card, Rect2(15, 78, 485, 36), "Register an existing motion below to enable preview.", 14, GOLD)
	var help := button(card, Rect2(526, 68, 227, 39), "Create animation  ›", _open_guide.bind(selected))
	help.name = "AnimationGuide"
	help.tooltip_text = "Open the Blender and Godot guide and copy a request for this animation."
	y += 154
	if not ready:
		info("Choose a motion to reuse. Registering a variation here gives it its own name and timing settings.", DIM)
		var styles := options(body, Rect2(278, y, 280, 36), [], -1, func(_i): pass)
		var families := Motions.FAMILIES.keys()
		var family_select := options(body, Rect2(15, y, 250, 36), Motions.FAMILIES.values(), 0, func(i):
			styles.clear()
			for name_text in Motions.STYLES[families[i]]: styles.add_item(name_text)
			styles.select(0))
		family_select.name = "RegisterFamily"
		styles.name = "RegisterStyle"
		family_select.item_selected.emit(0)
		var submit := btn(571, 201, "Register variation", func(): _register(families[family_select.selected], styles.selected))
		submit.name = "RegisterMotion"
		tint(submit, true)
		y += 56
		return
	var variants := book.variants(clip)
	if variants.size() > 1:
		label(body, Rect2(18, y, 215, 36), "Animation variation", 14)
		var picker := options(body, Rect2(236, y, 350, 36), variants.map(book.title), variants.find(selected), func(i): choose(variants[i]))
		picker.name = "BrowseVariations"
		label(body, Rect2(604, y, 160, 36), "%d available" % variants.size(), 13, DIM)
		y += 49
	label(body, Rect2(18, y, 740, 30), "USED BY    /    Local timing overrides still take priority.", 13, GOLD)
	y += 31
	var users := _motion_users(selected)
	info(users, INK, 68)
	info("To change just one axe, choose a variation in Weapons → Moveset. Use Duplicate to create a separate timing profile.", DIM, 43)
	if clip in S.CLIPS.slice(0, 4):
		label(body, Rect2(18, y, 740, 32), "Animation phases", 16, MINT)
		y += 35


func _open_guide(id: String) -> void:
	guide.open(book, id, weapon, move)
