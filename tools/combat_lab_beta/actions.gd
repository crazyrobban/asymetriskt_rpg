extends "res://tools/combat_lab_beta/chrome.gd"

const Preview := preload("res://tools/combat_lab_beta/preview.gd")
const Playtest := preload("res://tools/combat_lab_beta/playtest.gd")
var playtest: Playtest
const Config := preload("res://tools/combat_lab_beta/config.gd")
const Combos := preload("res://tools/combat_lab_beta/combos.gd")
const Stage := preload("res://tools/combat_lab_beta/preview.tscn")
const Inspector := preload("res://tools/combat_lab_beta/inspector.gd")
const Timeline := preload("res://tools/combat_lab_beta/timeline.gd")
const A := Preview.Action
const GROUPS := {"ATTACKS": [A.LIGHT, A.HEAVY, A.OVERHEAD, A.DRAW, A.BASH, A.KICK],
	"DEFENSE": [A.PARRY, A.DODGE], "STANCE": [A.IDLE]}
const Settings := preload("res://tools/combat_lab_beta/action_settings.gd")
const SPEEDS := Settings.SPEEDS
const Workspace := preload("res://tools/combat_lab_beta/workspace.gd")
var workspace := Workspace.new()
var holder := SubViewportContainer.new()
var divider := ColorRect.new()
var library_panel: Panel
var weapon_label: Label
var panel: Panel
var saved := {}
var unsaved := false
var mode := 0
var return_frame := -1
var return_playing := false
var pending: Callable
var prompt := ConfirmationDialog.new()
var settings_path := Preview.PRESET
var preview: Preview
var active: Preview
signal action_requested(id: int)
signal draft_saved
var use_lab_draft := false
var combos: Combos
var config: Config
var current_tab := 0
var transport_bar: Panel
var presets := Control.new()
var tabs: Array[Button] = []
var underline: Panel
var action_playing := true
var action_credit := 0.0
var action_loop := true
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
var impact_label: Label
var energy_label: Label
var energy := ColorRect.new()
var committed := ColorRect.new()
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
	panel = surface(Rect2(980, 56, 300, 430))
	inspector.preview = preview
	put(panel, inspector, Rect2(0, 0, 300, 430))
	inspector.changed.connect(_edit)
	inspector.expand.connect(_expand)
	button(panel, Rect2(12, 387, 108, 34), "Cancel", _cancel_changes)
	tint(button(panel, Rect2(128, 387, 159, 34), "Save changes", _save_changes), true)
	divider.color = Color("476677")
	divider.mouse_default_cursor_shape = CURSOR_HSIZE
	divider.tooltip_text = "Drag to resize the preview"
	divider.gui_input.connect(_resize_split)
	add_child(divider)
	divider.hide()
	workspace.preview = preview
	workspace.hide()
	add_child(workspace)
	workspace.changed.connect(_edit)
	workspace.resize_requested.connect(_layout)
	workspace.save_requested.connect(_save_changes)
	workspace.cancel_requested.connect(_cancel_changes)
	workspace.seek_requested.connect(_scrub)
	_setup_prompt()
	preview.tuning.path = settings_path
	var loaded := preview.preset(false, Preview.WORKING)
	select_action(preview.selected, loaded)
	_sync_fields()
	get_window().title = "Combat Lab Beta  |  Action settings"
	if "--encounter" in OS.get_cmdline_user_args():
		_switch_tab(3)
		playtest.select(2)
	elif "--sparring" in OS.get_cmdline_user_args():
		_switch_tab(3)
		playtest.select(3)
	elif "--npc-testing" in OS.get_cmdline_user_args():
		_switch_tab(3)
		playtest.select(1)
	elif "--playtest" in OS.get_cmdline_user_args():
		_switch_tab(3)
	elif "--config" in OS.get_cmdline_user_args():
		_switch_tab(2)
	elif "--combos" in OS.get_cmdline_user_args():
		_switch_tab(1)


