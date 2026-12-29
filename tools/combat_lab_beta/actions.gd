extends "res://tools/combat_lab_beta/chrome.gd"

const Preview := preload("res://tools/combat_lab_beta/preview.gd")
const Stage := preload("res://tools/combat_lab_beta/preview.tscn")
const Inspector := preload("res://tools/combat_lab_beta/inspector.gd")
const Timeline := preload("res://tools/combat_lab_beta/timeline.gd")
const A := Preview.Action
const GROUPS := {"ATTACKS": [A.LIGHT, A.HEAVY, A.OVERHEAD, A.DRAW, A.BASH, A.KICK],
	"DEFENSE": [A.PARRY, A.DODGE], "STANCE": [A.IDLE]}
const SPEEDS := [0.1, 0.25, 0.5, 0.75, 1.0, 1.5, 2.0]
var preview: Preview
var inspector := Inspector.new()
var timeline := Timeline.new()
var library := {}
var categories := {}
var no_results: Label
var search := LineEdit.new()
var transport: Button
var loop: Button
var trace: Button
var slot: OptionButton
var grip: OptionButton
var rate: OptionButton
var clock: Label
var message: Label
var readout: Label
var playing := true
var looping := true
var dirty := true
var credit := 0.0
var yaw := -1.12
var pitch := 0.17
var distance := 4.65
var path := MeshInstance3D.new()


func _ready() -> void:
	surface(Rect2(0, 0, 1280, 720), Color("080f17"))
	_stage()
	_header()
	_library()
	_controls()
	var panel := surface(Rect2(980, 56, 300, 430))
	inspector.preview = preview
	put(panel, inspector, Rect2(0, 0, 300, 430))
	inspector.changed.connect(_edit)
	select_action(A.HEAVY)
	get_window().title = "Combat Lab Beta  |  Actions"


func _stage() -> void:
	var holder := SubViewportContainer.new()
	holder.stretch = true
	put(self, holder, Rect2(214, 56, 764, 430))
	holder.gui_input.connect(_camera_input)
	var view := SubViewport.new()
	view.own_world_3d = true
	view.gui_disable_input = true
	view.msaa_3d = Viewport.MSAA_2X
	holder.add_child(view)
	preview = Stage.instantiate()
	view.add_child(preview)
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.albedo_color = MINT
	path.material_override = ink
	path.hide()
	preview.add_child(path)
	_camera()


func _header() -> void:
	var bar := surface(Rect2(0, 0, 1280, 54))
	label(bar, Rect2(16, 0, 140, 54), "COMBAT LAB", 19)
	label(bar, Rect2(151, 0, 60, 54), "BETA", 13, GOLD)
	var i := 0
	for caption in ["Actions", "Combos", "Config", "Playtest"]:
		var x := 220 + i * 113
		label(bar, Rect2(x, 0, 110, 54), caption, 15, MINT if i == 0 else Color("8293a5")).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		i += 1
	surface(Rect2(228, 51, 94, 3), MINT)
	message = label(bar, Rect2(678, 0, 222, 54), "Beta presets · local only", 13, DIM)
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	slot = options(bar, Rect2(916, 10, 106, 34), ["Slot 1", "Slot 2", "Slot 3"], 0, func(_i): message.text = "")
	button(bar, Rect2(1030, 10, 68, 34), "Save", _preset.bind(0))
	button(bar, Rect2(1105, 10, 68, 34), "Load", _preset.bind(1))
	button(bar, Rect2(1180, 10, 86, 34), "Reset all", _preset.bind(2)).tooltip_text = "Restore beta defaults. Saved slots stay intact."


