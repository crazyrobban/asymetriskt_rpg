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


const Owners := Book.Owners
const Stats := preload("res://game_data/character_stats.gd")


func _initialize() -> void:
	book.install(preload("res://tests/game_lab_fixtures.gd").library().snapshot())
	book.store = Book.Project.new()
	service.open(snapshot)
	var original := book.snapshot()
	var stats := Stats.new(book)
	var attack := stats.attack("erik", "frost", "heavy")
	check(attack.weapon == 100 and attack.bonus == 0 and attack.scale == 100 and attack.cost == 24, "Independent baseline contributions " + str(attack))
	check(book.snapshot() == original, "Preview leaves equipment and library unchanged")
	var stat := book.create("Stats", "Frost charge")
	book.edit_field(stat, "base", 10)
	var actor := book.create("Characters", "Recruit")
	check(stats.compute("erik", "frost")[stat] == 10 and stats.compute(actor, "frost")[stat] == 10, "Universal on existing and new characters")
	Owners.configure(book, stat, {"modes": {"Weapons": "Optional", "Weapon types": "Optional", "Characters": "Granted"}})
	check(not stats.compute(actor, "frost").has(stat), "No implicit granted stats")
	Owners.assign(book, "great_axe", stat, {"add": true, "value": 20.25})
	check(Owners.resolve(book, "frost", stat).base == 20.25, "Inherited weapon stat")
	Owners.assign(book, "great_axe", stat, {"required": true})
	Owners.assign(book, "frost", stat, {"disabled": true})
	check(Owners.problems(book, "frost").size() > 0, "Type can require additional stats")
	Owners.assign(book, "great_axe", stat, {"required": false})
	check(not Owners.resolve(book, "frost", stat).active, "Optional can be disabled")
	Owners.assign(book, "frost", stat, {"disabled": false})
	Owners.edit(book, "frost", stat, 23)
	Owners.edit(book, "frost", stat, 20.25)
	check(not book.rows.frost.has("stat_entries"), "Returning to inherited base restores inheritance")
	Owners.edit(book, "frost", stat, 22)
	Owners.assign(book, "great_axe", stat, {"add": false, "value": null})
	check(Owners.resolve(book, "frost", stat).inactive, "Orphaned override retained")
	var first := book.create("Traits", "Blue ice")
	var second := book.create("Traits", "Black ice")
	Owners.assign(book, first, stat, {"grant": true, "value": 7})
	Owners.assign(book, second, stat, {"grant": true, "value": 7})
	book.edit_field("frost", "traits", [first, second])
	check(Owners.resolve(book, "frost", stat).base == 22, "Restored override")
	Owners.assign(book, "frost", stat, {"value": null})
	check(not Owners.resolve(book, "frost", stat).error, "Equal base contributions agree")
	Owners.assign(book, second, stat, {"value": 9})
	check(Owners.resolve(book, "frost", stat).error == "Conflicting base values", "Conflicts never pick an implicit winner")
	Owners.assign(book, "frost", stat, {"source": book.rows[second].uuid})
	check(Owners.resolve(book, "frost", stat).base == 9, "Explicit choice")
	book.edit_field(actor, "traits", [first])
	check(stats.compute(actor, "frost")[stat] == 7, "Granted character stat")
	var damage := Owners.register_field(book, "Weapons", "base_damage")
	check(Owners.register_field(book, "Weapon types", "base_damage") == damage, "One shared field definition")
	check(not book.remove(damage), "Cannot delete required built-ins")
	Book.Local.add(book, "frost", "modifiers", {"stat": damage, "amount": 12.35, "recipient": "Item"})
	Book.Local.add(book, "frost", "modifiers", {"stat": "bonus_damage", "amount": 20, "recipient": "Wielder"})
	Owners.configure(book, damage, {"ceiling": 110.0, "decimals": 0})
	var item := Owners.inspect(book, "frost", damage)
	check(is_equal_approx(item.excess, 2.35) and item.effective == 110 and item.base == 100, "Cap preserves excess")
	attack = stats.attack("erik", "frost", "heavy")
	check(attack.weapon == 110 and attack.bonus == 20 and is_equal_approx(attack.damage, 132), "Separate item and wielder modifiers " + str(attack))
	check(book.values("erik").weapon == "steel_axe", "Preview does not equip")
	Owners.configure(book, damage, {"ceiling": null})
	item = Owners.inspect(book, "frost", damage)
	check(item.display == "112" and is_equal_approx(item.effective, 112.35), "Display precision does not round gameplay")
	Owners.configure(book, damage, {"whole": true, "rounding": "Up"})
	check(Owners.inspect(book, "frost", damage).effective == 113, "Deliberate rounding")
	Owners.edit(book, "frost", stat, 45)
	Owners.edit(book, actor, stat, 31)
	save()
	reload_data()
	check(Owners.resolve(book, "frost", stat).base == 45 and Owners.inspect(book, "frost", damage).effective == 113, "Owner and binding reload")
	var issue := service.confirm_all(service.drafts.keys())
	check(not issue, "Confirm initial drafts " + issue)
	var ids := [book.rows.frost.uuid, book.rows[actor].uuid]
	var plan := service.plan(ids)
	ids.append_array(plan.suggested)
	issue = service.apply_plan(service.plan(ids))
	check(not issue, "Publish new stat dependencies " + issue)
	if issue:
		quit(1)
		return
	book.edit_field(stat, "maximum", 30)
	save()
	reload_data()
	var uuid: String = book.rows[stat].uuid
	check(service.inspection(book.rows.frost.uuid).missing.size() > 0, "Invalid owner saved as draft")
	check(service.plan([uuid]).problem != "", "Invalid shared change blocks publication")
	var users := Owners.impact(book, stat)
	Owners.correct(book, stat, users.filter(func(u): return u.id == actor), 0.5)
	check(Owners.resolve(book, actor, stat).base == 15.5 and Owners.resolve(book, "frost", stat).base == 45, "Selective correction")
	Owners.correct(book, stat, Owners.impact(book, stat))
	check(Owners.resolve(book, "frost", stat).base == 30, "Bulk clamp")
	save()
	plan = service.plan([uuid])
	check(plan.suggested.has(book.rows.frost.uuid) and plan.suggested.has(book.rows[actor].uuid), "Suggest corrected owners " + plan.problem)
	ids = [uuid] + plan.suggested
	check(not service.confirm_all(ids), "Review corrected group")
	issue = service.apply_plan(service.plan(ids))
	check(not issue, "Release corrections together " + issue)
	print("Stat ownership checks complete, %d failures" % failures)
	quit(1 if failures else 0)
