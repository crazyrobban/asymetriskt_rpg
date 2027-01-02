extends SceneTree
## Only isolated definitions and scratch publication paths are used here.
const Book := preload("res://game_data/library.gd")
const E := Book.Entries
const Changes := preload("res://tools/game_lab/inheritance_changes.gd")
const Publisher := preload("res://tools/game_lab/publication.gd")
const Stats := preload("res://game_data/character_stats.gd")
const Fixtures := preload("res://tests/game_lab_fixtures.gd")
var failures := 0
var book := preload("res://tests/game_lab_fixtures.gd").library()
var root_path := "res://.godot/inheritance-" + Book.Ids.fresh()


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func _initialize() -> void:
	Fixtures.add_armour(book)
	Fixtures._add(book.rows,"boost_strength","Modifiers","Legacy strength",{"stat":"strength"})
	weapons()
	sources()
	persistence()
	publication()
	check(book.validate() == "", book.error)
	print("Game Lab inheritance checks complete, %d failures" % failures)
	quit(int(failures > 0))


func weapons() -> void:
	for name_text in ["Sharpenable", "Heavy Hitter", "Frostbound", "Armour Breaker"]:
		book.create("Traits", name_text)
	book.edit_field("great_axe", "traits", ["sharpenable", "heavy_hitter"])
	book.edit_field("frost", "traits", ["sharpenable", "frostbound"])
	check(book.values("frost").traits == ["sharpenable", "frostbound"], "Local change only")
	check(book.values("steel_axe").traits == ["sharpenable", "heavy_hitter"], "Sibling unaffected")
	var old := book.snapshot()
	var preview := E.preview_mode(book, "frost", "traits", true)
	check(preview.ids == book.values("frost").traits and book.data() == old, "Preview is read only")
	E.set_selected(book, "frost", "traits", true)
	var review := Changes.source_state(book, "frost", "traits")
	book.edit_field("great_axe", "traits", ["sharpenable", "heavy_hitter", "armour_breaker"])
	check(book.values("frost").traits == ["sharpenable", "frostbound"], "Only selected entries")
	check(E.resolve(book, "frost", "traits").disabled.size() == 2, "Count disabled")
	var delta := Changes.source_changes(review, Changes.source_state(book, "frost", "traits"))
	check(delta.size() == 1 and delta[0].action == "added" and delta[0].target == book.rows.armour_breaker.uuid, "Flag excluded new grant")
	Changes.reset(book, "frost", Changes.DEFAULT_RESET, "Traits")
	check(book.values("frost").traits == ["sharpenable", "frostbound"], "Default reset protects selection and additions")
	check(E.preview_mode(book, "frost", "traits", false).ids.size() == 4, "Preview all grants")
	E.set_selected(book, "frost", "traits", false)
	check(book.values("frost").traits.size() == 4, "All restores new and disabled grants")
	book.edit_field("frost", "traits", ["sharpenable", "armour_breaker", "frostbound"])
	E.enable(book, "frost", "traits", "great_axe", "heavy_hitter", true)
	check(book.values("frost").traits.size() == 4, "Restore one grant")
	book.edit_field("executioner", "mass", 9.0)
	check(not book.customised("executioner", "mass"), "Typing the intermediate value restores inheritance")
	book.reset_field("heavy_axe", "mass")
	check(book.values("executioner").mass == book.properties("Weapon types").mass.default_value, "Follow the type after its reset")
	book.edit_field("frost", "mass", 6)
	book.edit_field("great_axe", "mass", 6)
	check(book.customised("frost", "mass"), "Source matching an override leaves it intact")
	book.edit_field("great_axe", "mass", 8)
	book.edit_field("frost", "base_damage", 121)
	book.checkpoint()
	Changes.reset(book, "frost", ["property"], "Physical")
	check(book.values("frost").mass == 8 and book.values("frost").base_damage == 121, "Only requested group")
	book.travel(true)
	check(book.values("frost").mass == 6, "Undo reset")
	Changes.reset(book, "frost", ["property"])
	check("frostbound" in book.values("frost").traits and book.rows.frost.moves.has("frost_nova"), "Keep local additions")
	book.assign_motion("iron_axe", "heavy", "greataxe_heavy_1")
	book.assign_motion("iron_axe", "heavy", "heavy_motion")
	check(not book.rows.iron_axe.moves.has("heavy"), "Matching animation follows the parent")
	# A legacy array is a replacement even if it is empty.
	book.rows.iron_axe.fields.traits = []
	check(book.values("iron_axe").traits == [], "Explicit empty list")
	book.reset_field("iron_axe", "traits")
	check(book.values("iron_axe").traits == book.values("great_axe").traits, "Restore old list")


