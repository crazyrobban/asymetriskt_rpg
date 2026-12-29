extends SceneTree
## Starts a second, local Godot process. No router mapping is requested.

const Slots := preload("res://characters/slots.gd")
const Session := preload("res://multiplayer/session.gd")

var saves := DirAccess.create_temp("lobby")
var lobby: Node
var session: Session
var child := -1


func _initialize() -> void:
	run.call_deferred()
	create_timer(18.0).timeout.connect(func(): fail("Lobby test timed out"))


func fail(message: String) -> void:
	push_error(message)
	if child > 0 and OS.is_process_running(child):
		OS.kill(child)
	quit(1)


func run() -> void:
	var args := OS.get_cmdline_user_args()
	Slots.directory = saves.get_current_dir()
	var nickname := "Robert" if args.is_empty() else "Paul"
	if Slots.create(0, nickname, "Warrior" if args.is_empty() else "Mage") != OK:
		fail("Could not create test character")
		return
	change_scene_to_file("res://menu/main_menu.tscn")
	await scene_changed
	current_scene.get_node("Actions/Lobby").pressed.emit()
	await scene_changed
	lobby = current_scene
	session = lobby.session
	var identity := lobby.get_node("%Nickname")
	if not identity is Label or not identity.text.contains(nickname) or not identity.text.contains(Slots.active.base_class):
		fail("Lobby should show the selected character with a locked name and class")
		return
	if args.is_empty():
		await check_picker()
		await test_host()
	else:
		await test_guest(args[0])


func check_picker() -> void:
	var change: Button = lobby.get_node("%Change")
	var picker: Control = lobby.get_node("Picker")
	if Slots.create(1, "Ingrid", "Rogue") != OK or not Slots.select(0):
		fail("Could not prepare an alternate slot")
		return
	change.pressed.emit()
	if not picker.visible or lobby.get_node("Screen").visible or picker.get_node("Back").text != "Back to lobby":
		fail("Lobby picker did not replace setup")
		return
	press_escape()
	await process_frame
	if picker.visible or not change.has_focus() or Slots.active.slot != 0:
		fail("Cancelling the picker should restore setup and its focus")
		return
	for i in [1, 0]:
		change.pressed.emit()
		picker.get_node("Cards").get_child(i).pressed.emit()
		await process_frame
		var text: String = lobby.get_node("%Nickname").text
		if picker.visible or Slots.active.slot != i or not text.contains(Slots.active.name) \
				or not text.contains(Slots.active.base_class) or not lobby.get_node("%Level").text.ends_with("0%d" % (i + 1)):
			fail("Lobby details did not refresh after switching character")
			return


func test_host() -> void:
	lobby.get_node("%Automatic").button_pressed = false
	lobby.get_node("%Action").pressed.emit()
	session.launch()
	if session.state != Session.State.WAITING or not lobby.get_node("%Action").disabled:
		fail("Empty lobby should wait for a guest")
		return
	if not lobby.get_node("%Sharing").is_visible_in_tree() or lobby.get_node("%Slots").get_child_count() != 4 \
			or not lobby.get_node("%PartyCount").text.ends_with("1 / 4"):
		fail("Host should see a private invite and the four lobby seats")
		return
	var invite := session.invite(session.addresses.find("127.0.0.1"))
	child = OS.create_process(OS.get_executable_path(), [
		"--headless", "--path", ProjectSettings.globalize_path("res://"),
		"--script", "tests/lobby.gd", "--", invite])
	if child < 0:
		fail("Could not start second Godot process")
		return
	while session.state != Session.State.READY:
		await process_frame
	var guest := {"name": "Paul", "base_class": "Mage", "appearance": Slots.Appearance.normalize("Mage")}
	if guest not in session.players.values() or lobby.get_node("%Action").disabled:
		fail("Guest missing or start disabled")
		return
	await create_timer(0.35).timeout
	lobby.get_node("%Action").pressed.emit()
	await session.started
	await check_world(true)
	lobby.level.inventory.open()
	if paused or not lobby.level.inventory.screen.visible:
		fail("Host inventory paused the session")
		return
	while session.state == Session.State.PLAYING:
		await process_frame
	if session.state != Session.State.WAITING or lobby.level or session.players.size() != 1 \
			or paused or not lobby.get_node("%Copy").is_visible_in_tree():
		fail("Guest departure should return host to waiting lobby")
		return
	# The host can welcome another guest, then end the session from the lobby.
	while session.state != Session.State.READY:
		await process_frame
	lobby.get_node("%Back").pressed.emit()
	while OS.is_process_running(child):
		await process_frame
	if OS.get_process_exit_code(child) != 0:
		fail("Guest failed")
		return
	print("PASS: host start, independent cameras, shared movement and guest departure")
	quit()


func press_escape() -> void:
	for down in [true, false]:
		var escape := InputEventKey.new()
		escape.keycode = KEY_ESCAPE
		escape.pressed = down
		root.push_input(escape)


