extends "res://tools/combat_lab_beta/chrome.gd"
## Study one connection at a time. Frame numbers are absolute in the demo chain.
signal scrub(tick: int)
signal compare(index: int)
signal clip_changed

const Chain := preload("res://tools/combat_lab_beta/chain_preview.gd")
const Guide := preload("res://tools/combat_lab_beta/combo_guide.gd")
const BLUE := Color("85c8ff")
const TOPICS := ["Timing", "Blending", "Axe path", "Grip", "Rotation", "Footwork", "Hit or miss"]
# Each topic pairs a design decision with a check for each of the two joins.
const LESSONS := [
	["Where to cut", "Keep the end of the strike. Cut before the fighter returns to guard, then match the first pose of the next swing to that last pose.",
	"Step from the end of Heavy attack to the start of Underhand. The axe should stay low as the fighter changes direction.",
	"Keep the lift from Underhand. Start the chop while the hands are still high so the axe never drops back to guard."],
	["Blend the poses", "A blend eases one pose into another over a few frames. Match the poses first. A long blend can make a powerful swing look weak.",
	"If the hands jump, match their height at the low point. Blend the change in the elbows without lifting the axe early.",
	"Let the shoulders carry the axe back before it drops. If the blade clips the head, adjust its path first."],
	["Keep the swing believable", "Follow the tip of the axe. A heavy blade needs room to slow down before it changes direction. The graph shows how fast the tip moves.",
	"Find the low point on the trail. The axe should slow before it rises. Check for a sudden spike in speed between the two poses.",
	"Trace the arc above the head. Let the axe slow at the top and gain speed as the fighter pulls it down."],
	["Keep both hands connected", "Compare each hand with the same spot on the handle. If the grip changes, show one hand sliding while the other supports the axe.",
	"Check the lower hand as the blade dips. Keep the handle in the palm when the fighter starts lifting.",
	"Look at the upper hand as the axe passes the face. Keep the wrist turned with the handle as the elbows bend."],
	["Turn the whole body", "Design the turn from the hips through the shoulders to the hands. A sudden change in the chest can make the arms appear to snap.",
	"Use the twist left by the heavy strike to power the lift. The shoulders should turn back gradually as the legs straighten.",
	"Check the chest from the side. Let it lean back with the lift, then turn forward into the chop."],
	["Ground the movement", "Watch a planted boot against a floor ring. If it slides, shift the weight onto the other foot before moving it. Match the travel of the hips to the step.",
	"Keep the front boot steady while the back leg catches up. The knees should rise with the axe.",
	"Plant the lead foot before the axe falls. Check that the hips move over the foot without dragging it forward."],
	["Design both endings", "A hit can stop the blade early. A miss can carry it farther. Decide where each version ends and which pose the next swing needs.",
	"This demo hits the target. For a miss, allow the axe to travel farther and give the fighter time to pull it back into the lift.",
	"The chop follows an underhand hit in this chain. On a miss, design a smooth return to guard instead of forcing the chop."]
]
const LEFT := 156.0
const WIDTH := 1105.0
var rig: Chain
var move := 0
var join_tick := 0
var span := Vector2i.ZERO
var topic := 0
var sources: Array[Button] = []
var topics: Array[Button] = []
var studies: Array[Button] = []
var destination: Button
var compare_button: Button
var endpoints: Array[Button] = []
var title: Label
var lesson: Label
var advice: Label
var task: Label
var chart := Control.new()
var show_trail := true
var trail := MeshInstance3D.new()
var trail_button: Button
var speeds := PackedFloat32Array()
var peak := 0.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_library()
	_lessons()
	_timeline()
	rig.add_child(trail)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	trail.material_override = material
	trail_button = button(self, Rect2(924, 498, 98, 34), "Axe trail", _toggle_trail)
	tint(trail_button, show_trail)
	compare_button = button(self, Rect2(1028, 498, 111, 34), "Full screen", func(): compare.emit(move))
	compare_button.tooltip_text = "Compare both poses or replay this transition at quarter speed"
	tint(compare_button, true)
	for i in range(1, rig.tips.size()):
		speeds.append(rig.tips[i].distance_to(rig.tips[i - 1]) * 60.0)
	select_move(0)