func sources() -> void:
	var type := "construction_chainmail"
	var metal := "material_iron"
	for source in [type, metal]:
		book.edit_field(source, "traits", ["strong"])
		book.edit_field(source, "effects", ["parry_energy"])
		book.edit_field(source, "modifiers", ["boost_strength"])
	book.reset_field("mail", "modifiers")
	check(book.values("mail").traits == ["strong"], "Unique trait")
	E.enable(book, "mail", "traits", type, "strong", false)
	check(book.values("mail").traits == ["strong"], "Second grant survives")
	E.set_selected(book, "mail", "traits", true, metal)
	book.edit_field(metal, "traits", ["strong", "trained"])
	book.edit_field(type, "traits", ["strong", "frostbound"])
	check(book.values("mail").traits == ["frostbound", "strong"], "Per source mode")
	E.enable(book, "mail", "traits", metal, "strong", false)
	check(book.values("mail").traits == ["frostbound"], "Last source disabled")
	E.enable(book, "mail", "traits", metal, "strong", true)
	check(E.override_value(book, type, "effects", type, "parry_energy", "amount", 12), "Custom source value")
	check(E.override_value(book, metal, "effects", metal, "parry_energy", "amount", 15), "Custom second value")
	check(E.problem(book, "mail").contains("conflicting"), "Conflict requires review")
	E.enable(book, "mail", "effects", type, "parry_energy", false)
	check(not E.problem(book, "mail"), "Resolve conflict")
	check(E.override_value(book, "mail", "effects", metal, "parry_energy", "amount", 17), "Override one parameter")
	E.set_selected(book, "mail", "effects", true)
	check(E.resolve(book, "mail", "effects").settings.parry_energy.amount == 17, "Preserve override")
	check(E.override_value(book, "mail", "effects", metal, "parry_energy", "amount", 15), "Match parent")
	check(not E.rule(book.rows.mail, "effects").has("patches"), "Remove matching patch")
	book.rows.hero.fields.armour = ["mail"]
	var stats := Stats.new(book)
	var total: float = stats.compute("hero", "iron_axe").strength
	E.enable(book, "mail", "modifiers", metal, "boost_strength", false)
	check(stats.compute("hero", "iron_axe").strength == total - 5, "Independent modifier contributions")
	var events := stats.trigger(book.values("parry_event").event, {})
	check(events.size() == 1 and events[0].amount == 15, "One customised effect per event")
	E.override_value(book, "mail", "effects", metal, "parry_energy", "amount", 17)
	book.edit_field(metal, "effects", [])
	check(E.problem(book, "mail").contains("removed") and not book.values("mail").effects, "Orphan inactive")


