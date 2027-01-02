extends "res://tests/game_lab_weapon_navigation.gd"
## Exercise the same flat starter library as Game Data without the extra fixture axes.
const Book := preload("res://game_data/library.gd")
const Assignments := Book.Assignments


func definitions() -> void:
	var book := Book.new()
	check(book.validate()=="","Starter library validates")
	check(book.ids("Weapons")==["frost"] and book.ids("Weapon types")==["great_axe"],"Single item and type")
	check(book.lineage("frost")==["great_axe","frost"] and book.values("frost").base_damage==117,"Direct damage")
	check(book.slots("frost").has("frost_nova") and "fx_freeze" not in book.slots("frost").parry.fields.effects,"Frost nova without automatic parry freeze")
	for actor in book.ids("Characters"): check(book.values(actor).weapon=="frost","Valid equipment")
	check(not book.create("Weapon types","Nested","","great_axe") and not book.create("Weapons","Nested","","frost"),"No nested types or weapons")
	var copy := book.create("Weapons","Rime","frost")
	check(book.rows[copy].uuid!=book.rows.frost.uuid and book.rows[copy].parent=="great_axe","Distinct identity, same type")
	book.edit_field(copy,"base_damage",140)
	book.edit_field("great_axe","base_damage",120)
	check(book.values(copy).base_damage==140 and book.values("frost").base_damage==120,"Only inherited values follow changes")
	book.edit_field(copy,"base_damage",120)
	check(not book.customised(copy,"base_damage"),"Revert to inheritance")
	var second := book.create("Weapon types","Broad axe","great_axe")
	book.rows[copy].parent = second
	check(book.training_for(copy)=="great_axe_training" and book.proficiency("erik",second)==90,"Shared proficiency across types")
	book.rows[second].fields.training = book.create("Weapon proficiencies","Broad axes")
	check(book.proficiency("erik",second)==0 and book.proficiency("erik","great_axe")==90,"Independent scores")
	var invalid := book.snapshot()
	invalid.rows[copy].fields.training = "great_axe_training"
	check(not book.restore_data(invalid),"Weapon cannot choose proficiency")
	invalid = book.snapshot()
	invalid.rows[second].parent = "great_axe"
	check(not book.restore_data(invalid) and book.rows[second].parent=="","Reject invalid type atomically")
	var condition := book.create("Conditions","Ready")
	book.edit_field("frost","unlock_heavy",condition)
	book.edit_field("frost","slot_heavy","Disabled")
	check(not book.slots("frost").has("heavy") and book.slots("frost",true).heavy.condition==condition,"Retain disabled assignment and condition")
	var set_id := Assignments.save_as(book,"frost","Winter")
	check(book.rows[set_id].moves.has("heavy") and not book.rows[set_id].fields and book.rows.frost.fields.get("moveset")==null,"Export assignments alone without relinking")
	book.reset_field("frost","slot_heavy")
	Assignments.detach(book,"frost")
	book.rows.axe_set.moves.erase("heavy")
	check(book.slots("frost").has("heavy") and not book.slots(copy).has("heavy"),"Independent snapshot")
	Assignments.follow(book,"frost",set_id,false)
	check(book.slots("frost").heavy.source==set_id and book.slots("frost").heavy.condition==condition,"Follow set, retain availability")
	book.rows[set_id].moves["special"] = {"skill":"heavy"}
	check(not Assignments.issues(book,"frost").is_empty(),"Reject duplicate active skill")
	book.rows[set_id].moves.erase("special")
	check(book.assign_motion("frost","heavy","greataxe_heavy_1"),"Local animation")
	check(book.assign_pool("frost","heavy",["greataxe_heavy_1","greataxe_heavy_0"]),"Set a local animation pool")
	check(not book.assign_pool("frost","heavy",["greataxe_heavy_1","dodge_motion"]),"Reject incompatible variation")
	var incompatible := book.create("Movesets","Invalid")
	book.rows[incompatible].moves["heavy"] = {"skill":"bash"}
	var before: Dictionary = book.rows.frost.duplicate(true)
	check(not Assignments.follow(book,"frost",incompatible,false) and before==book.rows.frost,"Refuse incompatible set without losing local assignments")
	book.rows.erase(incompatible)
	var roundtrip := Book.new(false)
	check(roundtrip.restore_data(Book.Ids.new().encode(book.data())),"Restore assignments "+roundtrip.error)
	check(roundtrip.slots("frost").heavy.fields.variations==["greataxe_heavy_0"],"Pool survives UUID round trip")


func run() -> void:
	definitions()
	var lab = Lab.instantiate()
	var path := "res://.godot/item-check-"+Book.Ids.fresh()
	lab.library_path = path
	lab.project_path = path+"-published.tres"
	lab.local_path = path+".json"
	lab.tuning_path = path+".cfg"
	check(Book.new().save_file(path),"Private flat library")
	root.add_child(lab)
	current_scene = lab
	await process_frame
	var d = lab.desk
	var ui = lab.workspace
	await choose_category(d,"Weapons")
	await pick(d,"frost")
	lab.builder.open_group("Skills")
	await capture("items-skills")
	lab.builder.fields.save_moveset.pressed.emit()
	var dialog: ConfirmationDialog = lab.builder.get_children().filter(func(node): return node is ConfirmationDialog and node.visible).front()
	var name_input: LineEdit = dialog.find_children("*","LineEdit",true,false).front()
	name_input.text = "Winter style"
	name_input.text_changed.emit(name_input.text)
	dialog.confirmed.emit()
	dialog.hide()
	await process_frame
	check("winter_style" in ui.sessions.unfinished() and ui.save_ids(["winter_style"]),"Save a reusable moveset separately")
	check(lab.book.rows.has("winter_style") and not lab.book.rows.frost.fields.has("moveset"),"Saving the set keeps Frostbite linked to Great Axe")
	lab.builder.fields.inherit_moveset.button_pressed = false
	check(lab.builder.work.rows.frost.fields.moveset=="" and lab.builder.work.slots("frost").has("heavy"),"Detach without losing attacks")
	Assignments.follow(lab.builder.work,"frost","",true)
	lab.builder.open_group("Damage")
	ui.support.toggle("Calculation")
	ui.support.set_pin(1)
	for value in [130,150]:
		ui.sessions.open("great_axe")
		await process_frame
		d.write("base_damage",value)
		await click_control(ui.commands.save)
		await process_frame
		var totals: Dictionary = ui.support.preview_totals
		if value==130:
			check(totals.current==130,"Pinned Frostbite follows saved type")
			ui.sessions.open("frost")
			await process_frame
			lab.builder.open_group("Damage")
			lab.builder.fields.base_damage.value = 100
		else:
			check(totals.current==100 and totals.saved==150 and totals.get("inherited")==150,"Show current, saved and restored damage")
			await capture("items-pinned")
	check(not FileAccess.file_exists(lab.project_path),"Saving draft never publishes")
	print("Item revision checks complete, %d failures" % failures)
	quit(int(failures>0))
