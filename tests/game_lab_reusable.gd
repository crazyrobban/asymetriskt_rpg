extends SceneTree
## Exercise real UUID storage in scratch directories, never the project library.
const Book := preload("res://game_data/library.gd")
const Local := Book.Local
const Impact := preload("res://tools/game_lab/entry_impact.gd")
const Stats := preload("res://game_data/character_stats.gd")
const Publisher := preload("res://tools/game_lab/publication.gd")
var path := "res://.godot/reusable-" + Book.Ids.fresh()
var live := preload("res://tests/game_lab_fixtures.gd").library()
var failures := 0


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func _initialize() -> void:
	check(live.save_file(path), "Initial save")
	var work := Book.new(false)
	check(work.read_file(path), "Open working library")
	var slot := Local.add(work, "great_axe", "effects", {"chance": 25, "amount": 4, "duration": 6, "interval": 1})
	var other := Local.add(work, "great_axe", "effects", {"trigger": "parry_event"}, "Parry bonus")
	check("25%" in work.title(slot) and work.title(other) == "Parry bonus", "Optional names")
	check(work.validate() == "", work.validate())
	check(Book.Entries.override_value(work, "frost", "effects", "great_axe", slot, "chance", 40), "Individual exception")
	work.edit_field("great_axe", "effects", [other, slot])
	check(work.values("frost").effects == [other, slot], "Order independent slot identity")
	rolls(work, 40)
	var old := work.snapshot()
	check(not Local.promote(work, live, "great_axe", slot, "  ", persist), "Name required")
	check(not Local.promote(work, live, "great_axe", slot, "Ignite", func(_changes): return false), "Failed save")
	check(work.data() == old and not live.rows.has("ignite"), "Failed promotion leaves draft intact")
	var shared := Local.promote(work, live, "great_axe", slot, "Ignite", persist)
	check(shared == "ignite" and work.rows.ignite.uuid != work.record(slot).uuid, "Distinct identities")
	var cancelled := Book.new(false)
	check(cancelled.read_file(path) and cancelled.rows.has("ignite") and not cancelled.values("great_axe").effects,
		"Independent save survives cancelling the owner")
	check(work.values("frost").effects == [other, slot] and work.record(slot).shared == shared, "Replace in place")
	work.store = live.store
	work.edit_field("frost", "effects", [other, slot, shared])
	rolls(work, 40)
	check(work.save_file(path), "Save promoted owner " + work.error)
	var copy := Book.new(false)
	check(copy.read_file(path) and copy.data() == work.data(), "Exact reload " + copy.error)
	rolls(copy, 40)
	var new_type := copy.create("Weapon types", "Alternative", "great_axe")
	var linked: String = copy.values(new_type).effects[1]
	check(linked != slot and copy.record(linked).shared == "ignite", "Duplicate preserves shared link with fresh slot")
	Local.edit(copy, linked, "chance", 75)
	check(copy.values(slot).chance == 25, "Independent copy of overrides")
	check("ignite" in copy.links("great_axe", true) and "ignite" in copy.links("frost"), "Shared dependency")
	copy.edit_field("ignite", "duration", 8)
	check(copy.values(slot).duration == 8, "Follow shared values")
	check(Local.edit(copy, slot, "target", "Self"), "Non-numeric overrides")
	check(Local.make_local(copy, "great_axe", slot), "Make local")
	copy.edit_field("ignite", "duration", 9)
	check(copy.values(slot).duration == 8 and copy.values(slot).target == "Self", "Detached copy retains resolved values")
	conditions()
	duplicates()
	impact()
	orphans()
	publication()
	print("Reusable entry checks complete, %d failures" % failures)
	quit(int(failures > 0))


func persist(changes: Dictionary) -> bool:
	var candidate := Book.new(false)
	candidate.install(live.snapshot())
	candidate.rows.merge(changes)
	candidate.store = live.store
	return candidate.save_file(path)