func persistence() -> void:
	check(book.save_file(root_path), "Save draft with orphan " + book.error)
	var copy := Book.new(false)
	check(copy.read_file(root_path), "Reload edited definitions " + copy.error)
	if copy.error: return
	check(book.data() == copy.data(), "Exact UUID round trip")
	check(E.problem(copy, "mail").contains("removed"), "Orphan persists")
	var publisher := Publisher.new()
	publisher.open(root_path + "-release.tres")
	publisher.saved(copy.snapshot(), copy.store)
	check(publisher.review(copy.rows.mail.uuid).problem.contains("removed"), "Publication blocked")
	var uuid: String = copy.rows.material_iron.uuid
	check(E.resolve_missing(copy, "mail", "effects", "parry_energy", uuid, true), "Keep local")
	check(E.resolve(copy, "mail", "effects").settings.parry_energy.amount == 17, "Previous override retained")
	check(copy.validate(false).is_empty(), "Publication validation after keep")
	check(E.resolve_missing(book, "mail", "effects", "parry_energy", uuid, false), "Discard")
	check(not book.values("mail").effects and not E.problem(book, "mail"), "No regrant after discard")
	copy.edit_field("great_axe", "traits", copy.values("great_axe").traits + ["trained"])
	check("trained" in copy.values("frost").traits, "New grants after reload")
	var linked := copy.links("frost", true)
	check("frostbound" in linked and "trained" not in linked, "Only direct dependencies for publishing")
	var backup := root_path + "-backup.json"
	check(copy.save_file(backup), "Backup")
	var restored := Book.new(false)
	check(restored.read_file(backup) and restored.data() == copy.data(), "Private backup round trip")
	check(copy.save_file(root_path), "Save again")
	var bad := copy.snapshot()
	bad.rows.mail.entries.effects.add = ["hero"]
	check(not copy.restore_data(bad) and copy.values("mail").effects == ["parry_energy"], "Reject bad link atomically")
	bad = copy.snapshot()
	bad.rows.mail.entries.effects.patches.parry_energy.local.amount = INF
	check(not copy.restore_data(bad), "Reject invalid setting")


func publication() -> void:
	var owner := preload("res://tests/game_lab_fixtures.gd").library()
	Fixtures._add(owner.rows,"boost_strength","Modifiers","Legacy strength",{"stat":"strength"})
	var path := root_path + "-project"
	var release := root_path + "-game.tres"
	var stage := Publisher.new()
	stage.open(release)
	var parent := owner.create("Materials", "Gold")
	var child := owner.create("Materials", "Burnished gold", "", parent)
	owner.edit_field(parent, "modifiers", ["boost_strength"])
	E.override_value(owner, child, "modifiers", parent, "boost_strength", "amount", 7)
	check(owner.save_file(path), "Save an isolated publication fixture")
	stage.saved(owner.snapshot(), owner.store)
	for id in ["strength", "boost_strength", parent, child]:
		check(not stage.confirm_all([owner.rows[id].uuid]), "Approve " + id)
		var problem := stage.publish(owner.rows[id].uuid)
		check(problem.is_empty(), "Publish " + id + " " + problem)
	owner.edit_field(parent, "modifiers", [])
	check(owner.save_file(path), "Save the changed parent")
	stage.saved(owner.snapshot(), owner.store)
	check(stage.publish(owner.rows[parent].uuid).contains("removed"), "Block a change orphaning a published descendant")
	check(stage.publish(owner.rows[child].uuid).contains("removed"), "Block unresolved draft even with older live parent")
	var live := Publisher.new()
	live.open(release)
	var grants: Array = E.resolve(live.release.library, child, "modifiers").active
	check(grants.size() == 1 and grants[0].params.amount == 7, "Last good release survives both failures")
	E.resolve_missing(owner, child, "modifiers", "boost_strength", owner.rows[parent].uuid, false)
	check(owner.save_file(path), "Save the resolution")
	stage.saved(owner.snapshot(), owner.store)
	for id in [child, parent]:
		check(not stage.confirm_all([owner.rows[id].uuid]), "Approve resolution")
		check(stage.publish(owner.rows[id].uuid).is_empty(), "Publish resolved " + id)
	check(stage.release.library.values(child).modifiers.is_empty(), "Published grant removed")