func _library() -> void:
	var panel := surface(Rect2(0, 100, 222, 386))
	label(panel, Rect2(14, 5, 200, 35), "Heavy chain", 19)
	label(panel, Rect2(14, 45, 196, 24), "FROM ATTACK", 12, DIM)
	for i in 2:
		var item := button(panel, Rect2(12, 72 + 39 * i, 198, 35), "   " + Chain.TITLES[i], select_move.bind(i))
		item.alignment = HORIZONTAL_ALIGNMENT_LEFT
		sources.append(item)
	label(panel, Rect2(14, 157, 196, 24), "TO ATTACK", 12, DIM)
	destination = button(panel, Rect2(12, 185, 198, 36), "", func(): scrub.emit(join_tick + 1))
	tint(destination, true)
	destination.tooltip_text = "Pause on the first pose of the follow-up"
	surface(Rect2(14, 336, 194, 1), RAISED)
	label(panel, Rect2(14, 246, 198, 24), "UNLINKED POSES", 12, GOLD)
	for i in 2:
		var sample := button(panel, Rect2(12, 277 + 39 * i, 198, 34), Guide.ROUTES[2 + i][0], compare.emit.bind(2 + i))
		sample.add_theme_font_size_override("font_size", 12)
		sample.tooltip_text = "Compare separate attacks and see what movement is missing"
		studies.append(sample)
	label(panel, Rect2(14, 354, 201, 22), "Pose studies only", 12, DIM)


func _lessons() -> void:
	var panel := surface(Rect2(940, 100, 340, 386))
	title = label(panel, Rect2(14, 5, 317, 35), "", 18)
	var x := 14
	for i in TOPICS.size():
		if i == 4:
			x = 14
		var w: int = [76, 80, 80, 61, 93, 102, 106][i]
		var item := button(panel, Rect2(x, 47 + int(i / 4) * 35, w, 30), TOPICS[i], choose_topic.bind(i))
		item.add_theme_font_size_override("font_size", 13)
		topics.append(item)
		x += w + 5
	lesson = label(panel, Rect2(15, 126, 313, 26), "", 16, MINT)
	advice = _paragraph(panel, 157)
	label(panel, Rect2(15, 263, 313, 24), "TRY IT ON THIS SWING", 12, GOLD)
	task = _paragraph(panel, 291)


func _paragraph(panel: Panel, y: int) -> Label:
	var line := label(panel, Rect2(15, y, 310, 94), "", 14, INK)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	return line


func _timeline() -> void:
	surface(Rect2(0, 542, 1280, 178))
	label(self, Rect2(14, 548, 215, 30), "ANIMATION  /  FRAMES", 12, DIM)
	for i in 2:
		var item := button(self, Rect2(240 + i * 224, 548, 217, 30), "", func(): scrub.emit(join_tick + i))
		item.add_theme_font_size_override("font_size", 13)
		endpoints.append(item)
	label(self, Rect2(705, 548, 555, 30), "Drag to scrub   ·   Left / Right to step   ·   Space to play", 13, DIM).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	put(self, chart, Rect2(0, 581, 1280, 139))
	chart.draw.connect(_draw_chart)
	chart.gui_input.connect(_scrub)
	chart.mouse_default_cursor_shape = CURSOR_HSIZE
	chart.tooltip_text = "White dots mark hits. The white line marks the current frame. The gold line separates the poses. Speed is measured at the axe tip in metres per second."


