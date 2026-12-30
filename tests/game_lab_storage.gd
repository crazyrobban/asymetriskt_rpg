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
	var book := Book.new()
	var old := Book.Defaults.new().build()
	check(not book.store.error and Store.new().read(Store.STOCK).get("definitions", []).size() == old.size(), "Read actual starter files")
	check(book.rows.size() == old.size(), "All legacy definitions imported")
	var uuid_set := {}
	for key in old:
		var record: Dictionary = book.rows[key].duplicate(true)
		var uuid: String = record.uuid
		check(Ids.valid(uuid) and not uuid_set.has(uuid), "Unique ID " + key)
		uuid_set[uuid] = true
		record.erase("uuid")
		check(record == old[key] and record.moves.keys() == old[key].moves.keys(), "Original values and slot order " + key)
	check(book.validate().is_empty(), "Starter library is valid")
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
	check(Ids.imported("metal", {"title": "Iron"}) != Ids.imported("metal", {"title": "Steel"}), "Ambiguous legacy names stay separate")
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
	check(book.assign_motion("iron_axe", "heavy", "heavy_motion"), "Local animation assignment")
	check(book.validate() == "", book.validate())
	round_trip(book, piece, one)
	await upgrade(book, piece, one)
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
	check(records.erik.scores.has(records.great_axe.uuid) and records.mastery.weights.has(records.execution.uuid), "Keyed proficiency and weight links")
	check(records.heavy_profile.levels[3].always == [records.crushing_strike.uuid], "Proficiency level links")
	check(records.iron_axe.moves.heavy.for_skill == records.heavy.uuid and records.iron_axe.moves.heavy.motion == records.heavy_motion.uuid, "Motion and associated skill")
	check(records.axe_set.moves.heavy.skill == records.heavy.uuid and records.executioner.moves.heavy.patch.effects[1] == [records.dot_bleed.uuid], "Slot name, skill and patch")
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
	Rules.configure(copy)
	check(Rules.damage(1, 0) == 216 and Rules.timing(1).size() == 6, "Published gameplay bindings")
	book.rows[one].uuid = book.rows.hero.uuid
	check(not book.save_file(profile) and not book.save_file(published), "Reject invalid writes")
	check(copy.read_file(profile) and copy.data() == known and Store._load(published, "library") == published_data, "Last good files survive")
	book.install(known.duplicate(true))


func upgrade(book: Book, piece: String, one: String) -> void:
	var legacy := book.snapshot()
	legacy.version = 6
	for row in legacy.rows.values():
		row.erase("uuid")
		row.erase("created")
	var lab = Lab.instantiate()
	var base := root_path + "-legacy"
	lab.local_path = base + ".json"
	lab.project_path = base + ".tres"
	lab.tuning_path = base + ".cfg"
	check(Store.replace(lab.project_path, "library", legacy), "Legacy published fixture")
	var old := Book.new()
	check(old.read_file(lab.project_path) and old.values(piece).material == one, "Previous published game still loads")
	var json := JSON.stringify(legacy, "", false, true)
	for suffix in ["", "-2", "-3"]:
		var file := FileAccess.open(base + suffix + ".json", FileAccess.WRITE)
		file.store_string(json)
		file.close()
	root.add_child(lab)
	current_scene = lab
	await process_frame
	var loaded := Book.new()
	for suffix in ["", "-2", "-3"]:
		var path: String = base + suffix + ".json"
		check(FileAccess.get_file_as_string(path) == json and FileAccess.file_exists(Store.index_path(path)), "Automatic migration preserves original " + suffix)
		if not loaded.read_file(path):
			check(false, "Legacy load " + loaded.error)
			continue
		var uuid: String = loaded.rows[one].uuid
		check(uuid == old.rows[one].uuid, "Identical legacy custom definitions share IDs across copies")
		check(loaded.read_file(path) and loaded.rows[one].uuid == uuid, "Repeated load preserves migrated ID")
		check(loaded.rows.hero.uuid == book.rows.hero.uuid and loaded.values(piece).material == one, "Built-ins and custom links survive")
		for key in legacy.rows:
			check(Store._equivalent(loaded.values(key), book.values(key)) and loaded.links(key) == book.links(key), "Legacy content " + key)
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
	check(loaded.read_file(lab.local_path) and loaded.values(piece).magic_resist == 25 and loaded.rows.hero.note == "heavy", "Editor save persists only committed change")
	check(Store._load(lab.project_path, "library") == legacy, "Local edits leave legacy publication alone")
	desk.jump("hero")
	check(not desk.save_entry.disabled, "Unsaved direct edit enables Save entry")
	desk.save_entry.pressed.emit()
	check(loaded.read_file(lab.local_path) and loaded.rows.hero.note == "Unrelated unsaved note", "Direct edit saved independently")
	desk.jump("standard_profile")
	desk._edit_profile()
	var rules = lab.get_node("RulesEditor")
	rules.levels[0].name = "Apprentice"
	rules.apply_button.pressed.emit()
	check(loaded.read_file(lab.local_path) and loaded.rows.standard_profile.levels[0].name == "Apprentice", "Standalone profile save")
	desk.browse("Armour")
	desk.create_button.pressed.emit()
	editor.stage.find_child("Create_material", true, false).pressed.emit()
	editor.name_field.text = "Tin"
	editor.name_field.text_changed.emit("Tin")
	editor.next_button.pressed.emit()
	editor.cancel()
	check(loaded.read_file(lab.local_path) and loaded.rows.has("tin"), "Inline material survives cancelling the piece")
	desk.jump("tin")
	desk.erase_record()
	desk.accept.call()
	desk.confirm.hide()
	check(loaded.read_file(lab.local_path) and not loaded.rows.has("tin"), "Confirmed deletion persists")
	desk.jump(one)
	desk.nav.get_node("EditArmour").pressed.emit()
	editor.open_group("Resistances")
	editor.fields.magic_resist.value = 50
	loaded.rows.hero.note = "Another editor"
	check(loaded.save_file(lab.local_path), "Simulate another editor")
	editor.next_button.pressed.emit()
	check(editor.visible and editor.fields.magic_resist.value == 50 and lab.book.values(piece).magic_resist == 25, "Stale editor keeps changes recoverable")
	editor.cancel()
	check(loaded.read_file(lab.local_path) and loaded.rows.hero.note == "Another editor", "Failed save preserves other changes")
