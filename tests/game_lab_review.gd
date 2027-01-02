extends SceneTree
const Publisher := preload("res://tools/game_lab/publication.gd")
const Book := Publisher.Book
var path := "res://.godot/review-" + Book.Ids.fresh()
var snapshot := path + "-release.tres"
var book := Book.new(false)
var service := Publisher.new()
var failures := 0


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func save() -> void:
	check(book.save_file(path), "Save drafts " + book.error)
	service.saved(book.snapshot(), book.store)


func reload_data() -> void:
	book = Book.new(false)
	check(book.read_file(path), "Reopen working records")
	service = Publisher.new()
	service.open(snapshot)
	service.saved(book.snapshot(), book.store)
	check(not service.error and not service.reviews.problem, "Reopen published and approval files")


func _initialize() -> void:
	check(book.read_file(Book.Project.ROOT), "Read the real baseline without writing to it")
	book.store = Book.Project.new()
	service.open(snapshot)
	save()
	var frost: String = book.rows.frost.uuid
	var erik: String = book.rows.erik.uuid
	var steel: String = book.rows.steel_axe.uuid
	var iron: String = book.rows.iron_axe.uuid
	var axe: String = book.rows.great_axe.uuid
	check(service.reviews.initial.size() == book.rows.size(), "Offer initial bulk review")
	check(service.inspection(frost).state != "Confirmed", "No implicit approvals")
	var issue := service.confirm_all(service.drafts.keys())
	check(not issue, "Approve the baseline " + issue)
	reload_data()
	check(not service.reviews.initial and service.inspection(frost).state == "Confirmed", "One-time review survives reload")
	book.rows.erik.fields.weapon = "frost"
	book.rows.gruk.fields.weapon = "frost"
	save()
	var gruk: String = book.rows.gruk.uuid
	var plan := service.plan([erik, gruk, steel, iron])
	check(plan.paths.has(frost) and not service.live, "Explain unpublished dependencies without writing")
	var ids: Array = plan.selected + plan.suggested
	check(service.plan(ids).unconfirmed.has(erik), "Block changed unconfirmed values")
	check(not service.confirm_all([erik, gruk]), "Confirm changed characters")
	issue = service.apply_plan(service.plan(ids))
	check(not issue, "Publish reviewed selection " + issue)
	if issue:
		quit(1)
		return
	book.rows.erik.fields.level = 88
	book.rows.gruk.fields.weapon = "iron_axe"
	book.rows.great_axe.fields.base_damage = 123
	book.rows.steel_axe.fields.mass = 12
	save()
	check(service.inspection(frost).pending.has("base_damage"), "Reopen inherited damage")
	check(not service.inspection(iron).pending.has("base_damage"), "Preserve fixed damage")
	check(not service.approve({axe: ["base_damage"]}), "Confirm one field")
	plan = service.plan([axe])
	check(plan.impact.has(frost) and not plan.impact.has(iron), "Preview affected users and preserve overrides")
	check(not service.apply_plan(plan), "Approve inherited changes as a batch")
	check(service.inspection(steel).pending == ["mass"], "Leave unrelated local edits unconfirmed")
	check(service.inspection(frost).state == "Confirmed", "Batch approval of inherited value")
	plan = service.plan_removal(frost, {})
	check(plan.problem != "" and plan.users.has(erik) and plan.users.has(gruk), "List all blockers")
	check(service.plan_removal(frost, {erik: "", gruk: iron}).problem != "", "Reject missing required weapon")
	plan = service.plan_removal(frost, {erik: steel, gruk: steel})
	check(plan.preserved.has(gruk), "Explain the divergent draft weapon")
	check(service.live.has(frost) and service.working.values("erik").weapon == "frost", "Preview is cancellable")
	issue = service.apply_plan(plan)
	check(not issue, "Unpublish with assisted replacement " + issue)
	reload_data()
	check(not service.live.has(frost) and service.live.has(axe), "Keep dependencies published")
	check(service.status(frost) == "Draft" and service.inspection(frost).state == "Confirmed", "Keep draft ID and confirmations")
	check(book.values("erik").weapon == "steel_axe" and book.values("erik").level == 88, "Change just matching draft reference")
	check(service.release.library.values("erik").level != 88, "Never publish the private draft level")
	check(book.values("gruk").weapon == "iron_axe" and service.release.library.values("gruk").weapon == "steel_axe", "Preserve a divergent draft")
	check(not service.publish(frost), "Republish without confirming unchanged values")
	var skill := book.create("Skills", "Trial skill")
	var uuid: String = book.rows[skill].uuid
	book.rows[skill].fields.animation = ""
	save()
	reload_data()
	check(service.inspection(uuid).state == "Incomplete" and service.confirm_all([uuid]) != "", "Reopen incomplete draft but block approval")
	book.rows[skill].fields.animation = "heavy_motion"
	save()
	check("mana_cost" in service.inspection(uuid).defaults, "Flag a suggested zero")
	check(not service.approve({uuid: ["mana_cost"]}), "Accept zero without changing it")
	reload_data()
	check("mana_cost" not in service.inspection(uuid).defaults and not book.rows[skill].fields.has("mana_cost"), "Accept without override")
	conditional_and_calculated()
	empty_release()
	print("Review and group publication checks complete, %d failures" % failures)
	quit(int(failures > 0))


