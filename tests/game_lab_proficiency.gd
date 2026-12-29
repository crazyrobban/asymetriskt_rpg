extends "res://tests/game_lab_weapons.gd"
const Rules := preload("res://game_data/proficiency.gd")


func run() -> void:
	var lab = Lab.instantiate()
	var path := "res://.godot/proficiency-%s" % OS.get_process_id()
	lab.local_path = path + ".json"
	lab.project_path = path + ".tres"
	lab.tuning_path = path + ".cfg"
	root.add_child(lab)
	current_scene = lab
	await process_frame
	var d = lab.desk
	var b = lab.builder
	var book = lab.book
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var before = book.snapshot()
	d.browse("Proficiency")
	var sample = d.body.find_child("Example", true, false)
	sample.score.value = 9
	sample.roll()
	check(sample.last.random.is_empty(), "Below first unlock")
	sample.score.value = 10
	sample.roll()
	check(sample.last.random.size() == 1, "Beginner draws one")
	sample.score.value = 90
	await click_control(sample.generate)
	check(sample.last.random.size() == 3 and book.data() == before and not book.past, "Master preview is isolated")
	await capture("game-lab-proficiency")
	var rule := Rules.resolve(book, "executioner")
	var rolled := Rules.draw(book, rule, 100, rng, "executioner")
	check(rolled.always == ["crushing_strike"] and "execution" not in rolled.random, "No duplicate base skill")
	var custom: String = book.create("Skill pools", "Advanced techniques")
	book.rows[custom].fields.skills = ["execution", "hook_and_pull", "horizontal_cleave", "flaming_strike"]
	d.browse("Skill pools")
	d.choose(custom)
	d.body.get_node("Weight_execution").value = 0
	d.body.get_node("Weight_horizontal_cleave").value = 75
	check(Rules.weight(book, custom, "execution") == 0 and Rules.weight(book, "mastery", "execution") > 0, "Isolated chance override")
	var tiny := {"pool": custom, "levels": [{"name": "Test", "score": 0, "count": 4, "always": [], "pools": []}]}
	check(Rules.draw(book, tiny, 10, rng).missing == 1, "Exclude zero weight")
	d.body.get_node("Reset_execution").pressed.emit()
	check(Rules.draw(book, tiny, 10, rng).missing == 0, "Restore AI weight")
	await capture("game-lab-skill-pools")
	d.browse("Proficiency")
	await process_frame
	await click_control(d.body.get_node("EditProfile"))
	var e = lab.get_node("RulesEditor")
	e.controls.score.value = 40
	check(e.apply_button.disabled, "Reject overlapping scores")
	e.controls.score.value = 88
	select_text(e.controls.pools, "Advanced techniques")
	select_text(e.controls.always, "Execution")
	e.preview.roll()
	check(e.preview.last.available == 5 and "execution" not in e.preview.last.random, "Only unique eligible skills")
	await capture("game-lab-edit-profile")
	e.controls.count.value = 8
	e.preview.roll()
	check(e.preview.last.missing == 3, "Show shortfall on tiny pool")
	e.controls.count.value = 2
	await click_control(e.apply_button)
	check("standard_profile" in book.references(custom), "Level protects pool from deletion")
	check(Rules.resolve(book, "steel_axe").levels.back().count == 2, "Shared edit inherited")
	d.jump("iron_axe")
	d.nav.get_node("EditWeapon").pressed.emit()
	b.open_group("Proficiency")
	b.body.get_node("LocalRules").pressed.emit()
	e = b.get_node("RulesEditor")
	e.controls.count.value = 1
	e.apply_button.pressed.emit()
	await process_frame
	check(b.fields.profile.disabled and Rules.resolve(book, "iron_axe").source == "standard_profile", "Local edit is private")
	b.fields.example.roll()
	check(b.fields.example.last.random.size() == 1, "Example uses pending changes")
	await capture("game-lab-weapon-rules")
	b.next_button.pressed.emit()
	check(Rules.resolve(book, "iron_axe").source == "iron_axe" and Rules.resolve(book, "steel_axe").source == "standard_profile", "Local levels isolated")
	d.nav.get_node("EditWeapon").pressed.emit()
	b.open_group("Proficiency")
	b.body.get_node("RestoreRules").pressed.emit()
	b.body.get_node("EditProfile").pressed.emit()
	e = b.get_node("RulesEditor")
	e.get_node("AddLevel").pressed.emit()
	e.controls.title.text = "Grandmaster"
	e.controls.title.text_changed.emit("Grandmaster")
	e.apply_button.pressed.emit()
	await process_frame
	check(Rules.resolve(b.work, "steel_axe").levels.size() == 6, "Nested edit updates working copy")
	b.cancel()
	check(Rules.resolve(book, "steel_axe").levels.size() == 5 and book.rows.iron_axe.has("levels"), "Cancel discards nested profile edits")
	d.nav.get_node("EditWeapon").pressed.emit()
	b.open_group("Proficiency")
	b.body.get_node("RestoreRules").pressed.emit()
	b.body.get_node("EditProfile").pressed.emit()
	e = b.get_node("RulesEditor")
	e.controls.count.value = 3
	e.apply_button.pressed.emit()
	await process_frame
	b.next_button.pressed.emit()
	check(Rules.resolve(book, "iron_axe").source == "standard_profile", "Restore follows profile")
	d.history(true)
	check(book.rows.iron_axe.has("levels") and book.rows.standard_profile.levels.back().count == 2, "Undo weapon and profile together")
	d.history(false)
	d.save_profile()
	var loaded = lab.bridge.Book.new()
	check(loaded.read_file(lab.local_path), "Load saved rules")
	check(loaded.rows.standard_profile.levels.back().always == ["execution"], "Persisted guarantees")
	check(Rules.weight(loaded, custom, "horizontal_cleave") == 75, "Pool weight persists")
	var fighter := Rules.for_fighter(loaded, "erik", rng)
	check(fighter.random.size() == 3 and fighter.always == ["execution"], "Fighter uses the same rules")
	var custom_profile: String = loaded.create("Proficiency", "Archery")
	check(loaded.rows[custom_profile].levels.size() == 5, "New profiles have editable levels")
	loaded.rows.great_axe.levels = loaded.rows.standard_profile.levels.duplicate(true)
	loaded.rows.great_axe.levels.back().count = 1
	check(Rules.resolve(loaded, "iron_axe").source == "great_axe" and Rules.resolve(loaded, "executioner").source == "heavy_profile", "Local type levels stop at a different profile")
	loaded.rows.great_axe.levels[1].score = 0
	check(loaded.validate() != "", "Reject broken level data")
	check(book.ids("Proficiencies").is_empty() and not d.category_buttons.has("Proficiencies"), "No separate fighter ranks in Game Data")
	check(not book.schema("Characters").has("proficiency") and not book.schema("Weapons").has("proficiency"), "Only profile and score controls")
	lab.go(4)
	d.choose("erik")
	await capture("game-lab-character-proficiency")
	d.section = "Proficiency"
	d.details()
	check(d.body.get_node("Score_great_axe").value == 90 and d.body.get_node("Score_heavy_axe").value == 0, "Type inheritance does not share training")
	d.body.get_node("Score_heavy_axe").value = 10
	d.body.get_node("Score_great_axe").value = 95
	await capture("game-lab-type-scores")
	d.write("weapon", "executioner")
	check(Rules.for_fighter(book, "erik", rng).random.size() == 1, "Use only the equipped type")
	d.write("weapon", "iron_axe")
	check(Rules.for_fighter(book, "erik", rng).random.size() == 3, "Switch back to another weapon of the trained type")
	check(book.proficiency("hero", "great_axe") == 0, "Scores are private to the character")
	d.body.get_node("ResetScore_heavy_axe").pressed.emit()
	check(book.proficiency("erik", "heavy_axe") == 0 and book.proficiency("erik", "great_axe") == 95, "Reset one type")
	d.history(true)
	check(book.proficiency("erik", "heavy_axe") == 10, "Undo one type")
	var frost_profile: String = book.create("Proficiency", "Frostbite training")
	book.rows[frost_profile].levels.back().score = 95
	book.rows[frost_profile].levels.back().count = 2
	d.jump("frost")
	d.nav.get_node("EditWeapon").pressed.emit()
	b.open_group("Proficiency")
	select_text(b.fields.profile, "Frostbite training")
	select_text(b.fields.pool, "Advanced techniques")
	b.next_button.pressed.emit()
	check(Rules.resolve(book, "steel_axe").profile == "standard_profile" and Rules.resolve(book, "steel_axe").pool == "mastery", "Unique rewards do not affect siblings")
	book.rows.erik.fields.weapon = "frost"
	var frost_result := Rules.for_fighter(book, "erik", rng)
	check(frost_result.name == "Master" and frost_result.random.size() == 2, "Frostbite uses existing axe training and custom profile")
	for skill in frost_result.random: check(skill in book.values(custom).skills, "Use the unique pool")
	check(book.save_file(path + "-scores.json") and loaded.read_file(path + "-scores.json"), "Save type scores")
	check(loaded.proficiency("erik", "heavy_axe") == 10 and loaded.proficiency("erik", "great_axe") == 95, "Both scores persist")
	var old = before.duplicate(true)
	old.rows.erik.erase("scores")
	old.rows.erik.fields.proficiency_score = 90
	old.version = 4
	check(loaded.restore_data(old) and loaded.proficiency("erik", "great_axe") == 90 and loaded.proficiency("erik", "heavy_axe") == 0, "Old score migrates only to the equipped type")
	old.version = 3
	var titles := ["Novice", "Trained", "Experienced", "Expert", "Master", "Grandmaster"]
	for i in titles.size():
		old.rows["rank_" + str(i)] = {"kind": "Proficiencies", "parent": "", "note": "", "moves": {},
			"title": titles[i], "fields": {"tier": i + 1, "extra_skills": [0, 0, 1, 1, 2, 3][i], "pool": "mastery"}}
	old.rows.erik.fields.proficiency = "rank_4"
	old.rows.great_axe.fields.proficiency = "rank_1"
	check(loaded.restore_data(old), "Import version 3")
	check(loaded.proficiency("erik", "great_axe") == 90 and Rules.resolve(loaded, "steel_axe").source == "standard_profile", "Keep current profile and score")
	check(loaded.ids("Proficiency").size() == 2 and loaded.ids("Proficiencies").is_empty(), "No redundant stock ranks")
	check(not loaded.rows.great_axe.fields.has("proficiency"), "Remove obsolete weapon rank")
	old.version = 2
	old.rows.great_axe.fields.erase("proficiency")
	old.rows.rank_4.fields.effects = ["parry_energy"]
	old.rows.rank_4.fields.modifiers = ["boost_strength"]
	for key in ["standard_profile", "heavy_profile"]: old.rows.erase(key)
	for key in ["great_axe", "heavy_axe"]: old.rows[key].fields.erase("profile")
	old.rows.erik.fields.erase("proficiency_score")
	check(loaded.restore_data(old), "Load older draft " + loaded.error)
	check(Rules.for_fighter(loaded, "erik", rng).random.size() == 2, "Migrate rank rewards into profile levels")
	check(loaded.values("erik").effects == ["parry_energy"] and loaded.values("erik").modifiers == ["boost_strength"], "Preserve rank bonuses")
	check(not loaded.rows.has("rank_4") and not loaded.rows.erik.fields.has("proficiency"), "Retire old definitions and links")
	check(Rules.for_fighter(loaded, "gruk", rng).random.is_empty(), "No profile gives no extra skills")
	check(loaded.save_file(path + "-upgraded.json") and loaded.read_file(path + "-upgraded.json"), "Reload converted draft")
	check(Rules.for_fighter(loaded, "erik", rng).random.size() == 2, "Keep migrated score after saving")
	old.rows.rank_4.fields.extra_skills = 3
	old.rows.rank_4.title = "Veteran"
	check(loaded.restore_data(old), "Import edited ranks")
	var converted := Rules.for_fighter(loaded, "erik", rng)
	check(converted.name == "Veteran" and converted.random.size() == 3, "Custom level and count survive migration")
	print("Proficiency checks complete, %d failures" % failures)
	quit(int(failures > 0))
