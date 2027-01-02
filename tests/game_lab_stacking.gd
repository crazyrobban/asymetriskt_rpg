extends SceneTree
const Stats := preload("res://game_data/character_stats.gd")
const Book := Stats.Library
const G := Book.Groups
const M := G.Math
const Publisher := preload("res://tools/game_lab/publication.gd")
var failures := 0
var book := Book.new(false)
var id := ""
var fx := ""
var ice := ""


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func same(result: Dictionary, expected: float, message: String) -> void:
	check(not result.error and is_equal_approx(result.value, expected), message + " " + str(result.get("value",result.error)))


func sample(n: float, key: String, sequence: int) -> Dictionary:
	return {"amount":n,"token":key,"sequence":sequence}


func _initialize() -> void:
	book.install(preload("res://tests/game_lab_fixtures.gd").library().snapshot())
	book.store = Book.Project.new()
	id = book.create(G.KIND,"Movement Slows")
	book.rows[id].fields = M.preset("Reduced additional values",true).merged({"stat":"movement_speed"})
	fx = book.create("Effects","Chilled")
	ice = book.create("Effects","Frostbound")
	for k in [fx,ice]:
		book.rows[k].fields = {"stat":"movement_speed","amount":15 if k == fx else 40,"duration":8 if k == fx else 4,"stacking":"Stack","max_stacks":3}
	calculations()
	matching()
	target_settings()
	live()
	publication()
	print("Stacking checks complete, %d failures" % failures)
	quit(1 if failures else 0)


func calculations() -> void:
	var pair := [sample(40,"ice",1),sample(20,"frost",2)]
	var data := book.values(id).duplicate(true)
	var expected := [40,20,60,52,48,30,20,40,45,60]
	var before := book.snapshot()
	for i in M.METHODS.size():
		data.method = M.METHODS[i]
		var out := G.evaluate(book,id,data,pair)
		same(out,expected[i],data.method)
		same(G.evaluate(book,id,data,[pair[1],pair[0]]),expected[i],"Order stable " + data.method)
		same(G.evaluate(book,id,data,[]),0,"Empty group")
		check(out.count == (1 if data.method in M.SINGLE else 2),"Selected count")
	var stacks := [sample(15,"1",1),sample(15,"2",2),sample(15,"3",3)]
	data.method = "Add together"
	same(G.evaluate(book,id,data,stacks),45,"Three additive stacks")
	data.method = "Remaining percentage"
	same(G.evaluate(book,id,data,stacks),38.5875,"Three diminishing stacks")
	data.method = "Strongest wins"
	for n in [15,30,45,30]:
		same(G.evaluate(book,id,data,[sample(n,"chill",0),pair[0]]),maxi(n,40),"Winner follows stacks")
	data.method = "Reduced additional values"
	var trio := [sample(45,"chill",1),sample(40,"ice",2),sample(50,"ground",3)]
	data.max_count = 2
	var shared_source := [sample(45,"chill",1),sample(35,"numbing",2),sample(20,"ice",3)]
	for i in shared_source.size():
		shared_source[i].source = "Frostbite" if i < 2 else "Ice Nova"
	same(G.evaluate(book,id,data,shared_source),53.75,"Two distinct slows from Frostbite")
	shared_source[0].enabled = false
	same(G.evaluate(book,id,data,shared_source),40,"Ice Nova counts when Chilled ends")
	var result := G.evaluate(book,id,data,trio)
	same(result,60,"Combined cap")
	check(result.excess == 1.25 and result.lines.back().reason,"Explain limit and suppression")
	trio[2].enabled = false
	same(G.evaluate(book,id,data,trio),55,"Disabled winner replaced")
	data.max_count = 1
	data.rank_by = ["Highest priority","Newest"]
	trio[0].priority = 2
	trio[1].priority = 2
	same(G.evaluate(book,id,data,trio),40,"Multiple priorities")
	data.rank_by = []
	data.max_count = 0
	data.method = "Custom"
	data.expression = "strongest + others * rate / 100"
	same(G.evaluate(book,id,data,trio),55,"Custom aggregate")
	data.capped = false
	data.expression = "count + newest + oldest + weakest + average - total"
	same(G.evaluate(book,id,data,trio),84.5,"Aggregates use only selected rows")
	data.expression = "x / 0"
	check(G.evaluate(book,id,data,trio).error != "","Bad arithmetic")
	check(not G.issue(book,data).is_empty(),"Reject a local formula that always divides by zero")
	data.expression = "100 / (x - 60)"
	same(G.evaluate(book,id,data,trio),4,"Evaluate the selected values without substituting a fixed example")
	check(G.issue(book,data).is_empty(),"A singularity at one review example is allowed")
	check(book.snapshot() == before and not pair[0].has("scores"),"No mutation")
	var formula := book.create("Formulas","Blend")
	book.rows[formula].fields = {"expression":"strongest + others / 4","parameters":"strongest=40,others=20"}
	data.formula = formula
	same(G.evaluate(book,id,data,trio),55,"Shared formula")
	check(G.evaluate(book,id,data,trio+[trio[0]]).count == 2,"Repeated grant counted once")