func conditional_and_calculated() -> void:
	var type := book.create("Armour types", "Review plate")
	var piece := book.create("Armour", "Review breastplate")
	book.rows[piece].fields = {"armour_type": type, "base_protection": 80}
	var source: String = book.rows[type].uuid
	var item: String = book.rows[piece].uuid
	save()
	check(not service.confirm_all([source, item]), "Review type and armour")
	check(not service.apply_plan(service.plan([item, source])), "Publish linked armour")
	book.rows[type].fields.slash_factor = 125
	save()
	check("protection / slash_factor" in service.inspection(item).pending, "Reopen calculated protection")
	check(not service.confirm_all([source]), "Approve new factor")
	var plan := service.plan([source])
	check(plan.impact[item]["protection / slash_factor"] == [80.0, 100.0], "Inspect old and new protection")
	check(not service.apply_plan(plan), "Approve matching calculations")
	var frost: String = book.rows.frost.uuid
	check(not service.inspection(frost).fields.has("projectile_speed"), "Ignore inactive ranged settings")
	book.rows.frost.fields.ranged = true
	save()
	check("projectile_speed" in service.inspection(frost).pending, "Check newly active values")
	var erik: String = book.rows.erik.uuid
	var steel: String = book.rows.steel_axe.uuid
	var iron: String = book.rows.iron_axe.uuid
	var gruk: String = book.rows.gruk.uuid
	var stale := service.plan_removal(steel, {erik: iron, gruk: iron})
	check(not stale.problem, "Plan removal before concurrent save")
	var other := Book.new(false)
	check(other.read_file(path), "Open second copy")
	other.rows.erik.fields.level = 91
	check(other.save_file(path), "Concurrent draft change")
	check(service.apply_plan(stale) != "", "Reject stale removal")
	reload_data()
	check(service.live.has(steel) and book.values("erik").level == 91 and book.values("erik").weapon == "steel_axe", "Preserve both libraries on failure")


func empty_release() -> void:
	var single := Publisher.new()
	var old := path + "-old.tres"
	var stat: String = book.rows.strength.uuid
	var legacy := Book.new(false)
	legacy.rows["strength"] = book.rows.strength
	check(Book.Store.replace(old, "library", Book.Ids.new().encode(legacy.data())), "Legacy snapshot fixture")
	single.open(old)
	single.saved(book.snapshot(), book.store)
	var problem := single.migrate()
	check(not problem, "Migrate one record " + problem)
	problem = single.apply_plan(single.plan_removal(stat, {}))
	check(not problem, "Unpublish last record " + problem)
	single.open(old)
	check(not single.error and not single.release.legacy and not single.live, "Empty set cannot resurrect a migrated snapshot")