func rolls(book: Book, chance: int) -> void:
	var stats := Stats.new(book)
	stats.compute("hero", "frost")
	var reference := RandomNumberGenerator.new()
	stats.rng.seed = 123
	reference.seed = 123
	check(stats.trigger("On miss", {}).is_empty() and stats.rng.state == reference.state, "No roll for a miss")
	for i in 12:
		var applied := reference.randf() * 100 < chance
		stats.pending.clear()
		stats.trigger("On hit", {})
		check(stats.rng.state == reference.state and stats.pending.size() == int(applied), "One seeded roll per hit")


func conditions() -> void:
	var b := preload("res://tests/game_lab_fixtures.gd").library()
	var mod := Local.add(b, "frost", "modifiers", {"amount": 10})
	var group := Local.add(b, "frost", "condition", {"mode": "All"}, "", "", mod)
	var nested := Local.add(b, "frost", "children", {"mode": "Any"}, "", "", group)
	var leaf := Local.add(b, "frost", "children", {"stat": "health", "threshold": 20}, "", "", nested)
	Local.add(b, "frost", "children", {"threshold": 50, "negate": true}, "", "", nested)
	Local.add(b, "frost", "children", {"negate": true}, "", "wounded", group)
	check(b.validate().is_empty(), b.validate())
	var stats := Stats.new(b)
	check(stats.compute("hero", "frost", {"health": 10}).strength == 10, "Shared leaf negated")
	check(stats.compute("hero", "frost", {"health": 40}).strength == 10, "Any false")
	check(stats.compute("hero", "frost", {"health": 60}).strength == 20, "Nested All and Any")
	Local.edit(b, nested, "negate", true)
	check(stats.compute("hero", "frost", {"health": 60}).strength == 10, "Negate group")
	var dup := b.create("Weapons", "Winter", "frost")
	var token: String = b.values(dup).modifiers[0]
	check(token != mod and b.record(token) != b.record(mod), "Fresh entry IDs")
	Local.edit(b, token, "amount", 20)
	check(b.values(mod).amount == 10 and b.values(token).amount == 20, "Independent local values")
	check("wounded" in b.links(dup, true), "Keep shared nested link")
	var old := b.snapshot()
	var bad := b.snapshot()
	bad.rows.frost.local_entries[nested].fields.children = [group]
	check(not b.restore_data(bad) and b.data() == old, "Reject condition cycles atomically")
	bad = b.snapshot()
	bad.rows.frost.local_entries[leaf].fields.stat = "heavy"
	check(not b.restore_data(bad), "Reject incorrect nested field type")
	var codec := Book.Ids.new()
	var backup := codec.encode(old)
	check(not codec.error and b.restore_data(backup) and b.data() == old, "Nested condition round trip")


func duplicates() -> void:
	var b := preload("res://tests/game_lab_fixtures.gd").library()
	var first := Local.add(b, "frost", "effects", {"chance": 25})
	var second := Local.duplicate_entry(b, "frost", "effects", first)
	check(first != second and b.values("frost").effects == [first, second], "Duplicate one local entry in place")
	for i in 2: Local.add(b, "frost", "modifiers", {"amount": 5})
	var stats := Stats.new(b)
	check(stats.compute("hero", "frost").strength == 20, "Independent modifiers stack")
	var reference := RandomNumberGenerator.new()
	stats.rng.seed = 21
	reference.seed = 21
	reference.randf()
	reference.randf()
	stats.trigger("On hit", {})
	check(stats.rng.state == reference.state, "Identical independent local effects roll separately")


