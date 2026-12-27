extends SceneTree
## Exercise real defeats and reload the same slots in a new Godot process.

const Slots := preload("res://characters/slots.gd")
const Progression := preload("res://characters/progression.gd")
var saves: DirAccess
var failed := false


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func load_slot(slot: int, level: int, xp: int, goal: int) -> void:
	check(Slots.select(slot), "Select slot %d" % slot)
	change_scene_to_file("res://levels/block_practice.tscn")
	await scene_changed
	await process_frame
	await process_frame
	var hud: Control = current_scene.player.hud
	check(hud.level == level and hud.values.w == xp and hud.limits.w == goal,
			"Slot %d should show level %d and %d/%d XP" % [slot, level, xp, goal])


func run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		Slots.directory = args[0]
		await load_slot(1, 3, 0, 200)
		await load_slot(0, 2, 10, 150)
		if not failed:
			print("PASS: both characters retained their own XP and level after restart")
	else:
		saves = DirAccess.create_temp("progression")
		Slots.directory = saves.get_current_dir()
		check(Slots.create(0, "Rook", "Warrior") == OK, "First character")
		check(Slots.create(1, "Robin", "Rogue") == OK, "Second character")
		await check_combat()
		await check_restart()
		check_progression()
		if not failed:
			print("PASS: defeat rewards, thresholds, carryover, persistence and save protection")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit(1 if failed else 0)


func check_combat() -> void:
	await load_slot(0, 1, 0, 100)
	var player: CharacterBody3D = current_scene.player
	var raider: CharacterBody3D = current_scene.raider
	raider.take_damage(99)
	check(player.progression.total_xp == 0, "A nonlethal hit should not grant XP")
	raider.take_damage(1)
	raider.take_damage(1)
	check(player.progression.total_xp == 50, "One reward for a defeated raider")
	for i in 3:
		current_scene._spawn_imp()
		var imp: CharacterBody3D = current_scene.get_node("Imps").get_child(-1)
		imp.take_damage(imp.health)
		await physics_frame
		check(player.progression.total_xp == 50 + 20 * (i + 1), "Demon Imp reward")
	await process_frame
	await process_frame
	check(player.hud.level == 2 and player.hud.values.w == 10 and player.hud.limits.w == 150,
			"Level-up should carry the extra XP into the next bar")
	await load_slot(1, 1, 0, 100)
	current_scene.player.gain_xp(250)
	await load_slot(0, 2, 10, 150)


func check_restart() -> void:
	var child := OS.create_process(OS.get_executable_path(), [
		"--headless", "--path", ProjectSettings.globalize_path("res://"),
		"--fixed-fps", "60", "--script", "tests/progression.gd", "--", Slots.directory])
	while child > 0 and OS.is_process_running(child):
		await process_frame
	check(child > 0 and OS.get_process_exit_code(child) == 0, "Restart check failed")


func check_progression() -> void:
	var progress := Progression.new({})
	progress.grant(0)
	progress.grant(-10)
	check(progress.total_xp == 0, "No XP loss or negative progress")
	progress.grant(465)
	check(progress.level == 4 and progress.xp == 15 and progress.xp_goal == 250,
			"One grant should cross multiple thresholds")
	var path := Slots.slot_path(1).path_join("progression.json")
	check(Slots.write_json(path, {"total_xp": -1}) == OK, "Invalid progress fixture")
	progress = Progression.new(Slots.read(1))
	progress.grant(20)
	check(progress.save_error != OK and JSON.parse_string(FileAccess.get_file_as_string(path)).total_xp == -1,
			"Invalid progress must not be overwritten")
