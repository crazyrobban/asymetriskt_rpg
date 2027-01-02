extends "res://tests/game_lab.gd"


func control(d, name_text: String):
	return d.body.find_child(name_text, true, false)


func run() -> void:
	var lab = Lab.instantiate()
	var path := "res://.godot/animations-%s" % OS.get_process_id()
	setup_library(lab, path)
	lab.project_path = path + ".tres"
	lab.tuning_path = path + ".cfg"
	root.add_child(lab)
	current_scene = lab
	await process_frame
	var d = lab.desk
	var book = lab.book
	var rig = lab.beta.preview
	var stock = book.snapshot()
	var edited = book.snapshot()
	edited.rows.heavy_motion.title = "My diagonal"
	edited.rows.heavy_motion.fields.windup = 432
	check(book.restore_data(edited) and book.variants("Heavy").size() == 3, "Restore every heavy variation")
	check(book.title("heavy_motion") == "My diagonal" and book.slots("iron_axe").heavy.fields.windup == 432, "Preserve custom motion settings")
	book.install(stock)
	d.jump("heavy_motion")
	select_option(d.motion_filter, d.motion_groups.find("Heavy attacks"))
	check(d.keys.size() == 8 and "light_motion" not in d.keys, "Filter by heavy attacks")
	d.search.text = "explosive"
	d.search.text_changed.emit("explosive")
	check(d.keys.size() == 1, "Combine category and free text")
	d.jump("heavy_motion")
	select_option(d.motion_filter, d.motion_groups.find("Heavy attacks"))
	await capture("game-lab-library")
	control(d, "AnimationGuide").pressed.emit()
	check(d.guide.visible and d.guide.request.text.contains("heavy_motion") and d.guide.request.text.contains("player/human.glb"), "Contextual creation guide")
	await capture("game-lab-guide")
	d.guide.hide()
	var seen := 0
	for id in book.ids("Animations"):
		var fields = book.values(id)
		d.jump(id)
		lab.go(8)
		check(lab.page == 0 and rig.selected == lab.bridge.IDS[book.S.CLIPS.find(fields.clip)], "Preview " + id)
		if fields.clip in d.Motions.KEYS:
			check(rig.tuning.values[d.Motions.KEYS[fields.clip]] == d.Motions.style(fields), "Correct style for " + id)
		if rig.profile >= 0:
			check(rig.phase_defaults() == rig.tuning.profiles[rig.profile], "Stock timing for " + id)
		seen += 1
		lab.go(2)
		await process_frame
	check(seen == 16, "Registered stock motions")
	d.jump("iron_axe", "Moveset")
	d.move = "heavy"
	d.details()
	var base = book.slots("iron_axe").heavy.fields
	var heavy = book.variants("Heavy")
	select_option(control(d, "MotionVariation"), heavy.find("greataxe_heavy_1"))
	var chosen = book.slots("iron_axe").heavy.fields
	check(chosen.animation == "greataxe_heavy_1" and book.slots("steel_axe").heavy.fields.animation == "heavy_motion", "Only the selected weapon changes")
	for field in ["damage_scale", "cost", "effects", "modifiers", "follow_ups"]:
		check(chosen[field] == base[field], "Preserve " + field)
	await capture("game-lab-variation")
	lab.go(8)
	check(rig.tuning.values.heavy_style == 1, "Selected style reaches Actions")
	lab.browser.motion_link.pressed.emit()
	check(d.selected == "greataxe_heavy_1" and d.visible, "Actions jumps to the exact library record")
	d.back()
	check(d.selected == "iron_axe" and d.move == "heavy", "Back returns to the same skill")
	lab.go(8)
	lab.go(3)
	check(lab.beta.playtest.rig.tuning.values.heavy_style == 1, "Selected style reaches Playtest")
	lab.go(2)
	d.save_profile()
	d.load_profile()
	d.accept.call()
	d.confirm.hide()
	check(book.slots("iron_axe").heavy.fields.animation == "greataxe_heavy_1", "Assignment survives reload")
	check("iron_axe" in book.references("greataxe_heavy_1"), "Linked motion protected")
	d.move = "heavy"
	d.details()
	var family = control(d, "MotionFamily")
	select_option(family, 2)
	check(not control(d, "MotionVariation") and book.slots("iron_axe").heavy.fields.clip == "Overhead", "No redundant picker for a single motion")
	lab.go(8)
	check(rig.selected == rig.Action.OVERHEAD and rig.edit_title == "Heavy attack", "New clip keeps the skill identity")
	lab.go(2)
	control(d, "RestoreMotion").pressed.emit()
	check(book.slots("iron_axe").heavy.fields.animation == "heavy_motion", "Restore original family")
	d.jump("heavy")
	check(not book.assign_motion("heavy", "", "dodge_motion"), "No defence motion on a shared attack")
	select_option(control(d, "MotionVariation"), heavy.find("greataxe_heavy_0"))
	check(book.slots("iron_axe").heavy.fields.animation == "greataxe_heavy_0", "Restored slot follows shared choices")
	check(book.slots("executioner").heavy.fields.damage_scale == 180, "Keep local damage")
	check(not book.assign_motion("iron_axe", "heavy", "dodge_motion"), "Reject incompatible controller")
	book.assign_motion("iron_axe", "heavy", "greataxe_heavy_1")
	d.jump("iron_axe", "Moveset")
	d.move = "heavy"
	d.replace_slot("overhead", false)
	check(not control(d, "MotionVariation") and book.slots("iron_axe").heavy.fields.animation == "overhead_motion", "Replacement clears the previous variation")
	check(not book.validate().is_empty(),"Reject the same Overhead skill in two active slots")
	book.rows.iron_axe.moves.erase("heavy")
	d.browse("Animations")
	d.intent = "New"
	d.input.text = "My custom diagonal"
	d.named()
	var id = d.selected
	check(book.values(id).clip == "Unassigned" and not book.assign_motion("steel_axe", "heavy", id), "New slot cannot play before registration")
	lab.go(8)
	check(lab.page == 2, "Unassigned preview blocked")
	select_option(control(d, "RegisterFamily"), 1)
	select_option(control(d, "RegisterStyle"), 2)
	control(d, "RegisterMotion").pressed.emit()
	check(book.variants("Heavy").has(id) and book.assign_motion("steel_axe", "heavy", id), "Register and assign a variation")
	book.rows[id].title = "Renamed"
	check(book.slots("steel_axe").heavy.fields.animation == id and book.validate().is_empty(), "Stable ID after rename")
	print("Animation library checks complete, %d failures" % failures)
	quit(int(failures > 0))
