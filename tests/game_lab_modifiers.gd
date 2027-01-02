extends SceneTree
## Exercise the same owner, calculation and publication paths used by Game Lab.
const Book := preload("res://game_data/library.gd")
const Rules := preload("res://game_data/modifier_rules.gd")
const Publication := preload("res://tools/game_lab/publication.gd")
var failures := 0
var book := preload("res://tests/game_lab_fixtures.gd").library()
var stat := ""


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func add(amount: float, fields := {}, owner := "iron_axe") -> String:
	return Book.Local.add(book,owner,"modifiers",{"numeric_only":true,"stat":stat,"amount":amount,
		"targeting":Book.Targets.rule("Weapons")}.merged(fields,true))


func typed(source: String, n: float, mode := "Adjust", dest := "Frost") -> String:
	return add(n,{"operation":"Percent","damage_mode":mode,"damage_source":source,"damage_type":dest})


func damage() -> Dictionary:
	return Book.Weapons.damage(book,"iron_axe")


func _initialize() -> void:
	check(book.ids("Modifiers").is_empty() and book.rows.size()==110,"Isolated example library has no modifiers")
	var resistance := book.create("Stats","Corruption resistance")
	var items := Rules.choices(book,"iron_axe","Characters")
	check(items.any(func(item): return item.id==resistance),"Discover new compatible stats")
	book.edit_field(resistance,"modifiable",false)
	check(not Rules.choices(book,"iron_axe","Characters").any(func(item): return item.id==resistance),"Skip locked stats")
	stat = book.Owners.register_field(book,"Weapons","base_damage")
	ranges()
	scaling()
	distribution()
	direct_types()
	origins()
	consent()
	publish()
	print("Local modifier checks complete, %d failures" % failures)
	quit(int(failures>0))


func ranges() -> void:
	var before := book.snapshot()
	var inherited := add(4,{"ranged":true,"amount_max":10},"great_axe")
	check(not Book.Entries.override_value(book,"iron_axe","modifiers","great_axe",inherited,"amount",7),"No assignment overrides")
	var local := add(4,{"ranged":true,"amount_max":10})
	var report := damage()
	check(report.total==88 and report.maximum==100,"Independent 4–10 ranges add 8–20")
	Book.Entries.enable(book,"iron_axe","modifiers","great_axe",inherited,false)
	Book.Local.edit(book,inherited,"amount",6)
	check(damage().total==84,"Disable one source")
	Book.Entries.enable(book,"iron_axe","modifiers","great_axe",inherited,true)
	check(damage().total==90 and book.values(local).amount==4,"Re-enable current source alongside local grant")
	var rng := RandomNumberGenerator.new()
	rng.seed = 123
	var expected := RandomNumberGenerator.new()
	expected.seed = 123
	var graph := Book.Graph.new(book)
	graph.rng = rng
	graph.bind("iron_axe",{stat:80},{stat:[[book.values(inherited),"type","a",inherited],[book.values(local),"item","b",local]]})
	var value := graph.resolve("iron_axe",stat)
	check(value.effective==80+expected.randi_range(6,10)+expected.randi_range(4,10) and rng.state==expected.state,"Consume exactly two rolls")
	check(graph.resolve("iron_axe",stat)==value and rng.state==expected.state,"Re-reading the same calculation does not reroll")
	var group := book.create("Stacking groups","Best bonus")
	book.rows[group].fields = {"stat":stat,"method":"Strongest wins","direction":"Increase","basis":"Points"}
	check(damage().total==86,"Automatically group the two grants")
	Book.Local.edit(book,local,"assignment","Excluded")
	check(damage().total==90,"Exclude one grant from the group")
	Book.Local.edit(book,local,"assignment","Manual")
	Book.Local.edit(book,local,"stack_group",group)
	check(damage().total==86,"Manually return a grant to the group")
	book.install(before)


func scaling() -> void:
	var graph := Book.Graph.new(book,"erik","iron_axe")
	graph.bind("erik",{"strength":20},{"strength":[[{"operation":"Add","amount":10},"Ring","ring"],
		[{"operation":"Add","amount":6,"temporary":true},"Buff","buff"]]})
	for mode in {"Base":10,"Persistent":15,"Effective":18}:
		var result := graph.scaled("iron_axe",{"amount":0.5,"scale_stat":"strength","scale_owner":"Wielder","read_value":mode})
		check(result.amount=={"Base":10,"Persistent":15,"Effective":18}[mode],"Read "+mode+" Strength")
	var spec := book.Owners.policy(book,"critical_chance")
	for operation in ["Add","Percent"]:
		var result := Book.S.Calc.calculate(20,spec,[[{"operation":operation,"amount":10},"Chance"]])
		check(result.effective==(30 if operation=="Add" else 22),"Percentage points and relative percentages")


