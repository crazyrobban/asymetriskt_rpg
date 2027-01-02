extends Control
## A north-up, true-scale view of the current terrain next to the journey overview.
## Markers follow the generated sites even when their meshes have streamed out.

const Route := preload("res://levels/world/north_road/route.gd")
const Landscape := preload("res://levels/world/north_road/landscape.gd")
const Style := preload("res://interface/style.gd")
const PAPER := Rect2(20, 84, 620, 456)
const PIXELS := PAPER.size.x / Route.WIDTH
const HALF := PAPER.size.y / PIXELS * 0.5
const PLACE_NAMES := {
	"camp": "Traveller’s camp", "shelter": "Forest shelter", "wagon": "Abandoned wagon",
	"barn": "Farm supplies", "apple": "Cider press", "hives": "Apiary", "stones": "Stone circle",
	"well": "Garden well", "guardhouse": "Guardhouse", "orchard": "Apple orchard",
	"kilns": "Brick kilns", "refuge": "Refugee camp", "sawyard": "Timber yard", "abbey": "Abbey",
	"infirmary": "Field hospital", "burial": "Churchyard", "pyres": "Funeral pyres",
	"beacon": "Signal fire", "quarry": "Quarry", "watch": "Watchtower", "cave": "Thornwood cave"
}
const DIRECTIONS := ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
const CENTER := HORIZONTAL_ALIGNMENT_CENTER
const BLUE := Color("32769a")
const UMBER := Color("50321e")
const INK := Color("091722")

class Sight:
	var kind: String
	var point: Vector2
	var known := false
	var id: String

	func _init(key: String, p: Vector2) -> void:
		kind = key
		point = p
		id = "%s:%d:%d" % [key, roundi(p.x * 10), roundi(p.y * 10)]


var plan: Route
var places: Array[Sight] = []
var cave: Sight
var found := 0
var sheets: Dictionary[int, TextureRect] = {}
var center_z := 0.0
var _crop := Control.new()
var _ink := Control.new()
var _roads: Array[PackedVector2Array] = []
var _rivers: Array[PackedVector2Array] = []
var _inns: Dictionary[String, Vector2] = {}
var _here := Vector2.ZERO
var _yaw := 0.0
var _area := 0
var _old_position := Vector2.INF
var _nearest: Sight


func _init() -> void:
	name = "Survey"
	size = Vector2(660, 648)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crop.position = PAPER.position
	_crop.size = PAPER.size
	_crop.clip_contents = true
	_crop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_crop)
	_ink.size = PAPER.size
	_ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crop.add_child(_ink)
	_ink.draw.connect(_draw_routes)


func trace(route: Route, inns: Dictionary) -> void:
	for sheet in sheets.values():
		sheet.free()
	sheets.clear()
	plan = route
	places.clear()
	_inns.clear()
	_roads.clear()
	_rivers.clear()
	_nearest = null
	_old_position = Vector2.INF
	found = 0
	var trunk := PackedVector2Array()
	for d in range(0, Route.TOTAL + 1, 2):
		trunk.append(Vector2(route.road_x(-d), -d))
	_roads.append(trunk)
	for site in plan.sites:
		if site.kind in Route.VISITS:
			var p := plan.destination(site)
			places.append(Sight.new(site.kind, Vector2(p.x, p.z)))
	for branch in plan.byways:
		_roads.append(branch.road.get_baked_points())
		_roads.append(branch.spur.get_baked_points())
		for sight in branch.sights:
			places.append(Sight.new(sight.kind, sight.point))
	for crossing in plan.crossings:
		var course := PackedVector2Array()
		for x in range(-224, 225, 2):
			course.append(Vector2(x, plan.river_z(x, crossing)))
		_rivers.append(course)
	for room in inns.values():
		var door: Vector3 = room.transform * room.THRESHOLD
		_inns[room.title] = Vector2(door.x, door.z)
	var entry := route.cave.entrance
	cave = Sight.new("cave", Vector2(entry.x, entry.z))
	places.append(cave)


