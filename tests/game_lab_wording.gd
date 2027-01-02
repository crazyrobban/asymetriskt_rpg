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
	var path: String = "res://.godot/wording-" + lab.book.Ids.fresh()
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
	var sections := 0
	for group in d.Navigation.GROUPS.values():
		for kind in group:
			d.browse(kind)
			await process_frame
			check(d.category == kind, "Open " + kind)
			if d.selected:
				check(d.save_entry.tooltip_text.contains("publish separately"), "Explain saving " + kind)
			inspect(d.nav,kind)
			inspect(d.body,kind)
			sections += 1
	print("Browsed %d Game Data categories" % sections)
	d.jump("fx_freeze")
	check(d.field_name("max_stacks") == "Max stacks", "Name the stack limit")
	check(d.Layout.HINTS.max_stacks.contains("oldest"), "Explain what happens at the limit")
	check(d.Layout.HINTS.interval.contains("continuous"), "Explain zero intervals")
	d.jump("frost","Modifiers")
	var modifier = d.modifiers
	modifier.start(d)
	modifier._change_kind("Weapons")
	modifier.value_kind = "Scaled"
	modifier.mod.scale_stat = "strength"
	modifier.mod.scale_owner = "Wielder"
	modifier.folded.calculation = true
	modifier.draw()
	for mode in modifier.Calc.READS:
		var picker = modifier.body.get_node_or_null("StatValueChoice")
		check(picker != null,"Choose a value for Strength")
		if not picker: break
		var index: int = modifier.Calc.READS.find(mode)
		check(picker.get_item_text(index) == modifier.VALUE_NAMES[mode], "Display name for " + mode)
		picker.item_selected.emit(index)
		check(modifier.mod.read_value == mode,"Keep the original calculation key for " + mode)
	modifier.close()
	d.browse("Stacking groups")
	d.intent = "New"
	d._apply_name("Movement Slows")
	var editor = d.stacking
	var preview = editor.preview
	preview.examples.clear()
	preview.add_example("Chilled",40)
	preview.add_example("Frostbound",20)
	preview.expanded = true
	preview.draw()
	await process_frame
	check(preview.outcome.value == 45,"20% at quarter strength adds five points to 40%")
	check(has_text(preview.report,"5.0% added before limits"),"Show the arithmetic using the example inputs")
	preview.examples[1].strength = 12
	preview.calculate()
	check(preview.outcome.value == 43 and has_text(preview.report,"3.0% added before limits"),"Explanation updates with example values")
	editor.data.secondary_rate = 50
	preview.calculate()
	check(preview.outcome.value == 46 and has_text(preview.report,"6.0% added before limits"),"Use the edited percentage")
	check(not has_text(preview.report,"At 25%"),"Keep preset examples out of the current result")
	editor._help()
	check(editor.help.dialog_text.contains("Example with invented values"),"Label invented examples")
	check(editor.help.dialog_text.contains("tags and selections"),"Explain alternatives to creating another group")
	editor.help.hide()
	await process_frame
	inspect(editor.body,"Stacking groups")
	editor.close()
	check(book.snapshot() == before,"Browsing and cancelling previews leaves definitions untouched")
	for page in [4,2,0,1,3]:
		lab.go(page)
		await process_frame
		check(lab.page == page or (page == 0 and lab.browser.choosing),"Open tab %d" % page)
		if page in [1,3] and "--screenshot" in OS.get_cmdline_user_args():
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://.godot/game-lab-" + ("combos" if page == 1 else "playtest") + ".png")
	print("Wording checks complete, %d failures" % failures)
	lab.queue_free()
	await process_frame
	await process_frame
	quit(1 if failures else 0)


func has_text(parent: Node, words: String) -> bool:
	for item in parent.get_children():
		if item is Label and item.text.contains(words): return true
	return false


# Report candidates for visual review. Fonts and intentional ellipses vary by platform.
func inspect(parent: Node, area: String) -> void:
	for item in parent.find_children("*","Label",true,false):
		if not item.is_visible_in_tree() or not item.clip_text or item.autowrap_mode: continue
		if item.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING: continue
		var font: Font = item.get_theme_font("font")
		var px: int = item.get_theme_font_size("font_size")
		if font.get_multiline_string_size(item.text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x > item.size.x + 2:
			print("Check width · ",area," · ",item.text.left(90))
