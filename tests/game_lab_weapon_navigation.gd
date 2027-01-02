extends "res://tests/game_lab_weapons.gd"
## Use the real Game Data list, including a click on the preselected row.


func pick(d, key: String) -> void:
	var index: int = d.keys.find(key)
	check(index >= 0,"Missing list item "+key)
	if index<0: return
	var rect: Rect2 = d.list.get_item_rect(index,true)
	await click_at(d.list.global_position+rect.get_center()+Vector2(0,8))
	await process_frame


func run() -> void:
	var lab = Lab.instantiate()
	var path := "res://.godot/weapon-navigation-%s" % OS.get_process_id()
	setup_library(lab,path)
	lab.project_path = path+"-published.tres"
	lab.tuning_path = path+".cfg"
	root.add_child(lab)
	current_scene = lab
	await process_frame
	var d = lab.desk
	var b = lab.builder
	var nav = d.weapon_nav
	var first: String = d.selected
	await pick(d,first)
	check(b.visible and b.id==first and nav.active,"Click highlighted weapon to open editor")
	if not nav.active:
		quit(1)
		return
	check(not d.side.visible and not d.column.visible and b.guide.visible,"Selecting a weapon makes room for the guide")
	await click_control(nav.library_button)
	await click_control(d.category_buttons.Weapons)
	check(not d.side.visible and d.column.visible,"Selecting Weapons keeps only the list")
	await pick(d,"iron_axe")
	check(b.id=="iron_axe" and d.selected==b.id and b.group=="Physical","Click another weapon to edit")
	check(not d.column.visible and not d.side.visible and not d.inspector.visible and lab.header.visible,"Keep editor and Game Lab tabs")
	check(b.guide.visible and not nav.guide_button.visible,"Field guide appears automatically")
	await click_control(b.section_headers.ABILITIES)
	await click_control(b.section_headers.PROPERTIES)
	check(not b.markers.Identity.visible and not b.markers.Skills.visible and b.markers.Stats.visible,"Fold groups independently")
	check(b.group=="Physical" and b.fields.has("mass"),"Folding the active group keeps the page")
	await click_control(b.section_headers.PROPERTIES)
	check(b.markers.Identity.visible and not b.markers.Skills.visible,"Reopen one group only")
	await click_control(b.section_headers.ABILITIES)
	await capture("weapon-navigation")
	await click_control(b.markers.Requirements)
	check(b.group=="Requirements","Open real requirements page")
	await click_control(b.fields.new_requirement)
	check(b.rule_editor.visible and b.rule_editor.compact,"Open the condition editor from the list")
	b.rule_editor.close()
	await click_control(nav.list_button)
	await click_control(nav.list_pin)
	check(nav.panels.list_pinned and not nav.panels.library_pinned,"Pin just the weapon list")
	await click_control(nav.guide_button)
	check(b.guide.visible and not d.column.visible,"Show guide")
	await click_control(nav.guide_button)
	check(d.column.visible and not d.side.visible and b.group=="Requirements","Restore panes and draft")
	await click_control(b.markers.Damage)
	var old: float = b.fields.base_damage.value
	b.fields.base_damage.value = old+7
	await click_control(b.section_headers.PROPERTIES)
	check(b.section_headers.PROPERTIES.text.ends_with("•") and b.fields.base_damage.value==old+7,"Folding retains edits and marks the group")
	await click_control(b.section_headers.PROPERTIES)
	d.search.text = "Frost"
	d.search.text_changed.emit("Frost")
	await process_frame
	check(d.keys==["frost"] and b.id=="iron_axe","Filtering leaves draft open")
	await pick(d,"frost")
	check(nav.prompt.visible and b.id=="iron_axe" and d.column.visible,"Guard unsaved draft before switch")
	nav.prompt.get_cancel_button().pressed.emit()
	await process_frame
	check(not nav.prompt.visible and b.fields.base_damage.value==old+7,"Keep editing preserves the local change")
	await pick(d,"frost")
	nav.prompt.custom_action.emit("discard")
	await process_frame
	check(b.id=="frost" and b.group=="Damage" and lab.book.values("iron_axe").base_damage==old,"Discard leaves original intact")
	check(d.column.visible and not d.side.visible and not b.guide.visible,"Pinned list stays open")
	await click_control(b.section_headers.ADDITIONAL)
	await capture("weapon-navigation-filtered")
	b.open_group("Damage")
	var initial: float = b.fields.base_damage.value
	b.fields.base_damage.value = initial+3
	b.next_button.pressed.emit()
	await process_frame
	check(b.visible and b.id=="frost" and b.group=="Damage" and d.query=="Frost","Save stays on weapon and preserves search")
	d.search.clear()
	d.search.text_changed.emit("")
	await process_frame
	b.fields.base_damage.value = initial+5
	await pick(d,"iron_axe")
	nav.prompt.get_ok_button().pressed.emit()
	await process_frame
	check(b.id=="iron_axe" and lab.book.values("frost").base_damage==initial+5,"Save then switch")
	check(b.group=="Damage" and not b.markers.Stats.visible and d.column.visible,"Keep section, folded groups and pins")
	await click_control(nav.library_button)
	await click_control(nav.library_pin)
	await pick(d,"iron_axe")
	check(d.column.visible and d.side.visible and b.group=="Damage","Both pins also apply to already selected row")
	var loaded = lab.bridge.Book.new(false)
	check(loaded.read_file(lab.library_path) and loaded.values("frost").base_damage==initial+5,"Persist to private library")
	b.open_group("Identity")
	enter_name(b,"")
	await pick(d,"frost")
	nav.prompt.get_ok_button().pressed.emit()
	await process_frame
	check(b.visible and b.id=="iron_axe" and b.name_field.text=="" and not nav.pending.is_valid(),"Failed validation keeps the draft on screen")
	enter_name(b,lab.book.title("iron_axe"))
	d.search.text = "iron"
	d.search.text_changed.emit("iron")
	await click_control(d.category_buttons.Armour)
	check(not b.visible and d.category=="Armour" and d.inspector.visible,"Return to another category")
	await click_control(d.category_buttons.Weapons)
	check(b.visible and b.id==d.selected,"Weapons category opens the new interface")
	check(d.side.visible and d.column.visible and d.search.text=="iron" and not b.markers.Stats.visible,"Return to pins, group folds and search")
	await click_control(nav.list_pin)
	await pick(d,"iron_axe")
	check(d.side.visible and not d.column.visible,"Library can stay pinned alone")
	await click_control(nav.library_pin)
	await click_control(nav.list_button)
	await pick(d,"iron_axe")
	check(not d.column.visible and not d.side.visible and b.guide.visible,"Unpinning restores automatic collapse")
	await click_control(nav.list_button)
	check(d.search.text=="iron" and d.keys==["iron_axe"],"Search remains after showing panel")
	d.search.clear()
	d.search.text_changed.emit("")
	var tools: Button = b.stage.get_children().filter(func(node): return node is Button and node.text=="Library tools").front()
	await click_control(tools)
	check(not nav.active and d.inspector.visible and d.section=="Properties","Inspect the selected weapon from Library tools")
	# Enough rows to scroll and a real filter. Track the on-screen position
	# across a click, a manual toggle and a trip to a different category.
	for i in 20:
		lab.book.create("Weapons","Practice axe %02d" % i,"iron_axe")
	d.redraw_all()
	select_option(d.grip_filter,2)
	await process_frame
	await process_frame
	var bar: VScrollBar = d.list.get_v_scroll_bar()
	bar.value = 230
	await process_frame
	var offset := bar.value
	var point := Vector2(63,147)
	var expected: String = d.keys[d.list.get_item_at_position(point)]
	check(offset>100,"Test a scrolled list")
	await click_at(d.list.global_position+point)
	await process_frame
	check(b.id==expected and not d.column.visible,"Choose from a scrolled list")
	await click_control(nav.list_button)
	await process_frame
	check(bar.value==offset and d.grip_filter.selected==2,"Reopen at the same offset and filter "+str(bar.value)+" vs "+str(offset))
	await click_control(nav.list_button)
	await click_control(nav.list_button)
	check(bar.value==offset,"Toggle without losing scroll")
	await click_control(nav.library_button)
	await click_control(d.category_buttons.Armour)
	await click_control(d.category_buttons.Weapons)
	await process_frame
	check(bar.value==offset and d.grip_filter.selected==2 and b.id==expected,"Return to scrolled category "+str(bar.value)+" vs "+str(offset))
	await click_control(nav.list_pin)
	var next_point := point+Vector2(0,55)
	var next_id: String = d.keys[d.list.get_item_at_position(next_point)]
	await click_at(d.list.global_position+next_point)
	await process_frame
	check(next_id!=expected and b.id==next_id and bar.value==offset,"Switch weapons at the same list position")
	b.open_group("Damage")
	await process_frame
	b.fields.base_damage.value += 1
	b._save()
	await process_frame
	await process_frame
	check(b.visible and b.id==next_id and bar.value==offset and b.group=="Damage","Save without losing scroll or current page")
	await click_control(lab.tabs[4])
	check(not b.visible and d.characters,"Main navigation works")
	lab.queue_free()
	await process_frame
	print("Weapon navigation checks complete, %d failures" % failures)
	quit(int(failures>0))
