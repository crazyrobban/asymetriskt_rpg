extends SceneTree
const Book := preload("res://game_data/library.gd")
const Store := Book.Store
const Ids := Book.Ids
const Rules := preload("res://game_data/game_rules.gd")
const Lab := preload("res://tools/game_lab/game_lab.tscn")
var failed := 0
var root_path := "res://.godot/storage-" + Ids.fresh()


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		failed += 1
		push_error(message)


func run() -> void:
	var project := Book.new()
	check(project.read_file(Book.Project.ROOT), "Discover project definitions " + project.error)
	var book := Book.new()
	if "--verify-baseline" in OS.get_cmdline_user_args():
		check(project.data() == book.data(), "Exact starter definitions, UUIDs and links")
		for key in book.ids("Weapons"):
			check(project.slots(key) == book.slots(key) and project.slots(key).keys() == book.slots(key).keys(), "Axe moves and order")
	preload("res://tests/game_lab_fixtures.gd").add_examples(book)
	var uuid_set := {}
	for key in book.rows:
		var uuid: String = book.rows[key].uuid
		check(uuid == Ids.original(key) and not uuid_set.has(uuid), "Stable unique ID " + key)
		uuid_set[uuid] = true
	check(book.validate().is_empty(), "Starter library is valid")
	preload("res://tests/game_lab_fixtures.gd").add_armour(book)
	var one := book.create("Materials", "Moonsteel", "material_mithril")
	var other := book.create("Materials", "Moonsteel", one)
	var piece := book.create("Armour", "Royal plate", "", "mail")
	book.rows[piece].fields.material = one
	book.rows[piece].fields.armour_type = "construction_plate"
	book.rows.hero.fields.armour = [piece]
	book.rows[one].fields.traits = ["strong"]
	book.rows[one].fields.effects = ["parry_energy"]
	var first: String = book.rows[one].uuid
	var independent := Book.new()
	var same_key := independent.create("Materials", "Moonsteel")
	check(one == same_key and first != independent.rows[same_key].uuid, "Independent creators with identical labels")
	var removed: String = book.rows[other].uuid
	check(first != book.rows.material_mithril.uuid and first != book.rows[other].uuid, "Duplicates have fresh IDs")
	book.rows[one].title = "Renamed material"
	check(book.remove(other), "Unused duplicate removable")
	var replacement := book.create("Materials", "Moonsteel")
	check(replacement == other and book.rows[replacement].uuid not in [first, removed], "A new record never borrows an ID")
	check(not book.remove(one), "Linked definition cannot be deleted")
	book.bound = "executioner"
	book.npcs = {"raider": {"max_health": 245}}
	book.rows.mastery.weights = {"execution": 15}
	book.rows.hero.note = "heavy"
	check(book.assign_motion("iron_axe", "heavy", "greataxe_heavy_1"), "Local animation assignment")
	check(book.validate() == "", book.validate())
	round_trip(book, piece, one)
	await backup_import(book, piece, one)
	print("Storage checks complete, %d failures" % failed)
	quit(int(failed > 0))


