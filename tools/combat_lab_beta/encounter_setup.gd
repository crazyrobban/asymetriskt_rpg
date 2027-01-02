extends "res://tools/combat_lab_beta/chrome.gd"
const Encounter := preload("res://tools/combat_lab_beta/encounter.gd")
const TYPES := ["raider", "imp"]
signal changed
var setup := {"groups": [
	{"id": "raider", "count": 2, "fixed": false},
	{"id": "imp", "count": 1, "fixed": false}],
	"formation": 0, "gap": 4.0, "roll": 1}
var scroll := ScrollContainer.new()
var rows := Control.new()
var total: Label
var add: Button
var formation: OptionButton
var shuffle: Button
var gap := SpinBox.new()
var diagram := Control.new()


func _ready() -> void:
	surface(Rect2(0, 0, 256, 548))
	label(self, Rect2(14, 5, 96, 34), "GROUPS", 13, DIM)
	total = label(self, Rect2(114, 5, 129, 34), "", 14, MINT)
	total.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	put(self, scroll, Rect2(10, 40, 240, 178))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(rows)
	add = button(self, Rect2(12, 226, 232, 32), "+  Add group", _add)
	label(self, Rect2(14, 267, 226, 29), "STARTING FORMATION", 13, DIM)
	formation = options(self, Rect2(12, 296, 232, 34), Encounter.FORMATIONS, 0, func(i):
		setup.formation = i
		_update_formation())
	label(self, Rect2(14, 336, 121, 34), "Distance", 14)
	gap.min_value = 2
	gap.max_value = 6
	gap.step = 0.5
	gap.value = setup.gap
	gap.suffix = "m"
	gap.value_changed.connect(func(value):
		setup.gap = value
		_update_formation())
	put(self, gap, Rect2(132, 336, 112, 34))
	surface(Rect2(12, 378, 232, 112), Color("0a1622"))
	put(self, diagram, Rect2(12, 378, 232, 112))
	diagram.draw.connect(_draw_map)
	shuffle = button(self, Rect2(20, 386, 83, 29), "Shuffle", func():
		setup.roll += 1
		_update_formation())
	shuffle.hide()
	var hint := label(self, Rect2(14, 492, 230, 52), "Changes restart the round. Stationary enemies can still attack in reach.", 13, DIM)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_build()


func _count() -> int:
	var count := 0
	for group in setup.groups: count += group.count
	return count


func _add() -> void:
	if _count() >= Encounter.MAX_COUNT: return
	setup.groups.append({"id": "raider", "count": 1, "fixed": false})
	_rebuild()
	scroll.set_deferred("scroll_vertical", 10000)


func _remove(index: int) -> void:
	if setup.groups.size() == 1: return
	setup.groups.remove_at(index)
	_rebuild()


func _resize_group(group: Dictionary, delta: int) -> void:
	if group.count + delta < 1 or _count() + delta > Encounter.MAX_COUNT: return
	group.count += delta
	_rebuild()


func _rebuild() -> void:
	_build()
	_update_formation()


func _build() -> void:
	for child in rows.get_children():
		child.hide()
		child.queue_free()
	rows.custom_minimum_size = Vector2(220, setup.groups.size() * 91 - 5)
	var count := _count()
	total.text = "%d / %d enemies" % [count, Encounter.MAX_COUNT]
	add.disabled = count == Encounter.MAX_COUNT
	var first := 1
	for i in setup.groups.size():
		var group: Dictionary = setup.groups[i]
		var y: int = 91 * i
		var panel := Panel.new()
		panel.add_theme_stylebox_override("panel", style(Color("182838")))
		put(rows, panel, Rect2(0, y, 220, 86))
		options(panel, Rect2(6, 7, 112, 33), ["Raider", "Imp"], TYPES.find(group.id), func(index):
			group.id = TYPES[index]
			_update_formation())
		button(panel, Rect2(124, 7, 30, 33), "−", _resize_group.bind(group, -1)).disabled = group.count <= 1
		label(panel, Rect2(154, 7, 30, 33), str(group.count), 15).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button(panel, Rect2(184, 7, 30, 33), "+", _resize_group.bind(group, 1)).disabled = add.disabled
		options(panel, Rect2(6, 46, 112, 33), ["Active", "Stationary"], int(group.fixed), func(index):
			group.fixed = bool(index)
			_update_formation())
		var ids := "#%d" % first
		if group.count > 1: ids += "–%d" % (first + group.count - 1)
		label(panel, Rect2(124, 46, 58, 33), ids, 13, GOLD)
		first += group.count
		var remove := button(panel, Rect2(184, 46, 30, 33), "×", _remove.bind(i))
		remove.tooltip_text = "Remove group"
		remove.disabled = setup.groups.size() == 1


func _update_formation() -> void:
	shuffle.visible = setup.formation == 4
	diagram.queue_redraw()
	changed.emit()


func _draw_map() -> void:
	var points := Encounter.positions(_count(), setup.formation, setup.gap, setup.roll)
	var centre := Vector2(150 if shuffle.visible else 116, 56)
	var scale_px := 48.0 / maxf(4.0, setup.gap + 0.8)
	for r in [2, 4, 6]:
		if r * scale_px <= 54: diagram.draw_arc(centre, r * scale_px, 0, TAU, 60, RAISED, 1.0, true)
	diagram.draw_colored_polygon([centre + Vector2(0, -7), centre + Vector2(5, 5), centre + Vector2(-5, 5)], MINT)
	for point in points:
		diagram.draw_circle(centre + Vector2(point.x, point.z) * scale_px, 4.0, GOLD, true, -1, true)
