extends SceneTree
const Publisher := preload("res://tools/game_lab/publication.gd")
const Book := Publisher.Book
const Rules := preload("res://game_data/game_rules.gd")
const Npcs := preload("res://tools/combat_lab_beta/npc_catalog.gd")
var base := "res://.godot/release-" + Book.Ids.fresh()
var project := base + "-working"
var snapshot := base + "-published.tres"
var book := preload("res://tests/game_lab_fixtures.gd").library()
var publisher := Publisher.new()
var failures := 0


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1


func save() -> void:
	check(book.save_file(project), "Save working library " + book.error)
	publisher.saved(book.snapshot(), book.store)


func publish(stage: Publisher, uuid: String) -> String:
	var problem := stage.confirm_all([uuid])
	if problem: return problem
	return stage.publish(uuid)


func _initialize() -> void:
	book.bound = "executioner"
	book.npcs = {"raider": {"max_health": 245}, "imp": {"damage": 17}}
	publisher.open(snapshot, Npcs.valid)
	save()
	var axe: String = book.rows.executioner.uuid
	var raider := Book.Ids.original("npc/raider")
	var imp := Book.Ids.original("npc/imp")
	Rules._load_publication(snapshot)
	check(Rules.book.rows.is_empty() and Rules.damage(1, 55) == 55, "No fallback to working definitions")
	check(publisher.status(axe) == "Draft", "New draft")
	check(publisher.publish(axe) != "" and publisher.status(axe) == "Invalid", "Block missing dependencies")
	check(publisher.live.is_empty(), "Blocked publication writes nothing")
	check(publisher.publish(raider).contains("Confirm"), "Require approval for an NPC")
	check(publish(publisher, raider) == "", "Publish Raider by itself")
	Rules._load_publication(snapshot)
	check(Rules.book.npcs == {"raider": {"max_health": 245}} and Rules.book.rows.is_empty(), "Load only the published Raider")
	check(publish(publisher, imp) == "", "Publish Imp separately")
	book.npcs.erase("imp")
	save()
	check(publish(publisher, imp) == "", "Reset NPC to scene defaults")
	Rules._load_publication(snapshot)
	check(Rules.book.npcs.imp == {}, "Clear only published Imp overrides")
	var queue: Array = publisher.review(axe).missing
	check("heavy" in queue.map(func(id): return publisher.drafts[id].internal_name), "Show nested dependencies")
	for uuid in queue:
		var issue := publish(publisher, uuid)
		check(issue == "", "Publish " + publisher.title(uuid) + " / " + issue)
		if issue: break
	check(publish(publisher, axe) == "", "Publish axe after its dependencies")
	Rules._load_publication(snapshot)
	if not Rules.book or Rules.book.bound != "executioner":
		check(false, "Missing published axe")
		quit(1)
		return
	check(Rules.damage(1, 0) == 216 and not Rules.book.rows.has("frost"), "Axe binding without other weapons")
	check(Rules.book.slots("executioner").keys() == book.slots("executioner").keys(), "Preserve slot order")
	var old_files: Dictionary = publisher.release._fingerprints.duplicate()
	book.rows.executioner.fields.base_damage = 100
	book.rows.heavy.fields.damage_scale = 123
	book.npcs.raider.max_health = 420
	save()
	check(publisher.status(axe) == "Modified" and publisher.comparison(axe).size() == 1, "Compare just the selected weapon")
	check(book.rows.heavy.uuid in publisher.review(axe).kept, "Warn about modified dependency")
	Rules._load_publication(snapshot)
	check(Rules.damage(1, 0) == 216 and Rules.book.npcs.raider.max_health == 245, "Saved edits stay out of gameplay")
	var restored := publisher.restored(axe)
	check(not restored.error and restored.rows.executioner.fields.base_damage == 120 and restored.rows.heavy.fields.damage_scale == 123, "Restore only the weapon")
	check(not restored.npcs.has("imp"), "Restoring one entry leaves the reset NPC file absent")
	check(publish(publisher, axe) == "" and publisher.status(axe) == "Published", "Publish changes")
	for path in old_files:
		if not path.contains(axe): check(old_files[path] == publisher.release._fingerprints[path], "Only one file changes")
	Rules._load_publication(snapshot)
	check(Rules.damage(1, 0) == 180 and Rules.book.values("heavy").damage_scale == 100, "Keep published dependency")
	check(Rules.book.npcs.raider.max_health == 245, "Keep unrelated published NPC")
	var stale := Publisher.new()
	stale.open(snapshot)
	stale.saved(book.snapshot(), book.store)
	check(publish(publisher, raider) == "", "Publish NPC change")
	check(stale.publish(axe) != "", "Reject stale publication")
	var broken := Book.Ids.new().encode(publisher.release.library.data())
	broken.definitions.append(broken.definitions.front())
	check(not publisher.release.commit(broken), "Reject duplicate UUID")
	var second := Book.new(false)
	check(second.read_file(project), "Open second editor")
	second.rows.executioner.title = "Renamed"
	check(second.save_file(project) and publish(publisher, axe) != "", "Reject stale working copy")
	Rules._load_publication(snapshot)
	check(Rules.damage(1, 0) == 180 and Rules.book.npcs.raider.max_health == 420, "Last good files remain playable")
	migration()
	failed_write()
	print("Individual publication checks complete, %d failures" % failures)
	quit(int(failures > 0))


