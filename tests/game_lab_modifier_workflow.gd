extends "res://tests/game_lab_weapons.gd"
## Exercise the same controls and store as a designer, with isolated definitions.
const Book := preload("res://game_data/library.gd")
const Publication := preload("res://tools/game_lab/publication.gd")
const AXE := "iron_axe"


func run() -> void:
	var lab = Lab.instantiate()
	var path := "res://.godot/modifier-workflow-"+Book.Ids.fresh()
	setup_library(lab,path)
	lab.project_path = path+"-published.tres"
	lab.tuning_path = path+".cfg"
	root.add_child(lab)
	current_scene = lab
	await process_frame
	var b = lab.builder
	b.start(lab.book,"Weapons",AXE)
	b.open_group("Modifiers")
	b.fields.modifiers.pressed.emit()
	var form = b.fields.modifier_form
	form.search.text = "damage"
	form.search.text_changed.emit("damage")
	check("80 pts" in form.picker.buttons["Base Damage"].tooltip_text,"Show actual base points")
	check("0 pts" in form.picker.buttons["Frost damage"].tooltip_text,"Represent absent damage as zero")
	await capture("workflow-search")
	form.picker.buttons["Frost damage"].pressed.emit()
	select_text(form.body.get_node("Operation"),"Convert damage")
	form.amount_input.value = 25
	check(form.mod.damage_type=="Frost" and form.mod.damage_source=="Slashing","Property-first sets the destination")
	check(form.comparison.after.low==80 and form.comparison.report.changed_types.size()==2,"Show both changes even when total damage stays constant")
	await capture("workflow-convert")
	select_text(form.body.get_node("Operation"),"Gain additional damage")
	check(form.comparison.after.low==100,"Gain keeps the original damage")
	select_text(form.body.get_node("Operation"),"Add points")
	form.amount_input.value = 3
	form.body.get_node("ValueMethods/Range").pressed.emit()
	form.amount_input.value = 4
	check(form.apply_button.disabled,"Do not confirm an inverted range")
	form.body.find_children("*","SpinBox",false,false)[1].value = 10
	form.body.get_node("ValueMethods/Scaled").pressed.emit()
	form.amount_input.value = 0.5
	form.body.get_node("ValueMethods/Formula").pressed.emit()
	form.body.get_node("NewFormula").pressed.emit()
	var editor = b.stage.get_child(-1)
	check(editor.left.get_child_count()>0 and editor.right.get_child_count()>0,"Build formula controls and preview inside the weapon")
	await capture("workflow-formula")
	editor.commit()
	check(form.mod.formula.begins_with("@"),"Create a local formula from the weapon")
	var strength: String = form.work.stat_ids().filter(func(k): return form.work.title(k)=="Strength").front()
	var binding := {"key":"rate","uuid":form.work.rows[strength].uuid}
	form.mod.argument_sources = [binding]
	form._open_formula(form.mod.formula,-1)
	editor = b.stage.get_child(-1)
	editor.commit()
	check(form.mod.argument_sources==[binding],"Customize a formula without losing its stat binding")
	form._open_formula(form.mod.formula,-1)
	editor = b.stage.get_child(-1)
	editor.data.parameters = "factor=2"
	editor.data.expression = "x * factor"
	editor.commit()
	check(form.confirm.visible and form.mod.argument_sources==[binding],"Ask before dropping an incompatible binding")
	form.confirm.hide()
	editor.close()
	var formula: String = form.mod.formula
	form.body.get_node("ValueMethods/Fixed").pressed.emit()
	check(form.mod.amount==3 and not form.mod.formula,"Fixed input is independent")
	form.body.get_node("ValueMethods/Scaled").pressed.emit()
	check(form.mod.amount==0.5,"Recover the scaling factor")
	form.body.get_node("ValueMethods/Formula").pressed.emit()
	check(form.mod.formula==formula,"Recover the formula")
	form.body.get_node("ValueMethods/Range").pressed.emit()
	check(form.mod.amount==4 and form.mod.amount_max==10 and not form.apply_button.disabled,"Recover the range")
	await capture("workflow-range")
	form.commit()
	var local: String = b.work.values(AXE).modifiers.back()
	check(not b.work.record(formula) and b.work.values(local).input_mode=="Range","Only confirmed method is kept")
	b.fields.modifiers.pressed.emit()
	form = b.fields.modifier_form
	form.picker.buttons["Frost damage"].pressed.emit()
	select_text(form.body.get_node("Operation"),"Increase by percentage")
	form.amount_input.value = 50
	form.commit()
	var bonus: String = b.work.values(AXE).modifiers.back()
	for grouping in ["Property","Category","None","Source"]:
		select_text(b.fields.modifier_grouping,grouping)
		check(b.fields.has("disable_"+local),"Retain row actions in "+grouping)
	var row_key := "modifier/iron_axe/"+local+"/iron_axe/"+local
	check(b.fields["value_"+row_key].text=="+4–10 pts","Compact range shows the unit once")
	b.fields["name_"+row_key].pressed.emit()
	var view = b.stage.get_child(-1)
	check(view is AcceptDialog and "View only" in view.title,"Inspect the modifier without editing")
	view.hide()
	b.fields["duplicate_"+local].pressed.emit()
	var copy: String = b.work.values(AXE).modifiers[1]
	check(copy!=local and copy!=bonus,"Duplicate is independent")
	b.fields["remove_"+copy].pressed.emit()
	b.fields["disable_"+local].pressed.emit()
	b.fields.undo_modifier.pressed.emit()
	check(b.work.values(AXE).modifiers==[copy,bonus],"Undo keeps other changes and ordering")
	b.fields["remove_"+copy].pressed.emit()
	check(bonus in Book.Weapons.damage(b.work,AXE).inactive,"Disabling points makes the bonus inactive")
	await capture("workflow-disabled")
	b.next_button.pressed.emit()
	check(not b.visible,"Save with disabled entries")
	var copy_book := Book.new(false)
	check(copy_book.read_file(lab.library_path),"Reopen isolated definitions "+copy_book.error)
	var state := Book.Entries.resolve(copy_book,AXE,"modifiers")
	check(state.disabled.size()==1 and state.disabled[0].id==local,"Retain disabled identity")
	var cloned := Book.new(false)
	cloned.install(copy_book.snapshot())
	var clone_id := cloned.create("Weapons","Copy with disabled points",AXE)
	var disabled: Array = Book.Entries.resolve(cloned,clone_id,"modifiers").disabled
	check(disabled.size()==1 and disabled[0].id!=local and cloned.values(disabled[0].id).amount_max==10,"Copies rekey disabled links")
	check(copy_book.values(local).amount_max==10 and Book.Weapons.damage(copy_book,AXE).total==80,"Retain settings without applying them")
	var service := Publication.new()
	service.open(lab.project_path)
	service.saved(copy_book.snapshot(),copy_book.store)
	var ids := [copy_book.rows[AXE].uuid]
	ids.append_array(service.plan(ids).suggested)
	check(not service.confirm_all(ids),"Approve only the isolated test publication")
	var issue := service.apply_plan(service.plan(ids))
	check(not issue,"Publish with a disabled entry "+issue)
	b.start(copy_book,"Weapons",AXE)
	b.open_group("Modifiers")
	b.fields.disabled_modifiers.pressed.emit()
	b.fields["enable_"+local].pressed.emit()
	var report := Book.Weapons.damage(b.work,AXE)
	check(report.total==86 and report.maximum==95,"Re-enable points and the percentage")
	if not issue:
		check(Book.Weapons.damage(service.release.library,AXE).total==80,"Re-enabling in a draft leaves the release unchanged")
	b.fields.modifiers.pressed.emit()
	form = b.fields.modifier_form
	form.picker.buttons["Base Damage"].pressed.emit()
	form.folded.merge({"calculation":true,"order_example":true},true)
	form.draw()
	form.amount_input.value = 20
	form.body.get_node("UseOrder_Final").pressed.emit()
	await process_frame
	await process_frame
	b.scroll.scroll_vertical = int(form.panel.position.y)+form.explanation_y-54
	await capture("workflow-order")
	check(form.mod.stage=="Final","Pick calculation order from the comparison")
	form.close()
	b.cancel()
	await examples(lab)
	check(Book.Weapons.damage(copy_book,AXE).total==80,"Cancel preserves the disabled saved entry")
	lab.queue_free()
	await process_frame
	print("Modifier workflow checks complete, %d failures" % failures)
	quit(int(failures>0))


func examples(lab) -> void:
	var book := preload("res://tests/game_lab_fixtures.gd").library()
	var intelligence := book.create("Stats","Intelligence")
	var b = lab.builder
	b.start(book,"Weapons",AXE)
	b.open_group("Modifiers")
	b.fields.modifiers.pressed.emit()
	var form = b.fields.modifier_form
	form.picker.buttons["Frost damage"].pressed.emit()
	form.body.get_node("ValueMethods/Scaled").pressed.emit()
	form.mod.scale_stat = intelligence
	form.mod.scale_owner = "Wielder"
	form.sample_values[intelligence] = 20
	form.draw()
	form.amount_input.value = 0.5
	check(form.comparison.after.low==90,"Twenty example Intelligence gives ten frost damage")
	await capture("workflow-scaling")
	form.close()
	b.fields.modifiers.pressed.emit()
	form = b.fields.modifier_form
	form._pick_kind("Characters")
	form.picker.buttons["Strength"].pressed.emit()
	form.amount_input.value = 5
	check(form.comparison.after.low-form.comparison.before.low==5 and "Example" in form.details.text,"Wielder preview uses an example, never the active character")
	form.close()
	b.cancel()
	check(book.values(AXE).modifiers.is_empty(),"Example values never entered the original book")
