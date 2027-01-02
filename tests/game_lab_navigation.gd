extends "res://tests/game_lab_weapon_navigation.gd"
## Walk through the actual Library without touching the project or published data.
const Catalog := preload("res://tools/game_lab/library_catalog.gd")


func run() -> void:
	var lab = Lab.instantiate()
	var path := "res://.godot/library-navigation-%s" % OS.get_process_id()
	setup_library(lab,path,true)
	lab.project_path = path+"-published.tres"
	lab.tuning_path = path+".cfg"
	root.add_child(lab)
	current_scene = lab
	await process_frame
	var d = lab.desk
	var n = d.library_nav
	var m = n.menu
	var before: Dictionary = lab.book.snapshot()
	check(n.in_library() and not d.selected and not d.column.visible,"Explicit first choice")
	d.open(true)
	check(d.column.visible and d.side.visible and d.selected==d.actor,"Characters opens its own portrait and list")
	d.open(false)
	check(n.in_library() and not d.selected,"Return to the initial Library")
	check(not d.category_buttons.Statuses.visible and d.category_buttons.Modifiers.visible,"Catalogue visible, planned pages hidden")
	await click_control(m.sections["Base types"])
	check(not d.category_buttons["Weapon types"].visible and d.category_buttons.Weapons.visible,"Independent subsections")
	await click_control(m.sections.Items)
	check(not d.category_buttons.Weapons.visible and d.category_buttons.Stats.visible,"Items can close independently")
	await click_control(m.sections.Items)
	check(not d.category_buttons["Weapon types"].visible and d.category_buttons.Weapons.visible,"Nested fold preserved")
	await click_control(m.sections["Base types"])
	m.settings.get_popup().id_pressed.emit(0)
	check(d.category_buttons.Statuses.visible,"Show planned categories")
	m.settings.get_popup().id_pressed.emit(1)
	check(not m.options.Statuses.visible and d.category_buttons.Statuses.visible,"Independent indicators")
	m.settings.get_popup().id_pressed.emit(1)
	await choose_category(d,"Statuses")
	check(n.intro.visible and n.intro.kind=="Statuses" and not d.column.visible and not d.selected,"Read-only status page")
	await capture("library-statuses")
	await click_control(n.library_button)
	m.settings.get_popup().id_pressed.emit(0)
	check(n.in_library() and not n.intro.visible,"Hiding the current planned category returns to the Library")
	await choose_category(d,"Modifiers")
	check(not d.column.visible and n.intro.toggles.has("Numerical operations"),"No standalone modifier creation")
	await click_control(n.intro.toggles["Numerical operations"])
	await capture("library-modifiers")
	await click_control(n.intro.related.Traits)
	check(d.category=="Traits" and not d.selected and d.column.visible,"Related category opens with no entry")
	await click_control(n.intro.toggles["How is this built?"])
	await capture("library-traits")
	await click_control(n.library_button)
	await choose_category(d,"Materials")
	await pick(d,"material_mithril")
	check(d.selected=="material_mithril" and d.inspector.visible and not d.column.visible and not d.side.visible,"Select material")
	check(n.list_button.caption.text=="Choose a new material" and not d.full.visible and not d.toggle.visible,"Contextual strip replaces old buttons")
	await capture("library-material")
	await click_control(n.list_button)
	await click_control(n.list_pin)
	d.section = "References"
	d.details()
	await pick(d,"material_iron")
	check(d.selected=="material_iron" and d.section=="References" and d.column.visible,"Keep section while comparing entries")
	d.search.text = "mith"
	d.search.text_changed.emit("mith")
	check(d.keys==["material_mithril"] and d.selected=="material_iron","Filtering cannot switch the open entry")
	d.open(true)
	d.open(false)
	check(d.selected=="material_iron" and d.column.visible and d.query=="mith" and d.section=="References","Return from Characters with the same entry, filters and section")
	d.search.text = "no results"
	d.search.text_changed.emit(d.search.text)
	check(n.empty_hint.visible and not d.keys and d.selected=="material_iron","Explain an empty result without changing selection")
	d.search.text = "mith"
	d.search.text_changed.emit(d.search.text)
	await process_frame
	await click_control(n.library_button)
	await choose_category(d,"Effects")
	check(d.category=="Effects" and not d.selected,"Choosing Effects leaves the list unselected")
	await pick(d,d.keys.front())
	var first: String = d.selected
	d.write("amount",23)
	await click_control(n.about_button)
	check(n.about.visible and n.about_page.kind=="Effects","About during editing")
	if n.about.visible:
		n.about_page.related.Conditions.pressed.emit()
		check(n.about_page.kind=="Conditions" and d.selected==first,"Explore a related guide without navigating the draft")
		n.show_about("Formulas")
		n.templates()
		check(d.selected==first and d.category=="Effects" and n.about.visible,"About never opens a template editor over the draft")
		n.about.hide()
	await process_frame
	await pick(d,d.keys[1])
	check(n.draft.visible and d.selected==first,"Protect changed entry on switch")
	n.draft.get_cancel_button().pressed.emit()
	await process_frame
	check(lab.book.values(first).amount==23 and not n.pending.is_valid(),"Stay here keeps local edit")
	await click_control(n.library_button)
	await choose_category(d,"Materials")
	check(n.draft.visible and d.selected==first,"Guard category switch")
	n.draft.get_ok_button().pressed.emit()
	await process_frame
	check(d.category=="Materials" and d.query=="mith" and not d.selected and d.keys==["material_mithril"],"Restore search with no implicit selection")
	check(lab.book.values(first).amount==23,"Keep changes while browsing")
	d.history(true)
	check(lab.book.snapshot()==before,"Navigation leaves undo and content untouched")
	await click_control(n.library_button)
	await choose_category(d,"Weapons")
	await pick(d,"iron_axe")
	var b = lab.builder
	if n.adapter:
		b.open_group("Damage")
		b.fields.base_damage.value = 83
		var about: Button = b.stage.get_children().filter(func(node): return node is Button and node.text=="About weapons").front()
		await click_control(about)
		check(n.about.visible and n.about_page.kind=="Weapons","Weapon About")
		n.about.hide()
		check(b.fields.base_damage.value==83 and b.group=="Damage","About leaves weapon draft intact")
		b.cancel()
	else: check(false,"Weapon adapter registered")
	await process_frame
	n.category("Formulas")
	check(not d.selected and n.intro.visible,"Formula introduction")
	n.templates()
	check(d.inspector.visible and d.body.get_child_count()>1,"Existing formula templates still accessible")
	n.category("Groups")
	check(d.column.visible and not d.selected and d.create_button.visible and not d.create_button.disabled,"Empty collection can be created")
	n.category("Armour")
	await process_frame
	await process_frame
	await pick(d,"mail")
	check(d.selected=="mail","Select armour before following the material link")
	d.jump("material_mithril")
	check(d.selected=="material_mithril" and d.inspector.visible and not n.intro.visible,"Direct references skip introduction")
	d.back()
	check(d.selected=="mail","Return from reference "+str(d.selected))
	m.settings.get_popup().id_pressed.emit(0)
	await click_control(n.library_button)
	if not d.side.visible: await click_control(n.library_button)
	if not n.panels.library_pinned: await click_control(n.library_pin)
	for group in m.sections:
		if m.folded[group]: m.sections[group].pressed.emit()
	await process_frame
	var visited := {}
	for group in Catalog.SECTIONS:
		for kind in Catalog.SECTIONS[group]:
			check(not visited.has(kind),"Register once "+kind)
			visited[kind] = true
			await choose_category(d,kind)
			check(n.intro.kind==kind and n.intro.visible and not d.selected and not d.inspector.visible,"Browse "+kind)
			check(d.column.visible==Catalog.has_entries(kind),"Only supported categories have controls "+kind)
			for other in Catalog.PAGES[kind].related: check(other in Catalog.PAGES,"Valid link "+other)
			if not Catalog.has_entries(kind) or not d.keys: continue
			var index := 0
			while index<d.list.item_count and not d.list.is_item_selectable(index): index += 1
			n.select_row(index)
			await process_frame
			await process_frame
			check(d.selected in d.keys and (d.inspector.visible or b.visible),"Open "+kind)
			check(d.side.visible and d.column.visible and n.list_button.visible,"Both pins "+kind)
			if d.inspector.visible: check(d.inspector.get_global_rect().end.x<=1280,"Fit inspector "+kind)
			if kind=="Effects": await capture("library-pinned")
			if n.adapter: b.cancel()
	check(visited.size()==Catalog.PAGES.size(),"All registered categories reachable")
	check(lab.book.snapshot()==before,"Browsing every category changes no data")
	lab.queue_free()
	await process_frame
	print("Library navigation checks complete, %d categories, %d failures" % [visited.size(),failures])
	quit(int(failures>0))
