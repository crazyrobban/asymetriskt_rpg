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
	var path: String = "res://.godot/stat-ui-" + lab.book.Ids.fresh()
	lab.library_path = path
	lab.local_path = path + ".json"
	lab.project_path = path + "-published.tres"
	lab.tuning_path = path + ".cfg"
	var book = lab.bridge.Book.new(false)
	check(book.read_file(book.Project.ROOT), "Read baseline")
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
	d.jump("frost", "Stats")
	check(d.body.find_children("*", "SpinBox", false, false).size() == 2 and book.snapshot() == before, "Native damage and weight without edits")
	var damage: String = book.Owners.register_field(book, "Weapons", "base_damage")
	book.Owners.register_field(book, "Weapons", "mass")
	d.jump("frost", "Stats")
	var actor = d.body.find_children("*", "OptionButton", false, false)[0]
	actor.item_selected.emit(1 + book.ids("Characters").find("erik"))
	check(d.stat_editor.actor == "erik" and book.values("erik").weapon == "steel_axe", "Select Erik without equipping")
	d.stat_editor._bonus(d, "Wielder", ["bonus_damage"])
	d.choice.confirmed.emit()
	d.choice.hide()
	await process_frame
	var amount = d.body.find_children("*", "SpinBox", false, false)[0]
	amount.value = 20
	await process_frame
	check(d.Stats.new(book).attack("erik", "frost", "heavy").damage == 120, "Edit a local bonus")
	await capture("game-lab-stats")
	d.stat_editor._remove_bonus(d, book.values("frost").modifiers.back())
	await process_frame
	var spin = d.body.find_children("*", "SpinBox", false, false)[0]
	spin.value = 112
	await process_frame
	check(book.Owners.resolve(book, "frost", damage).base == 112, "Edit linked base")
	for button in d.body.get_children():
		if button is Button and button.text == "Reset":
			button.pressed.emit()
			break
	await process_frame
	check(book.Owners.resolve(book, "frost", damage).base == 100, "Reset linked base")
	var stat: String = book.create("Stats", "Frost charge")
	d.stat_editor.advanced = true
	d.jump(stat, "Stat rules")
	var menus = d.body.find_children("*", "OptionButton", false, false)
	check(menus.size() >= 6, "Show owner categories")
	menus[2].item_selected.emit(2)
	await process_frame
	check(book.Owners.mode(book, stat, "Characters") == "Optional", "Change ownership mode")
	d.jump("erik", "Stats")
	d.jump("frost", "Stats")
	check(d.section == "Stats", "Stats tab available on both types")
	print("Stat editor checks complete, %d failures" % failures)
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
