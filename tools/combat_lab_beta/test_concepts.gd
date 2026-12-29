extends "res://tools/combat_lab_beta/chrome.gd"
## Encounter layout preview only.
const Chrome := preload("res://tools/combat_lab_beta/chrome.gd")
var body: Chrome


func build() -> void:
	if body:
		body.hide()
		body.queue_free()
	body = Chrome.new()
	put(self, body, Rect2(0, 0, 1280, 614))
	body.surface(Rect2(0, 0, 280, 614))
	body.surface(Rect2(282, 0, 678, 614), Color("0d1823"))
	body.surface(Rect2(962, 0, 318, 614))
	_encounter()


func _text(parent: Control, rect: Rect2, words: String, color := DIM, px := 14) -> void:
	var item := label(parent, rect, words, px, color)
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item.vertical_alignment = VERTICAL_ALIGNMENT_TOP


func _guide(title: String, description: String, items: Array) -> void:
	label(body, Rect2(982, 21, 262, 35), "PLANNED TOOLS", 13, DIM)
	label(body, Rect2(982, 76, 268, 44), title, 22)
	_text(body, Rect2(982, 139, 266, 136), description, INK, 15)
	for i in items.size():
		_text(body, Rect2(982, 293 + 57 * i, 271, 57), "•   " + items[i])
	label(body, Rect2(982, 542, 279, 40), "PROTOTYPE    /    No simulation", 13, GOLD)


func _encounter() -> void:
	label(body, Rect2(16, 17, 253, 36), "EXAMPLE ENCOUNTER", 13, DIM)
	label(body, Rect2(16, 72, 254, 44), "Road ambush", 23)
	for i in 3:
		var y := 143 + 62 * i
		body.surface(Rect2(14, y, 251, 53), RAISED)
		label(body, Rect2(28, y, 217, 53), ["Player       × 1", "Raider       × 2", "Demon Imp       × 1"][i], 15, MINT if i == 0 else GOLD)
	_text(body, Rect2(16, 370, 238, 140), "The encounter editor will let you place several characters and replay the same opening positions.")
	label(body, Rect2(306, 12, 585, 42), "Starting positions    /    Top view", 18)
	var map := Control.new()
	put(body, map, Rect2(296, 67, 649, 475))
	map.draw.connect(func():
		for i in 9:
			map.draw_circle(Vector2(324, 235), i * 28, Color("324856"), false, 1, true)
		var points := [Vector2(324, 357), Vector2(188, 184), Vector2(461, 184), Vector2(324, 72)]
		for i in points.size():
			var color := MINT if i == 0 else GOLD
			map.draw_circle(points[i], 11, color, true, -1, true)
			map.draw_string(get_theme_default_font(), points[i] + Vector2(-60, 34), ["Player", "Raider", "Raider", "Demon Imp"][i], HORIZONTAL_ALIGNMENT_CENTER, 120, 14, color))
	label(body, Rect2(306, 549, 618, 40), "Example layout    ·    Position editing is unavailable in this prototype.", 14, DIM)
	_guide("Encounter", "Set up several opponents, compare groups and test how allies and civilians react to a fight.", [
		"NPCs, teams and quantities", "Spawn points and facing", "Starting distances", "Save and replay scenarios"])