func matching() -> void:
	var duplicate := book.create(G.KIND,"Another",id)
	check(G.find_group(book,fx,book.values(fx)).error != "","Equal matches reported")
	check(book.validate() != "" and not book.validate(true,true),"Allow conflict in draft only")
	book.rows[duplicate].fields.match_priority = 2
	check(G.find_group(book,fx,book.values(fx)).id == duplicate,"Match priority")
	var tag := book.create("Tags","Winter")
	book.rows[fx].fields.tags = [tag]
	book.rows[id].fields.match_tag = tag
	check(G.find_group(book,fx,book.values(fx)).id == id,"Specificity before priority")
	book.rows[fx].fields.assignment = "Manual"
	book.rows[fx].fields.stack_group = duplicate
	check(G.find_group(book,fx,book.values(fx)).id == duplicate,"Explicit assignment")
	book.rows[fx].fields.assignment = "Excluded"
	check(not G.find_group(book,fx,book.values(fx)).id,"Opt out")
	book.reset_field(fx,"assignment")
	book.reset_field(fx,"stack_group")
	book.reset_field(id,"match_tag")
	book.rows.erase(duplicate)
	var selection := book.create("Selections","One slow")
	var rule := Book.Targets.rule("Effects")
	rule.mode = "Specific"
	rule.include = [Book.Targets.one(book,fx)]
	book.rows[selection].fields.targeting = rule
	book.rows[id].fields.selection = selection
	check(G.find_group(book,fx,book.values(fx)).id == id and not G.find_group(book,ice,book.values(ice)).id,"Shared selection")
	book.reset_field(id,"selection")
	check(not G.find_group(book,"dot_bleed",book.values("dot_bleed")).id,"Ungrouped event")


func target_settings() -> void:
	var cap := Book.Owners.register_field(book,G.KIND,"strength_cap")
	var targeting := Book.Targets.rule(G.KIND)
	targeting.mode = "Specific"
	targeting.include = [Book.Targets.one(book,id)]
	var token := Book.Local.add(book,"erik","modifiers",{"targeting":targeting,"stat":cap,"operation":"Add","amount":15})
	var ctx := Book.Targets.context(book,"erik","frost")
	var pair := [sample(45,"A",1),sample(40,"B",2)]
	book.rows[id].fields.strength_cap = 50
	same(G.evaluate(book,id,book.values(id),pair,ctx),55,"One target")
	same(G.evaluate(book,id,book.values(id),pair),50,"Other target unchanged")
	book.rows[id].fields.strength_cap_max = 52
	same(G.evaluate(book,id,book.values(id),pair,ctx),52,"Absolute safety limit")
	book.rows[id].fields.strength_cap_access = "Locked"
	var locked := G.evaluate(book,id,book.values(id),pair,ctx)
	same(locked,50,"Locked")
	check(locked.trace[0].state == "Inactive","Explain lock")
	check(not book.validate(), "Keep locked modifier " + book.validate())
	book.reset_field(id,"strength_cap_access")
	book.reset_field(id,"strength_cap_max")
	book.record(token).fields.scale_stat = cap
	check(book.validate().contains("Circular"),"Cycle blocked")
	book.record(token).fields.scale_stat = "movement_speed"
	book.record(token).fields.scale_owner = "Wielder"
	check(book.validate().contains("Circular"),"A slow cannot determine its own cap")
	book.record(token).fields.read_value = "Base"
	check(not book.validate(),"Base read avoids feedback " + book.validate())
	book.record(token).fields.erase("scale_stat")
	book.record(token).fields.erase("scale_owner")
	book.record(token).fields.erase("read_value")
	book.rows[id].fields.strength_cap = 60


func live() -> void:
	var unit := Stats.new(book)
	unit.active_links = [fx]
	for i in 3: unit.trigger("On hit",{})
	unit.active_links = [ice]
	unit.trigger("On hit",{})
	check(unit.adjusted("Enemy","movement_speed",100) == 45,"Apply group only once")
	check(unit.pending[fx].size() == 3,"Independent timers")
	unit.advance(4)
	check(unit.adjusted("Enemy","movement_speed",100) == 55,"Survivor returns at full strength")
	unit.advance(4)
	check(unit.adjusted("Enemy","movement_speed",100) == 100,"Expired")


func publication() -> void:
	var path := "res://.godot/stacking-" + Book.Ids.fresh()
	book.rows[fx].fields.assignment = "Manual"
	book.rows[fx].fields.stack_group = id
	check(book.save_file(path), "Save " + book.error)
	var copy := Book.new(false)
	check(copy.read_file(path) and id in copy.links(fx),"Reload and dependencies " + copy.error)
	check(id in copy.links(ice,true),"Automatic publication dependency")
	var service := Publisher.new()
	service.open(path + "-published.tres")
	service.saved(book.snapshot(),book.store)
	var ids := [book.rows[fx].uuid,book.rows[ice].uuid,book.rows.erik.uuid]
	ids.append_array(service.plan(ids).suggested)
	check(book.rows[id].uuid in ids,"Include group dependency")
	check(not service.confirm_all(ids),"Review")
	var problem := service.apply_plan(service.plan(ids))
	check(not problem,"Publish " + problem)
	if problem: return
	var live_book = service.release.library
	same(G.evaluate(live_book,id,live_book.values(id),[sample(45,"A",1),sample(40,"B",2)]),55,"Release parity")
	var renamed := book.create(G.KIND,"Unused")
	book.rows[renamed].fields.stat = "attack_speed"
	check(book.remove(renamed),"Delete unused group")
	var other := book.create(G.KIND,"Conflict",id)
	check(book.save_file(path),"Allow unfinished")
	service.saved(book.snapshot(),book.store)
	var changes := [book.rows[other].uuid]
	service.confirm_all(changes)
	check(service.plan(changes).problem != "" and not live_book.rows.has(other),"Reject conflicting group")
