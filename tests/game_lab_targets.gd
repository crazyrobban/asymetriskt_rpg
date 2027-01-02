extends SceneTree
const Stats := preload("res://game_data/character_stats.gd")
const Book := Stats.Library
const T := Book.Targets
const Publisher := preload("res://tools/game_lab/publication.gd")
var book := Book.new(false)
var errors := 0


func check(ok: bool, msg: String) -> void:
	if not ok:
		errors += 1
		push_error(msg)


func _initialize() -> void:
	book.install(preload("res://tests/game_lab_fixtures.gd").library().snapshot())
	book.store = Book.Project.new()
	var path := "res://.godot/targets-" + Book.Ids.fresh()
	var stats := Stats.new(book)
	var scale := Book.Owners.register_field(book, "Skills", "damage_scale")
	var cfg := T.rule("Skills")
	cfg.mode = "Specific"
	cfg.include = [T.one(book, "heavy")]
	var fields := {"stat": scale, "targeting": cfg, "operation": "Percent", "amount": 20}
	var token := Book.Local.add(book, "frost", "modifiers", fields, "Heavy bonus")
	cfg = book.record(token).fields.targeting
	var original := book.snapshot()
	var hit := stats.attack("erik", "frost", "heavy")
	check(hit.damage == 120 and hit.cost == 24 and hit.trace.size() == 1, "Only Heavy Attack " + str(hit))
	check(stats.attack("erik", "frost", "light").damage == 60, "Light unchanged")
	check(stats.attack("erik", "steel_axe", "heavy").damage == 100, "Other weapon unchanged")
	check(stats.attack("erik", "frost", "frost_nova").damage == 150, "Exact definition is the default")
	check(original == book.snapshot(), "Preview is read-only")
	stats.disabled_grants = [hit.trace[0].token]
	check(stats.attack("erik", "frost", "heavy").damage == 100, "Preview disabled grant")
	stats.disabled_grants.clear()
	cfg.include[0].children = true
	check(stats.attack("erik", "frost", "frost_nova").damage == 180, "Descendants")
	cfg.include[0].children = false
	book.rows.frost.moves.heavy = {"skill": "frost_nova"}
	check(stats.attack("erik", "frost", "heavy").damage == 150, "Replacement loses skill match")
	cfg.include = [{"slot": "heavy"}]
	check(stats.attack("erik", "frost", "heavy").damage == 180, "Slot survives replacement")
	book.rows.frost.moves.erase("heavy")
	var tag := book.create("Tags", "Cold")
	var axe: String = book.rows.tag_axe.uuid
	var cold: String = book.rows[tag].uuid
	var group := {"tags": [cold, axe], "all": true}
	book.edit_field("heavy", "tags", [tag])
	cfg.mode = "Tags"
	cfg.include = [group]
	check(stats.attack("erik", "frost", "heavy").damage == 100, "ALL requires both")
	group.all = false
	check(stats.attack("erik", "frost", "heavy").damage == 120, "ANY matches one")
	cfg.mode = "Custom"
	cfg.include.append(T.one(book, "heavy"))
	cfg.include.append({"slot": "heavy"})
	check(stats.attack("erik", "frost", "heavy").damage == 120, "One grant counted once")
	cfg.exclude = [T.one(book, "heavy")]
	check(stats.attack("erik", "frost", "heavy").damage == 100, "Exclusion wins")
	cfg.exclude.clear()
	var local := cfg.duplicate(true)
	local.include.remove_at(1)
	var delta := T.override_rule(cfg, local, [])
	cfg.include.append(T.one(book, "light"))
	check(T.combine(cfg, delta).include.size() == 3, "Local filter follows additions")
	check(T.combine(cfg, T.override_rule(cfg, local, ["include"])).include == local.include, "Selected only")
	cfg.include = []
	check(book.validate(true, true) == "" and book.validate() != "", "Empty is a draft")
	check(stats.attack("erik", "frost", "heavy").damage == 100, "Never broaden to All")
	cfg.include = [T.one(book, "heavy")]
	var other := book.create("Modifiers", "Other bonus")
	book.rows[other].fields = book.record(token).fields.duplicate(true)
	book.edit_field("erik", "modifiers", [other])
	check(stats.attack("erik", "frost", "heavy").damage == 140, "Independent grants")
	cfg.reach = "Sources"
	cfg.sources = [T.one(book, "steel_axe")]
	check(stats.attack("erik", "frost", "heavy").damage == 120, "Restrict by source")
	cfg.sources = [T.one(book, "great_axe")]
	check(stats.attack("erik", "frost", "heavy").damage == 140, "Type includes children")
	var effect := T.rule("Effects")
	effect.direction = "Incoming"
	var duration := Book.Owners.register_field(book, "Effects", "duration")
	var fx: String = book.ids("Effects")[0]
	var m := {"targeting": effect, "stat": duration, "scope": "", "condition": "", "amount": 2, "operation": "Add"}
	check(T.check(book, m, "erik", fx, {}).state == "Inactive", "Incoming only")
	check(T.check(book, m, "erik", fx, {"direction": "Incoming"}).state == "Applied", "Incoming context")
	check(book.save_file(path), "Save " + book.error)
	check(book.read_file(path), "Reopen " + book.error)
	check(stats.attack("erik", "frost", "heavy").damage == 140, "UUID targets after reload")
	var service := Publisher.new()
	service.open(path + "-release.tres")
	service.saved(book.snapshot(), book.store)
	var ids := [book.rows.frost.uuid, book.rows.erik.uuid]
	var plan := service.plan(ids)
	ids.append_array(plan.suggested)
	check(book.rows.heavy.uuid in ids and book.rows[scale].uuid in ids, "Target and stat dependencies")
	var issue := service.confirm_all(ids)
	check(not issue, "Confirm " + issue)
	issue = service.apply_plan(service.plan(ids))
	check(not issue, "Publish group " + issue)
	if not issue:
		check(Stats.new(service.release.library).attack("erik", "frost", "heavy").damage == 140, "Published preview")
		# A live rule must notice a new matching skill without republishing its owner.
		var bonus: String = book.rows[other].uuid
		book.rows[other].fields.targeting.mode = "Tags"
		book.rows[other].fields.targeting.include = [{"tags": [cold]}]
		check(book.save_file(path), "Save tag rule")
		service.saved(book.snapshot(), book.store)
		var repair := [bonus]
		repair.append_array(service.plan(repair).suggested)
		check(not service.confirm_all(repair), "Confirm new tag rule")
		issue = service.apply_plan(service.plan(repair))
		check(not issue, "Publish tag rule " + issue)
		book.edit_field("light", "tags", [tag])
		check(book.save_file(path), "Save new match")
		service.saved(book.snapshot(), book.store)
		var changed := [book.rows.light.uuid]
		check(not service.confirm_all(changed), "Review Light")
		var report := service.plan(changed)
		check(report.impact.has(bonus), "Surface gained match on published rule")
		check(not service.apply_plan(report), "Release changed skill")
		check(Stats.new(service.release.library).attack("erik", "frost", "light").damage == 72, "Future match without republishing owner")
	var copy := book.create("Weapons", "Test clone", "frost")
	check(stats.attack("erik", copy, "heavy").damage == stats.attack("erik", "frost", "heavy").damage, "Duplicate resolves copied modifiers")
	check(not book.rows[copy].local_entries.has(token), "Independent grant identity")
	print("Modifier targeting checks complete, %d failures" % errors)
	quit(1 if errors else 0)