func distribution() -> void:
	var before := book.snapshot()
	var owner := book.create("Traits","Split damage")
	book.edit_field("iron_axe","traits",[owner])
	for pair in [["Frost",50],["Fire",50],["Blunt",25]]:
		add(pair[1],{"damage_mode":"Convert damage","operation":"Percent","damage_type":pair[0]},owner)
	var report := damage()
	check(report.low.Frost==32 and report.low.Fire==32 and report.low.Blunt==16,"Scale 50/50/25 to 40/40/20")
	book.edit_field(owner,"modifiers",book.values(owner).modifiers.slice(0,2))
	report = damage()
	check(report.low.Frost==40 and report.low.Fire==40 and not report.conflict,"Removed source releases its share")
	book.install(before)


func direct_types() -> void:
	var before := book.snapshot()
	var options := Rules.choices(book,"iron_axe","Weapons")
	for kind in Rules.Gear.DAMAGE:
		var choice: Dictionary = options.filter(func(v): return v.damage==kind).front()
		check(not choice.missing and not Rules.inactive(choice,"Add"),"Offer "+kind+" without a trait")
		check(Rules.inactive(choice,"Convert damage")==(kind!="Slashing"),"Check the original "+kind+" pool")
		add(4,{"damage_mode":"Adjust","damage_source":kind,"ranged":true,"amount_max":10})
		check(damage().total==84 and damage().maximum==90,"Add an independent range of "+kind)
		book.edit_field("iron_axe","modifiers",[])
	var subtract := add(5,{"operation":"Subtract","damage_mode":"Adjust","damage_source":"Frost"})
	check(subtract in damage().inactive and not damage().low.has("Frost"),"Subtraction needs existing frost")
	book.edit_field("iron_axe","modifiers",[])
	var bonus := typed("Frost",50)
	var extra := add(4,{"damage_mode":"Adjust","damage_source":"Frost","ranged":true,"amount_max":10})
	check(damage().low.Frost==6 and damage().high.Frost==15,"Apply an earlier adjustment to both new endpoints")
	Book.Local.duplicate_entry(book,"iron_axe","modifiers",extra)
	check(damage().low.Frost==12 and damage().high.Frost==30,"Keep independent frost rolls")
	book.edit_field("iron_axe","modifiers",[bonus])
	check(bonus in damage().inactive and not damage().low.has("Frost"),"Remove the last source")
	var move := typed("Slashing",25,"Convert damage")
	var chained := typed("Frost",50,"Gain additional damage","Fire")
	check(damage().low.Slashing==60 and damage().low.Frost==30 and chained in damage().inactive,"Convert directly without chaining")
	var frost: Dictionary = Rules.choices(book,"iron_axe","Weapons").filter(func(v): return v.damage=="Frost").front()
	check(Rules.inactive(frost,"Convert damage") and not Rules.inactive(frost,"Percent"),"Converted frost accepts bonuses but cannot transfer again")
	Book.Local.edit(book,move,"damage_mode","Gain additional damage")
	check(damage().low.Slashing==80 and damage().low.Frost==30,"Gain directly and preserve the source")
	book.install(before)


func origins() -> void:
	var before := book.snapshot()
	var frost := typed("Frost",50)
	check(frost in damage().inactive and damage().total==80,"An adjustment cannot introduce frost")
	var edge := book.create("Traits","Frozen Edge")
	book.rows[edge].fields = {"damage_rule":"Add damage","damage_type":"Frost","damage_amount":4,"damage_max":10}
	book.edit_field("great_axe","traits",[edge])
	check(damage().low.Frost==6 and damage().high.Frost==15,"A trait activates both endpoints")
	Book.Entries.enable(book,"iron_axe","traits","great_axe",edge,false)
	check(frost in damage().inactive,"Disabling the trait restores inactivity")
	Book.Entries.enable(book,"iron_axe","traits","great_axe",edge,true)
	book.edit_field(edge,"damage_amount",10)
	typed("All physical damage",50)
	var transfer := typed("Slashing",50,"Convert damage")
	check(damage().total==155,"Original and final type both qualify")
	var attack := preload("res://game_data/character_stats.gd").new(book).attack("erik","iron_axe","heavy")
	check(attack.weapon==155,"Attack preview uses the same damage report")
	Book.Local.edit(book,transfer,"damage_mode","Gain additional damage")
	Book.Local.edit(book,transfer,"amount",25)
	check(damage().total==175,"Additional damage remembers where it came from")
	typed("All damage",10)
	check(damage().total==186,"A category matching both types counts only once")
	book.install(before)


