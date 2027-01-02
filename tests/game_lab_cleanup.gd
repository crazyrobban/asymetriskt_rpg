extends SceneTree

const Lab := preload("res://tools/game_lab/game_lab.tscn")

var failures := 0
var baseline_orphans: int


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func check_cleanup(step: String) -> void:
	# Wait for queued UI replacements and deferred callbacks to finish.
	await process_frame
	await process_frame
	var detached := Node.get_orphan_node_ids().size() - baseline_orphans
	check(detached == 0, "%s left %d detached nodes" % [step, detached])


func run() -> void:
	var baseline_nodes := get_node_count()
	baseline_orphans = Node.get_orphan_node_ids().size()
	var lab = Lab.instantiate()
	var path: String = "res://.godot/cleanup-" + lab.book.Ids.fresh()
	lab.library_path = path
	lab.project_path = path + "-published.tres"
	lab.local_path = path + ".json"
	lab.tuning_path = path + ".cfg"
	check(preload("res://tests/game_lab_fixtures.gd").library().save_file(path), "Create isolated starter definitions")
	root.add_child(lab)
	current_scene = lab
	await check_cleanup("Starting Game Lab")
	lab.desk.jump("iron_axe")
	var closed_nodes := 0
	for visit in range(1, 6):
		lab.builder.start(lab.book, "Weapons", "iron_axe")
		await check_cleanup("Opening the axe on visit %d" % visit)
		check(lab.builder.visible and lab.builder.id == "iron_axe", "Iron Great Axe opened")
		lab.builder.cancel()
		await check_cleanup("Closing the axe on visit %d" % visit)
		check(not lab.builder.visible, "Cancel closed the editor")
		if visit == 1:
			closed_nodes = get_node_count()
		check(get_node_count() == closed_nodes, "Scene grew on visit %d" % visit)
	lab.go(3)
	await check_cleanup("Entering Playtest")
	check(lab.page == 3 and lab.beta.playtest.rig.body.is_inside_tree(), "Playtest loaded its fighter")
	lab.go(2)
	await check_cleanup("Returning to Game Data")
	# Exit without opening the stacking editor. Its unused preview used to leak.
	lab.queue_free()
	await check_cleanup("Closing Game Lab")
	check(get_node_count() == baseline_nodes, "Game Lab left nodes in the scene tree")
	print("Cleanup checks complete, ", failures, " failures")
	quit(1 if failures else 0)
