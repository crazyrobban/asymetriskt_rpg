extends Label
## Name remains a standard label for clipping, font fallback and accessibility.

const Style := preload("res://interface/style.gd")
const Subclasses := preload("res://characters/subclasses.gd")
const Face := preload("res://interface/face_icon.gd")
var face := Face.new()
var _role := ""
var _subclass := ""
var _tag := ""
var _host := false
var _local := false
var _number: int


func _init(index: int) -> void:
	_number = index + 1
	name = "Seat%d" % _number
	custom_minimum_size = Vector2(498, 60)
	clip_text = true
	mouse_filter = MOUSE_FILTER_IGNORE
	add_theme_font_size_override("font_size", 18)
	face.position = Vector2(9, 3)
	face.size = Vector2(54, 54)
	add_child(face)


func show_seat(character := {}, host := false, local := false, backup := false) -> void:
	_role = character.get("base_class", "")
	_subclass = character.get("subclass", "")
	_host = host
	_local = local
	text = character.get("name", "Open seat")
	_tag = "Host" if host else "Guest"
	if backup:
		_tag = "Backup host"
	if local:
		_tag += "   ·   You"
	face.visible = not _role.is_empty()
	face.display(character)
	accessibility_name = "%s, %s, %s" % [text, Subclasses.label(_role, _subclass), _tag] if _role else text
	var fill := Color("102535ea") if local else Color("091722c0")
	var row := Style.box(fill, Style.BRASS if local else Color("8471508c"))
	row.content_margin_left = 77
	row.content_margin_right = 158
	row.content_margin_top = 5 if _role else 0
	row.content_margin_bottom = 0
	add_theme_stylebox_override("normal", row)
	var font := get_theme_default_font()
	add_theme_font_size_override("font_size", Style.fit(font, text, 260, 18))
	add_theme_color_override("font_color", Style.PAPER if _role else Style.DIM)
	vertical_alignment = VERTICAL_ALIGNMENT_TOP if _role else VERTICAL_ALIGNMENT_CENTER
	queue_redraw()


func _draw() -> void:
	if not _role:
		Style.diamond(self, Vector2(36, 30), 17, Color("867353"))
		Style.diamond(self, Vector2(36, 30), 16, Style.INK)
		Style.text(self, str(_number), 19, 30, 34, 15, Style.DIM, HORIZONTAL_ALIGNMENT_CENTER)
		return
	Style.text(self, _tag, 77, 43, 230, 15, Style.GOLD if _host else Style.DIM)
	var ink: Color = Style.ROLE.get(_role, Style.GOLD)
	Style.mark(self, Style.role_icon(_role), Vector2(size.x - 117, 30), 30, ink)
	if Subclasses.valid(_role, _subclass):
		Style.text(self, _role, size.x - 92, 19, 87, 16, ink)
		var label := Subclasses.title(_subclass)
		var pixels := Style.fit(get_theme_default_font(), label, 87, 14)
		Style.text(self, label, size.x - 92, 41, 87, pixels, Style.PAPER)
	else:
		Style.text(self, _role, size.x - 92, 30, 87, 17, ink)
