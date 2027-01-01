extends Control
## Keep directions to every dropped item available without covering the bag.

const Gear := preload("res://inventory/gear.gd")
const Style := preload("res://interface/style.gd")

var _gear: Gear
var _items: Array[String] = []
var _positions := PackedVector3Array()
var _index := 0


func _ready() -> void:
	$Previous.pressed.connect(_step.bind(-1))
	$Next.pressed.connect(_step.bind(1))


func display(gear: Gear, origin: Vector3, heading: float) -> void:
	_gear = gear
	_items.assign(gear.ground.keys())
	visible = not _items.is_empty()
	if not visible:
		return
	_items.sort_custom(func(a, b):
		return origin.distance_squared_to(gear.ground[a]) < origin.distance_squared_to(gear.ground[b]))
	# Put the actual F target first even among equally distant bundles.
	var nearest := gear.nearest(origin)
	if nearest:
		_items.erase(nearest)
		_items.push_front(nearest)
	_positions.clear()
	for item in _items:
		_positions.append((gear.ground[item] - origin).rotated(Vector3.UP, -heading))
	_index = 0
	$Previous.visible = _items.size() > 1
	$Next.visible = $Previous.visible
	refresh_wear()


func _step(by: int) -> void:
	_index = wrapi(_index + by, 0, _items.size())
	refresh_wear()


func refresh_wear() -> void:
	if _items.is_empty():
		return
	accessibility_name = "On the ground, " + _gear.display_name(_items[_index])
	queue_redraw()


func _draw() -> void:
	if _items.is_empty():
		return
	var offset := _positions[_index]
	var distance := "%.1f m" % offset.length()
	var item := _gear.display_name(_items[_index])
	var count := "Ground   %d/%d" % [_index + 1, _items.size()]
	Style.text(self, count, 0, 20, 112, 14, Style.GOLD)
	Style.text(self, item, 114, 20, 168, Style.fit(get_theme_default_font(), item, 168, 15))
	Style.direction(self, Vector2(291, 20), offset, 9.0, Style.AQUA)
	Style.text(self, distance, 302, 20, 56, Style.fit(get_theme_default_font(), distance, 56, 14),
			Style.AQUA, HORIZONTAL_ALIGNMENT_RIGHT)