func migration() -> void:
	var old := base + "-legacy.tres"
	var original := preload("res://tests/game_lab_fixtures.gd").library()
	original.bound = "executioner"
	original.npcs.raider = {"max_health": 333}
	check(original.save_file(old), "Create previous snapshot")
	var digest := FileAccess.get_sha256(old)
	var owner := Book.new(false)
	check(owner.read_file(project), "Load working files for migration")
	var stage := Publisher.new()
	stage.open(old, Npcs.valid)
	stage.saved(owner.snapshot(), owner.store)
	check(stage.release.legacy and stage.release.library.data() == original.data(), "Open older publication")
	check(stage.migrate() == "" and not stage.release.legacy, "Migrate only published values")
	check(FileAccess.get_sha256(old) == digest, "Keep old snapshot intact")
	Rules._load_publication(old)
	check(Rules.book.data() == original.data(), "Exact published IDs, links, binding and NPCs after migration")
	check(stage.migrate() != "", "Never migrate twice over live data")
	var uuid: String = owner.rows.executioner.uuid
	check(publish(stage, uuid) == "", "Update one migrated item")
	Rules._load_publication(old)
	check(Rules.damage(1, 0) == 180 and Rules.book.npcs.raider.max_health == 333, "Directory takes precedence")
	owner.bound = "frost"
	owner.rows.executioner.fields.base_damage = 150
	check(owner.save_file(project), "Save a different axe binding")
	stage.saved(owner.snapshot(), owner.store)
	check(publish(stage, owner.rows.frost.uuid) == "", "Move the one game binding")
	Rules._load_publication(old)
	check(Rules.book.bound == "frost" and Rules.book.values("executioner").base_damage == 100, "Rebind without publishing old axe edits")
	owner.bound = ""
	check(owner.save_file(project), "Save unbinding")
	stage.saved(owner.snapshot(), owner.store)
	check(publish(stage, owner.rows.frost.uuid) == "", "Publish unbinding")
	Rules._load_publication(old)
	check(Rules.book.bound == "" and Rules.damage(1, 55) == 55, "Unbound game falls back to original timings and damage")


func failed_write() -> void:
	var path := base + "-failure.tres"
	var stage := Publisher.new()
	stage.open(path)
	var owner := Book.new(false)
	check(owner.read_file(project), "Read isolated project")
	stage.saved(owner.snapshot(), owner.store)
	check(publish(stage, owner.rows.strength.uuid) == "", "Publish standalone stat")
	var extra := owner.create("Stats", "Custom test stat")
	var extra_id: String = owner.rows[extra].uuid
	check(owner.save_file(project), "Save a separate test stat")
	stage.saved(owner.snapshot(), owner.store)
	check(publish(stage, extra_id) == "", "Publish a separate stat")
	check(owner.remove(extra) and owner.save_file(project), "Remove the working stat only")
	stage.saved(owner.snapshot(), owner.store)
	var recovered := stage.restored(extra_id)
	check(not recovered.error and recovered.rows[extra].uuid == extra_id, "Recover a missing draft with its original UUID")
	var root_path := path.get_basename()
	var blocker := FileAccess.open(root_path.path_join("tags"), FileAccess.WRITE)
	blocker.store_string("This file prevents creation of the tags directory.")
	blocker.close()
	check(publish(stage, owner.rows.tag_axe.uuid) != "", "Reject unwritable publication folder")
	Rules._load_publication(path)
	check(Rules.book.rows.size() == 2 and Rules.book.rows.has(extra) and Rules.book.rows.has("strength"), "Failed write preserves the last published set")
	var unsafe := Book.Ids.new().encode(stage.release.library.data())
	unsafe.definitions[0].parent = unsafe.definitions[0].uuid
	check(not stage.release.commit(unsafe), "Reject circular publication")
	Rules._load_publication(path)
	check(Rules.book.values("strength").base == 10, "Invalid revision cannot replace last good release")
