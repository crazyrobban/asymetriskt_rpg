extends SceneTree
const Stats := preload("res://game_data/character_stats.gd")
const Book := Stats.Library
const S := Book.Selections
const T := Book.Targets
const C := Book.Conditions
const Publisher := preload("res://tools/game_lab/publication.gd")
var errors := 0
var book := Book.new(false)


func check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		push_error(message)


func _initialize() -> void:
	book.install(preload("res://tests/game_lab_fixtures.gd").library().snapshot())
	book.store = Book.Project.new()
	var legacy := {"kind":"Modifiers","schema_version":8,"fields":{"amount":20.0}}
	check(not Book.Ids.Migrations.upgrade(legacy) and legacy.schema_version == Book.Ids.Migrations.CURRENT and legacy.fields == {"amount":20.0}, "Keep v8 modifiers unfiltered")
	var id := book.create("Selections", "Offensive skills")
	var rule := T.rule("Skills")
	var tag := book.create("Tags", "Winter")
	book.edit_field("heavy", "tags", [tag])
	rule.mode = "Custom"
	rule.include = [T.one(book, "heavy", true), {"tags":[book.rows[tag].uuid], "all":true}]
	var fields := {"targeting":rule,"filter_by":"cost","comparison":"At least","threshold":1,
		"priorities":[{"key":"cost","descending":true},{"key":"damage_scale","descending":false}],"limit":1}
	book.rows[id].fields = fields
	var candidates := ["heavy","light","heavy","frost_nova"]
	var before := book.snapshot()
	var out := S.evaluate(book,book.values(id),candidates)
	check(not out.problem and out.ids.size() == 1 and out.details.size() == 3, "Deduplicate by ID and apply limit")
	check(out.details.light.state == "No match" and out.details.frost_nova.state in ["Applied","Limited"], "Inherited match")
	check(book.snapshot() == before,"Inspection does not mutate data")
	rule.exclude = [T.one(book,"frost_nova")]
	out = S.evaluate(book,book.values(id),candidates)
	check(out.ids == ["heavy"] and out.details.frost_nova.state == "Excluded","Exclude before applying cap")
	var one := book.create("Skills","A cold spell","heavy")
	book.rows[one].fields.tags = [tag]
	var two := book.create("Skills","Another spell",one)
	book.rows[two].fields.tags = [tag]
	var tied := S.evaluate(book,book.values(id),[one,two])
	check(tied.ids == S.evaluate(book,book.values(id),[two,one]).ids and tied.ids.size() == 1,"Stable UUID tie")
	book.rows[one].fields.damage_scale = 45
	book.rows[two].fields.damage_scale = 90
	check(S.evaluate(book,book.values(id),[two,one]).ids == [one],"Secondary ascending priority")
	book.rows[two].fields.cost = 80
	check(S.evaluate(book,book.values(id),[one,two]).ids == [two],"Primary descending priority")
	book.rows.erase(one)
	book.rows.erase(two)
	var test := C.node(book, "Test", {"left":C.P.operand("Source","cost").merged({"kind":"Skills"}),"op":"At least","value":12})
	var missing := C.node(book, "Test", {"left":C.P.operand("Actor","level"),"op":"At least","value":1})
	var condition := book.create("Conditions","Skill and actor")
	book.rows[condition].fields.logic = C.group(book,[test,C.group(book,[missing],"None")])
	fields.condition = condition
	out = S.evaluate(book,book.values(id),candidates)
	check(out.details.heavy.state == "Unavailable" and out.ids.is_empty(),"None cannot invert missing actor")
	book.rows[condition].fields.logic = C.group(book,[test, C.group(book,[missing],"Any")])
	check(S.evaluate(book,book.values(id),candidates,{"actor":"erik"}).ids == ["heavy"],"Nested Source and Actor checks")
	book.rows[condition].fields.logic = C.group(book,[test])
	var actors := book.create("Selections","Strong")
	var strength: String = "@" + book.rows.strength.uuid
	book.rows[actors].fields = {"targeting":T.rule("Characters"),"filter_by":strength, "threshold":1}
	check(S.evaluate(book,book.values(actors),["erik"]).ids == ["erik"] and "strength" in book.links(actors),"Stat ownership and dependency")
	# The complete library also contains a higher-cost descendant. A modifier's
	# definition scope must include it, even when it is absent from one moveset.
	check(S.evaluate(book,book.values(id),book.ids("Skills")).ids == ["crushing_strike"],"Library-wide limit")
	rule.include[0].children = false
	check("crushing_strike" in S.evaluate(book,book.values(id),book.ids("Skills")).ids, "Inherited tag still qualifies")
	rule.exclude.append(T.one(book,"crushing_strike"))
	check(S.evaluate(book,book.values(id),book.ids("Skills")).details.crushing_strike.state == "Excluded","Exclusion takes precedence over inherited tags")
	# Restrict the publication case to the exact definition regardless of other descendants.
	rule.include = [T.one(book,"heavy")]
	check(S.evaluate(book,book.values(id),book.ids("Skills")).ids == ["heavy"],"Exact-only scope")
	var scale := Book.Owners.register_field(book,"Skills","damage_scale")
	var token := Book.Local.add(book,"frost","modifiers",{"targeting":T.rule("Skills"),"stat":scale,"operation":"Percent","amount":20,"selection":id})
	check(id in book.links("frost") and "heavy" in book.links(id) and tag in book.links("heavy"),"Track nested selection dependencies")
	var stats := Stats.new(book)
	check(stats.attack("erik","frost","heavy").damage == 120,"Frostbite matches heavy exactly once")
	check(stats.attack("erik","frost","light").damage == 60 and stats.attack("erik","frost","frost_nova").damage == 150,"Nonmember and excluded skill stay unchanged")
	check(not book.validate(),"Validate " + book.validate())
	var variant := book.create("Selections","Inherited","",id)
	book.edit_field(variant,"priorities",[{"key":"cost","descending":false}])
	check(book.values(variant).priorities.size() == 1 and not book.rows[variant].get("entries",{}), "Priority order is data, not a list of definition links")
	book.reset_field(variant, "priorities")
	book.edit_field(variant,"limit",3)
	book.edit_field(variant,"limit",1)
	check(not book.customised(variant,"limit"),"Manual reset")
	var path := "res://.godot/selections-" + Book.Ids.fresh()
	check(book.save_file(path), "Save " + book.error)
	var copy := Book.new(false)
	check(copy.read_file(path) and copy.values(id).priorities == fields.priorities,"Restore order " + copy.error)
	var service := Publisher.new()
	service.open(path + "-published.tres")
	service.saved(book.snapshot(),book.store)
	var ids := [book.rows.frost.uuid,book.rows.erik.uuid]
	ids.append_array(service.plan(ids).suggested)
	check(book.rows[id].uuid in ids and book.rows[tag].uuid in ids,"Include selection and dependencies")
	check(not service.confirm_all(ids),"Review selections")
	var problem := service.apply_plan(service.plan(ids))
	check(not problem,"Publish " + problem)
	if not problem:
		check(Stats.new(service.release.library).attack("erik","frost","heavy").damage == 120,"Publication parity")
	fields.priorities.append(fields.priorities.front())
	check(book.save_file(path), "Retain unfinished selection draft")
	service.saved(book.snapshot(),book.store)
	check(not service.plan([book.rows[id].uuid]).problem.is_empty(),"Do not publish duplicate priorities")
	check(service.release.library.values(id).priorities.size() == 2, "Unchanged publication on rejection")
	check(book.validate() != "","Reject duplicate rank")
	fields.priorities.pop_back()
	book.record(token).fields.selection = actors
	check(book.validate() != "", "Reject wrong target kind")
	book.record(token).fields.selection = id
	book.rows[id].parent = variant
	check(book.validate() != "", "Reject cyclic inheritance")
	print("Selection foundation checks complete, %d failures" % errors)
	quit(1 if errors else 0)
