extends SceneTree
const PanelScript := preload("res://tools/game_lab/publish_panel.gd")
const Book := PanelScript.Publication.Book
var panel := PanelScript.new()
var failures := 0


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func _initialize() -> void:
	run.call_deferred()


func capture(name: String) -> void:
	await process_frame
	if "--screenshot" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/" + name + ".png")


func run() -> void:
	root.gui_embed_subwindows = true
	root.add_child(panel)
	current_scene = panel
	var book := Book.new(false)
	var path := "res://.godot/approval-ui-" + Book.Ids.fresh()
	book.install(preload("res://tests/game_lab_fixtures.gd").library().snapshot())
	book.store = Book.Project.new()
	book.rows.erik.fields.weapon = "frost"
	check(book.save_file(path), "Create isolated copy")
	var service := panel.service
	service.open(path + "-published.tres")
	service.saved(book.snapshot(), book.store)
	var frost: String = book.rows.frost.uuid
	var erik: String = book.rows.erik.uuid
	var steel: String = book.rows.steel_axe.uuid
	panel.show_entry(frost)
	var dialog := panel.dialog
	panel.values.pressed.emit()
	check(dialog.visible and dialog.get_ok_button().disabled, "Approval requires a deliberate selection")
	check(dialog.checks.all(func(item): return not item.get_text(0).is_empty()), "Visible field labels")
	dialog._all(true)
	check(not dialog.get_ok_button().disabled, "Selection enables approval")
	check(dialog.outline.get_root().get_first_child().is_checked(0), "All pending values select the whole item")
	await capture("game-lab-review")
	dialog.hide()
	check(service.inspection(frost).state != "Confirmed", "Cancelled review has no side effects")
	panel.bulk.pressed.emit()
	dialog._all(true)
	dialog.confirmed.emit()
	check(not dialog.visible and service.inspection(frost).state == "Confirmed", "Initial bulk review")
	panel.queue = [erik, steel]
	panel._filter()
	panel.action.pressed.emit()
	check(dialog.preview.paths.has(frost), "Frostbite is required")
	dialog._include()
	check(not dialog.get_ok_button().disabled, "Batch can be published after including requirements")
	dialog.confirmed.emit()
	panel.show_entry(frost)
	check(not panel.remove.disabled, "Unpublish is available")
	panel.remove.pressed.emit()
	check(dialog.get_ok_button().disabled, "Erik needs a replacement")
	var row := dialog.outline.get_root().get_first_child()
	check(row.get_metadata(0) == erik, "Impact overview identifies Erik")
	var options: Array = row.get_metadata(2)
	row.set_range(2, options.find(steel))
	dialog._choose_replacement(row)
	await process_frame
	await capture("game-lab-unpublish")
	check(not dialog.get_ok_button().disabled and service.live.has(frost), "Preview replacement before removal")
	dialog.confirmed.emit()
	check(not service.live.has(frost) and service.working.values("erik").weapon == "steel_axe", "Confirm assisted removal")
	panel.queue_free()
	await process_frame
	print("Review UI checks complete, %d failures" % failures)
	quit(int(failures > 0))