func impact() -> void:
	var before := preload("res://tests/game_lab_fixtures.gd").library()
	var effect := Local.add(before, "frost", "effects", {"chance": 40}, "", "dot_burn")
	var after := Book.new(false)
	after.install(before.snapshot())
	after.rows.dot_burn.title = "Renamed"
	check(Impact.affected(before, after, ["dot_burn"]).is_empty(), "No interruption for rename")
	after.edit_field("dot_burn", "chance", 30)
	var report := Impact.affected(before, after, ["dot_burn"])
	check("flaming_strike" in report and "frost" not in report, "Only effective changes")
	after.edit_field("dot_burn", "duration", 12)
	check("frost" in Impact.affected(before, after, ["dot_burn"]), "Inherited duration changes")
	check(Local.edit(after, effect, "chance", 30) and not after.record(effect).fields.has("chance"), "Reset by matching base")
	check(Book.Entries.override_value(after, "frost", "effects", "frost", effect, "trigger", "parry_event"), "Override a trigger")
	var encoded := Book.Ids.new().encode(after.data())
	var restored := Book.new(false)
	check(restored.restore_data(encoded) and restored.data() == after.data(), "Override UUID round trip")
	check("parry_event" in restored.links("frost", true), "Direct dependencies include override links")
	var detached := Local.detach_link(restored, "ring", "effects", "parry_energy")
	check(detached and restored.values(detached).amount == 10, "Detach old shared link")
	restored.edit_field("parry_energy", "amount", 40)
	check(restored.values(detached).amount == 10 and restored.validate().is_empty(), "Independent legacy copy")


func orphans() -> void:
	var b := preload("res://tests/game_lab_fixtures.gd").library()
	var effect := Local.add(b, "great_axe", "effects", {"chance": 25})
	Book.Entries.override_value(b, "frost", "effects", "great_axe", effect, "chance", 40)
	b.edit_field("great_axe", "effects", [])
	check(b.validate().is_empty() and not b.values("frost").effects, "Orphan remains editable but inactive")
	check(Book.Entries.resolve_missing(b, "frost", "effects", effect, b.rows.great_axe.uuid, true), "Keep customised local entry")
	var kept: Array = Book.Entries.resolve(b, "frost", "effects").active
	check(kept.size() == 1 and kept[0].id != effect and kept[0].params.chance == 40, "Keep copies the payload into the new owner")
	check(b.validate(false).is_empty(), "Resolved orphan can publish")


func publication() -> void:
	var b := preload("res://tests/game_lab_fixtures.gd").library()
	var trigger_effect := Local.add(b, "ring", "effects", {"amount": 7})
	Local.add(b, "ring", "trigger", {"event": "On dodge"}, "", "", trigger_effect)
	var group := Local.add(b, "ring", "condition", {"mode": "Any"}, "", "", trigger_effect)
	var leaf := Local.add(b, "ring", "children", {"threshold": 60}, "", "", group)
	var saved := Book.new(false)
	var root := path + "-working"
	saved.install(b.snapshot())
	check(saved.save_file(root), "Save nested effect fixture")
	var promoted := Local.promote(b, saved, "ring", leaf, "Low health", func(changes):
		var candidate := Book.new(false)
		candidate.install(saved.snapshot())
		candidate.rows.merge(changes)
		candidate.store = saved.store
		return candidate.save_file(root))
	check(promoted == "low_health", "Promote an individual condition")
	b.store = saved.store
	check(b.save_file(root), "Save owner after condition promotion")
	var stage := Publisher.new()
	stage.open(path + "-published.tres")
	stage.saved(b.snapshot(), b.store)
	var ring: String = b.rows.ring.uuid
	var queue: Array = stage.review(ring).missing
	check(b.rows.low_health.uuid in queue, "Find nested dependencies")
	check(not stage.confirm_all(queue + [ring]), "Confirm owner and requirements")
	for uuid in queue:
		var problem := stage.publish(uuid)
		check(problem.is_empty(), "Publish required definition " + problem)
	check(not stage.publish(ring), "Publish owner with inline children")
	var reopened := Publisher.new()
	reopened.open(path + "-published.tres")
	var release := reopened.release.library
	check(not reopened.error and release.values(trigger_effect).amount == 7, "Published owner reloaded")
	var stats := Stats.new(release)
	stats.active_links = [trigger_effect]
	check(stats.trigger("On dodge", {"health": 10}).size() == 1, "Local trigger and mixed conditions")
	check(stats.trigger("On dodge", {"health": 90}).is_empty(), "False condition suppresses effect")
