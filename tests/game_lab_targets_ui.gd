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
	await group_checks(d)
	d.jump("frost","Modifiers")
	var old: String = book.Local.add(book,"frost","modifiers",{"stat":"strength","amount":7})
	var saved = book.snapshot()
	ed.start(d,book.Entries.resolve(book,"frost","modifiers").active.back())
	check(ed.legacy_target and ed.body.get_node("Operation").disabled,"An older entry requires explicit retargeting")
	ed.close()
	check(book.snapshot()==saved and book.values(old).targeting.is_empty(),"Inspection and cancellation preserve legacy data")
	ed.start(d,book.Entries.resolve(book,"frost","modifiers").active.back())
	ed.amount_input.value = 11
	ed.commit()
	check(book.record(old).fields=={"stat":"strength","amount":11.0},"Edit a legacy amount without changing targeting or defaults")
	print("Modifier editor checks complete, %d failures" % failures)
	lab.queue_free()
	await process_frame
	quit(1 if failures else 0)


func group_checks(d) -> void:
	var book = d.book
	var a: String = book.create("Groups","Cold spells")
	var b: String = book.create("Groups","Breath attacks")
	book.edit_field(b,"description","Skills that breathe fire, frost or poison.")
	for key in [a,b]:
		check(book.Selections.set_member(book,key,"heavy",true),"Manual membership")
		check(not book.Selections.set_member(book,key,"heavy",true),"Reject duplicate")
		check(not book.Selections.set_member(book,key,a,true),"Reject nested groups")
	book.Selections.set_member(book,a,"light",true)
	var cfg: Dictionary = book.Targets.rule("Skills")
	cfg.mode = "Custom"
	cfg.include = [{"groups":[book.rows[a].uuid,book.rows[b].uuid],"all":false}]
	var selection: String = book.create("Selections","Cold or breath")
	book.edit_field(selection,"targeting",cfg)
	check(book.Selections.membership(book,cfg,"light").state=="Applied","Match any group")
	cfg.include[0].all = true
	check(book.Selections.membership(book,cfg,"light").state=="No match","Match all groups")
	check(book.Selections.membership(book,cfg,"heavy").state=="Applied","Overlapping groups count once")
	cfg.exclude = [{"groups":[book.rows[b].uuid]}]
	check(book.Selections.membership(book,cfg,"heavy").state=="Excluded","Group exclusion wins")
	cfg.exclude = []
	check(book.Selections.set_member(book,b,"heavy",false),"Remove independently")
	check(book.Selections.membership(book,cfg,"heavy").state=="No match","Membership is live")
	book.Selections.set_member(book,b,"heavy",true)
	check(selection in book.references(b) and not book.remove(b),"Protect referenced groups")
	check(a in book.references("light"),"Membership is a stable reference")
	d.jump(b)
	await capture("game-lab-manual-groups")
	d.jump("frost","Modifiers")
	var ed = d.modifiers
	ed.start(d)
	ed._pick_kind("Skills")
	ed.choose(ed.options_list.filter(func(item): return item.field=="damage_scale").front())
	ed.audience.controls.Which.item_selected.emit(2)
	ed.audience._pick(ed,"include","groups")
	d.edit_link.call(a)
	d.choice.hide()
	ed.audience._pick(ed,"include","groups")
	d.edit_link.call(b)
	d.choice.hide()
	ed.audience.controls.Matchinclude.item_selected.emit(1)
	ed.folded.matches = true
	ed.draw()
	check(ed.audience.matches.Matching.size()==1,"Only the skill in both groups matches")
	ed.audience.controls.Matchinclude.item_selected.emit(0)
	check(ed.audience.matches.Matching.size()==2,"Any includes both skills once each")
	ed.cfg.exclude = [{"id":book.rows.heavy.uuid,"children":false}]
	ed.draw()
	check(ed.audience.matches.Excluded.size()==1 and ed.audience.matches.Matching.size()==1,"Explain excluded skills in the editor")
	ed.audience.controls.Scope.item_selected.emit(1)
	check(ed.cfg.reach=="While equipped","Choose wider equipment scope")
	ed.amount_input.value = 20
	check(ed.comparison.after.low==80,"Preview the matching light attack rather than an excluded heavy attack")
	await capture("game-lab-modifier-targets")
	ed.close()
	ed.start(d)
	ed._pick_kind("Effects")
	ed.choose(ed.options_list.filter(func(item): return item.field=="duration").front())
	ed.audience.controls.Direction.item_selected.emit(1)
	var fx: String = book.ids("Effects").front()
	var ctx := {"direction":"Incoming","using":false,"equipped":true}
	check(book.Targets.check(book,ed.mod,"frost",fx,ctx).state=="Applied","Incoming while equipped and idle")
	ctx.equipped = false
	check(book.Targets.check(book,ed.mod,"frost",fx,ctx).state=="Inactive","Incoming requires equipment")
	ed.audience.controls.Direction.item_selected.emit(2)
	ctx.merge({"equipped":true,"direction":"Self","inputs":{},"grants":[{"owner":"frost","id":fx,"token":"one","mod":ed.mod}]},true)
	var applied: Dictionary = book.Targets.collect(book,ctx,fx,"Effects",[])
	check(applied[ed.mod.stat].size()==1,"Both directions count self once")
	ed.close()
	d.jump("heavy","Groups")
	check(d.body.has_node("AddToGroup"),"Entity-side membership")
	var folder: String = "res://.godot/group-check-"+book.Ids.fresh()
	var copy = book.get_script().new(false)
	copy.install(book.snapshot())
	copy.store = book.Project.new()
	check(copy.save_file(folder),"Save isolated groups "+copy.error)
	var opened = book.get_script().new(false)
	check(opened.read_file(folder),"Reopen groups "+opened.error)
	if opened.rows.has(selection):
		check(opened.Selections.membership(opened,opened.values(selection).targeting,"heavy").state=="Applied","Saved group matches")


func capture(name: String) -> void:
	if "--screenshot" in OS.get_cmdline_user_args():
		for i in 4:
			await physics_frame
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/" + name + ".png")
