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
	var path: String = "res://.godot/calculations-ui-" + lab.book.Ids.fresh()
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
	d.jump("frost", "Modifiers")
	var ed = d.modifiers
	ed.start(d)
	ed.actor = "erik"
	ed._change_kind("Weapons")
	ed.cfg.mode = "All"
	ed.mod.operation = "Add"
	ed.mod.amount = 2
	ed.value_kind = "Scaled"
	ed.mod.scale_stat = "strength"
	ed.mod.scale_owner = "Wielder"
	ed.mod.stage = "Final"
	ed.folded.calculation = true
	ed.folded.Matching = true
	ed.draw()
	var damage: String = ed.mod.stat
	await process_frame
	check(ed.summary.text.contains("after multipliers"), "Explain final stage")
	await capture("game-lab-scaling")
	ed.commit()
	var before = book.snapshot()
	var stats = d.Stats.new(book)
	var hit = stats.attack("erik","frost","heavy")
	check(hit.weapon == 100 + 2 * stats.stats.strength, "Scaled final damage")
	var preview = d.stat_editor.inspector
	d.stat_editor.actor = "erik"
	d.jump("frost","Stats")
	var key: String = "/".join(["frost","Stats","","frost",damage])
	for suffix in ["","/formula","/Applied","/sources","/compare","/tooltip"]:
		preview.expanded[key + suffix] = true
	d.details()
	await process_frame
	check(preview.tooltip(book, stats.gear_details[damage]).contains("after multipliers"), "Player explanation")
	check(press(d,"Exclude    "), "Select an individual grant")
	await process_frame
	check(preview.excluded.has(key) and preview.excluded[key].size() == 1, "Comparison displayed")
	d.scroll.scroll_vertical = 10000
	await capture("game-lab-calculations")
	check(press(d,"Reset comparison"), "Restore preview")
	check(book.snapshot() == before, "Read-only calculation panels")
	d.jump("frost","Inspect")
	await process_frame
	check(book.snapshot() == before, "Inspect is read-only")
	print("Calculation editor checks complete, %d failures" % failures)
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
