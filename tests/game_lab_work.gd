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
	var path: String = "res://.godot/work-ui-" + lab.book.Ids.fresh()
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
	var board = d.work_board
	var flags = book.Work
	var token: String = book.Local.add(book, "frost", "modifiers", {"stat": "bonus_damage"}, "Freezing strike")
	var use: Dictionary = book.Entries.resolve(book, "frost", "modifiers").active.back()
	board.edit("frost", "condition", use)
	check(board.form.visible, "Contextual form opens")
	board.kind_choice.select(1)
	board.kind_choice.item_selected.emit(1)
	board.title_field.text = "Target is frozen"
	board.note.text = "Require a frozen opponent"
	board._save_flag()
	check(flags.blockers(book, "frost").size() == 1, "Request blocks by default")
	flags.assign(book, "frost", "base_damage", "Review damage against heavy armour", false)
	flags.assign(book, "erik", "weapon", "Choose a starting weapon", false)
	flags.assign(book, "steel_axe", "traits", "Axe grip", true, "Traits", "Secure grip")
	flags.assign(book, "frost", "traits", "Use the same grip", true, "Traits", "Secure grip")
	d.redraw_all()
	d.work_button.pressed.emit()
	check(board.visible and flags.list(book).size() == 5, "Project overview")
	await capture("game-lab-work")
	board.grouping.select(2)
	board.draw()
	board.search.text = "Frozen"
	await process_frame
	var request: Dictionary = flags.list(book, "frost")[0]
	board._create(request)
	check(d.category == "Conditions" and not board.visible, "Open independent definition")
	var condition: String = d.selected
	check(book.rows[condition].note == request.flag.note, "Prefill note")
	check(d.save_edits([condition]), "Save requested condition")
	await process_frame
	check(board.offer.visible and board.checkboxes.size() == 1, "Offer to link the new resource")
	board.offer.confirmed.emit()
	board.offer.hide()
	check(book.values(token).condition == condition, "Link nested modifier condition")
	check(flags.list(book).size() == 4, "Resolve only linked flag")
	d.history(true)
	check(book.values(token).condition == "" and flags.list(book).size() == 5, "Undo link and resolution")
	d.history(false)
	var trait_id: String = book.create("Traits", "Secure grip")
	var requests: Array = flags.list(book).filter(func(item): return item.flag.kind == "Traits")
	check(requests.size() == 2, "Two owners request a shared trait")
	check(board.suggest(trait_id, flags.request_key(requests.front().flag)) and board.checkboxes.size() == 2, "Consolidate requests")
	board.offer.hide()
	var before = book.snapshot()
	check(flags.link(book, requests, condition) != "" and book.snapshot() == before, "Atomic rejection")
	check(flags.link(book, requests, trait_id) == "", "Link both")
	check(trait_id in book.values("frost").traits and trait_id in book.values("steel_axe").traits, "Both linked")
	check(flags.list(book).size() == 2 and not flags.blockers(book, "frost"), "Keep reminders")
	check(book.save_file(path), "Persist flags " + book.error)
	check(book.read_file(path) and flags.list(book).size() == 2, "Reload flags")
	var service = d.publication.service
	var blocker: String = flags.assign(book, "frost", "mass", "Check weight", true)
	check(book.save_file(path), "Save blocking reminder")
	service.saved(book.snapshot(), book.store)
	var uuid: String = book.rows.frost.uuid
	check(service.inspection(uuid).missing.size() > 0 and service.review(uuid).problem != "", "Block publication")
	flags.resolve(book, "frost", blocker)
	check(book.save_file(path), "Resolve")
	service.saved(book.snapshot(), book.store)
	var ids := [uuid]
	ids.append_array(service.plan(ids).suggested)
	var issue: String = service.confirm_all(ids)
	check(not issue, "Review flags " + issue)
	issue = service.apply_plan(service.plan(ids))
	check(not issue, "Publish with non-blocking reminders " + issue)
	check(not flags.list(service.release.library) and flags.list(book).size() == 2, "Draft-only metadata")
	print("Outstanding work checks complete, %d failures" % failures)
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
