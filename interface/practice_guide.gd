extends Control

const Style := preload("res://interface/style.gd")


func _draw() -> void:
	Style.panel(self, Rect2(Vector2.ZERO, size))
	Style.mark(self, Style.Mark.SWORDS, Vector2(32, 27), 30)
	Style.text(self, "Combat Practice", 55, 27, 180, 17, Style.GOLD, HORIZONTAL_ALIGNMENT_LEFT, Style.TITLE)
	Style.key(self, "7", 223, 27, 22)
	Style.text(self, "Boss trial", 252, 27, 77, 15, Style.PAPER)
	Style.key(self, "8", 329, 27, 22)
	Style.text(self, "Bestiary", 358, 27, 77, 15, Style.GOLD)
	Style.key(self, "9", 430, 27, 22)
	Style.text(self, "Rooftops", 459, 27, 66, 15, Style.ROLE.Rogue)
	Style.key(self, "R", 544, 27, 22)
	Style.text(self, "Reset", 573, 27, 55, 15, Style.DIM)
	Style.rule(self, 17, 49, size.x - 34)
	_spawn_key("G", "Pack", 17)
	_spawn_key("T", "Warband", 117)
	_spawn_key("4", "Crossbow", 254)
	_spawn_key("5", "Shaman", 389)
	_spawn_key("6", "Axeman", 519)
	Style.rule(self, 17, 90, size.x - 34)


func _spawn_key(code: String, description: String, x: int) -> void:
	Style.key(self, code, x, 69, 22)
	Style.text(self, description, x + 29, 69, 84, 15, Style.DIM)
