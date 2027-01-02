extends "res://tests/game_lab_weapon_navigation.gd"
## Exercise the same shell and store as the live Library in a private directory.
const Book := preload("res://game_data/library.gd")


func run() -> void:
	var lab = Lab.instantiate()
	var path := "res://.godot/workspace-%s" % OS.get_process_id()
	setup_library(lab,path,true)
	lab.project_path = path+"-published.tres"
	lab.tuning_path = path+".cfg"
	root.add_child(lab)
	current_scene = lab
	await process_frame
	var d = lab.desk
	var ui = lab.workspace
	var n = d.library_nav
	var data = lab.book
	var original: Dictionary = data.snapshot()
	await choose_category(d,"Weapons")
	await pick(d,"frost")
	var b = lab.builder
	check(ui.bar.visible and b.visible,"Enter workspace from Game Data")
	b.open_group("Damage")
	var initial: float = b.fields.base_damage.value
	b.fields.base_damage.value = initial+14
	await click_control(ui.commands.info)
	check(ui.support.current=="Information","Shared information")
	ui.support.select_tab(2)
	await capture("workspace-inheritance")
	ui.support.toggle("Calculation")
	ui.support.set_pin(1)
	check(ui.support.preview_totals.current!=ui.support.preview_totals.saved,"Live damage uses the owner draft")
	await capture("workspace-damage")
	var mat: String = data.values("frost").material
	if not mat: mat = "material_iron"
	b.work.rows.frost.fields.material = mat
	var saved_fields: Dictionary = b.work.rows.frost.fields.duplicate(true)
	b.work.rows.frost.fields.erase("base_damage")
	n.panels.list_pinned = true
	ui.sessions.open(mat)
	await process_frame
	check(ui.support.shown=="frost" and d.selected==mat,"Specific pin follows the calculation")
	check(d.column.visible and d.title_label.text=="Weapons" and "frost" in d.keys,"Pinned list keeps its category")
	await click_control(d.create_button)
	check(d.title_label.text=="Materials" and mat in d.keys,"Explicitly follow the current editor")
	await click_control(n.list_pin)
	d.write("damage_factor",1.3)
	ui.refresh(true)
	ui.support.toggle_dependency(true,"frost:"+mat)
	check(ui.support.preview_totals.preview!=ui.support.preview_totals.current,"Explicit dependency preview")
	b.work.rows.frost.fields = saved_fields
	ui.support.toggle_dependency(false,"frost:"+mat)
	ui.sessions.travel(-1)
	await process_frame
	check(lab.builder==b and b.group=="Damage" and b.fields.base_damage.value==initial+14,"Resume exact draft and section")
	ui.support.toggle("Problems")
	ui.support.close()
	check(ui.support.current=="Calculation","Temporary panel restores pinned calculation")
	ui.support.pin_options()
	ui.support.close()
	b.open_group("Requirements")
	await click_control(b.fields.new_requirement)
	var form = b.rule_editor
	check(form.visible and n.library_button.visible,"Requirement embedded")
	await capture("workspace-condition")
	await click_control(n.library_button)
	await choose_category(d,"Stats")
	check(not b.visible and d.category=="Stats","Leave an unapplied local requirement")
	ui.sessions.travel(-1)
	await process_frame
	check(lab.builder==b and form.visible and form.picker_key=="left","Resume incomplete requirement")
	check(not ui.save_ids(["frost"]),"Unapplied component cannot save silently")
	form.close()
	await process_frame
	b.open_group("Damage")
	ui.review.close_requested()
	check(ui.review.closing.visible,"Window close lists unfinished edits")
	ui.review.closing.hide()
	ui.review.open()
	check(ui.review.boxes.has("frost") and ui.review.boxes.has(mat),"Selective save review")
	await capture("workspace-review")
	ui.review.dialog.hide()
	check(ui.save_ids(["frost"]),"Save one draft "+ui.store.issue)
	var external := Book.new(false)
	check(external.read_file(lab.library_path),"Reopen project")
	check(external.values("frost").base_damage==initial+14 and external.rows[mat]==original.rows[mat],"Saved Frostbite alone")
	check(not FileAccess.file_exists(lab.project_path),"No publication")
	external.rows[mat].note = "From the project"
	external.rows.iron_axe.note = "Unrelated change"
	check(external.save_file(lab.library_path),"Simulate external edit")
	check(ui.store.detect(),"Detect changes on disk")
	ui.review.external()
	check(ui.review.external_fields.has(mat),"Identify conflicting definition")
	ui.review.accept()
	check(ui.store.conflicts.has(mat) and data.rows.iron_axe.note=="Unrelated change","Reload safe change, retain unresolved conflict")
	check(not ui.save_ids([mat]),"Block unresolved save")
	check(not ui.save_ids(["frost"],true),"Completion cannot bypass a conflicting dependency")
	ui.review.external()
	ui.review.external_fields[mat].select(1)
	ui.review.accept()
	check(ui.save_ids([mat]),"Resolve and persist the selected version")
	ui.sessions.open("frost")
	await process_frame
	b = lab.builder
	b.open_group("Modifiers")
	b.fields.modifiers.pressed.emit()
	var modifier = b.fields.modifier_form
	modifier.picker.buttons["Frost damage"].pressed.emit()
	modifier.amount_input.value = 3
	await capture("workspace-modifier")
	ui.sessions.open(mat)
	ui.sessions.travel(-1)
	await process_frame
	check(lab.builder==b and modifier.amount_input.value==3,"Keep the unapplied modifier")
	check(not ui.save_ids(["frost"]),"Do not save an unapplied modifier")
	modifier.commit()
	check(ui.save_ids(["frost"]),"Save the owner with its applied modifier "+ui.feedback)
	var bound: String = data.bound
	data.bound = "" if bound=="frost" else "frost"
	check("frost" in ui.sessions.unfinished(),"An equipment binding alone counts as unfinished")
	ui.sessions.discard("frost")
	check(data.bound==bound,"Discard restores the saved binding")
	ui.sessions.browse("Conditions")
	await process_frame
	check(d.keys.size()>0,"Condition fixture")
	if d.keys:
		await pick(d,d.keys[0])
		check(d.conditions.visible and ui.bar.visible,"Dedicated condition editor")
		await capture("workspace-shared-condition")
		d.conditions.close()
	ui.sessions.open("material_iron")
	await process_frame
	data.rows.material_iron.note = "Ready for review"
	check(ui.save_ids(["material_iron"],true),"Complete definition "+ui.store.issue)
	check(d.publication.service.inspection(data.rows.material_iron.uuid).state=="Confirmed","Value review reused")
	check(not FileAccess.file_exists(lab.project_path),"Completion never publishes")
	external = Book.new(false)
	check(external.read_file(lab.library_path),"Reopen completed draft")
	external.rows[mat].note = "First project edit"
	check(external.save_file(lab.library_path),"Write a change for review")
	ui.review.external()
	external.rows[mat].note = "Another edit during review"
	check(external.save_file(lab.library_path),"Simulate another change during review")
	ui.review.accept()
	check(ui.review.dialog.visible and data.rows[mat].note=="Ready for review","Reject a stale reload without changing the open definition")
	ui.review.dialog.hide()
	lab.queue_free()
	await process_frame
	print("Workspace checks complete, %d failures" % failures)
	quit(int(failures>0))
