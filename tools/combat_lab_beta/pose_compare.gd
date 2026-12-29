extends "res://tools/combat_lab_beta/chrome.gd"
## Compare two samples of the same chain in world space. Keep the camera
## fixed across both samples so a foot sliding forward stays visible.
signal closed
signal guide_requested

const Guide := preload("res://tools/combat_lab_beta/combo_guide.gd")
const Chain := preload("res://tools/combat_lab_beta/chain_preview.gd")
const Stage := preload("res://tools/combat_lab_beta/chain_preview.tscn")
const EXTRA_FRAMES := [0, 3, 7, 11]
const LEAD := 18
enum Mode { PAIR, OVERLAY, REPLAY }
var rigs: Array[Chain] = []
var panes: Array[SubViewportContainer] = []
var captions: Array[Label] = []
var details: Array[Label] = []
var headings: Array[Label] = []
var study: bool:
	get: return move >= 2
var modes: Array[Button] = []
var picker: OptionButton
var spacing: OptionButton
var hint: Label
var move := 0
var mode := Mode.PAIR
var join_tick := 0
var centre := Vector3.ZERO
var yaw := -1.32
var pitch := 0.13
var distance := 4.65
var credit := 0.0


func _ready() -> void:
	surface(Rect2(0, 0, 1280, 720), Color("080f17"))
	surface(Rect2(0, 0, 1280, 66))
	label(self, Rect2(20, 0, 200, 66), "Compare poses", 21)
	picker = options(self, Rect2(210, 14, 255, 38), Guide.NAMES + [Guide.ROUTES[2][0], Guide.ROUTES[3][0]], 0, inspect)
	for i in 3:
		var title: String = ["Side by side", "Overlay", "Play at ¼×"][i]
		modes.append(button(self, Rect2(494 + i * 122, 14, 116, 38), title, set_mode.bind(i)))
	button(self, Rect2(916, 14, 180, 38), "Combo design guide", guide_requested.emit)
	button(self, Rect2(1104, 14, 156, 38), "Back to combo", closed.emit)
	for i in 2:
		_pane(i)
		captions.append(label(self, Rect2(20 + i * 626, 70, 612, 38), "", 15, [MINT, GOLD][i]))
	surface(Rect2(20, 483, 1240, 54))
	hint = label(self, Rect2(34, 483, 510, 54), "", 14, DIM)
	spacing = options(self, Rect2(560, 493, 242, 34),
		["End and start  ·  1 frame apart", "7 frames apart", "15 frames apart", "23 frames apart"], 0,
		func(_index): _sample())
	label(self, Rect2(815, 483, 302, 54), "Drag to rotate   ·   Scroll to zoom", 14, DIM).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button(self, Rect2(1127, 493, 119, 34), "Reset view", reset_view)
	for i in 3:
		var tile := surface(Rect2(20 + 416 * i, 551, 408, 149))
		headings.append(label(tile, Rect2(16, 10, 376, 30), "", 17, [MINT, INK, GOLD][i]))
		var line := label(tile, Rect2(16, 47, 376, 96), "", 15, DIM)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		details.append(line)


func _pane(i: int) -> void:
	var pane := SubViewportContainer.new()
	pane.stretch = true
	put(self, pane, Rect2(20 + 626 * i, 110, 614, 370))
	pane.gui_input.connect(_orbit)
	panes.append(pane)
	var view := SubViewport.new()
	view.own_world_3d = true
	view.gui_disable_input = true
	view.msaa_3d = Viewport.MSAA_2X
	pane.add_child(view)
	var rig: Chain = Stage.instantiate()
	view.add_child(rig)
	rig.measure()
	rig.target.hide()
	rigs.append(rig)


func open(index: int) -> void:
	mode = Mode.PAIR
	spacing.select(0)
	show()
	inspect(index)
	reset_view()


func inspect(index: int) -> void:
	if study:
		# The second rig was posing a separate opener. Restore the chain.
		rigs[1].selected = Chain.Action.HEAVY
		rigs[1].rewind()
	move = index
	picker.select(move)
	join_tick = rigs[0].starts[1 if study else move + 1]
	# The lab draws the outgoing pose before switching actions on this tick.
	rigs[0].seek(join_tick)
	centre = rigs[0].actor.position + Vector3(0, 1.30, -0.55)
	for i in 3:
		headings[i].text = ["What is missing", "What to watch", "Try this"][i] if study else ["Why it works", "What to watch", "If it looks wrong"][i]
		details[i].text = Guide.EXAMPLES[move][i]
	modes[Mode.REPLAY].disabled = study
	modes[Mode.REPLAY].tooltip_text = "These attacks have no connecting animation." if study else ""
	set_mode(Mode.PAIR if study else mode)


