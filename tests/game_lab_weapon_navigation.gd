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
	await pick(d,"iron_axe")
	check(b.id=="iron_axe" and d.selected==b.id and b.group=="Physical","Click another weapon to edit")
	check(d.column.visible and d.side.visible and not d.inspector.visible and lab.header.visible,"Keep both lists and Game Lab tabs")
	await capture("weapon-navigation")
	await click_control(b.markers.Requirements)
	check(b.group=="Requirements","Open real requirements page")
	await click_control(b.fields.new_requirement)
	check(b.rule_editor.visible and b.rule_editor.compact,"Open the condition editor from the list")
	b.rule_editor.close()
	await click_control(nav.library_button)
	check(not d.side.visible and d.column.visible,"Collapse Library")
	await click_control(nav.guide_button)
	check(b.guide.visible and not d.column.visible,"Show guide")
	await click_control(nav.guide_button)
	check(d.column.visible and not d.side.visible and b.group=="Requirements","Restore panes and draft")
	await click_control(nav.library_button)
	await click_control(b.markers.Damage)
	var old: float = b.fields.base_damage.value
	b.fields.base_damage.value = old+7
	d.search.text = "Frost"
	d.search.text_changed.emit("Frost")
	await process_frame
	check(d.keys==["frost"] and b.id=="iron_axe","Filtering leaves draft open")
	await pick(d,"frost")
	check(nav.prompt.visible and b.id=="iron_axe","Guard unsaved draft before switch")
	nav.prompt.get_cancel_button().pressed.emit()
	await process_frame
	check(not nav.prompt.visible and b.fields.base_damage.value==old+7,"Keep editing preserves the local change")
	await pick(d,"frost")
	nav.prompt.custom_action.emit("discard")
	await process_frame
	check(b.id=="frost" and b.group=="Damage" and lab.book.values("iron_axe").base_damage==old,"Discard leaves original intact")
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
	var loaded = lab.bridge.Book.new(false)
	check(loaded.read_file(lab.library_path) and loaded.values("frost").base_damage==initial+5,"Persist to private library")
	b.open_group("Identity")
	enter_name(b,"")
	await pick(d,"frost")
	nav.prompt.get_ok_button().pressed.emit()
	await process_frame
	check(b.visible and b.id=="iron_axe" and b.name_field.text=="" and not nav.pending.is_valid(),"Failed validation keeps the draft on screen")
	enter_name(b,lab.book.title("iron_axe"))
	await click_control(d.category_buttons.Armour)
	check(not b.visible and d.category=="Armour" and d.inspector.visible,"Return to another category")
	await click_control(d.category_buttons.Weapons)
	check(b.visible and b.id==d.selected,"Weapons category opens the new interface")
	var tools: Button = b.stage.get_children().filter(func(node): return node is Button and node.text=="Library tools").front()
	await click_control(tools)
	check(not nav.active and d.inspector.visible and d.section=="Properties","Inspect the selected weapon from Library tools")
	await pick(d,d.selected)
	await click_control(lab.tabs[4])
	check(not b.visible and d.characters,"Main navigation works")
	lab.queue_free()
	await process_frame
	print("Weapon navigation checks complete, %d failures" % failures)
	quit(int(failures>0))