func consent() -> void:
	var before := book.snapshot()
	var owner := book.create("Traits","Elemental edge")
	book.edit_field("iron_axe","traits",[owner])
	var first := typed("Slashing",80,"Convert damage")
	var second := typed("Slashing",40,"Convert damage","Fire")
	var gain := typed("Slashing",10,"Gain additional damage","Blunt")
	check(gain not in damage().inactive and damage().low.Blunt==8,"Direct gains introduce a damage type")
	book.edit_field("iron_axe","modifiers",[])
	for item in [["Frost",80],["Fire",40],["Blunt",10]]:
		var id := add(item[1],{"operation":"Percent","damage_mode":"Convert damage" if item[1]!=10 else "Gain additional damage",
			"damage_source":"Slashing","damage_type":item[0]},owner)
		if item[0]=="Frost": first = id
		if item[0]=="Fire": second = id
	var ctx := Book.Targets.context(book,"","iron_axe")
	var ally: Dictionary = ctx.grants.filter(func(g): return g.id==second).front()
	ally.friendly = true
	var declined := Book.Weapons.damage(book,"iron_axe",{},ctx)
	check(not declined.low.has("Fire") and declined.low.Blunt==8,"Declining conversion keeps unrelated benefits")
	ally.accepted = true
	var report := Book.Weapons.damage(book,"iron_axe",{},ctx)
	check(report.conflict and is_equal_approx(report.low.Frost,80.0*2/3) and is_equal_approx(report.low.Fire,80.0/3),"Accepted shares split proportionally")
	check(book.values(first).amount==80 and book.values(second).amount==40,"Preserve requests")
	ctx.grants.reverse()
	check(is_equal_approx(Book.Weapons.damage(book,"iron_axe",{},ctx).total,report.total),"Order independent")
	book.install(before)


func publish() -> void:
	var group := book.create("Groups","Blade techniques")
	book.Selections.set_member(book,group,"heavy",true)
	var targeting := Book.Targets.rule("Skills")
	targeting.mode = "Custom"
	targeting.include = [{"groups":[book.rows[group].uuid],"all":false}]
	var skill_stat := Book.Owners.register_field(book,"Skills","damage_scale")
	var skill_bonus := add(5,{"stat":skill_stat,"targeting":targeting})
	check("iron_axe" in book.references(group),"References include nested modifier users")
	var frost := typed("Frost",50)
	var path := "res://.godot/local-modifiers-"+Book.Ids.fresh()
	check(book.validate()=="","Allow inactive modifier "+book.validate())
	check(book.save_file(path),"Save "+book.error)
	var copy := Book.new(false)
	check(copy.read_file(path) and copy.values(frost).amount==50,"Reopen the same identity")
	var service := Publication.new()
	service.open(path+"-published.tres")
	service.saved(book.snapshot(),book.store)
	var ids := [book.rows.iron_axe.uuid]
	ids.append_array(service.plan(ids).suggested)
	check(not service.confirm_all(ids),"Approve only the isolated publication")
	var issue := service.apply_plan(service.plan(ids))
	check(not issue,"Publish an inactive modifier "+issue)
	if not issue: check(frost in Book.Weapons.damage(service.release.library,"iron_axe").inactive,"Preserve inactive grant")
	if not issue:
		var published = service.release.library
		check(published.rows.has(group),"Referenced group included in the publication")
		check(Book.Targets.selected(published,published.values(skill_bonus),"heavy").state=="Applied","Published matching uses preserved membership")
		book.Selections.set_member(book,group,"heavy",false)
		check(Book.Targets.selected(book,book.values(skill_bonus),"heavy").state=="No match","Draft updates independently")
		check(Book.Targets.selected(published,published.values(skill_bonus),"heavy").state=="Applied","Draft changes cannot leak into released data")
	var cycle := add(1,{"scale_stat":stat})
	check(book.validate().contains("Circular formula") and book.save_file(path),"Save incomplete calculations but block release")
	Book.Local.edit(book,cycle,"scale_stat","")
	Book.Local.edit(book,cycle,"condition","wounded")
	check(book.validate().contains("trait"),"Reject direct activation")
	Book.Local.edit(book,cycle,"condition","")
	var selection := book.create("Selections","Conditional selection")
	book.rows[selection].fields = {"targeting":Book.Targets.rule("Weapons"),"condition":"wounded"}
	Book.Local.edit(book,cycle,"selection",selection)
	check(book.validate().contains("condition"),"Reject indirect activation")
