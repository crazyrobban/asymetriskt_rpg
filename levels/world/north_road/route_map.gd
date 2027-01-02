extends Control
## A north-up travel diagram. Exaggerate the short east-west runs to keep
## forks readable. Paths, markers and the player's position use one projection.

const Route := preload("res://levels/world/north_road/route.gd")
const Byway := preload("res://levels/world/north_road/byway.gd")
const Survey := preload("res://levels/world/north_road/survey.gd")
const Title := preload("res://assets/menu/cinzel.ttf")
const INK := Color("0d1822f7")
const TRIM := Color("ad8651")
const TEXT := Color("f6e5c4")
const ROAD := Color("e6bd77")
const SAFE := Color("88dccc")
const TRAILS := [Color("e1a8da"), Color("f28d5a")]
const CENTER := 230.0
const WIDTH := CENTER * 2 + 16 + 660
const TOP := 84.0
const END := 584.0

var survey := Survey.new()
var plan: Route
var _world_point: Vector2
var _shown_count := 0
var _yaw: float
var _area := -1
var _tracks: Array[PackedVector2Array] = []
var _squares: Dictionary[String, Vector2] = {}


func _init() -> void:
	name = "RouteMap"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(CENTER * 2, 648)
	survey.position.x = WIDTH - survey.size.x
	add_child(survey)
	hide()


func _project(p: Vector2) -> Vector2:
	# Squeeze the meanders of the trunk to leave room for the place names.
	var dist := absf(p.x)
	var x := 0.43 * minf(dist, 44) + 1.48 * clampf(dist - 44, 0, 100) + 0.79 * maxf(0, dist - 144)
	return Vector2(CENTER + signf(p.x) * minf(x, CENTER - 22), END + p.y * (END - TOP) / Route.TOTAL)


func trace(route: Route, inns := {}) -> void:
	plan = route
	_area = -1
	survey.trace(route, inns)
	_tracks.clear()
	_squares.clear()
	for site in plan.sites:
		if site.kind in Route.DISTRICTS.CENTERS:
			_squares[site.kind] = _project(site.point)
	var spine := PackedVector2Array()
	for d in range(0, Route.TOTAL + 1, 8):
		spine.append(_project(Vector2(plan.road_x(-d), -d)))
	_tracks.append(spine)
	for trail in plan.byways:
		for path: Curve2D in [trail.road, trail.spur]:
			var points := PackedVector2Array()
			for d in range(0, int(path.get_baked_length()), 6):
				points.append(_project(path.sample_baked(d)))
			points.append(_project(path.sample_baked(path.get_baked_length())))
			_tracks.append(points)


func locate(route: Route, position_3d: Vector3, yaw: float) -> void:
	# The overview clamps its edges. The local map must still follow the
	# player there and refresh after a discovery made with the map closed.
	var p := Vector2(position_3d.x, position_3d.z)
	var region := Route.area_at(position_3d.x, position_3d.z)
	if route == plan and _world_point == p and _area == region and is_equal_approx(_yaw, yaw) \
			and _shown_count == survey.found:
		return
	if route != plan:
		trace(route)
	_world_point = p
	_shown_count = survey.found
	_yaw = yaw
	_area = region
	survey.locate(position_3d, yaw, region)
	queue_redraw()


func _draw() -> void:
	if not plan:
		return
	draw_rect(Rect2(Vector2(4, 6), size), Color("00000046"))
	draw_rect(Rect2(Vector2.ZERO, size), INK)
	draw_rect(Rect2(Vector2.ONE, size - Vector2.ONE * 2), TRIM, false, 1.6)
	draw_rect(Rect2(Vector2.ONE * 7, size - Vector2.ONE * 14), Color("94754788"), false, 1.0)
	for x in [7, size.x - 7]:
		for y in [7, size.y - 7]:
			_diamond(Vector2(x, y), 5, ROAD)
	_caption("The North Road", Vector2(CENTER, 49), 26, TEXT)
	_rose(Vector2(411, 44))
	_rule(66)
	_rule(603)
	_land()
	var window := _project(Vector2(0, survey.center_z - Survey.HALF))
	var height := Survey.HALF * 2 * (END - TOP) / Route.TOTAL
	draw_rect(Rect2(18, window.y, size.x - 36, height), Color("e6bd7721"))
	for x in [18, size.x - 21]:
		draw_rect(Rect2(x, window.y, 3, height), ROAD)
	for i in _tracks.size():
		var ink: Color = ROAD if i == 0 else TRAILS[(i - 1) / 2]
		draw_polyline(_tracks[i], Color("091419"), 6, true)
		draw_polyline(_tracks[i], ink, 3.2 if i == 0 else 2.45, true)
	for link in plan.passes:
		_gate(_project(Vector2(link.origin.x, link.origin.z)), link.kind == "gatehouse")
	for trail in plan.byways:
		for exit_point in trail.exits:
			_gate(_project(Vector2(trail.side * Byway.BORDER, exit_point.y)), Route.is_safe(exit_point.y))
	for fork in plan.junctions:
		var dot := _project(Vector2(fork.position.x, fork.position.z))
		draw_circle(dot, 5.2, INK)
		draw_circle(dot, 3.1, TEXT)
	var cave := _project(Vector2(plan.cave.entrance.x, plan.cave.entrance.z))
	_diamond(cave, 4.5, TEXT)
	_caption("Cave" if survey.cave.known else "?", cave + Vector2(18, -8), 12, TEXT)
	_mark(_project(_world_point), _yaw)
	_legend()