func _stage() -> void:
	holder.stretch = true
	put(self, holder, Rect2(214, 56, 764, 430))
	holder.gui_input.connect(_camera_input)
	var view := SubViewport.new()
	view.own_world_3d = true
	view.gui_disable_input = true
	view.msaa_3d = Viewport.MSAA_2X
	holder.add_child(view)
	preview = Stage.instantiate()
	active = preview
	view.add_child(preview)
	impact_label = label(holder, Rect2(10, 10, 348, 32), "", 12, MINT)
	impact_label.add_theme_stylebox_override("normal", style(Color("0b1825e8")))
	impact_label.mouse_filter = MOUSE_FILTER_IGNORE
	impact_label.hide()
	energy_label = label(holder, Rect2(10, 44, 348, 32), "", 12)
	energy_label.add_theme_stylebox_override("normal", style(Color("0b1825e8")))
	energy_label.mouse_filter = MOUSE_FILTER_IGNORE
	for stripe in [committed, energy]:
		stripe.mouse_filter = MOUSE_FILTER_IGNORE
		put(energy_label, stripe, Rect2(5, 28, 338, 4))
	committed.color = GOLD
	energy.color = MINT
	energy_label.hide()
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
	for i in 4:
		var caption: String = ["Actions", "Combos", "Config", "Playtest"][i]
		var rect := Rect2(220 + i * 113, 0, 110, 51)
		var tab := button(bar, rect, caption, _switch_tab.bind(i))
		tab.add_theme_font_size_override("font_size", 15)
		tab.add_theme_stylebox_override("normal", style(PANEL))
		tab.add_theme_color_override("font_color", MINT if i == 0 else DIM)
		tabs.append(tab)
	underline = surface(Rect2(228, 51, 94, 3), MINT)
	put(bar, presets, Rect2(0, 0, 1280, 54))
	presets.mouse_filter = MOUSE_FILTER_IGNORE
	message = label(presets, Rect2(678, 0, 222, 54), "Beta presets · local only", 13, DIM)
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if use_lab_draft: return
	slot = options(presets, Rect2(916, 10, 106, 34), ["Slot 1", "Slot 2", "Slot 3"], 0, func(_i): _notice("Unsaved changes" if unsaved else "Preset selected"))
	button(presets, Rect2(1030, 10, 68, 34), "Store", _preset.bind(0)).tooltip_text = "Copy the draft into this slot. Save changes sets the startup values."
	button(presets, Rect2(1105, 10, 68, 34), "Load", _guard.bind(_preset.bind(1)))
	button(presets, Rect2(1180, 10, 86, 34), "Reset all", _guard.bind(_preset.bind(2))).tooltip_text = "Restore beta defaults. Saved slots stay intact."


func _inspect_npc(id: String) -> void:
	_switch_tab(2)
	config.npc_state.merge({"filter": 0, "kind": "", "query": "", "id": id, "section": 0}, true)
	config.open_page(Config.Page.NPCS)


func _switch_tab(index: int) -> void:
	if index == current_tab:
		return
	get_viewport().gui_release_focus()
	if current_tab == 1:
		playing = action_playing
		credit = action_credit
		looping = action_loop
		combos.hide()
	if current_tab == 2:
		config.hide()
	if current_tab == 3:
		playtest.leave()
	current_tab = index
	active = preview
	if index == 1:
		if not combos:
			combos = Combos.new()
			if use_lab_draft: combos.game_lab_draft = preview.snapshot()
			put(self, combos, Rect2(0, 0, 1280, 720))
			combos.holder.gui_input.connect(_camera_input)
			combos.scrub.connect(_scrub)
			combos.restart.connect(_restart_combo)
		action_playing = playing
		action_credit = credit
		action_loop = looping
		combos.show()
		active = combos.rig
		combos.select_subtab(0)
	elif index == 2:
		if not config:
			config = Config.new()
			config.rig = preview
			put(self, config, Rect2(0, 0, 1280, 720))
			config.changed.connect(_edit)
			config.save_requested.connect(_save_changes)
			config.cancel_requested.connect(_cancel_changes)
			config.view_action.connect(func(id): _guard(_view_action.bind(id)))
		config.show()
		config.open_page(config.page)
		config.update_status(unsaved)
	elif index == 3:
		if not playtest:
			playtest = Playtest.new()
			put(self, playtest, Rect2(0, 0, 1280, 720))
			playtest.inspect_npc.connect(_inspect_npc)
		playtest.enter(preview.snapshot())
	else:
		_layout(mode)
	transport_bar.visible = index < 2
	for item in [presets, grip, trace, timeline]:
		item.visible = index == 0
	if index != 0:
		for item in [holder, panel, library_panel, workspace, divider]:
			item.hide()
	tint(loop, looping)
	rate.select(SPEEDS.find(active.tuning.values.speed))
	underline.position.x = 228 + index * 113
	for i in tabs.size():
		tabs[i].add_theme_color_override("font_color", MINT if i == index else DIM)
	get_window().title = "Combat Lab Beta  |  " + ["Action settings", "Combos", "Config", "Playtest"][index]
	if index < 2:
		_refresh()


