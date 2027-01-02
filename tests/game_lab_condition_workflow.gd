extends "res://tests/game_lab_weapons.gd"
## Real controls, private library and isolated publication path.
const Book := preload("res://game_data/library.gd")
const C := Book.Conditions
const P := Book.Checks
const Publication := preload("res://tools/game_lab/publication.gd")
const Actions := preload("res://tools/game_lab/condition_actions.gd")


func run() -> void:
	var lab = Lab.instantiate()
	var path := "res://.godot/condition-workflow-"+Book.Ids.fresh()
	setup_library(lab,path)
	lab.project_path = path+"-published.tres"
	lab.tuning_path = path+".cfg"
	root.add_child(lab)
	current_scene = lab
	await process_frame
	var b = lab.builder
	b.start(lab.book,"Weapons","frost")
	b.open_group("Requirements")
	var initial: Dictionary = b.work.snapshot()
	b.fields.new_requirement.pressed.emit()
	var e = b.rule_editor
	var field: LineEdit = e.right.get_node("PropertySearch")
	field.text = "strength"
	field.text_changed.emit("strength")
	await capture("condition-search")
	var hits: Array = e.results_panel.get_children().filter(func(k): return k is Button and k.get_meta("property").subject=="Actor")
	check(hits.size()>0,"Strength is discoverable in the picker")
	hits[0].pressed.emit()
	e.right.get_node("Input_value").value = 15
	check(e.selected.left.stat==b.work.rows.strength.uuid and e.selected.value==15,"1. Local 15 Strength")
	await capture("condition-compact")
	e.close()
	check(b.work.snapshot()==initial,"3. Creating then cancelling leaves no requirement")
	b.fields.new_requirement.pressed.emit()
	e._use_property(e.selected,P.stat(b.work,"Actor","strength"))
	e.right.get_node("Input_value").value = 15
	e.commit()
	var key: String = b.work.values("frost").requirements.back()
	check(b.work.values(key).logic.nodes[0].value==15,"Confirm in weapon draft")
	var parent: String = b.work.type_of("frost")
	var inherited := Book.Local.add(b.work,parent,"requirements",{"logic":C.fresh(b.work,b.work.values(key).logic)})
	Book.Entries.enable(b.work,"frost","requirements",parent,inherited,false)
	b._refresh()
	b.fields.restore_inherited_requirements.pressed.emit()
	check(inherited in b.work.values("frost").requirements and key in b.work.values("frost").requirements,"Restoring the type keeps local additions")
	Book.Entries.remove_local(b.work,parent,"requirements",inherited)
	b._refresh()
	b.fields["disable_"+key].pressed.emit()
	check(key not in b.work.values("frost").requirements,"Disable a local requirement")
	b.fields.disabled_requirements.pressed.emit()
	b.fields["restore_"+key].pressed.emit()
	check(key in b.work.values("frost").requirements,"Restore from the disabled section")
	b.fields["remove_"+key].pressed.emit()
	b.fields.undo_requirement.pressed.emit()
	check(b.work.values(key).logic.nodes[0].value==15,"Undo local removal")
	b.fields["rules_"+key].pressed.emit()
	e._select(e.root.nodes[0])
	e.right.get_node("Input_value").value = 20
	e.toggle_view()
	e.right.get_node("Input_value").value = 25
	e.toggle_view()
	check(e.compact and e.selected.value==25 and e.opening.nodes[0].value==15,"19. Keep baseline and shared edit")
	e.context.actor = "erik"
	e.toggle_preview()
	e.right.get_node("AdjustExample").pressed.emit()
	var input: SpinBox = e.right.find_children("Example_*","SpinBox",false,false)[0]
	input.value = 18
	check(e.last_preview.before.state==P.YES and e.last_preview.after.state==P.NO,"2. Both sides see 18 Strength")
	await capture("condition-comparison")
	e.toggle_preview()
	e.toggle_view()
	check(e.example.values.size()==1,"Examples survive navigation")
	e.close()
	check(b.work.values(key).logic.nodes[0].value==15 and not e.example.values,"26. Private examples discarded")
	b.fields["rules_"+key].pressed.emit()
	e._select(e.root.nodes[0])
	e.right.get_node("DisableCheck").pressed.emit()
	check(C.evaluate(e.book,e.root,{}).state==P.YES and e.notice,"17. Reversible unrestricted warning")
	e.right.get_node("UndoRequirement").pressed.emit()
	check(not e.root.nodes[0].get("disabled",false),"Restore last check")
	var conflict := C.fresh(e.book,e.root.nodes[0])
	conflict.op = "Below"
	e.add(e.root,conflict)
	check(e.review_button.visible and e.issues.size()==1,"One problem for conflicting requirements")
	e.review_button.pressed.emit()
	check(e.issue_list and e.review_button.text=="Return to edit","Review affected checks")
	e.review_button.pressed.emit()
	Actions.disable(e,conflict,true)
	check(not e.review_button.visible,"Removing conflict clears warning")
	var more := C.node(e.book,"Test",{"left":P.stat(e.book,"Actor","stamina"),"op":"At least","value":25.0})
	e.add(e.root,more)
	e.group_marks = C.child_ids(e.root)
	Actions.combine(e,e.root)
	var nested: Dictionary = e.selected
	check(nested.nodes.size()==2,"9. Group existing checks")
	Actions.move_to(e,more,e.root)
	check(e.root.nodes.size()==2 and nested.nodes.size()==1,"10. Move a check to its parent")
	Actions.move_to(e,more,nested)
	e._select(nested)
	select_text(e.right.get_node("Whichmustbemet?"),"At least one")
	check(nested.op=="Any","8. Either requirement")
	var title: LineEdit = e.right.get_node("GroupName")
	title.text_changed.emit("Ready for winter")
	e.notes_open = true
	e.draw()
	e.right.get_node("DesignNote").text_changed.emit("Team reasoning only")
	var token: String = nested.nodes[0].uid
	Actions.disable(e,nested.nodes[0],true)
	more.value = 40
	Actions.undo(e)
	check(nested.nodes[0].uid==token and nested.nodes[1].value==40,"18. Undo keeps unrelated edits")
	Actions.disable(e,more)
	Actions.disable(e,nested)
	Actions.restore(e,e.root,nested)
	check(more.disabled,"16. Preserve disabled children")
	Actions.restore(e,nested,more)
	check(nested.title=="Ready for winter" and nested.note=="Team reasoning only","20. Preserve name and note")
	check("40" in C.summary(e.book,e.root) and "Team reasoning" not in C.summary(e.book,e.root),"27. Summary reflects latest rules only")
	e.toggle_view()
	e._select(nested)
	await capture("condition-groups")
	e.commit()
	check(not e.visible,"Accept nested rule")
	await capture("condition-list")
	b.next_button.pressed.emit()
	check(not b.visible,"Save Frostbite")
	var fresh := Book.new(false)
	check(fresh.read_file(lab.library_path),"Reopen condition draft "+fresh.error)
	check(fresh.values(key).logic.nodes[0].note=="Team reasoning only","Reopen note")
	var service := Publication.new()
	service.open(lab.project_path)
	service.saved(fresh.snapshot(),fresh.store)
	var ids := [fresh.rows.frost.uuid,fresh.rows.erik.uuid]
	ids.append_array(service.plan(ids).suggested)
	check(not service.confirm_all(ids),"Approve isolated release")
	var issue := service.apply_plan(service.plan(ids))
	check(not issue,"28. Isolated publication "+issue)
	if not issue:
		var release = service.release.library
		var answer := C.check_id(release,key,{"actor":"erik","inputs":{"strength":18}})
		check(answer.state==P.YES,"Published condition agrees "+str(answer)+" Erik="+str(release.rows.has("erik")))
		check(C.check_id(release,key,{"actor":"erik","inputs":{"strength":10,"stamina":20}}).state==P.NO,"Published rule fails when neither check passes")
	lab.queue_free()
	await process_frame
	print("Condition workflow checks complete, %d failures" % failures)
	quit(int(failures>0))