func round_trip(book: Book, piece: String, one: String) -> void:
	var profile := root_path + ".json"
	var index := Store.index_path(profile)
	check(book.save_file(profile), "Save local definitions " + book.error)
	if book.error: return
	var snapshot := book.snapshot()
	var catalog := Store._load(index, "catalogue")
	check(catalog.files.size() == book.rows.size() + 1, "Each definition and NPC change in its own file")
	var disk := Store.new().read(index)
	var records := {}
	for row in disk.definitions: records[row.internal_name] = row
	check(disk.bound == records.executioner.uuid, "Bound weapon uses UUID")
	check(records[piece].fields.material == records[one].uuid and records[piece].parent == records.mail.uuid, "Armour links and parent")
	check(records.hero.fields.armour == [records[piece].uuid] and records.hero.note == "heavy", "References migrate, free text stays intact")
	check(records.erik.scores.has(records.great_axe_training.uuid) and records.mastery.weights.has(records.execution.uuid), "Keyed proficiency and weight links")
	check(records.heavy_profile.levels[3].always == [records.crushing_strike.uuid], "Proficiency level links")
	check(records.iron_axe.moves.heavy.for_skill == records.heavy.uuid and records.iron_axe.moves.heavy.motion == records.greataxe_heavy_1.uuid, "Motion and associated skill")
	check(records.axe_set.moves.heavy.skill == records.heavy.uuid and records.executioner.action_settings.heavy.patch.effects[1] == [records.dot_bleed.uuid], "Slot name, skill and patch")
	var copy := Book.new()
	check(copy.read_file(profile) and copy.data() == snapshot, "Round trip all definitions and references")
	check(copy.slots("iron_axe").keys() == book.slots("iron_axe").keys(), "Preserve slot order")
	book.rows[one].title = "Moonsteel"
	check(book.save_file(profile), "Rename and save")
	var after := Store._load(index, "catalogue")
	var different := []
	for uuid in catalog.files:
		if catalog.files[uuid] != after.files[uuid]: different.append(uuid)
	check(different == [book.rows[one].uuid], "Rewrite just one definition")
	check(not copy.save_file(profile), "Block stale writes")
	check(copy.read_file(profile) and copy.values(piece).material == one and copy.rows[one].uuid == snapshot.rows[one].uuid, "Rename keeps ID and links")
	var known := copy.snapshot()
	var invalid := disk.duplicate(true)
	invalid.definitions[1].uuid = invalid.definitions[0].uuid
	check(not copy.restore_data(invalid) and copy.data() == known, "Reject duplicate UUID atomically")
	invalid = disk.duplicate(true)
	invalid.bound = Ids.fresh()
	check(not copy.restore_data(invalid) and copy.data() == known, "Reject unresolved UUID atomically")
	var published := root_path + "-project.tres"
	check(book.save_file(published), "Publish UUID snapshot")
	var published_data := Store._load(published, "library")
	copy = Book.new(false)
	check(published_data.has("definitions") and copy.restore_data(published_data) and copy.data() == known, "Published resource reload")
	Rules._load_publication(published)
	check(Rules.damage(1, 0) == 216 and Rules.timing(1).size() == 6, "Published gameplay bindings")
	book.rows[one].uuid = book.rows.hero.uuid
	check(not book.save_file(profile) and not book.save_file(published), "Reject invalid writes")
	check(copy.read_file(profile) and copy.data() == known and Store._load(published, "library") == published_data, "Last good files survive")
	book.install(known.duplicate(true))


func independent_additions(lab) -> void:
	var book: Book = lab.book
	var path: String = lab.library_path
	var published := FileAccess.get_sha256(lab.project_path)
	lab.desk.reload_project()
	check(book.rows.hero.note == "Another editor", "Refresh includes the concurrent edit")
	var before := book.snapshot()
	var paths: Dictionary = book.store._fingerprints.duplicate()
	# Two independent creators pick the same internal names. Simulate Git
	# bringing in the new files together, including crossed sort orders.
	for cost in [44, 60]:
		var branch := Book.new(false)
		branch.install(before.duplicate(true))
		var skill := branch.create("Skills", "Freezing cleave", "heavy")
		var weapon := branch.create("Weapons", "Snowfall", "", "heavy_axe")
		branch.rows[weapon].fields.base_damage = cost
		branch.rows[skill].fields.cost = cost
		branch.rows[weapon].moves["unique"] = {"skill": skill}
		var payload := Ids.new().encode(branch.data())
		for record in payload.definitions:
			if record.internal_name not in [skill, weapon]: continue
			var file := path.path_join(record.kind.to_snake_case()).path_join(record.uuid + ".tres")
			check(Store._save(file, "definition", record), "Write independent " + record.kind)
	check(not book.save_file(path), "Reject stale project save")
	lab.desk.reload_project()
	check(not FileAccess.file_exists(path.path_join("index.tres")) and book.rows.size() == before.rows.size() + 4, "Automatic discovery with no index")
	var links := {}
	for key in book.ids("Weapons"):
		if book.title(key) != "Snowfall": continue
		var linked: String = book.slots(key).unique.skill
		check(book.values(linked).cost == book.values(key).base_damage, "Each weapon keeps its own skill")
		links[book.rows[key].uuid] = book.rows[linked].uuid
	check(links.size() == 2 and links.values()[0] != links.values()[1], "Different identities survive a merge")
	check(book.save_file(path), "Save after discovery")
	for file in paths:
		check(book.store._fingerprints.get(file) == paths[file], "Keep unrelated file " + file)
	var original: String = book.rows.iron_axe.uuid
	book.rows.iron_axe.title = "An edited axe"
	book.bound = "iron_axe"
	check(book.save_file(path), "Update weapon and binding")
	var fresh := Book.new()
	check(fresh.read_file(path) and fresh.bound == "iron_axe" and fresh.rows.iron_axe.uuid == original, "Binding moves with its definition")
	check(fresh.rows.iron_axe.title == "An edited axe" and FileAccess.file_exists(path.path_join("weapons/" + original + ".tres")), "Rename keeps path")
	check(FileAccess.get_sha256(lab.project_path) == published, "No automatic publication")
	var bad := path.path_join("weapons/" + Ids.fresh() + ".tres")
	var saved := fresh.snapshot()
	check(Store._save(bad, "definition", {"uuid": original, "kind": "Weapons", "internal_name": "other"}), "Write mismatched fixture")
	check(not fresh.read_file(path) and fresh.data() == saved and not fresh.save_file(path), "Invalid checkout cannot replace working data")