func _view_action(id: int) -> void:
	if use_lab_draft:
		action_requested.emit(id)
		return
	if id in preview.excluded_actions:
		_notice("Removed from this moveset")
		return
	mode = 0
	_switch_tab(0)
	search.clear()
	_filter("")
	select_action(id)
	_notice("Opened from Config")


func _library() -> void:
	var left := surface(Rect2(0, 56, 212, 430))
	library_panel = left
	weapon_label = label(left, Rect2(15, 3, 180, 39), "Great axe", 19)
	search.placeholder_text = "Find an action"
	search.clear_button_enabled = true
	search.add_theme_font_size_override("font_size", 14)
	search.add_theme_stylebox_override("normal", style(Color("091420"), 5, 7))
	put(left, search, Rect2(12, 42, 187, 32))
	search.text_changed.connect(_filter)
	for group in GROUPS:
		categories[group] = label(left, Rect2(16, 0, 180, 22), group, 12, DIM)
		for a in GROUPS[group]:
			var title: String = Preview.action_title(a)
			var item := button(left, Rect2(10, 0, 191, 29), "  " + title, _guard.bind(select_action.bind(a)))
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
			item.visible = a not in preview.excluded_actions and (query.strip_edges().is_empty() or item.text.containsn(query.strip_edges()))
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
	transport_bar = bar
	button(bar, Rect2(12, 10, 43, 34), "|<", _scrub.bind(0)).tooltip_text = "First frame · Home"
	button(bar, Rect2(60, 10, 44, 34), "−1", _step.bind(-1)).tooltip_text = "Previous frame · Left"
	transport = button(bar, Rect2(109, 10, 82, 34), "Pause", _toggle)
	transport.tooltip_text = "Play / pause · Space"
	button(bar, Rect2(196, 10, 44, 34), "+1", _step.bind(1)).tooltip_text = "Next frame · Right"
	loop = button(bar, Rect2(247, 10, 62, 34), "Loop", _loop)
	tint(loop, true)
	rate = options(bar, Rect2(316, 10, 91, 34), Settings.CHOICES.speed, 4,
		func(i):
			active.tuning.values.speed = SPEEDS[i]
			if active == preview:
				_edit())
	clock = label(bar, Rect2(422, 0, 242, 54), "", 14)
	readout = label(bar, Rect2(664, 0, 260, 54), "", 14, GOLD)
	trace = button(bar, Rect2(924, 10, 85, 34), "Axe trail", func():
		path.visible = not path.visible
		tint(trace, path.visible))
	grip = options(bar, Rect2(1016, 10, 125, 34), Settings.CHOICES.grip, 0, func(index):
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


func select_action(a: int, loading := false) -> void:
	preview.selected = a
	preview.cursor = 0
	var v := preview.tuning.values
	if not loading:
		if a == A.BASH:
			v.range = 1.6 if v.bash_style else 1.15
		elif a in [A.KICK, A.PARRY, A.DODGE] or v.range in [1.6, 1.15]:
			v.range = 2.0
	for key in library:
		tint(library[key], key == a)
		library[key].add_theme_stylebox_override("normal", style(ACTIVE if key == a else PANEL, 4, 4))
	inspector.rebuild(true)
	saved = preview.snapshot()
	unsaved = false
	return_frame = -1
	playing = true
	dirty = true


func _preset(which: int) -> void:
	get_viewport().gui_release_focus()
	if which == 0:
		_notice("Stored in " + slot.text if preview.preset(true, slot.selected) else "Store failed")
		return
	if which == 1:
		if not preview.preset(false, slot.selected):
			message.text = "Slot empty or invalid"
			return
	else:
		preview.tuning.reset()
		preview.cuts.clear()
		preview.balance = Preview.Balance.defaults()
		preview.npc_edits = {}
	_sync_fields()
	_edit()


func _sync_fields() -> void:
	grip.select(preview.tuning.values.grip)
	rate.select(SPEEDS.find(preview.tuning.values.speed))
	inspector.rebuild()


func _mark_changes() -> void:
	unsaved = saved != preview.snapshot()
	_notice("Unsaved changes" if unsaved else "No changes")


func _edit() -> void:
	grip.select(preview.tuning.values.grip)
	rate.select(SPEEDS.find(preview.tuning.values.speed))
	if return_frame < 0:
		return_frame = preview.cursor
		return_playing = playing
	_mark_changes()
	dirty = true


func _notice(text: String) -> void:
	message.text = text
	if current_tab == 2:
		config.update_status(unsaved, text)
	message.add_theme_color_override("font_color", GOLD if unsaved else MINT)
	if workspace.visible:
		workspace.status.text = text


func _save_changes() -> bool:
	get_viewport().gui_release_focus()
	if not preview.preset(true, Preview.WORKING):
		_notice("Save failed · retry")
		return false
	saved = preview.snapshot()
	unsaved = false
	return_frame = -1
	_layout(0)
	if use_lab_draft: draft_saved.emit()
	_notice("Applied to draft" if use_lab_draft else "Changes saved locally")
	return true


func _cancel_changes() -> void:
	get_viewport().gui_release_focus()
	preview.restore(saved)
	if return_frame >= 0:
		preview.cursor = return_frame
		playing = return_playing
	return_frame = -1
	unsaved = false
	dirty = true
	_layout(0)
	_sync_fields()
	_notice("Saved values restored")


func _expand(section: String, requested := 1) -> void:
	if return_frame < 0:
		return_frame = preview.cursor
		return_playing = playing
	workspace.section = section
	workspace.selected_field = 0
	workspace.focus_key = ""
	_layout(requested)


func _layout(next: int) -> void:
	get_viewport().gui_release_focus()
	mode = next
	if current_tab == 2:
		config.refresh()
		return
	_camera()
	panel.visible = mode == 0
	library_panel.visible = mode == 0 and not use_lab_draft
	divider.visible = mode == 1
	workspace.visible = mode != 0
	holder.visible = mode != 2
	if mode == 0:
		holder.position = Vector2(214, 56)
		holder.size = Vector2(764, 430)
		inspector.rebuild()
		return
	workspace.full = mode == 2
	workspace.baseline = saved
	if mode == 1:
		holder.position = Vector2(0, 56)
		holder.size = Vector2(preview.split_at, 430)
		divider.position = Vector2(preview.split_at, 56)
		divider.size = Vector2(7, 430)
		workspace.position = Vector2(preview.split_at + 7, 56)
		workspace.size = Vector2(1273 - preview.split_at, 430)
	else:
		workspace.position = Vector2.ZERO
		workspace.size = Vector2(1280, 720)
	workspace.build()
	workspace.status.text = message.text if unsaved else "Saved values"


func _resize_split(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		preview.split_at = clampi(roundi(get_local_mouse_position().x), 370, 600)
		_layout(1)


func _setup_prompt() -> void:
	add_child(prompt)
	prompt.title = "Unsaved changes"
	prompt.dialog_text = "Save your changes to the beta before continuing?"
	prompt.ok_button_text = "Save changes"
	prompt.cancel_button_text = "Keep editing"
	prompt.add_button("Discard", true, "discard")
	prompt.confirmed.connect(func():
		if _save_changes():
			pending.call())
	prompt.custom_action.connect(func(_action):
		prompt.hide()
		_cancel_changes()
		pending.call())
	if get_tree().current_scene == self:
		get_tree().auto_accept_quit = false
		get_window().close_requested.connect(func(): _guard(get_tree().quit))


func _guard(callback: Callable) -> void:
	get_viewport().gui_release_focus()
	if not unsaved:
		callback.call()
		return
	pending = callback
	prompt.popup_centered()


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
	var timing := Preview.Tuning.Timing.new(Preview.Balance.times(preview.balance, t.profiles[p]))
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


func _restart_combo() -> void:
	playing = true
	credit = 0
	looping = true
	tint(loop, true)
	rate.select(SPEEDS.find(active.tuning.values.speed))
	active.seek(combos.span.x)
	_refresh()


func _play_span() -> Vector2i:
	return Vector2i(0, preview.length) if active == preview else combos.span


func _toggle() -> void:
	var span := _play_span()
	if not playing and active.cursor == span.y:
		active.seek(span.x)
	playing = not playing


func _step(delta: int) -> void:
	_scrub(active.cursor + delta)


func _scrub(tick: int) -> void:
	if active == preview and dirty:
		return
	playing = false
	credit = 0
	var span := _play_span()
	active.seek(clampi(tick, span.x, span.y))
	_refresh()


func _physics_process(delta: float) -> void:
	if current_tab >= 2 or (active != preview and combos.viewing_guide()):
		return
	if active == preview and dirty:
		var tick := active.cursor
		active.measure()
		active.seek(tick)
		var mesh := ImmediateMesh.new()
		mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
		for point in active.tips:
			mesh.surface_add_vertex(point)
		mesh.surface_end()
		path.mesh = mesh
		dirty = false
		workspace.refresh()
		inspector.refresh()
		credit = 0
		_refresh()
	if not playing or (active == preview and mode == 2):
		transport.text = "Play"
		return
	var span := _play_span()
	credit += delta * 60 * active.tuning.values.speed
	while credit >= 1:
		credit -= 1
		if active.cursor >= span.y:
			if not looping:
				playing = false
				break
			active.seek(span.x)
		active.advance()
		if active == preview and active.cursor == preview.impact_tick:
			# Pause only playback. A frame step always advances the animation.
			credit -= preview.result.pause * 0.06
	_refresh()


func _refresh() -> void:
	var tick := active.cursor
	transport.text = "Pause" if playing else "Play"
	clock.text = "%d / %d ms    ·    frame %d" % [roundi(tick / 0.06), roundi(active.length / 0.06), tick]
	if active != preview:
		if combos.showing_transitions:
			clock.text = "Frame %d    ·    %d ms" % [tick, roundi(tick / 0.06)]
		readout.text = combos.refresh()
		_camera()
		return
	energy_label.visible = tick < preview.stamina.size()
	if energy_label.visible:
		var sample: Array = preview.stamina[tick]
		var capacity: float = preview.balance.capacity
		energy_label.text = "Stamina  %d / %d    ·    %s" % [roundi(sample[0]), capacity, sample[2]]
		committed.size.x = 338.0 * sample[0] / capacity
		energy.size.x = 338.0 * maxf(0, sample[0] - sample[1]) / capacity
	impact_label.visible = not preview.result.is_empty()
	if impact_label.visible:
		var outcome := preview.result
		var text := "On hit" if tick < preview.contact else "Hit"
		impact_label.text = "%s  ·  %d damage  ·  %.0f cm push  ·  %d ms stagger" % [
			text, outcome.damage, outcome.push, outcome.stagger]
		if preview.contact < 0:
			impact_label.text = "Miss   ·   0 damage   ·   No impact"
	readout.text = preview.phases[tick] if tick < preview.length else "Complete"
	if preview.contact >= 0:
		readout.text += "   ·   Hit %d ms" % roundi(preview.contact / 0.06)
	timeline.queue_redraw()
	if mode == 2 and workspace.chart:
		workspace.chart.queue_redraw()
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
	var centre := Vector3(0, 1.15, active.actor.position.z * 0.55)
	active.camera.fov = 43
	var framing := maxf(1.0, 660.0 / preview.split_at) if active == preview and mode == 1 else 1.0
	active.camera.position = centre + distance * framing * Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	active.camera.look_at(centre)


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or event.echo or get_viewport().gui_get_focus_owner() is LineEdit:
		return
	if current_tab == 3:
		playtest.key_press(event.keycode)
		return
	if current_tab == 2:
		return
	if active != preview and combos.handle_key(event.keycode):
		return
	if active == preview and mode == 2:
		if event.keycode == KEY_ESCAPE:
			_layout(1)
		return
	match event.keycode:
		KEY_SPACE: _toggle()
		KEY_LEFT: _step(-1)
		KEY_RIGHT: _step(1)
		KEY_HOME: _scrub(0)