func select_move(index: int) -> void:
	move = index
	join_tick = rig.starts[move + 1]
	# Include the approach to contact and the next impact, even on a slow lift.
	span.x = maxi(1, rig.impacts[move] - 15)
	span.y = mini(rig.length - 1, rig.impacts[move + 1] + 4)
	peak = 0.01
	for frame in range(span.x, span.y + 1):
		peak = maxf(peak, speeds[frame - 1])
	for i in 2:
		tint(sources[i], i == move)
		endpoints[i].text = "%s   ·   Frame %d" % [["Last pose", "First pose"][i], join_tick + i]
	destination.text = Chain.TITLES[move + 1] + "    →"
	title.text = Guide.NAMES[move]
	choose_topic(topic)
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	for frame in range(span.x, span.y + 1):
		mesh.surface_set_color(MINT if frame <= join_tick else BLUE)
		mesh.surface_add_vertex(rig.tips[frame])
	mesh.surface_end()
	trail.mesh = mesh
	clip_changed.emit()


func choose_topic(index: int) -> void:
	topic = index
	for i in topics.size():
		tint(topics[i], i == topic)
	lesson.text = LESSONS[index][0]
	advice.text = LESSONS[index][1]
	task.text = LESSONS[index][2 + move]


func _toggle_trail() -> void:
	show_trail = not show_trail
	trail.visible = show_trail
	tint(trail_button, show_trail)


func refresh() -> String:
	chart.queue_redraw()
	for i in 2:
		tint(endpoints[i], rig.cursor == join_tick + i)
	var source := move if rig.cursor <= join_tick else move + 1
	var phase := "Last pose" if rig.cursor == join_tick else rig.phases[rig.cursor]
	return Chain.TITLES[source] + "   ·   " + phase


func _x(frame: float) -> float:
	return LEFT + WIDTH * (frame - span.x) / (span.y - span.x)


func _write(pos: Vector2, text: String, color := INK) -> void:
	chart.draw_string(get_theme_default_font(), pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, color)


func _draw_chart() -> void:
	var cut := _x(join_tick + 0.5)
	var cursor := _x(rig.cursor)
	for i in 2:
		var y := 25 + i * 25
		var left := LEFT if i == 0 else cut
		var right := cut if i == 0 else LEFT + WIDTH
		var color := MINT if i == 0 else BLUE
		_write(Vector2(15, y + 16), Chain.TITLES[move + i], color)
		chart.draw_rect(Rect2(LEFT, y, WIDTH, 21), RAISED)
		chart.draw_rect(Rect2(left, y, right - left, 21), PANEL.lerp(color, 0.36))
		_write(Vector2(left + 12, y + 16), "Ending motion" if i == 0 else "Starting motion")
		chart.draw_circle(Vector2(_x(rig.impacts[move + i]), y + 10), 4, INK)
	_write(Vector2(15, 16), "Frame", DIM)
	for frame in range(ceili(span.x / 5.0) * 5, span.y, 5):
		var x := _x(frame)
		_write(Vector2(x - 9, 16), str(frame), DIM)
		chart.draw_line(Vector2(x, 78), Vector2(x, 126), RAISED)
	_write(Vector2(15, 88), "Axe tip speed", GOLD)
	_write(Vector2(15, 108), "%.1f m/s" % speeds[rig.cursor - 1])
	_write(Vector2(15, 128), "Peak %.1f m/s" % peak, DIM)
	var points := PackedVector2Array()
	for frame in range(span.x, span.y + 1):
		points.append(Vector2(_x(frame), 126 - speeds[frame - 1] / peak * 46))
	chart.draw_polyline(points, GOLD, 2.0, true)
	chart.draw_line(Vector2(cut, 21), Vector2(cut, 132), GOLD, 2)
	chart.draw_line(Vector2(cursor, 21), Vector2(cursor, 132), INK, 2)
	chart.draw_circle(points[rig.cursor - span.x], 4, INK)


func _scrub(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT \
			or event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		scrub.emit(roundi(remap(event.position.x, LEFT, LEFT + WIDTH, span.x, span.y)))
