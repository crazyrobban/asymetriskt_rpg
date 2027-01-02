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
	var path: String = "res://.godot/formulas-ui-" + lab.book.Ids.fresh()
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
	d.browse("Formulas")
	var ed = d.formulas
	d.categories.scroll_vertical = 478
	await capture("game-lab-formula-library")
	check(press(d,"Diminishing returns"),"Open a protected template")
	ed.folded.graph = true
	ed.folded.calibration = true
	ed.data.parameters = "maximum=80, rating=300"
	ed.draw()
	for child in ed.right.get_children():
		if child is Button and child.text == "Keep this curve":
			child.pressed.emit()
			break
	check(ed.compare.size() == 1, "Save comparison curve")
	ed.data.parameters = "maximum=80, rating=700"
	ed.draw()
	await capture("game-lab-formula-graph")
	ed.folded.graph = false
	for child in ed.left.get_children():
		if child is Button and child.name == "CalculateRating":
			child.pressed.emit()
			break
	check(ed.last_calibration and ed.last_calibration.contains("700"),"Calibrate using a target")
	await capture("game-lab-formula-steps")
	ed.close()
	check(book.snapshot() == before,"Cancel comparison")
	ed.start(d,"",0)
	ed.folded.editor = true
	ed.folded.params = true
	ed.folded.calls = true
	ed.draw()
	for child in ed.left.get_children():
		if child is Button and child.text == "+ Add operation":
			child.pressed.emit()
			break
	check(ed.data.expression.contains("+ 1"),"Extend a visual expression")
	for child in ed.left.get_children():
		if child is Button and child.text == "Undo visual change":
			child.pressed.emit()
			break
	ed.visual = false
	ed.draw()
	check(ed.input.text == "x * rate","Undo changes in both editors")
	ed.commit()
	var shared: String = d.selected
	check(book.values(shared).get("expression") == "x * rate","Create reusable draft")
	d.jump(shared,"References")
	d.jump("frost","Modifiers")
	before = book.snapshot()
	var m = d.modifiers
	for cancel in [true,false]:
		m.start(d)
		m.actor = "erik"
		m._change_kind("Weapons")
		m.cfg.mode = "All"
		m.mod.operation = "Add"
		m.mod.scale_stat = "strength"
		m.mod.scale_owner = "Wielder"
		m.folded.calculation = true
		m.folded.Matching = true
		ed.start(d,shared,-1,m)
		ed.commit()
		check(m.mod.formula.begins_with("@"),"Customize locally")
		if cancel:
			m.close()
			check(book.snapshot() == before,"Discard staged formula with modifier")
		else:
			m.scroll.scroll_vertical = 0
			await capture("game-lab-formula-modifier")
			m.commit()
	var stats = d.Stats.new(book)
	var hit = stats.attack("erik","frost","heavy")
	check(hit.weapon == 100 + 2 * stats.stats.strength,"Local formula calculates weapon damage")
	check(not book.validate(),"Validate " + book.error)
	var grant = book.Entries.resolve(book,"frost","modifiers").active.back()
	m.start(d,grant)
	m.folded.calculation = true
	m.draw()
	ed.start(d,m.mod.formula,-1,m)
	ed.title = "Shared frost scaling"
	ed.commit(true)
	for value in [3.0,2.0,3.0]:
		for child in m.body.get_children():
			if child is SpinBox:
				child.value = value
				break
		check(m.mod.arguments.is_empty() == (value == 2.0),"Restore inheritance at default rate")
	m.commit()
	check(d.Stats.new(book).attack("erik","frost","heavy").weapon == 130,"Promote and override")
	check(not book.validate(),"Validate promoted " + book.error)
	book.travel(true)
	book.travel(true)
	check(book.snapshot() == before,"Undo complete modifier with its formula")
	print("Formula editor checks complete, %d failures" % failures)
	lab.queue_free()
	await process_frame
	quit(1 if failures else 0)


func press(d, prefix: String) -> bool:
	for child in d.body.get_children():
		if child is Button and child.text.begins_with(prefix):
			child.pressed.emit()
			return true
	return false


func capture(name: String) -> void:
	if "--screenshot" in OS.get_cmdline_user_args():
		for i in 4:
			await physics_frame
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/" + name + ".png")