func backup_import(book: Book, piece: String, one: String) -> void:
	var lab = Lab.instantiate()
	var base := root_path + "-backup"
	lab.local_path = base + ".json"
	lab.library_path = base + "-project"
	check(preload("res://tests/game_lab_fixtures.gd").library().save_file(lab.library_path), "Isolated project library")
	lab.project_path = base + "-published.tres"
	lab.tuning_path = base + ".cfg"
	check(book.save_file(lab.project_path), "Published fixture")
	var published := FileAccess.get_sha256(lab.project_path)
	var obsolete := base + "-raw.json"
	var file := FileAccess.open(obsolete, FileAccess.WRITE)
	file.store_string(JSON.stringify({"version": 6, "rows": {}}))
	file.close()
	var digest := FileAccess.get_sha256(obsolete)
	var before := book.snapshot()
	check(not Store.exists(obsolete) and not book.read_file(obsolete), "Ignore obsolete raw JSON profiles")
	check(book.data() == before and FileAccess.get_sha256(obsolete) == digest, "Retired profiles leave both copies intact")
	var hashes := {}
	for suffix in ["", "-2", "-3"]:
		var path: String = base + suffix + ".json"
		var backup := Book.new(false)
		backup.install(book.snapshot())
		check(backup.save_file(path), "Indexed backup " + suffix)
		hashes[path] = FileAccess.get_sha256(Store.index_path(path))
	root.add_child(lab)
	current_scene = lab
	await process_frame
	var loaded := Book.new()
	check(not lab.book.rows.has(one), "Neither local profiles nor published data shadow project definitions")
	lab.desk.get_node("Backups").pressed.emit()
	check(lab.desk.backups.visible, "Private backup menu opens")
	lab.desk.backups.hide()
	lab.desk.backups.id_pressed.emit(0)
	check(lab.desk.transfer.visible and not lab.desk.transfer.include_changes.button_pressed, "Review backup contents before importing")
	if "--screenshot" in OS.get_cmdline_user_args():
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/game-lab-import.png")
	lab.desk.transfer.include_changes.button_pressed = true
	lab.desk.transfer.apply_button.pressed.emit()
	check(lab.book.rows.has(one) and lab.book.values(piece).material == one and lab.book.bound == book.bound, "Import backup contents, references and binding")
	for suffix in ["", "-2", "-3"]:
		var path: String = base + suffix + ".json"
		check(FileAccess.get_sha256(Store.index_path(path)) == hashes[path], "Import leaves original intact " + suffix)
		check(loaded.read_file(path) and loaded.data() == book.data(), "Backup keeps every definition and link " + suffix)
		check(loaded.read_file(path) and loaded.rows[one].uuid == book.rows[one].uuid, "Repeated load preserves ID")
	var desk = lab.desk
	desk.jump(one)
	desk.section = "References"
	desk.details()
	desk.body.get_node("TechnicalInfo").pressed.emit()
	check(desk.technical_open, "Definition ID panel")
	if "--screenshot" in OS.get_cmdline_user_args():
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/game-lab-identity.png")
	lab.book.rows.hero.note = "Unrelated unsaved note"
	desk.nav.get_node("EditArmour").pressed.emit()
	var editor = lab.armour_builder
	editor.open_group("Resistances")
	editor.fields.magic_resist.value = 25
	editor.next_button.pressed.emit()
	check(not editor.visible, "Save an older item with a repeated display name")
	check(loaded.read_file(lab.library_path) and loaded.values(piece).magic_resist == 25 and loaded.rows.hero.note == "heavy", "Editor save persists only committed change")
	check(FileAccess.get_sha256(lab.project_path) == published, "Local edits leave publication alone")
	desk.jump("hero")
	check(not desk.save_entry.disabled, "Unsaved direct edit enables Save entry")
	desk.save_entry.pressed.emit()
	check(loaded.read_file(lab.library_path) and loaded.rows.hero.note == "Unrelated unsaved note", "Direct edit saved independently")
	var draft := Book.new(false)
	draft.install(lab.book.snapshot())
	var local := Book.Local.add(draft, "frost", "effects", {"chance": 25})
	var promoted := Book.Local.promote(draft, lab.book, "frost", local, "Ignite", desk.persist)
	check(promoted == "ignite" and loaded.read_file(lab.library_path) and loaded.rows.has(promoted), "Save reusable definition independently")
	check(not loaded.values("frost").effects, "Cancel leaves original owner unchanged")
	desk.jump("dot_burn")
	desk.write("chance", 35)
	desk.save_entry.pressed.emit()
	check(desk.confirm.visible and desk.confirm.dialog_text.contains(lab.book.title("flaming_strike")), "Review affected uses before saving")
	desk.confirm.hide()
	check(loaded.read_file(lab.library_path) and loaded.values("dot_burn").chance != 35, "Cancel shared change leaves disk unchanged")
	desk.save_entry.pressed.emit()
	desk.confirm.confirmed.emit()
	desk.confirm.hide()
	check(loaded.read_file(lab.library_path) and loaded.values("dot_burn").chance == 35, "Confirmed shared change saved")
	desk.jump("standard_profile")
	desk._edit_profile()
	var rules = lab.get_node("RulesEditor")
	rules.levels[0].name = "Apprentice"
	rules.apply_button.pressed.emit()
	check(loaded.read_file(lab.library_path) and loaded.rows.standard_profile.levels[0].name == "Apprentice", "Standalone profile save")
	desk.browse("Armour")
	desk.create_button.pressed.emit()
	editor.stage.find_child("Create_material", true, false).pressed.emit()
	editor.name_field.text = "Tin"
	editor.name_field.text_changed.emit("Tin")
	editor.next_button.pressed.emit()
	editor.cancel()
	check(loaded.read_file(lab.library_path) and loaded.rows.has("tin"), "Inline material survives cancelling the piece")
	desk.jump("tin")
	desk.erase_record()
	desk.accept.call()
	desk.confirm.hide()
	check(loaded.read_file(lab.library_path) and not loaded.rows.has("tin"), "Confirmed deletion persists")
	desk.jump(one)
	desk.nav.get_node("EditArmour").pressed.emit()
	editor.open_group("Resistances")
	editor.fields.magic_resist.value = 50
	loaded.rows.hero.note = "Another editor"
	check(loaded.save_file(lab.library_path), "Simulate another editor")
	editor.next_button.pressed.emit()
	check(editor.visible and editor.fields.magic_resist.value == 50 and lab.book.values(piece).magic_resist == 25, "Stale editor keeps changes recoverable")
	editor.cancel()
	check(loaded.read_file(lab.library_path) and loaded.rows.hero.note == "Another editor", "Failed save preserves other changes")
	independent_additions(lab)
