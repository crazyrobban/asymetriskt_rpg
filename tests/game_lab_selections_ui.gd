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
	var path: String = "res://.godot/selections-ui-" + lab.book.Ids.fresh()
	lab.library_path = path
	lab.local_path = path + ".json"
	lab.project_path = path + "-published.tres"
	lab.tuning_path = path + ".cfg"
	var book = lab.bridge.Book.new(false)
	book.install(preload("res://tests/game_lab_fixtures.gd").library().snapshot())
	book.store = book.Project.new()
	check(book.save_file(path), "Create isolated copy " + book.error)
	root.add_child(lab)
	current_scene = lab
	await physics_frame
	await process_frame
	lab.go(2)
	var d = lab.desk
	book = d.book
	var before = book.snapshot()
	d.browse("Selections")
	d.intent = "New"
	d._apply_name("Magic attacks")
	var ed = d.selections
	ed.data.priorities.append({"key":"cost","descending":true})
	ed.close()
	check(book.snapshot() == before,"Cancel new rule without saving")
	ed.open(d, "", null, "Magic attacks")
	check(ed.data.priorities.is_empty(), "Cancelled priorities do not leak into new rules")
	ed.cfg.mode = "Specific"
	ed.cfg.include = [book.Targets.one(book,"heavy")]
	ed.data.priorities = [{"key":"cost","descending":true}]
	ed.data.filter_by = "cost"
	ed.data.threshold = 5
	ed.data.limit = 1
	ed.draw()
	await capture("game-lab-selections")
	ed.commit()
	var selection: String = d.selected
	check(book.record(selection).get("kind") == "Selections", "Create shared definition")
	check(book.values(selection).limit == 1, "Limit kept")
	ed.open(d,selection)
	ed.data.limit = 8
	ed.close()
	check(book.values(selection).limit == 1,"Cancel shared edit")
	var child: String = book.create("Selections", "Winter subset", "", selection)
	ed.open(d,child)
	ed.body.get_node("Value_limit").value = 3
	check(ed.body.get_node("Reset_limit").visible, "Changing an inherited limit reveals Reset")
	ed.body.get_node("Reset_limit").pressed.emit()
	check(ed.data.limit == 1, "Restore inherited limit")
	ed.commit()
	check(book.title(child) == "Winter subset" and not book.rows[child].fields,"Keep child name and inheritance")
	d.jump("frost")
	var m = d.modifiers
	m.start(d)
	m._change_kind("Skills")
	m.cfg.mode = "All"
	m.mod.operation = "Percent"
	m.mod.amount = 20
	m.mod.selection = selection
	m._change_kind("Characters")
	check(not m.mod.selection, "Keep selection on compatible targets only")
	m._change_kind("Skills")
	check(m.mod.selection == selection, "Restore selection when returning to skills")
	ed.open(d,selection,m)
	ed.data.limit = 2
	ed.commit()
	var token: String = m.mod.selection
	check(token.begins_with("@") and m.work.values(token).limit == 2 and book.values(selection).limit == 1,"Local override")
	ed.open(d,token,m)
	ed.data.limit = 1
	ed.commit()
	check(m.mod.selection == selection,"Matching the inherited value restores the direct link")
	ed.open(d,"",m)
	ed.cfg.mode = "Specific"
	ed.cfg.include = [book.Targets.one(book,"heavy")]
	ed.caption = "Heavy choices"
	ed.commit()
	m.commit()
	var grant = book.Entries.resolve(book,"frost","modifiers").active.back()
	token = book.values(grant.id).selection
	check(book.record(token).kind == "Selections" and not book.validate(),"Local modifier owns selection " + book.validate())
	check(d.Stats.new(book).attack("erik","frost","heavy").damage == 120,"Inline selection applied")
	m.start(d,grant)
	ed.open(d,token,m)
	ed.caption = "Winter attacks"
	ed._apply(true)
	m.close()
	check(not book.rows.has("winter_attacks") and book.record(token).kind == "Selections","Cancel promotion with owner")
	m.start(d,grant)
	ed.open(d,token,m)
	ed.caption = "Winter attacks"
	ed._apply(true)
	var promoted: String = m.mod.selection
	m.commit()
	check(book.rows.has(promoted) and promoted in book.links("frost"),"Promoted shared definition")
	check(not book.record(token) and not book.validate(),"No orphaned local " + book.validate())
	check(d.Stats.new(book).attack("erik","frost","heavy").damage == 120,"Promote without changing outcome")
	check(not d.persist({"frost":book.rows.frost,selection:book.rows[selection]}),"Save does not silently add a promoted selection")
	check(d.persist({"frost":book.rows.frost,selection:book.rows[selection],promoted:book.rows[promoted]}),"Save explicitly selected linked rules " + book.error)
	var copy = lab.bridge.Book.new(false)
	check(copy.read_file(path) and promoted in copy.links("frost"),"Reload link after promotion " + copy.error)
	print("Selection editor checks complete, %d failures" % failures)
	lab.queue_free()
	await process_frame
	await process_frame
	quit(1 if failures else 0)


func capture(name: String) -> void:
	if "--screenshot" in OS.get_cmdline_user_args():
		for i in 4:
			await physics_frame
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/" + name + ".png")
