extends SceneTree
const Lab := preload("res://tools/game_lab/game_lab.tscn")


var failures := 0


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var lab = Lab.instantiate()
	var path := "res://.godot/library-%s" % OS.get_process_id()
	lab.local_path = path + ".json"
	lab.project_path = path + ".tres"
	lab.tuning_path = path + ".cfg"
	root.add_child(lab)
	current_scene = lab
	await physics_frame
	await process_frame
	await capture("game-lab-weapons")
	var d = lab.desk
	var book = lab.book
	var beta = lab.beta
	var a = lab.bridge.A
	var spin = d.body.find_children("*", "SpinBox", false, false)[0]
	spin.value = 190
	check(book.slots("executioner").heavy.fields.damage_scale == 190, "Weapon value edited")
	d.undo.pressed.emit()
	check(book.slots("executioner").heavy.fields.damage_scale == 180, "Undo")
	d.redo.pressed.emit()
	check(book.slots("executioner").heavy.fields.damage_scale == 190, "Redo")
	d.history(true)
	for button in d.body.get_children():
		if button is Button and button.text == "Edit base  ›":
			button.pressed.emit()
			break
	check(d.selected == "heavy_axe", "Navigate to base")
	d.write("preparation", 250, "heavy")
	d.back()
	check(d.selected == "executioner" and book.slots(d.weapon).heavy.fields.preparation == 250, "Back to variant")
	d.view(1)
	d.view(2)
	check(d.guidance.visible and not d.side.visible and not d.column.visible, "Field guide")
	await capture("game-lab-focus")
	d.view(0)
	d.save_profile()
	d.write("cost", 50, "heavy")
	d.load_profile()
	d.accept.call()
	d.confirm.hide()
	check(book.slots(d.weapon).heavy.fields.cost == 30, "Reload draft")
	lab.tabs[4].pressed.emit()
	await capture("game-lab-characters")
	d.choose("erik")
	d.generate()
	check(book.values(d.actor).skills.size() == 2, "Master draws two skills")
	d.choose("gruk")
	d.section = "Inspect"
	d.details()
	await capture("game-lab-inspect")
	d.choose("hero")
	lab.go(2)
	d.jump("executioner", "Moveset")
	d.move = "heavy"
	d.details()
	lab.go(0)
	await physics_frame
	await process_frame
	check(beta.preview.selected == a.HEAVY and beta.preview.tuning.profiles[1][0] == 250, "Preview timing")
	check(not beta.library[a.BASH].visible and not "bash" in beta.preview.cancel_targets(), "Removed action excluded")
	check(beta.preview.impact(a.HEAVY).damage == 216, "Draft damage")
	await capture("game-lab-actions")
	beta.preview.tuning.profiles[1][0] = 275
	lab.go(1)
	await physics_frame
	check(book.slots("executioner").heavy.fields.preparation == 275 and book.slots("heavy_axe").heavy.fields.preparation == 250, "Capture local edit")
	check(beta.combos.rig.starts.size() == 3, "Heavy chain")
	lab.go(3)
	var arena = beta.playtest
	var rig = arena.rig
	check(rig.tuning.profiles[1][0] == 275 and rig.impact(a.HEAVY).damage == 216, "Draft in arena")
	rig.request(a.BASH)
	check(rig.action == a.IDLE, "Removed move rejected")
	rig.trial.stamina = 30
	rig.trial.parries += 1
	lab.bridge.tick(rig)
	check(rig.trial.stamina == 40, "Equipped ring triggered")
	rig.opts.dummy_endless = false
	rig.trial.restart(100)
	lab.bridge.reset(rig)
	book.rows.dot_bleed.fields.chance = 100
	lab.bridge.event(rig, "On hit", a.HEAVY)
	for i in 60: lab.bridge.tick(rig)
	check(rig.trial.hp[1] == 497, "Bleeding reached target")
	rig.trial.hp[0] = 70
	arena.key_press(KEY_U)
	check(rig.trial.hp[0] == 85, "Consumable heals")
	lab.bridge.consumable = "haste_potion"
	arena.key_press(KEY_U)
	check(is_equal_approx(rig.trial.attack_rate(0), 1.25), "Timed haste")
	for i in 240: lab.bridge.tick(rig)
	check(is_equal_approx(rig.trial.attack_rate(0), 1), "Expired haste")
	rig.opts.speed = 50
	lab.go(4)
	lab.go(6)
	beta.preview.npc_edits.raider = {"max_health": 245}
	lab.go(2)
	check(book.npcs.raider.max_health == 245, "NPC edits return")
	d.jump("flaming_strike")
	lab.go(0)
	check(beta.preview.impact(a.HEAVY).damage == 144, "Audition unassigned skill")
	beta.preview.tuning.profiles[1][0] = 325
	lab.go(2)
	check(book.values("heavy_motion").preparation == 325 and book.slots("executioner").heavy.fields.preparation == 275, "Shared timing and independent override")
	d.jump("iron_axe", "Moveset")
	lab.go(7)
	check(arena.page == 3 and rig.duelling, "Sparring")
	arena.select(1)
	check(rig.study != null, "NPC testing")
	arena.select(2)
	check(rig.encounter != null, "Encounter")
	arena.select(0)
	lab.go(2)
	d.publish()
	d.accept.call()
	d.confirm.hide()
	var copy = lab.bridge.Book.new()
	check(copy.read_file(lab.project_path) and copy.npcs.raider.max_health == 245, "Publish sandbox copy")
	check(not copy.data().has("speed"), "Arena settings stay private")
	for group in book.S.GROUPS.values():
		for kind in group:
			if kind == "Characters": continue
			d.browse(kind)
			check(d.category == kind and d.selected != "", "Open " + kind)
			d.section = "References"
			d.details()
			await process_frame
	d.browse("Weapons")
	d.intent = "New"
	d.input.text = "Festival axe"
	d.named()
	check(d.weapon == "festival_axe", "Create weapon")
	d.replace_slot("flaming_strike", true)
	check(book.slots("festival_axe").has("flaming_strike") and not book.slots("iron_axe").has("flaming_strike"), "Unique move")
	d.section = "Properties"
	d.details()
	await process_frame
	print("Game Lab checks complete, %d failures" % failures)
	quit(int(failures > 0))


func capture(name: String) -> void:
	if "--screenshot" in OS.get_cmdline_user_args():
		for i in 4:
			await physics_frame
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/" + name + ".png")