func test_guest(invite: String) -> void:
	lobby.get_node("%Join").button_pressed = true
	var field: LineEdit = lobby.get_node("%Invite")
	var backup: CheckBox = lobby.get_node("%BackupMapping")
	if not backup.visible or backup.button_pressed or backup.get_global_rect().intersects(
			lobby.get_node("%Status").get_global_rect()):
		fail("The backup port must be opt-in and clear of connection messages")
		return
	if not field.secret or not field.has_focus() or not lobby.get_node("%Paste").is_visible_in_tree():
		fail("Join mode should focus a masked invite field")
		return
	# Only exercise the OS button on a headless display. Never read or
	# replace a contributor's desktop clipboard during a test run.
	if DisplayServer.get_name() == "headless":
		lobby.get_node("%Paste").pressed.emit()
	lobby._replace_invite("  " + invite + "\n")
	if field.text != invite or field.caret_column != invite.length() or not field.secret:
		fail("Pasting must replace a masked invite and leave it editable")
		return
	for bad in ["", "one\ntwo", "a".repeat(81)]:
		lobby._replace_invite(bad)
		if field.text != invite:
			fail("Empty, multiline or oversized clipboard content replaced the invite")
			return
	field.text = "invalid"
	lobby.get_node("%Action").pressed.emit()
	if session.state != Session.State.IDLE or not field.has_focus() or not field.editable:
		fail("Invalid invite should leave the field ready to try again")
		return
	var wrong_digit := "a" if not invite.ends_with("a") else "b"
	lobby.get_node("%Invite").text = invite.left(-1) + wrong_digit
	lobby.get_node("%Action").pressed.emit()
	if field.editable or not lobby.get_node("%Change").disabled or session.connection_seconds_left() <= 0 \
			or not lobby.get_node("%Back").has_focus():
		fail("The connection attempt must be cancellable with character changes locked")
		return
	while session.state == Session.State.CONNECTING:
		await process_frame
	if session.state != Session.State.IDLE or not field.has_focus() or not field.editable \
			or field.get_selected_text() != field.text or lobby.get_node("%Change").disabled:
		fail("Rejected invite must be selected for replacement with setup restored")
		return
	await create_timer(0.25).timeout
	lobby.get_node("%Invite").text = invite
	lobby.get_node("%Action").pressed.emit()
	while session.state == Session.State.CONNECTING:
		await process_frame
	session.launch()
	var host := {"name": "Robert", "base_class": "Warrior", "appearance": Slots.Appearance.normalize("Warrior")}
	if session.state != Session.State.READY or session.players.get(1) != host or lobby.level \
			or lobby.get_node("%Action").visible or lobby.get_node("%Sharing").is_visible_in_tree():
		fail("Guest should be connected and unable to start")
		return
	if session.migration.successor != session.multiplayer.get_unique_id() \
			or not "Backup host" in lobby.get_node("%Slots").get_child(1).accessibility_name:
		fail("The sole guest should be nominated before launch")
		return
	await session.started
	await check_world(false)
	await create_timer(0.5).timeout
	var menu: CanvasLayer = lobby.level.escape_menu
	var player: CharacterBody3D = lobby.level.player
	var start := player.position
	press_escape()
	if paused or session.state != Session.State.PLAYING or not menu.visible:
		fail("Opening the menu should keep co-op running")
		return
	for action in ["attack", "move_forward", "sneak", "block"]:
		Input.action_press(action)
	await create_timer(0.3).timeout
	if player.is_blocking or player.sneaking or player.attack.progress < 1.0 or player.position != start:
		fail("Menu input reached gameplay")
		return
	for action in ["attack", "move_forward", "sneak", "block"]:
		Input.action_release(action)
	menu.get_node("%Resume").pressed.emit()
	await create_timer(0.3).timeout
	if menu.visible or session.state != Session.State.PLAYING:
		fail("Co-op did not resume")
		return
	# Quit the level, then rejoin the waiting host from the main menu.
	press_escape()
	menu.get_node("%Quit").pressed.emit()
	await scene_changed
	if not current_scene.has_node("Actions/Lobby"):
		fail("Guest should return to the main menu")
		return
	await create_timer(0.35).timeout
	current_scene.get_node("Actions/Lobby").pressed.emit()
	await scene_changed
	lobby = current_scene
	session = lobby.session
	lobby.get_node("%Join").button_pressed = true
	lobby.get_node("%Invite").text = invite
	lobby.get_node("%Action").pressed.emit()
	await session.ended
	if session.state != Session.State.IDLE or not lobby.get_node("%Setup").visible:
		fail("Host departure should return guest to setup")
		return
	print("PASS: guest validation, controls, host-controlled transition and host departure")
	quit()


func check_world(is_host: bool) -> void:
	await physics_frame
	var player: CharacterBody3D = lobby.level.player
	if root.get_camera_3d() != player.get_node("Orbit/Shoulder/Camera3D"):
		fail("Camera belongs to wrong character")
		return
	if is_host:
		Input.action_press("move_forward")
	else:
		player.get_node("Orbit").rotation.y = -PI / 2.0
		Input.action_press("move_forward")
	await create_timer(0.7).timeout
	Input.action_release("move_forward")
	await create_timer(0.4).timeout
	var host_pos: Vector3 = player.position if is_host else lobby.companions.values()[0].position
	var guest_pos: Vector3 = lobby.companions.values()[0].position if is_host else player.position
	if host_pos.z > -1 or guest_pos.x < 1.9 or absf(guest_pos.z) > 0.1 or absf(host_pos.x + 0.9) > 0.1:
		fail("Unexpected host/guest positions %s %s" % [host_pos, guest_pos])
