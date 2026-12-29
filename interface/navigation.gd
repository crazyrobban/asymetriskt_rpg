extends Control
## Keyboard shortcuts and selectable tabs for the same in-game pages.

signal selected(page: int)
signal closed

const Style := preload("res://interface/style.gd")
enum Page { CHARACTER, INVENTORY, SKILLS, SPELL_BOOK }
const KEYS := [KEY_P, KEY_I, KEY_K, KEY_B]
const TITLES := ["Character", "Inventory", "Skills", "Spell Book"]


class Tab extends BaseButton:
	var index: int
	var current := false
	var exit_caption := "Close"

	func _init(id: int) -> void:
		index = id
		name = _caption().replace(" ", "")
		accessibility_name = _caption()
		mouse_default_cursor_shape = CURSOR_POINTING_HAND
		focus_mode = FOCUS_ALL

	func _caption() -> String:
		return TITLES[index] if index < TITLES.size() else exit_caption

	func _draw() -> void:
		var close := index == TITLES.size()
		var hot := is_hovered() or has_focus()
		var ink := Style.GOLD if current else (Style.PAPER if hot else Color("c2cdd0"))
		var y := 35.0
		var number := 18 if close else 20
		var caption := _caption()
		var font := get_theme_default_font() if close else Style.TITLE
		var width := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, number).x
		var x := roundf((size.x - width - (54 if close else 68)) * 0.5)
		if current or hot:
			for i in 16:
				var glow := Color("f6c373", (0.008 if current else 0.004) * (i + 1))
				draw_rect(Rect2(4, 3 + i * 4, size.x - 8, 4), glow)
		if close:
			Style.key(self, "Esc", x, y, 42, false)
			Style.text(self, caption, x + 53, y, width + 2, number, ink)
		else:
			Style.mark(self, index, Vector2(x + 13, y), 27, ink)
			Style.text(self, caption, x + 35, y, width + 2, number, ink, HORIZONTAL_ALIGNMENT_LEFT, font)
			var key := OS.get_keycode_string(KEYS[index])
			Style.key(self, key, x + 44 + width, y, 23, current)
		if current:
			draw_line(Vector2(4, 67), Vector2(size.x - 4, 67), Style.GOLD, 2)
			Style.diamond(self, Vector2(size.x * 0.5, 67), 8, Style.INK)
			Style.diamond(self, Vector2(size.x * 0.5, 67), 5)
		if has_focus() and not current:
			draw_rect(Rect2(6, 9, size.x - 12, 50), Style.GOLD, false, 1)


var tabs: Array[Tab] = []


func _ready() -> void:
	var widths := [240, 240, 190, 245, 152]
	var x := 113
	for i in widths.size():
		var tab := Tab.new(i)
		tab.position.x = x
		tab.size = Vector2(widths[i], 70)
		if i == TITLES.size():
			tab.position.x = 1100
			tab.pressed.connect(closed.emit)
		else:
			tab.pressed.connect(selected.emit.bind(i))
		add_child(tab)
		tabs.append(tab)
		x += widths[i] + 8


func activate(page: Page) -> void:
	for tab in tabs:
		tab.current = tab.index == page
		tab.queue_redraw()
	tabs[page].grab_focus()


func show_back(enabled: bool) -> void:
	var tab := tabs.back() as Tab
	tab.exit_caption = "Back" if enabled else "Close"
	tab.accessibility_name = tab.exit_caption
	tab.queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(0, 0, size.x, 68), Color("07111bef"))
	draw_line(Vector2(0, 68), Vector2(size.x, 68), Color("a98958b0"))
	draw_texture_rect(Style.SIGIL, Rect2(31, 8, 51, 51), false)
	for x in [102, 357, 605, 803, 1082]:
		draw_line(Vector2(x, 21), Vector2(x, 48), Color("a989584a"))
		Style.diamond(self, Vector2(x, 34), 2.5, Style.BRASS)