func _land() -> void:
	for i in Route.ZONES.size():
		var profile: Dictionary = Route.ZONES[i]
		var y := _project(Vector2(0, -(i + 0.5) * Route.LENGTH)).y
		var safe: bool = profile.type == "Sanctuary"
		if safe:
			# Keep the highlight off the high-danger ridge label. Follow
			# the actual paved spur to the east gate instead.
			var height := (END - TOP) * Route.LENGTH / Route.TOTAL
			var width := 242 if i < Route.BYWAY_START else 422
			draw_rect(Rect2(Vector2(19, y - height * 0.5), Vector2(width, height - 1)), Color("23625857"))
		var left: bool = profile.id in [&"highhaven", &"thornwood", &"dunmourn"]
		var x := CENTER + (-115 if left else 115)
		# Reedford's title sits below the southern spur of Ember Ridge.
		var title_y := y - 10.0 if safe else y + (9.0 if profile.id == &"reedford" else -5.0)
		_place(Route.area_for_zone(i), Vector2(x, title_y), SAFE if safe else TEXT, 18)
		if profile.id == &"frostgate":
			_peaks(Vector2(64, y + 9), 27)
		if profile.type == "Woodland":
			_forest(Vector2(349, y))
	for kind in _squares:
		_square(kind, _squares[kind])
	for river in plan.crossings:
		var points := PackedVector2Array()
		for x in range(-60, 61, 2):
			points.append(_project(Vector2(x, plan.river_z(x, river))))
		draw_polyline(points, Color("558691"), 3, true)
	for i in plan.byways.size():
		var trail := plan.byways[i]
		if Route.is_safe(trail.fork.y):
			var gate := Vector2(trail.side * Byway.BORDER, trail.fork.y)
			draw_line(_project(trail.exits[1]), _project(gate), Color("286859aa"), 14, true)
		var z := (trail.fork.y + trail.exits[2 if trail.side > 0 else 0].y) * 0.5
		_place(Route.BYWAY_START + i, Vector2(CENTER + trail.side * 99, _project(Vector2(0, z)).y), TRAILS[i], 16)


func _square(kind: String, square: Vector2) -> void:
	# Leave the road clear for the player's arrow even at the exact centre.
	var side := 1.0 if kind == "citadel" else -1.0
	var tip := square + Vector2(15 * side, 0)
	var legend := Vector2(CENTER + 115*side, square.y)
	if kind == "market":
		# The market is near Highhaven's south gate.
		_caption("Market", legend - Vector2(0, 1), 13, TEXT, true)
		legend += Vector2(35, -6)
	else:
		var citadel := kind == "citadel"
		_emblem(legend - Vector2(0, 7), citadel)
		_caption("Citadel" if citadel else "Forge", legend + Vector2(0, 20), 14, TEXT, true)
		legend.x -= side * 34
	draw_line(legend, tip, ROAD, 1.3, true)
	_diamond(tip, 3.2, ROAD)


func _emblem(p: Vector2, city: bool) -> void:
	var stone := Color("78a59b")
	if city:
		draw_rect(Rect2(p + Vector2(-14, -2), Vector2(28, 12)), stone)
		draw_line(p - Vector2(0, 2), p - Vector2(0, 15), ROAD, 1.5)
		draw_colored_polygon(PackedVector2Array([p + Vector2(0,-15), p + Vector2(11,-12),
				p + Vector2(0,-10)]), ROAD)
		for s: int in [-1, 1]:
			var tower := p + Vector2(s*17, 0)
			draw_rect(Rect2(tower - Vector2(6, 8), Vector2(12, 18)), stone)
			draw_rect(Rect2(tower - Vector2(1, 5), Vector2(2, 6)), INK)
			for i in 3:
				draw_rect(Rect2(tower + Vector2(i*4.5-6, -12), Vector2(3, 5)), stone)
		draw_circle(p + Vector2(0, 5), 4, INK)
		draw_rect(Rect2(p + Vector2(-4, 5), Vector2(8, 6)), INK)
	else:
		draw_colored_polygon(PackedVector2Array([p+Vector2(-19,-7), p+Vector2(22,-7), p+Vector2(15,-1),
				p+Vector2(7,1), p+Vector2(4,6), p+Vector2(13,10), p+Vector2(-13,10), p+Vector2(-5,6),
				p+Vector2(-9,0), p+Vector2(-19,-2)]), stone)
		for i in [-1, 0, 1]:
			draw_line(p + Vector2(3*i, -10), p + Vector2(9*i, -17+3*abs(i)), ROAD, 1.6, true)


