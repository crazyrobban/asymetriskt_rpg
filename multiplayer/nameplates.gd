extends Control
## Draw names at a readable scale only for nearby, on-screen party members.
## The party panel still points to allies outside the camera and beyond 25 m.

const Style := preload("res://interface/style.gd")
const Companion := preload("res://multiplayer/companion.gd")
const HEIGHT := 26

var _members: Dictionary[int, Dictionary]
var _companions: Dictionary[int, Companion]
var _widths: Dictionary[int, int]
var _visible_tags: Dictionary[int, Rect2]


func _init(members: Dictionary[int, Dictionary], companions: Dictionary[int, Companion]) -> void:
	name = "Nameplates"
	mouse_filter = MOUSE_FILTER_IGNORE
	_members = members
	_companions = companions


func _ready() -> void:
	measure()


func measure() -> void:
	_widths.clear()
	_visible_tags.clear()
	queue_redraw()
	var font := get_theme_default_font()
	for id in _companions:
		var width := font.get_string_size(_members[id].name, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		_widths[id] = 40 + mini(ceili(width), 150)


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	var camera := get_viewport().get_camera_3d()
	if not camera:
		return
	var local := get_global_transform().affine_inverse()
	var bounds := (local * get_viewport_rect()).grow(-8)
	var tags: Dictionary[int, Rect2] = {}
	var reserved: Array[Rect2] = [
		Rect2(12, 12, 308, 71 + 57 * _companions.size()),
		Rect2(bounds.end.x - 356, 12, 352, 116),
	]
	for id in _companions:
		var peer := _companions[id]
		var point := peer.name_position()
		if not id in _members or not camera.is_position_in_frustum(point) \
				or camera.global_position.distance_squared_to(point) > 25.0 * 25.0:
			continue
		var anchor := local * camera.unproject_position(point)
		var rect := place(anchor, _widths[id], reserved, bounds)
		if rect.has_area():
			tags[id] = rect
			reserved.append(rect)
	if tags != _visible_tags:
		_visible_tags = tags
		queue_redraw()


static func place(anchor: Vector2, width: int, occupied: Array[Rect2], bounds: Rect2) -> Rect2:
	var left := clampf(anchor.x - width * 0.5, bounds.position.x, bounds.end.x - width)
	var rect := Rect2(roundf(left), roundf(anchor.y) - HEIGHT, width, HEIGHT)
	# Each step passes at least one earlier label. Keep the order stable as
	# peers pass in front of one another and omit labels behind HUD panels.
	for step in occupied.size() + 1:
		if not bounds.encloses(rect) or anchor.y - rect.end.y > 2 * (HEIGHT + 5):
			return Rect2()
		var before := rect.position.y
		for other in occupied:
			if rect.grow(4).intersects(other):
				rect.position.y = other.position.y - HEIGHT - 5
		if before == rect.position.y:
			return rect
	return Rect2()


func _draw() -> void:
	for id in _visible_tags:
		if not id in _members:
			continue
		var rect := _visible_tags[id]
		var role: String = _members[id].base_class
		var color: Color = Style.ROLE[role]
		draw_rect(rect, Color("08131ee0"))
		draw_line(rect.end - Vector2(rect.size.x, 0), rect.end, color)
		Style.mark(self, Style.role_icon(role), rect.position + Vector2(15, 13), 19, color)
		Style.nameplate(self, _members[id].name, rect.position.x + 30, rect.get_center().y, rect.size.x - 38, 15)