func install(strip: Landscape, section: Node3D) -> void:
	if strip.plan != plan:
		return
	var images := strip.chart()
	var paper := ShaderMaterial.new()
	paper.shader = preload("res://levels/world/north_road/relief.gdshader")
	paper.set_shader_parameter("paper", preload("res://levels/world/weathering.tres"))
	paper.set_shader_parameter("cover", ImageTexture.create_from_image(images[1]))
	paper.set_shader_parameter("stride_m", float(Landscape.STEP))
	paper.set_shader_parameter("north", float(-(strip.zone + 1) * Route.LENGTH))
	var sheet := TextureRect.new()
	sheet.texture = ImageTexture.create_from_image(images[0])
	sheet.material = paper
	sheet.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	sheet.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.size = Vector2(Landscape.COLUMNS, Landscape.ROWS) * (Landscape.STEP * PIXELS)
	_crop.add_child(sheet)
	_crop.move_child(sheet, 0)
	sheets[strip.zone] = sheet
	_place_sheet(strip.zone)
	# Project both slopes of every built roof once. This keeps rotated
	# buildings aligned with their actual lots and the doors on the map.
	var roofs: Array[PackedVector2Array] = []
	for slope: StaticBody3D in get_tree().get_nodes_in_group(&"survey_roofs"):
		if not section.is_ancestor_of(slope):
			continue
		var face: BoxShape3D = slope.get_child(0).shape
		var outline := PackedVector2Array()
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var v := slope.global_transform * (face.size * 0.5 * Vector3(corner.x, 1, corner.y))
			outline.append(project(Vector2(v.x, v.z)) - sheet.position)
		roofs.append(outline)
	if not roofs.is_empty():
		var ink := Node2D.new()
		sheet.add_child(ink)
		ink.draw.connect(func():
			for roof in roofs:
				var sunny := roof[0].x + roof[0].y < roof[1].x + roof[1].y
				ink.draw_colored_polygon(roof, Color("a05e38") if sunny else Color("75442c"))
				ink.draw_polyline(roof, UMBER, 1.0, true))


func retire(index: int) -> void:
	if sheets.has(index):
		sheets[index].free()
		sheets.erase(index)


# Discover on foot, including with the map closed. Passing along the main
# road is deliberately too far away to identify a site on either side.
func visit(position_3d: Vector3) -> bool:
	var p := Vector2(position_3d.x, position_3d.z)
	if p.distance_squared_to(_old_position) < 0.36:
		return false
	_old_position = p
	var changed := false
	for sight in places:
		if sight.known or absf(sight.point.y - p.y) > 10:
			continue
		var radius := 8.8 if sight.kind == "barn" else 6.7
		if sight.kind == "wagon":
			radius = 4.6
		if sight.point.distance_squared_to(p) < radius * radius:
			sight.known = true
			found += 1
			changed = true
	return changed


func locate(point: Vector3, yaw: float, area: int) -> void:
	_here = Vector2(point.x, point.z)
	center_z = clampf(point.z, -Route.TOTAL + HALF, -HALF)
	_yaw = yaw
	_area = area
	for zone: int in sheets:
		_place_sheet(zone)
	var best := INF
	_nearest = null
	for sight in places:
		var distance := sight.point.distance_squared_to(_here)
		if not sight.known and distance < best:
			_nearest = sight
			best = distance
	queue_redraw()
	_ink.queue_redraw()


func project(p: Vector2) -> Vector2:
	return PAPER.size * 0.5 + Vector2(p.x, p.y - center_z) * PIXELS


func _place_sheet(index: int) -> void:
	var start := Vector2(-Route.WIDTH * 0.5, -(index + 1) * Route.LENGTH)
	# The border samples lie on their texel centres, not the image boundary.
	sheets[index].position = project(start - Vector2.ONE * Landscape.STEP * 0.5)


