extends SceneTree
const Lab := preload("res://tools/game_lab/game_lab.tscn")


var failures := 0


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func _initialize() -> void:
	run.call_deferred()


func setup_library(lab, path: String, with_armour := false) -> void:
	lab.local_path = path + ".json"
	lab.library_path = path + "-" + lab.book.Ids.fresh()
	var fixture = preload("res://tests/game_lab_fixtures.gd").library()
	if with_armour: preload("res://tests/game_lab_fixtures.gd").add_armour(fixture)
	check(fixture.save_file(lab.library_path), "Create isolated project files " + fixture.error)


func run() -> void:
	var lab = Lab.instantiate()
	var path := "res://.godot/library-%s" % OS.get_process_id()
	setup_library(lab, path)
	lab.project_path = path + "-published.tres"
	lab.tuning_path = path + ".cfg"
	root.add_child(lab)
	current_scene = lab
	await physics_frame
	await process_frame
	await capture("game-lab-weapons")
	await editor_checks(lab)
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
	check(book.values(d.actor).skills.size() == 3, "Master draws three skills")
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
	check(not d.publication.visible, "Unsaved edits cannot be published silently")
	d.save_profile()
	d.publish_button.pressed.emit()
	var panel = d.publication
	check(panel.visible and panel.selected == book.rows.iron_axe.uuid, "Open publication on the selected item")
	check(panel.required != "" and not panel.action.disabled, "Preview required dependencies before publishing")
	panel.action.pressed.emit()
	check(not panel.dialog.preview.suggested.is_empty() and panel.dialog.get_ok_button().disabled, "Require approval for revised selection")
	panel.dialog._include()
	check(not panel.dialog.preview.unconfirmed.is_empty(), "Combined publication needs confirmation")
	panel.dialog.hide()
	panel.follow.pressed.emit()
	check(panel.return_to == book.rows.iron_axe.uuid and not panel.action.disabled, "Review an independent prerequisite")
	panel.values.pressed.emit()
	panel.dialog._all(true)
	panel.dialog.confirmed.emit()
	panel.action.pressed.emit()
	panel.dialog.confirmed.emit()
	check(panel.selected == book.rows.iron_axe.uuid, "Return to the original item")
	select_option(panel.filter, panel.FILTERS.find("NPC settings"))
	check(panel.items.item_count == 1 and panel.selected == book.Ids.original("npc/raider"), "Find the edited Raider")
	panel.action.pressed.emit()
	panel.dialog.review_values([panel.selected], true)
	panel.dialog._all(true)
	panel.dialog.confirmed.emit()
	panel.dialog.confirmed.emit()
	check(panel.badge.text == "Published", "Publish just the selected NPC")
	panel.hide()
	book.npcs.raider.max_health = 420
	d.save_profile()
	d.publish()
	select_option(panel.filter, panel.FILTERS.find("NPC settings"))
	check(panel.badge.text == "Modified" and panel.changes.item_count == 3, "Show old and new Raider health")
	await capture("game-lab-publish")
	panel.restore.pressed.emit()
	panel.confirm.hide()
	check(book.npcs.raider.max_health == 420, "Cancel keeps the working copy")
	panel.restore.pressed.emit()
	panel.confirm.confirmed.emit()
	panel.confirm.hide()
	check(not panel.visible and book.npcs.raider.max_health == 245, "Restore a published entry")
	var copy = panel.service.release.library
	check(copy.npcs.raider.max_health == 245 and not copy.rows.has("iron_axe"), "Publish sandbox copy")
	check(not copy.data().has("speed"), "Arena settings stay private")
	for group in d.Navigation.GROUPS.values():
		for kind in group:
			d.browse(kind)
			check(d.category == kind, "Open " + kind)
			if book.ids(kind).is_empty():
				check(d.selected == "" and d.keys.is_empty() and not d.create_button.disabled, "Create from empty " + kind)
			else:
				check(d.selected in book.ids(kind), "Select a record in " + kind)
			d.section = "References"
			d.details()
			await process_frame
	d.browse("Armour")
	d.create_button.pressed.emit()
	var armour_form = lab.armour_builder
	check(armour_form.visible and armour_form.next_button.disabled, "Open creation without preset armour")
	select_option(armour_form.fields.slot, 1)
	armour_form.name_field.text = "Test helm"
	armour_form.name_field.text_changed.emit("Test helm")
	for key in ["armour_type", "material"]:
		armour_form.stage.find_child("Create_" + key, true, false).pressed.emit()
		armour_form.name_field.text = "First " + key.capitalize()
		armour_form.name_field.text_changed.emit(armour_form.name_field.text)
		armour_form.next_button.pressed.emit()
		check(armour_form.form[key] in book.rows, "Create first " + key + " from the piece")
	armour_form.next_button.pressed.emit()
	armour_form.next_button.pressed.emit()
	check(book.rows.has("test_helm") and book.values("test_helm").material == "first_material", "Save armour from an empty category")
	d.browse("Weapons")
	d.create_button.pressed.emit()
	lab.builder.picker.buttons.great_axe.pressed.emit()
	lab.builder.name_field.text = "Festival axe"
	lab.builder.name_field.text_changed.emit("Festival axe")
	lab.builder.next_button.pressed.emit()
	check(d.weapon == "festival_axe", "Create weapon")
	d.replace_slot("flaming_strike", true)
	check(book.slots("festival_axe").has("flaming_strike") and not book.slots("iron_axe").has("flaming_strike"), "Unique move")
	d.section = "Properties"
	d.details()
	await process_frame
	print("Game Lab checks complete, %d failures" % failures)
	quit(int(failures > 0))


