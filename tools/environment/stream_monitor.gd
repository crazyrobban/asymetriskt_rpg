extends Control
## Manual playtest overlay. Only tools/environment/streaming.gd -- --watch
## creates this control. The timed benchmark and game never draw it.

const Style := preload("res://interface/style.gd")
const Road := preload("res://levels/world/north_road/north_road.gd")
const Route := preload("res://levels/world/north_road/route.gd")

var _road: Road
var _refresh := 0.0


func _init(level: Road) -> void:
	_road = level
	mouse_filter = MOUSE_FILTER_IGNORE
	position = Vector2(20, 103)
	size = Vector2(334, 172)


func _process(delta: float) -> void:
	visible = not _road.arriving and not _road.route_map.visible
	_refresh -= delta
	if visible and _refresh <= 0.0:
		_refresh = 0.1
		queue_redraw()


func _draw() -> void:
	if _road.arriving:
		return
	var stream := _road.stream
	var p := _road.player.position
	var here := Route.zone_at(p.z)
	var first := maxi(0, stream.center - 1)
	var end := mini(Route.ZONES.size(), stream.center + 2)
	var count := 0
	for i in range(first, end):
		if stream.resident.has(i):
			count += 1
	var h := 92 + (end - first) * 26
	Style.panel(self, Rect2(0, 0, size.x, h))
	Style.text(self, "Terrain", 18, 22, 160, 18, Style.GOLD, HORIZONTAL_ALIGNMENT_LEFT, Style.TITLE)
	Style.text(self, "%d of %d ready" % [count, end - first],
			149, 22, 167, 15, Style.AQUA, HORIZONTAL_ALIGNMENT_RIGHT)
	var step := 300.0 / Route.ZONES.size()
	for i in Route.ZONES.size():
		var tint := Style.GOLD if i == here else Style.AQUA
		var loaded := stream.resident.has(i)
		draw_rect(Rect2(18 + i * step, 42, step - 3, 5), tint if loaded else Color("3c4c57"))
	var x := 18.0 + clampf(-p.z / Route.TOTAL, 0.0, 1.0) * 297
	Style.diamond(self, Vector2(x, 44), 8, Style.INK)
	Style.diamond(self, Vector2(x, 44), 6, Style.PAPER)
	for i in range(first, end):
		var y := 67 + (i - first) * 26
		var ready := stream.resident.has(i)
		var status := ("Here" if here == i else "Ready") if ready else "Preparing"
		var tint := Style.GOLD if here == i else (Style.AQUA if ready else Style.DIM)
		Style.diamond(self, Vector2(23, y), 5, tint)
		Style.text(self, Route.ZONES[i].name, 39, y, 184, 16, Style.PAPER)
		Style.text(self, status, 220, y, 96, 15, tint, HORIZONTAL_ALIGNMENT_RIGHT)
	Style.rule(self, 18, h - 36, 298)
	var allocated := OS.get_static_memory_usage() / 1048576.0
	Style.text(self, "%.1f MiB allocated" % allocated, 18, h - 19, 186, 14, Style.DIM)
	Style.text(self, "%d nodes" % get_tree().get_node_count(), 190, h - 19, 126, 14,
			Style.DIM, HORIZONTAL_ALIGNMENT_RIGHT)
