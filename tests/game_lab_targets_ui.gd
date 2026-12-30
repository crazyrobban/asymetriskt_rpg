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
	var path: String = "res://.godot/targets-ui-" + lab.book.Ids.fresh()
	lab.library_path = path
	lab.local_path = path + ".json"
	lab.project_path = path + "-published.tres"
	lab.tuning_path = path + ".cfg"
	var book = lab.bridge.Book.new(false)
	check(book.read_file(book.Project.ROOT), "Read baseline")
	book.store = book.Project.new()
	check(book.save_file(path), "Create isolated copy " + book.error)
	root.add_child(lab)
	current_scene = lab
	await physics_frame
	await process_frame
	lab.go(2)
	var d = lab.desk
	book = d.book
	d.jump("frost", "Modifiers")
	var ed = d.modifiers
	var before = book.snapshot()
	ed.start(d)
	ed.close()
	check(book.snapshot() == before, "Cancel leaves no field definitions behind")
	ed.start(d)
	ed.actor = "erik"
	ed.folded.Matching = true
	ed.folded.Skipped = true
	ed._add("include", book.Targets.one(book, "heavy"))
	await process_frame
	await capture("game-lab-modifiers")
	ed._change_kind("Effects")
	check(ed.cfg.parked.has("Skills"), "Park incompatible selectors")
	ed._change_kind("Skills")
	check(ed.cfg.include.size() == 1, "Restore selection")
	ed.commit()
	var stats = d.Stats.new(book)
	check(stats.attack("erik", "frost", "heavy").damage == 120, "Added modifier")
	var rig = lab.beta.preview
	lab.bridge.compile(rig, "frost", "erik", "heavy")
	check(rig.balance[lab.bridge.B.key("damage_scale", lab.bridge.A.HEAVY)] == 120, "Playtest uses resolved attack")
	check(rig.balance[lab.bridge.B.key("damage_scale", lab.bridge.A.LIGHT)] == 60, "Playtest light isolated")
	d.jump("frost", "Stats")
	d.stat_editor.actor = "erik"
	d.stat_editor.show_contributions = true
	d.details()
	d.jump("frost", "Modifiers")
	d.history(true)
	check(book.snapshot() == before, "Undo includes new binding")
	d.history(false)
	check(stats.attack("erik", "frost", "heavy").damage == 120, "Redo modifier")
	var use = book.Entries.resolve(book, "frost", "modifiers").active.back()
	ed.start(d, use)
	ed.mod.amount = 25
	ed.commit()
	check(stats.attack("erik", "frost", "heavy").damage == 125, "Edit local")
	ed.promote(d, use.id, "Power")
	check(book.record(use.id).shared != "", "Promote")
	ed.start(d, book.Entries.resolve(book, "frost", "modifiers").active.back())
	ed.mod.amount = 50
	ed.commit()
	check(stats.attack("erik", "frost", "heavy").damage == 150 and book.values(book.record(use.id).shared).amount == 25, "Independent overrides")
	d.jump(book.record(use.id).shared, "Modifiers")
	d.back()
	check(d.selected == "frost" and d.section == "Modifiers", "Back to owner")
	print("Modifier editor checks complete, %d failures" % failures)
	lab.queue_free()
	await process_frame
	quit(1 if failures else 0)


func capture(name: String) -> void:
	if "--screenshot" in OS.get_cmdline_user_args():
		for i in 4:
			await physics_frame
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/" + name + ".png")
