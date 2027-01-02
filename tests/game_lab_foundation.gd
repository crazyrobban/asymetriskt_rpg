extends SceneTree
## Phase 1 compatibility checks. All writes are confined to an isolated test library.
const Book := preload("res://game_data/library.gd")
const Layout := preload("res://tools/game_lab/editor_layout.gd")
const Navigation := preload("res://tools/game_lab/navigation.gd")
const Ids := Book.Ids
const Store := Book.Store
const Version := Ids.Migrations
var failures := 0


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func _initialize() -> void:
	var book := preload("res://tests/game_lab_fixtures.gd").library()
	check_layout(book)
	check_properties(book)
	check_migrations(book)
	check_backup(book)
	check_project_files()
	print("Game Lab foundation checks complete, %d failures" % failures)
	quit(int(failures > 0))


func check_layout(book: Book) -> void:
	var visible := Navigation.DEDICATED.duplicate()
	for kinds in Navigation.GROUPS.values(): visible.append_array(kinds)
	for kind in Book.S.KINDS:
		check(visible.count(kind) == (0 if kind=="Modifiers" else 1), "Existing menu entry for " + kind)
		var properties := book.properties(kind)
		var grouped := []
		for keys in Layout.groups(kind, properties).values(): grouped.append_array(keys)
		check(grouped.size() == properties.size(), "Group size for " + kind)
		for key in properties:
			check(grouped.count(key) == 1, "One group for " + kind + "/" + key)
			var field: Book.S.Property = properties[key]
			check(field.accepts(field.default_value), "Valid default for " + kind + "/" + key)
			if field.target_kind:
				check(field.target_kind in Book.S.KINDS, "Known target for " + key)
		if kind in Layout.SECTIONS:
			check(grouped == properties.keys(), "Existing flat editor order for " + kind)
	for kind in visible: check(kind in Book.S.KINDS, "Known menu entry " + kind)
	var layout := Layout.groups("Skills", book.properties("Skills"))
	layout.Calculation = ["invented"]
	check(not book.properties("Skills").has("invented") and book.validate().is_empty(), "Layout cannot define fields")
	var changed := book.snapshot()
	changed.rows.frost.kind = "Unknown"
	check(not book.restore_data(changed), "An unknown kind fails validation")


func check_properties(book: Book) -> void:
	var mass: Book.S.Property = book.properties("Weapons").mass
	check(mass.unit == "kg" and mass.step == 0.1 and mass.accepts(8.5), "Numeric metadata")
	check(not mass.accepts(0) and not mass.accepts(INF) and not mass.accepts("8.5"), "Numeric bounds and types")
	var effect := book.properties("Effects")
	check(effect.trigger.target_kind == "Triggers" and effect.trigger.requires_link, "Required reference")
	check(not effect.trigger.accepts("") and effect.condition.accepts(""), "Optional reference")
	check(effect.target.accepts("Self") and not effect.target.accepts("Unknown"), "Choice validation")
	check(effect.tags.multiple and effect.tags.target_kind == "Tags", "Multiple references")
	var invalid := book.snapshot()
	invalid.rows.frost.fields.tags = ["hero"]
	check(not book.restore_data(invalid), "Reject a link to the wrong kind")


func check_migrations(book: Book) -> void:
	book.bound = "frost"
	book.npcs = {"raider": {"max_health": 215}}
	var old := book.snapshot()
	var bundle := Ids.new().encode(old)
	for record in bundle.definitions:
		check(record.schema_version == Version.CURRENT, "Version written for " + record.internal_name)
		record.erase("schema_version")
		record.erase("slot_order")
	var fixture := bundle.duplicate(true)
	var restored := Book.new(false)
	check(restored.restore_data(bundle) and restored.data() == old, "Legacy snapshot including NPCs and binding")
	check(bundle == fixture, "Loading preserves input records")
	for key in book.rows:
		check(restored.links(key) == book.links(key) and restored.values(key) == book.values(key), "Preserve " + key)
		if book.rows[key].kind in Book.S.TYPES:
			check(restored.slots(key) == book.slots(key) and restored.slots(key).keys() == book.slots(key).keys(), "Preserve move order and overrides")
	var current := Ids.new().encode(restored.data())
	check(restored.restore_data(current) and Ids.new().encode(restored.data()) == current, "Migration is idempotent")
	for invalid in [Version.CURRENT + 1, -1, 0.5, "1", null]:
		fixture.definitions[0].schema_version = invalid
		check(not restored.restore_data(fixture) and restored.data() == old, "Refuse invalid versions without replacing data")


func check_backup(book: Book) -> void:
	var profile := "res://.godot/foundation-" + Ids.fresh() + ".json"
	var private_copy := Book.new(false)
	private_copy.install(book.snapshot())
	check(private_copy.save_file(profile), "Create indexed backup")
	var index := Store.index_path(profile)
	var catalogue := Store._load(index, "catalogue")
	var uuid: String = book.rows.frost.uuid
	var relative: String = catalogue.files[uuid]
	var file := index.get_base_dir().path_join(relative)
	var legacy := Store._load(file, "definition")
	legacy.erase("schema_version")
	check(Store._save(file, "definition", legacy), "Unversioned backup fixture")
	var restored := Book.new(false)
	check(restored.read_file(profile) and restored.data() == book.data(), "Open older indexed backup")
	check(restored.save_file(profile) and Store._load(index, "catalogue").files[uuid] == relative, "Reuse unchanged backup record")
	legacy.schema_version = Version.CURRENT + 1
	check(Store._save(file, "definition", legacy), "Future backup fixture")
	check(not restored.read_file(profile) and restored.data() == book.data(), "Keep working data on invalid backup")


func check_project_files() -> void:
	var path := "res://.godot/foundation-" + Ids.fresh()
	var book := preload("res://tests/game_lab_fixtures.gd").library()
	check(book.save_file(path), "Create sandbox")
	var file := path.path_join("weapons/" + book.rows.frost.uuid + ".tres")
	var record := Store._load(file, "definition")
	record.erase("schema_version")
	check(Store._save(file, "definition", record), "Write unversioned record beside current records")
	var before := FileAccess.get_sha256(file)
	var mixed := Book.new(false)
	check(mixed.read_file(path) and mixed.data() == book.data(), "Mixed versions resolve correctly")
	mixed.rows.hero.note = "Unrelated change"
	check(mixed.save_file(path) and FileAccess.get_sha256(file) == before, "Untouched files stay unchanged")
	mixed.rows.frost.note = "Edited after migration"
	check(mixed.save_file(path) and Store._load(file, "definition").schema_version == Version.CURRENT, "Edited record upgrades on save")
	check(book.read_file(path) and mixed.data() == book.data(), "Reopen upgraded project")
	record.schema_version = Version.CURRENT + 1
	check(Store._save(file, "definition", record), "Write future fixture")
	before = FileAccess.get_sha256(file)
	check(not mixed.read_file(path) and mixed.data() == book.data(), "Future file leaves working copy intact")
	check(not mixed.save_file(path) and FileAccess.get_sha256(file) == before, "Prevent overwriting a future file")