func _library() -> void:
	var left := surface(Rect2(0, 56, 212, 430))
	label(left, Rect2(15, 3, 180, 39), "Great axe", 19)
	search.placeholder_text = "Find an action"
	search.clear_button_enabled = true
	search.add_theme_font_size_override("font_size", 14)
	search.add_theme_stylebox_override("normal", style(Color("091420"), 5, 7))
	put(left, search, Rect2(12, 42, 187, 32))
	search.text_changed.connect(_filter)
	for group in GROUPS:
		categories[group] = label(left, Rect2(16, 0, 180, 22), group, 12, DIM)
		for a in GROUPS[group]:
			var title: String = "Underhand" if a == A.DRAW else Preview.NAMES[a]
			var item := button(left, Rect2(10, 0, 191, 29), "  " + title, select_action.bind(a))
			item.alignment = HORIZONTAL_ALIGNMENT_LEFT
			item.add_theme_stylebox_override("hover", style(Color("335064"), 4, 4))
			item.add_theme_stylebox_override("pressed", style(ACTIVE, 4, 4))
			library[a] = item
	no_results = label(left, Rect2(15, 85, 180, 34), "No matching actions", 14, DIM)
	_filter("")


func _filter(query: String) -> void:
	var y := 79
	for group in GROUPS:
		var header: Label = categories[group]
		header.hide()
		for a in GROUPS[group]:
			var item: Button = library[a]
			item.visible = query.strip_edges().is_empty() or item.text.containsn(query.strip_edges())
			if not item.visible:
				continue
			if not header.visible:
				header.position.y = y
				header.show()
				y += 22
			item.position.y = y
			y += 30
	no_results.visible = y == 79


func _controls() -> void:
	var bar := surface(Rect2(0, 488, 1280, 54))
	button(bar, Rect2(12, 10, 43, 34), "|<", _scrub.bind(0)).tooltip_text = "First frame · Home"
	button(bar, Rect2(60, 10, 44, 34), "−1", _step.bind(-1)).tooltip_text = "Previous frame · Left"
	transport = button(bar, Rect2(109, 10, 82, 34), "Pause", _toggle)
	transport.tooltip_text = "Play / pause · Space"
	button(bar, Rect2(196, 10, 44, 34), "+1", _step.bind(1)).tooltip_text = "Next frame · Right"
	loop = button(bar, Rect2(247, 10, 62, 34), "Loop", _loop)
	tint(loop, true)
	rate = options(bar, Rect2(316, 10, 91, 34), ["0.1×", "0.25×", "0.5×", "0.75×", "1×", "1.5×", "2×"], 4,
		func(i): preview.tuning.values.speed = SPEEDS[i])
	clock = label(bar, Rect2(422, 0, 242, 54), "", 14)
	readout = label(bar, Rect2(664, 0, 260, 54), "", 14, GOLD)
	trace = button(bar, Rect2(924, 10, 85, 34), "Axe trail", func():
		path.visible = not path.visible
		tint(trace, path.visible))
	grip = options(bar, Rect2(1016, 10, 125, 34), ["Right grip", "Left grip"], 0, func(index):
		preview.tuning.values.grip = index
		_edit())
	button(bar, Rect2(1148, 10, 119, 34), "Reset view", _reset_view).tooltip_text = "Drag to orbit · Scroll to zoom"
	surface(Rect2(0, 542, 1280, 178))
	timeline.preview = preview
	put(self, timeline, Rect2(0, 544, 1280, 170))
	timeline.scrub.connect(_scrub)
	timeline.resize_phase.connect(_phase)
	timeline.resize_combo.connect(_combo)
	timeline.tooltip_text = "Drag to scrub or pull a white boundary to retime it. The white dot marks contact."


func select_action(a: int) -> void:
	preview.selected = a
	preview.cursor = 0
	var v := preview.tuning.values
	if a == A.BASH:
		v.range = 1.6 if v.bash_style else 1.15
	elif a in [A.KICK, A.PARRY, A.DODGE] or v.range in [1.6, 1.15]:
		v.range = 2.0
	for key in library:
		tint(library[key], key == a)
		library[key].add_theme_stylebox_override("normal", style(ACTIVE if key == a else PANEL, 4, 4))
	inspector.rebuild(true)
	playing = true
	dirty = true


