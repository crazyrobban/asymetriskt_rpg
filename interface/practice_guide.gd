extends Control

const Style := preload("res://interface/style.gd")


func _draw() -> void:
	Style.panel(self, Rect2(Vector2.ZERO, size))
	Style.mark(self, Style.Mark.SWORDS, Vector2(32, 27), 30)
	Style.text(self, "Combat Practice", 55, 27, 204, 19, Style.GOLD, HORIZONTAL_ALIGNMENT_LEFT, Style.TITLE)
	Style.key(self, "R", 367, 27, 22)
	Style.text(self, "Reset", 396, 27, 49, 15, Style.DIM)
	Style.rule(self, 17, 49, size.x - 34)
