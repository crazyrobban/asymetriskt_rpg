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
	var path: String = "res://.godot/conditions-ui-" + lab.book.Ids.fresh()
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

	ed._change_kind("Effects")
	check(ed.cfg.parked.has("Skills"), "Park incompatible selectors")
	ed._change_kind("Skills")
	check(ed.cfg.include.size() == 1, "Restore selection")
	ed.commit()
	var grant = book.Entries.resolve(book,"frost","modifiers").active.back()
	# Preserve condition editing coverage on pre-existing legacy data only.
	book.Local.edit(book,grant.id,"numeric_only",false)
	var editor = d.conditions
	var C = book.Conditions
	var P = book.Checks
	var snapshot = book.snapshot()
	editor.start(d,"condition",grant)
	editor.add(editor.root,editor._new_test())
	editor.close()
	check(snapshot == book.snapshot(), "Cancel preserves live state")
	editor.start(d,"condition",grant)
	var check_a = C.node(book,"Test",{"left":P.operand("Weapon used","two_handed"),"op":"Is","value":true})
	var check_b = C.node(book,"Test",{"left":P.stat(book,"Actor","stamina"),"op":"At least","value":25})
	var check_c = C.node(book,"Test",{"left":P.operand("Weapon used","mass"),"op":"Above","value":8})
	editor.add(editor.root,check_a)
	editor.add(editor.root,check_b)
	editor.add(editor.root,check_c)
	editor._move(Vector2.ZERO,check_c.uid,check_b)
	editor._select(check_b)
	await capture("game-lab-conditions")
	editor.context.actor = "erik"
	editor.context.skill = "heavy"
	editor.preview = true
	editor.draw()
	await capture("game-lab-condition-preview")
	editor.commit()
	check(not editor.visible and book.values(grant.id).condition != "", "Apply local " + editor.message.text)
	var stats = d.Stats.new(book)
	check(stats.attack("erik","frost","heavy").damage == 120,"Active local condition")
	d.history(true)
	check(snapshot == book.snapshot(),"Undo")
	d.history(false)
	d.jump("frost","Modifiers")
	grant = book.Entries.resolve(book,"frost","modifiers").active.back()
	editor.start(d,"condition",grant)
	editor.title_field.text = "Winter test"
	editor.promote()
	check(editor.root.type == "Link","Promote")
	editor.commit()
	var shared = book.values(grant.id).condition
	check(shared in book.rows and book.rows[shared].kind == "Conditions","Shared condition")
	editor.start(d,"condition",grant)
	editor.edit_local()
	editor.root.nodes[0].disabled = true
	editor.finish_local()
	editor.commit()
	check(not book.values(shared).logic.nodes[0].get("disabled",false),"Shared untouched")
	check(book.values(grant.id).condition.begins_with("@"),"Local wrapper")
	check(not book.validate(),"Validate " + book.validate())
	check(d.save_edits(["frost",shared]),"Persist uses " + book.error)
	var loaded = d.Book.new(false)
	check(loaded.read_file(path) and loaded.validate() == "", "Reload condition " + loaded.error)
	d.jump(shared)
	editor.start(d)
	editor._select(editor.root)
	editor.close()
	d.jump("frost","Modifiers")
	editor.start(d,"condition",grant)
	editor.edit_local()
	editor.root = editor.base.duplicate(true)
	editor.finish_local()
	editor.commit()
	check(book.values(grant.id).condition == shared,"Restore original link")
	d.actor = "erik"
	d.weapon = "frost"
	d.move = "heavy"
	lab.go(3)
	var rig = lab.beta.playtest.rig
	var heavy = lab.bridge.A.HEAVY
	rig.trial.stamina = 48
	lab.bridge.event(rig,"On attack",heavy)
	rig.trial.stamina = 24
	check(rig.impact(heavy).damage == 100,"Live swing rechecks stamina")
	rig.trial.stamina = 25
	check(rig.impact(heavy).damage == 120,"Live threshold matches preview")
	lab.go(2)
	d.jump("tag_axe")
	await capture("game-lab-tags")
	d.jump("frost","Properties")
	d.show_tags = true
	d.details()
	await process_frame
	print("Condition editor checks complete, %d failures" % failures)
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
