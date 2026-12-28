extends RefCounted
## Shared marks, type and linework on the 1280 × 720 game canvas.

const Skills := preload("res://characters/skill_slots.gd")
const TITLE := preload("res://assets/menu/cinzel.ttf")
const SIGIL := preload("res://assets/menu/sigil.svg")
const SYMBOLS := preload("res://assets/menu/symbols.svg")
const RESOURCES := preload("res://player/hud_icons.svg")
const INK := Color("08131e")
const PAPER := Color("fff1d7")
const GOLD := Color("efc987")
const BRASS := Color("b18c57")
const DIM := Color("a9bdca")
const AQUA := Color("8ed9de")
const RED := Color("ff9987")
const TINT := [Color("dc5051"), Color("49be87"), Color("4c9fe9"), Color("edb952")]
const ROLE := {"Warrior": Color("e78b70"), "Rogue": Color("70d3ac"), "Mage": Color("bbabff")}
enum Mark { HELM, BAG, SWORDS, BOOK, WARRIOR, ROGUE, MAGE, STAR, STEP, GUARD, BLADE, EYE, JUMP, TARGET, FIRE, CROWN, SWEEP, TRAUMA, DOOR }


static func role_icon(role: String) -> int:
	match role:
		"Rogue": return Mark.ROGUE
		"Mage": return Mark.MAGE
	return Mark.WARRIOR


static func mark(canvas: CanvasItem, id: int, center: Vector2, width: float, color := GOLD) -> void:
	var extent := Vector2.ONE * width
	canvas.draw_texture_rect_region(SYMBOLS, Rect2(center - extent * 0.5, extent),
			Rect2(id * 64, 0, 64, 64), color)


static func diamond(canvas: CanvasItem, center: Vector2, radius: float, color := GOLD) -> void:
	canvas.draw_colored_polygon(PackedVector2Array([
		center + Vector2.UP * radius, center + Vector2.RIGHT * radius,
		center + Vector2.DOWN * radius, center + Vector2.LEFT * radius,
	]), color)


static func direction(canvas: CanvasItem, center: Vector2, offset: Vector3, radius: float, color: Color) -> void:
	var axis := Vector2(offset.x, offset.z).normalized()
	if offset.length_squared() <= 0.0625 or axis.is_zero_approx():
		diamond(canvas, center, radius * 0.5, color)
		return
	var side := axis.orthogonal() * radius * 0.7
	var tail := center - axis * radius * 0.7
	canvas.draw_colored_polygon(PackedVector2Array([center + axis * radius, tail + side,
			center - axis * radius * 0.3, tail - side]), color)


static func rule(canvas: CanvasItem, x: float, y: float, length: float, color := BRASS) -> void:
	canvas.draw_line(Vector2(x, y), Vector2(x + length, y), Color(color, 0.62), 1.0, true)
	for edge in [x, x + length]:
		diamond(canvas, Vector2(edge, y), 2.7, color)


static func fit(font: Font, value: String, width: float, preferred: int, least := 12) -> int:
	var pixels := preferred
	while pixels > least and font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x > width:
		pixels -= 1
	return pixels


# Compact HUD names can be narrower than sixteen wide capital letters. Keep
# body text legible and make truncation explicit rather than losing a glyph.
static func nameplate(canvas: Control, value: String, x: float, y: float, width: float,
		preferred: int, font: Font = null) -> void:
	if not font:
		font = canvas.get_theme_default_font()
	var pixels := fit(font, value, width, preferred, 14)
	var label := value
	if font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x > width:
		while label and font.get_string_size(label + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x > width:
			label = label.left(-1)
		label += "…"
	text(canvas, label, x, y, width, pixels, PAPER, HORIZONTAL_ALIGNMENT_LEFT, font)


# Use a centre line for icons and text in the same row.
static func text(canvas: Control, value: String, x: float, y: float, width: float, pixels := 16,
		color := PAPER, align := HORIZONTAL_ALIGNMENT_LEFT, font: Font = null) -> void:
	if not font:
		font = canvas.get_theme_default_font()
	var baseline := roundf(y + (font.get_ascent(pixels) - font.get_descent(pixels)) * 0.5)
	canvas.draw_string(font, Vector2(x, baseline), value, align, width, pixels, color)


static func key(canvas: Control, code: String, x: float, y: float, width: float,
		active := false, available := true) -> void:
	var edge := GOLD if available else Color("79848b")
	var rect := Rect2(x, y - 11, width, 22)
	canvas.draw_rect(rect, edge if active else Color("0b1621d9"))
	canvas.draw_rect(rect, edge, false)
	text(canvas, code, x, y, width, 14, INK if active else edge, HORIZONTAL_ALIGNMENT_CENTER)


static func bar(canvas: CanvasItem, area: Rect2, part: float, color: Color) -> void:
	canvas.draw_rect(area.grow(2), Color("04090eee"))
	canvas.draw_rect(area.grow(2), Color("ad935e99"), false)
	canvas.draw_rect(area, Color("293642"))
	var amount := roundf(area.size.x * clampf(part, 0.0, 1.0))
	if amount > 0.0:
		canvas.draw_rect(Rect2(area.position, Vector2(amount, area.size.y)), color)
		canvas.draw_rect(Rect2(area.position, Vector2(amount, 2)), color.lightened(0.35))
		canvas.draw_rect(Rect2(area.position + Vector2(0, area.size.y - 2),
				Vector2(amount, 2)), color.darkened(0.3))


static func box(fill: Color, edge: Color, thickness := 1, radius := 3) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(thickness)
	style.set_corner_radius_all(radius)
	return style


static func panel(canvas: CanvasItem, bounds: Rect2, edge := BRASS, ink := Color("07131fef")) -> void:
	var p := bounds.position
	var e := bounds.end
	var points := PackedVector2Array([p + Vector2(9, 0), Vector2(e.x - 9, p.y), Vector2(e.x, p.y + 9),
			e - Vector2(0, 9), e - Vector2(9, 0), Vector2(p.x + 9, e.y),
			Vector2(p.x, e.y - 9), p + Vector2(0, 9)])
	canvas.draw_colored_polygon(points, ink)
	points.append(points[0])
	canvas.draw_polyline(points, Color("040a10a6"), 3, true)
	canvas.draw_polyline(points, edge, 1, true)
	for corner in [p + Vector2(10, 10), e - Vector2(10, 10)]:
		diamond(canvas, corner, 2.2, edge)


static func skill_mark(id: String) -> int:
	return Mark.SWEEP if id == Skills.SWEEP else Mark.TRAUMA