func _preset(which: int) -> void:
	if which == 0:
		message.text = "Saved to " + slot.text if preview.preset(true, slot.selected) else "Save failed"
		return
	if which == 1:
		if not preview.preset(false, slot.selected):
			message.text = "Slot empty or invalid"
			return
		message.text = "Loaded " + slot.text
	else:
		preview.tuning.reset()
		preview.cuts.clear()
		message.text = "Beta defaults restored"
	grip.select(preview.tuning.values.grip)
	rate.select(SPEEDS.find(preview.tuning.values.speed))
	inspector.rebuild()
	dirty = true


func _edit() -> void:
	message.text = "Unsaved changes"
	dirty = true


func _phase(index: int, ms: int) -> void:
	if preview.profile < 0:
		return
	var times: Array = preview.tuning.profiles[preview.profile]
	var offset := clampi(ms, maxi(40 - times[index], times[index + 1] - 1000),
		mini(1000 - times[index], times[index + 1] - 40))
	times[index] += offset
	times[index + 1] -= offset
	inspector.rebuild()
	_edit()


func _combo(edge: int, tick: int) -> void:
	var t := preview.tuning
	var p := preview.profile
	if p not in [0, 1, 3]:
		return
	var timing := Preview.Tuning.Timing.new(t.profiles[p])
	var limit := t.end_tick(p, timing)
	var bounds := t.bounds(p, timing)
	if p == 3:
		tick -= Preview.Swing.LIGHT_LOAD
	bounds[edge] = clampi(tick, 0, bounds.y - 1) if edge == 0 else clampi(tick, bounds.x + 1, limit)
	t.windows[p] = Vector2(bounds) / limit
	inspector.rebuild()
	_edit()


func _loop() -> void:
	looping = not looping
	tint(loop, looping)


func _toggle() -> void:
	if not playing and preview.cursor == preview.length:
		preview.rewind()
	playing = not playing


func _step(delta: int) -> void:
	_scrub(preview.cursor + delta)


func _scrub(tick: int) -> void:
	if dirty:
		return
	playing = false
	preview.seek(tick)
	_refresh()


func _physics_process(delta: float) -> void:
	if dirty:
		var tick := preview.cursor
		preview.measure()
		preview.seek(tick)
		var mesh := ImmediateMesh.new()
		mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
		for point in preview.tips:
			mesh.surface_add_vertex(point)
		mesh.surface_end()
		path.mesh = mesh
		dirty = false
		credit = 0
		_refresh()
	if not playing:
		transport.text = "Play"
		return
	credit += delta * 60 * preview.tuning.values.speed
	while credit >= 1:
		credit -= 1
		if preview.cursor >= preview.length:
			if not looping:
				playing = false
				break
			preview.rewind()
		preview.advance()
	_refresh()


func _refresh() -> void:
	var tick := preview.cursor
	transport.text = "Pause" if playing else "Play"
	clock.text = "%d / %d ms    ·    frame %d" % [roundi(tick / 0.06), roundi(preview.length / 0.06), tick]
	readout.text = preview.phases[tick] if tick < preview.length else "Complete"
	if preview.contact >= 0:
		readout.text += "   ·   Hit %d ms" % roundi(preview.contact / 0.06)
	timeline.queue_redraw()
	_camera()


func _reset_view() -> void:
	yaw = -1.12
	pitch = 0.17
	distance = 4.65
	_camera()


func _camera_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT):
		yaw -= event.relative.x * 0.008
		pitch = clampf(pitch + event.relative.y * 0.006, -0.05, 1.4)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			distance = clampf(distance + (-0.3 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 0.3), 2, 10)
		else:
			get_viewport().gui_release_focus()
	_camera()


func _camera() -> void:
	var centre := Vector3(0, 1.15, preview.actor.position.z * 0.55)
	preview.camera.fov = 43
	preview.camera.position = centre + distance * Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	preview.camera.look_at(centre)


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or event.echo or get_viewport().gui_get_focus_owner() is LineEdit:
		return
	match event.keycode:
		KEY_SPACE: _toggle()
		KEY_LEFT: _step(-1)
		KEY_RIGHT: _step(1)
		KEY_HOME: _scrub(0)
