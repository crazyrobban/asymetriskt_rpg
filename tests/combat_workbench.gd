extends SceneTree

const Lab := preload("res://tools/combat_lab/playtest.gd")
const A := Lab.Action
var b
var failures := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func send(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	b._input(event)


func advance(count: int) -> void:
	for i in count:
		b._physics_process(Lab.STEP)


func click(button: MouseButton) -> void:
	var e := InputEventMouseButton.new()
	e.pressed = true
	e.button_index = button
	b._input(e)


func run() -> void:
	change_scene_to_file("res://tools/combat_lab/combat_lab.tscn")
	await scene_changed
	b = current_scene
	b.set_physics_process(false)
	await physics_frame
	await physics_frame
	check(b.active == b.demo and not b.testing, "Default mode")
	b.choose(2)
	b.speed.value = 0.5
	advance(40)
	check(b.demo.frame == 20, "Playback rate")
	b.toggle()
	b.step()
	check(b.demo.frame == 21, "Single step")
	b.seek(14)
	check(b.demo.frame == 14 and not b.running, "Scrub")
	b.knobs.phase1[0].value = 495
	check(b.demo.attack.timing.durations[1] == 495, "Playback windup not applied")
	b.show_tab(1)
	b.knobs.open[0].value = 32
	b.knobs.close[0].value = 79
	var open: int = b.demo._open_frame
	var close: int = b.demo._close_frame
	check(open > 10 and close < b.demo._join, "Window did not narrow")
	b.seek(12)
	send(KEY_F2)
	check(b.active == b.live and b.testing and b._captured, "No live stage")
	click(MOUSE_BUTTON_RIGHT)
	check(b.live.attack.timing.durations[1] == 495, "Lost shared windup")
	check(b.live._open_frame == open and b.live._close_frame == close, "Lost window")
	advance((open - 1) * 2)
	click(MOUSE_BUTTON_RIGHT)
	check(not b.live.queued and b.live.hud.key_hint.text == "WAIT", "Accepted early input")
	advance(2)
	check(b.live.hud.key_hint.text == "RMB NOW", "Prompt not aligned")
	click(MOUSE_BUTTON_RIGHT)
	check(b.live.queued, "Rejected first legal input")
	send(KEY_ESCAPE)
	var frozen: int = b.live.frame
	advance(10)
	check(not b._captured and b.live.frame == frozen, "Cannot tune while paused")
	send(KEY_F2)
	check(b.demo.frame == 12 and not b.running, "Lost paused playback position")
	send(KEY_F2)
	check(b.live.frame == frozen and b.live.queued, "Lost queued action")
	b.restart()
	click(MOUSE_BUTTON_RIGHT)
	advance(2 * close)
	click(MOUSE_BUTTON_RIGHT)
	check(not b.live.queued, "Accepted expired input")
	send(KEY_ESCAPE)
	b.tuning.path = "user://test_lab_%d.cfg" % Time.get_ticks_usec()
	b.preset(0)
	b.preset(2)
	check(b.speed.value == 1 and not b.tuning.windows, "Reset")
	b.preset(1)
	check(b.speed.value == 0.5 and b.tuning.profiles[1][1] == 495 and b.tuning.windows.has(1), "Preset round trip")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(b.tuning.path))
	b.preset(2)
	b.mode(false)
	b.choose(1)
	b.timeline.edited.emit(Vector2i(12, 31))
	check(b.demo._open_frame == 12 and b.demo._close_frame == 31, "Drag boundaries")
	b.restore_window()
	check(b.demo._open_frame == 5 and b.demo._close_frame == 36, "Restore default window")
	b.knobs.range[0].value = 2.6
	b.choose(10)
	advance(86)
	check(b.demo.action == A.RISE and b.demo.swing.missed_heavy and b.demo._join == 62, "Miss into rise")
	b.knobs.phase1[0].value = 290
	check(b.tuning.profiles[3][1] == 290, "Underhand timing")
	b.mode(true)
	check(is_equal_approx(b.live.actor.position.z, 2.6), "Lost target settings")
	b.target_changed(1)
	b.speed.value = 0.25
	advance(40)
	check(absf(b.live.target.position.z + 0.85 / 6) < 0.005, "Retreat clock")
	send(KEY_F11)
	check(b.screen.size.x >= 1279, "Clean view")
	send(KEY_F11)
	b.mode(false)
	b.target_changed(0)
	b.preset(2)
	for i in b.MOVES.size():
		b.choose(i)
		advance(10)
		check(b.active != null and b._elapsed >= 10, "Library selection %d" % i)
	for i in b.STUDIES.size():
		b.select_study(i + 1)
		advance(8)
		check(b.active == b.legacy and not b._finished, "Study %d" % i)
	for i in b.PARRIES.size():
		b.select_parry(i + 1)
		advance(9)
		check(b.pair.tick == 9 and b.pair.guard.style == i, "Parry %d" % i)
	change_scene_to_file("res://tools/combat_lab/playtest.tscn")
	await scene_changed
	check(current_scene.testing, "Playtest launch scene")
	if failures == 0:
		print("PASS: integrated modes, pause, clock, shared tuning, drag, input gates, presets, library and parries")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit(1 if failures else 0)
