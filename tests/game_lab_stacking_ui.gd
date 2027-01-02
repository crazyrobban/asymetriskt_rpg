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
	var path: String = "res://.godot/stacks-ui-" + lab.book.Ids.fresh()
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
	d.browse("Stacking groups")
	d.intent = "New"
	d._apply_name("Movement Slows")
	var editor = d.stacking
	var preview = editor.preview
	check(editor.visible and editor.data.stat == "movement_speed","Suggested movement rule")
	preview.reset_all()
	preview.examples.clear()
	preview.add_example("Chilled",15,3)
	preview.add_example("Frostbound",40)
	preview.draw()
	check(preview.outcome.value == 55 and preview.compare.value == 55,"Default comparison")
	editor.body.get_node("Field_secondary_rate").value = 50
	check(preview.outcome.value == 60 and preview.outcome.excess == 5,"Immediate recalculation")
	editor.select_preset("Add together")
	check(editor.confirm.visible and editor.data.secondary_rate == 50,"Warn before losing changes")
	editor.confirm.hide()
	editor.resets.secondary_rate.pressed.emit()
	check(editor.data.secondary_rate == 25,"Reset one setting")
	editor.body.get_node("Field_max_count").value = 2
	preview.add_example("Frozen Ground",50)
	preview.draw()
	check(preview.outcome.lines.back().reason != "" and preview.outcome.excess == 1.25,"Ignored and capped")
	preview.examples.back().enabled = false
	preview.draw()
	check(preview.outcome.value == 55,"Return of suppressed slow")
	preview.examples.pop_back()
	preview.draw()
	await capture("game-lab-stacking")
	preview.expanded = true
	preview.advanced = true
	editor.folds = {"match":true,"advanced":true,"members":true,"presets":true}
	editor.draw()
	preview.examples[0].stack_method = "Remaining percentage"
	preview.calculate()
	check(is_equal_approx(preview.outcome.value,49.646875),"Independent calculations")
	editor.close()
	check(book.snapshot() == before,"Cancel all changes")
	d.jump("fx_freeze")
	editor.open(d,"","Movement Slows","fx_freeze")
	editor.commit()
	var group: String = book.values("fx_freeze").stack_group
	check(book.values("fx_freeze").assignment == "Manual" and group in book.links("fx_freeze"),"Create group inline")
	check(not d.persist({"fx_freeze":book.rows.fx_freeze}) and book.error.contains("Movement Slows"),"Explicitly include new shared dependencies")
	check(d.persist({"fx_freeze":book.rows.fx_freeze,group:book.rows[group]}),"Save group and owner " + book.error)
	d.jump(group)
	editor.open(d,group)
	editor.data.secondary_rate = 50
	editor.draw()
	check(editor.saved.values(group).secondary_rate == 25,"Compare with saved value")
	editor.commit()
	check(book.values(group).secondary_rate == 50 and not book.validate(),"Update shared definition " + book.validate())
	check(d.persist({group:book.rows[group]}),"Save group")
	editor.open(d,"","Cold Slows","fx_freeze")
	check(editor.previous_group == group and editor.cancel_button.text == "Keep existing group","Offer to keep current group")
	preview.examples.clear()
	preview.add_example("Chilled",15,3)
	preview.add_example("Frostbound",40)
	preview.draw()
	check(preview.compare.value == 60 and preview.outcome.value == 55,"Compare matching rules on identical examples")
	editor.cancel_button.pressed.emit()
	check(book.values("fx_freeze").stack_group == group and not book.rows.has(editor.id),"Keep original assignment")
	var derived: String = book.create("Stacking groups","Narrower","",group)
	editor.open(d,derived)
	editor.data.secondary_rate = 12
	editor.draw()
	editor.resets.secondary_rate.pressed.emit()
	editor.commit()
	check(not book.customised(derived,"secondary_rate"),"Restore inheritance")
	d.jump("fx_freeze")
	d._assign_group("Automatic","")
	check(not book.values("fx_freeze").stack_group and book.values("fx_freeze").assignment == "Automatic","Automatic reset")
	var copy = lab.bridge.Book.new(false)
	check(copy.read_file(path) and copy.values(group).secondary_rate == 50 and not copy.values(group).has("examples"),"No examples saved")
	print("Stacking editor checks complete, %d failures" % failures)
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