func _place(index: int, center: Vector2, color: Color, font_size: int) -> void:
	var profile: Dictionary = Route.AREAS[index]
	var suffix: String = "Sanctuary" if profile.danger == "Safe" else profile.danger + " danger"
	_caption(profile.name, center, font_size, color)
	_caption(suffix, center + Vector2.DOWN * 18, 14, color if _area == index else Color("b4bfc1"), true)
	if index == _area:
		var offset := Vector2(-80, -6) if center.x > CENTER else Vector2(79, -6)
		_diamond(center + offset, 3.65, color)


func _peaks(p: Vector2, h: float) -> void:
	for i in 3:
		var base := p + Vector2(41 * i, 3 * i)
		var summit := base + Vector2(26, -h * (1.43 if i == 1 else 0.87))
		var end := base + Vector2(52, 0)
		draw_polyline(PackedVector2Array([base, summit, end]), Color("65767a"), 1.5, true)
		draw_colored_polygon(PackedVector2Array([base, summit, base + Vector2(22, 0)]), Color("435459"))
		draw_line(summit.lerp(base, 0.34), summit + Vector2(1, 8), Color("7c8f95"), 1.4, true)


func _forest(p: Vector2) -> void:
	for i in 5:
		var base := p + Vector2((i - 2) * 18, 14 - 6 * (i % 2))
		var h := 9 + 3 * (i % 3)
		draw_line(base, base - Vector2.DOWN * 12, Color("4a7272"), 2)
		for j in 3:
			var start := base - Vector2.DOWN * (4 + 8 * j)
			draw_colored_polygon(PackedVector2Array([start - Vector2.RIGHT * 10,
					start + Vector2.RIGHT * 10, start - Vector2.DOWN * h]), Color("375f5c"))


func _rule(y: float) -> void:
	draw_line(Vector2(24, y), Vector2(size.x - 24, y), Color("95734991"), 1.0)
	_diamond(Vector2(CENTER, y), 4, TRIM)


func _gate(p: Vector2, sanctuary: bool) -> void:
	_diamond(p, 8.5, INK)
	_diamond(p, 6.7, SAFE if sanctuary else ROAD)
	_diamond(p, 3.4, INK)


func _diamond(p: Vector2, r: float, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([p + Vector2.UP * r, p + Vector2.RIGHT * r,
			p + Vector2.DOWN * r, p + Vector2.LEFT * r]), color)


func _rose(p: Vector2) -> void:
	draw_arc(p, 12, 0, TAU, 28, TRIM, 1.1, true)
	for i in 4:
		var dir := Vector2.UP.rotated(i * PI * 0.5)
		var wing := dir.orthogonal() * 4.1
		var end := p + dir * 17.5
		draw_colored_polygon(PackedVector2Array([p, p + wing, end]), ROAD)
		draw_colored_polygon(PackedVector2Array([p, p - wing, end]), TRIM)
	_caption("N", p + Vector2.UP * 19, 13, TEXT)


func _mark(p: Vector2, yaw: float) -> void:
	draw_circle(p, 10.5, INK)
	draw_arc(p, 10.5, 0, TAU, 24, ROAD, 1.4, true)
	var dir := Vector2.UP.rotated(-yaw)
	var wing := dir.orthogonal() * 6.6
	draw_colored_polygon(PackedVector2Array([p + dir * 9.5, p + wing - dir * 6.5,
			p - dir * 3.1, p - wing - dir * 6.5]), Color.WHITE)


func _caption(text: String, p: Vector2, font_size: int, color: Color, plain := false) -> void:
	var font: Font = ThemeDB.fallback_font if plain else Title
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size).x
	var start := (p - Vector2.RIGHT * width / 2).round()
	draw_string_outline(font, start, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 4, INK)
	draw_string(font, start, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _legend() -> void:
	_mark(Vector2(47, 622), 0.0)
	_caption("You", Vector2(81, 627), 15, TEXT, true)
	_gate(Vector2(152, 622), false)
	_caption("Pass", Vector2(184, 627), 15, TEXT, true)
	draw_circle(Vector2(249, 622), 3.1, TEXT)
	_caption("Fork", Vector2(279, 627), 15, TEXT, true)
	_gate(Vector2(334, 622), true)
	_caption("City gate", Vector2(384, 627), 15, TEXT, true)
