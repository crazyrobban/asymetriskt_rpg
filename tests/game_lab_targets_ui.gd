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
	ed._change_kind("Skills")
	ed.cfg.mode = "Specific"
	ed.mod.operation = "Percent"
	ed.mod.amount = 20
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
	var copy: String = book.Local.duplicate_entry(book,"frost","modifiers",use.id)
	check(copy!=use.id and book.values(copy).amount==25,"Independent local duplicate")
	ed.start(d,book.Entries.resolve(book,"frost","modifiers").active.back())
	ed.amount_input.value = 50
	ed.commit()
	check(book.values(use.id).amount==25 and book.values(copy).amount==50,"Edits do not change the original")
	ed.start(d)
	ed._change_kind("Characters")
	check(ed.title_input.placeholder_text=="Increased strength","Suggest amount-free name")
	ed.amount_input.value = 10
	check(ed.comparison.after.related.carry_capacity.effective==80,"Preview indirect carry capacity without an actor")
	ed.mod.stat = "stamina"
	ed.mod.operation = "Subtract"
	ed.draw()
	check(ed.title_input.placeholder_text=="Reduced stamina","Follow stat and operation changes")
	ed.custom_title = "Winter training"
	ed.amount_input.value = 18
	ed.commit()
	check(book.title(book.values("frost").modifiers.back())=="Winter training","Keep a custom name")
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