func set_mode(next: Mode) -> void:
	if study and next == Mode.REPLAY:
		return
	mode = next
	credit = 0.0
	for i in modes.size():
		tint(modes[i], i == mode)
	var overlay := mode == Mode.OVERLAY
	var replay := mode == Mode.REPLAY
	panes[0].size.x = 614 if mode == Mode.PAIR else 1240
	panes[1].visible = not replay
	panes[1].position.x = 20 if overlay else 646
	panes[1].size.x = panes[0].size.x
	# Keep the floor and its distance rings only in the first layer.
	var view: SubViewport = panes[1].get_child(0)
	view.transparent_bg = overlay
	rigs[1].get_node("Studio/Floor").visible = not overlay
	for child in rigs[1].get_children():
		if child is MeshInstance3D:
			child.visible = not overlay
	panes[1].modulate = Color(1.0, 0.81, 0.48, 0.6) if overlay else Color.WHITE
	spacing.visible = not replay and not study
	hint.text = ["Poses look alike? Increase the gap to see how the axe travels.",
		"The gold pose is the later one. Widen the gap to see more motion.",
		"Looping the transition at quarter speed. Press Space to compare the poses."][mode]
	if study:
		hint.text = "Separate attacks aligned at the same origin for inspection. No connecting animation exists."
	hint.size.x = 760 if replay or study else 510
	_sample()
	_camera()


func _study_poses() -> void:
	# Two independent samples. Never invent a playable transition between them.
	var second := rigs[1]
	second.selected = Chain.Action.OVERHEAD if move == 2 else Chain.Action.HEAVY
	second.rewind()
	while second.cursor < second.length and second.attack.timing.phase_at(second.attack.progress) < 2:
		second.advance()
	second.actor.position = rigs[0].actor.position
	captions[0].text = "END    /    Heavy attack      ·      Frame %d" % join_tick
	captions[1].text = "WINDUP    /    %s      ·      Separate attack, frame %d" % [
		"Overhead" if move == 2 else "Heavy attack", second.cursor]


func _sample() -> void:
	if study:
		_study_poses()
		return
	if mode == Mode.REPLAY:
		rigs[0].seek(join_tick - LEAD)
		_replay_labels()
		return
	var extra: int = EXTRA_FRAMES[spacing.selected]
	for i in 2:
		var frame := join_tick - extra if i == 0 else join_tick + 1 + extra
		rigs[i].seek(frame)
		var side := ["END", "START"] if not extra else ["BEFORE", "AFTER"]
		captions[i].text = "%s    /    %s      ·      Frame %d     ·     %d ms" % [
			side[i], Chain.TITLES[move + i], frame, roundi(frame / 0.06)]


func _replay_labels() -> void:
	var frame := rigs[0].cursor
	var index := move if frame <= join_tick else move + 1
	captions[0].text = "%s    /    Frame %d" % [Chain.TITLES[index], frame]
	captions[1].text = "Next swing begins on frame %d" % (join_tick + 1)


func _physics_process(delta: float) -> void:
	if not is_visible_in_tree() or mode != Mode.REPLAY:
		return
	credit += delta * 15
	while credit >= 1:
		credit -= 1
		if rigs[0].cursor >= join_tick + LEAD:
			rigs[0].seek(join_tick - LEAD)
		else:
			rigs[0].advance()
		_replay_labels()


func reset_view() -> void:
	yaw = -1.32
	pitch = 0.13
	distance = 4.65
	_camera()


func _orbit(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT):
		yaw -= event.relative.x * 0.008
		pitch = clampf(pitch + event.relative.y * 0.006, -0.05, 1.4)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			distance = clampf(distance + (-0.3 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 0.3), 2, 10)
	_camera()


func _camera() -> void:
	# The first transition happens close to the floor. Leave room above
	# the fighter for the wider arc when playing the whole transition.
	var focus := centre
	var zoom := distance
	if move == 0 and mode != Mode.REPLAY:
		focus += Vector3(0, -0.5, -0.25)
		zoom *= 0.88
	for rig in rigs:
		rig.camera.fov = 43
		rig.camera.position = focus + zoom * Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
		rig.camera.look_at(focus)