func _draw() -> void:
	if not plan:
		return
	Style.panel(self, Rect2(Vector2.ZERO, size))
	Style.text(self, Route.AREAS[_area].name, 26, 40, 390, 26, Style.PAPER, HORIZONTAL_ALIGNMENT_LEFT, Style.TITLE)
	Style.text(self, "Seed %d" % plan.seed_value, 425, 31, 205, 15, Style.DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	Style.text(self, "%d of %d sites found" % [found, places.size()], 399, 53, 231, 15, Style.GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	Style.rule(self, 22, 68, 616)
	draw_rect(PAPER.grow(3), Style.BRASS, false, 1)
	draw_rect(PAPER, Color("435444"))
	_pin(self, Vector2(44, 567), false)
	Style.text(self, "Unexplored", 66, 567, 130, 16)
	_pin(self, Vector2(191, 567), true)
	Style.text(self, "Discovered", 213, 567, 134, 16)
	Style.mark(self, Style.Mark.DOOR, Vector2(353, 567), 27)
	Style.text(self, "Tavern", 375, 567, 115, 16)
	var span := 100 * PIXELS
	draw_line(Vector2(505, 574), Vector2(505 + span, 574), Style.PAPER, 2)
	for i in 3:
		var x := 505 + span * i * 0.5
		draw_line(Vector2(x, 567), Vector2(x, 576), Style.PAPER, 2)
	Style.text(self, "100 m", 505, 558, span, 15, Style.DIM, CENTER)
	Style.rule(self, 22, 594, 616)
	var clue := "Every marked site visited"
	if _nearest:
		var delta := _nearest.point - _here
		var bearing := posmod(roundi(atan2(delta.x, -delta.y) * 4.0 / PI), 8)
		clue = "Nearest unexplored site     %d m   %s" % [roundi(delta.length()), DIRECTIONS[bearing]]
	Style.text(self, clue, 26, 619, 445, 17, Style.GOLD)
	Style.text(self, "Release M to close", 445, 619, 188, 15, Style.DIM, HORIZONTAL_ALIGNMENT_RIGHT)


func _draw_routes() -> void:
	if not plan:
		return
	for river in _rivers:
		if absf(river[0].y - center_z) > HALF + 30.0:
			continue
		var line := PackedVector2Array()
		for p in river:
			line.append(project(p))
		_ink.draw_polyline(line, Color("234659"), 14, true)
		_ink.draw_polyline(line, BLUE, 11, true)
		_ink.draw_polyline(line, Color("7ac1c9"), 3, true)
	for branch in plan.byways:
		for sight in branch.sights:
			if absf(sight.point.y - center_z) < HALF + 25:
				_ink.draw_line(project(sight.approach), project(sight.point), UMBER, 2, true)
	for i in _roads.size():
		var road := _roads[i]
		var line := PackedVector2Array()
		# Trunk sample indices are two metres apart, ordered northward.
		var first := maxi(0, floori((-center_z - HALF) / 2) - 2) if i == 0 else 0
		var last := mini(road.size(), ceili((-center_z + HALF) / 2) + 2) if i == 0 else road.size()
		for j in range(first, last):
			if absf(road[j].y - center_z) < HALF + 12:
				line.append(project(road[j]))
		if line.size() > 1:
			_ink.draw_polyline(line, UMBER, 7.7 if not i else 5.2, true)
			_ink.draw_polyline(line, Color("ffe6a5") if not i else Color("eeae77"), 4.2 if not i else 2.8, true)
	for bridge in plan.crossings:
		var p := project(bridge)
		var deck := Rect2(p - Vector2(5, 9), Vector2(10, 18))
		_ink.draw_rect(deck, UMBER)
		for y in range(-8, 10, 4):
			_ink.draw_line(p + Vector2(-5, y), p + Vector2(5, y), Style.GOLD, 2)
	for fork in plan.junctions:
		var p := project(Vector2(fork.position.x, fork.position.z))
		_ink.draw_circle(p, 5.5, UMBER)
		_ink.draw_circle(p, 3.2, Style.PAPER)
	for passage in plan.passes:
		var p := project(Vector2(passage.origin.x, passage.origin.z))
		Style.diamond(_ink, p, 8, INK)
		Style.diamond(_ink, p, 5, Style.GOLD)
	for title in _inns:
		var p := project(_inns[title])
		if absf(p.y - PAPER.size.y*0.5) <= PAPER.size.y*0.5 + 15:
			_ink.draw_circle(p, 14, INK)
			Style.mark(_ink, Style.Mark.DOOR, p, 23)
			_label(p, title)
	for sight in places:
		var p := project(sight.point)
		if p.y < 0 or p.y > PAPER.size.y:
			continue
		# Lead the pin away from the destination, leaving the road and
		# player's arrow visible at their true positions even at close range.
		var right := sight.point.x > plan.road_x(sight.point.y)
		var pin := p + Vector2(22 if right else -22, 15 if p.y < 30 else -15)
		_ink.draw_line(p, pin, INK, 2, true)
		_ink.draw_circle(p, 3.5, INK)
		_ink.draw_circle(p, 2, Style.GOLD)
		_pin(_ink, pin, sight.known)
		if sight.known:
			_label(pin, PLACE_NAMES[sight.kind])
	_player(project(_here))
	_compass(Vector2(PAPER.size.x - 39, 43))


func _label(p: Vector2, caption: String) -> void:
	var width := ThemeDB.fallback_font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 18
	var x := p.x - width - 18 if p.x > PAPER.size.x*0.5 else p.x + 18
	var y := clampf(p.y, 14, PAPER.size.y - 14)
	var below := absf(project(_here).y - y) < 27
	if below:
		y = clampf(y - 36, 14, PAPER.size.y - 14)
	x = clampf(x, 5, PAPER.size.x - width - 5)
	_ink.draw_rect(Rect2(x, y-13, width, 26), Color("07131fee"))
	Style.text(_ink, caption, x, y, width, 15, Style.PAPER, CENTER)


func _pin(canvas: Control, at: Vector2, known: bool) -> void:
	canvas.draw_circle(at, 13, INK)
	canvas.draw_arc(at, 12, 0, TAU, 22, Style.AQUA if known else Style.GOLD, 1.6, true)
	if known:
		Style.diamond(canvas, at, 6, Style.AQUA)
	else:
		Style.text(canvas, "?", at.x - 10, at.y, 20, 18, Style.GOLD, CENTER)


func _player(p: Vector2) -> void:
	var dir := Vector2.UP.rotated(-_yaw)
	var wing := dir.orthogonal() * 8.1
	_ink.draw_circle(p, 15.0, INK)
	_ink.draw_arc(p, 14.5, 0, TAU, 30, Style.GOLD, 1.6, true)
	_ink.draw_colored_polygon(PackedVector2Array([p + dir * 12.5, p + wing - dir * 8.5,
			p - dir * 4, p - dir * 8.5 - wing]), Color.WHITE)


func _compass(p: Vector2) -> void:
	_ink.draw_circle(p, 27, Color("08131ee0"))
	_ink.draw_arc(p, 25.5, 0, TAU, 40, Style.BRASS, 1.0, true)
	for i in 4:
		var dir := Vector2.UP.rotated(i * PI * 0.5)
		var wing := dir.orthogonal() * 3.5
		var tip := p + dir * 16
		_ink.draw_colored_polygon(PackedVector2Array([p, p + wing, tip]), Style.GOLD)
		_ink.draw_colored_polygon(PackedVector2Array([p, p - wing, tip]), Style.BRASS)
	Style.text(_ink, "N", p.x - 10, p.y - 19, 20, 12, Style.PAPER, CENTER)