func select_option(field: OptionButton, index: int) -> void:
	field.select(index)
	field.item_selected.emit(index)


func editor_checks(lab) -> void:
	var book = lab.book
	var d = lab.desk
	var browser = lab.browser
	var beta = lab.beta
	var rig = beta.preview
	var original = book.snapshot()
	check(lab.page == 2 and d.visible, "Game Data opens first")
	check(lab.tabs.keys() == [2, 4, 0, 1, 3], "Tab order")
	lab.tabs[0].pressed.emit()
	check(browser.choosing and not beta.visible and browser.open_weapon.disabled and browser.open_type.disabled, "Actions requires a choice")
	select_option(browser.type_field, browser.types.find("great_axe"))
	check(not browser.weapons.has("executioner") and browser.open_weapon.disabled, "Only the exact type is shown")
	select_option(browser.weapon_field, browser.weapons.find("iron_axe"))
	check(browser.open_type.disabled and not browser.open_weapon.disabled, "Selecting a weapon locks shared editing")
	await capture("game-lab-picker")
	browser.open_weapon.pressed.emit()
	check(browser.target == "iron_axe" and browser.buttons.size() == 8, "Iron axe moveset")
	browser._fold("Heavy attacks")
	check(not browser.buttons.has("heavy"), "Close a group")
	browser.search.text = "heavy attack"
	browser.search.text_changed.emit(browser.search.text)
	check(browser.buttons.has("heavy") and not browser.buttons.has("light"), "Search inside a closed group")
	browser.buttons.heavy.pressed.emit()
	check("buffer_ms" not in beta.inspector.Settings.keys(rig, "Recovery"), "Input buffer stays in global rules")
	rig.tuning.values.parry_heavy_pct = 57
	rig.tuning.profiles[1][0] = 211
	rig.cuts[rig.Action.HEAVY] = Vector2(30, 65)
	rig.tuning.windows[1] = Vector2(0.35, 0.65)
	beta._edit()
	browser.change_target.emit()
	check(beta.prompt.visible and not browser.choosing, "Unsaved edits guard scope changes")
	beta.prompt.hide()
	beta.prompt.confirmed.emit()
	check(browser.choosing and book.slots("iron_axe").heavy.fields.preparation == 211, "Save before switching")
	select_option(browser.type_field, browser.types.find("great_axe"))
	browser.open_type.pressed.emit()
	check(browser.target == "great_axe" and browser.slot == "heavy" and rig.tuning.values.parry_heavy_pct == 40, "Local cancellation does not leak")
	rig.tuning.profiles[1][0] = 260
	rig.tuning.values.parry_heavy_pct = 65
	beta._edit()
	check(beta._save_changes(), "Save shared edits")
	check(book.slots("steel_axe").heavy.fields.preparation == 260 and book.slots("iron_axe").heavy.fields.preparation == 211, "Local timing survives a shared edit")
	var affected = book.affected_weapons("great_axe", "heavy", "preparation")
	check("steel_axe" in affected and "iron_axe" not in affected, "Only inheriting weapons listed")
	var original_heavy: int = book.slots("executioner").heavy.fields.preparation
	lab._pick("executioner", "heavy")
	check(browser.buttons.has("execution") and not browser.buttons.has("bash"), "Added and removed actions")
	check(rig.tuning.values.parry_heavy_pct == 40, "Independent type keeps its own cancellation")
	browser.buttons.execution.pressed.emit()
	check(lab.bridge.by_id[rig.Action.HEAVY] == "execution" and rig.edit_title == "Execution", "Two actions with one clip")
	rig.tuning.profiles[1][0] = 333
	beta._edit()
	beta._cancel_changes()
	check(rig.tuning.profiles[1][0] != 333 and not beta.unsaved, "Cancel restores the selected skill")
	rig.tuning.profiles[1][0] = 333
	beta._edit()
	lab._save_draft()
	check(d.baseline == book.data(), "Action header saves the open draft")
	browser.buttons.heavy.pressed.emit()
	check(book.slots("executioner").execution.fields.preparation == 333 and rig.tuning.profiles[1][0] == original_heavy, "Shared clips have separate edits")
	lab._pick("frost", "frost_nova")
	check(browser.buttons.has("frost_nova") and browser.buttons.has("heavy"), "Unique attack alongside standard heavy")
	lab.go(2)
	book.patch("iron_axe", "heavy", "damage_scale", "Multiply", 1.25)
	d.save_profile()
	d.load_profile()
	d.accept.call()
	d.confirm.hide()
	check(browser.target.is_empty(), "A different draft requires a fresh selection")
	d.jump("iron_axe", "Moveset")
	d.move = "heavy"
	d.details()
	var spin = d.body.find_children("*", "SpinBox", false, false)[0]
	check(spin.value == 125 and book.rows.iron_axe.action_settings.heavy.patch.damage_scale[0] == "Multiply", "Show result and keep saved rule")
	check(d.body.find_children("*", "OptionButton", false, false).is_empty(), "No arithmetic selector for weapon damage")
	spin.value = 140
	check(book.rows.iron_axe.action_settings.heavy.patch.damage_scale == ["Override", 140.0] and book.slots("steel_axe").heavy.fields.damage_scale == 100, "Typed values stay local")
	for button in d.body.get_children():
		if button is Button and button.text == "Restore base":
			button.pressed.emit()
			break
	check(book.slots("iron_axe").heavy.fields.damage_scale == 100, "Restore follows base")
	for button in d.body.get_children():
		if button is Button and button.text.begins_with("Open in Actions"):
			button.pressed.emit()
			break
	check(browser.target == "iron_axe" and browser.slot == "heavy" and rig.tuning.values.parry_heavy_pct == 57, "Direct action link and draft reload")
	check(rig.cuts.get(rig.Action.HEAVY) == Vector2(30, 65) and rig.tuning.windows.get(1) == Vector2(0.35, 0.65), "Hit and combo windows survive a reload")
	lab.go(2)
	d.jump("heavy_motion")
	lab.go(0)
	rig.tuning.values.parry_heavy_pct = 48
	beta._edit()
	beta._save_changes()
	check(book.slots("axe_set").heavy.tuning.parry_heavy_pct == 48 and book.slots("iron_axe").heavy.tuning.parry_heavy_pct == 57, "Shared motion respects local cancellation")
	lab.go(2)
	d.jump("iron_axe","Modifiers")
	d.modifiers.start(d)
	check(d.modifiers.choosing and not d.modifiers.options_list.is_empty(),"Choose properties with no modifier library")
	d.modifiers.close()
	book.install(original)
	book.past.clear()
	book.future.clear()
	d.jump("executioner", "Moveset")
	d.save_profile()
	await process_frame


func capture(name: String) -> void:
	if "--screenshot" in OS.get_cmdline_user_args():
		for i in 4:
			await physics_frame
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/" + name + ".png")
