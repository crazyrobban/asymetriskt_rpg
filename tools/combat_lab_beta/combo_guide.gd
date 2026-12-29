extends "res://tools/combat_lab_beta/chrome.gd"
## Authored design advice for the demo. These are examples to judge by eye.
signal compare(move: int)
signal closed

const NAMES := ["Heavy attack → Underhand", "Underhand → Overhead"]
const EXAMPLES := [
	["The heavy attack leaves the axe low. Swing up from there to attack again without returning to guard.",
	"Follow the axe head through the low point. The legs should start to straighten as the hands lift the axe.",
	"If the axe jumps, start the upward swing with the hands where the heavy attack left them. Let the knees rise with the lift."],
	["The upward swing lifts the axe. If it hits, the fighter can bring the axe down for the final blow.",
	"Watch the hands carry the axe above the head. The front foot should take the weight before the downward chop.",
	"If the axe snaps behind the head, add time for the shoulders to turn. Check the hands stay on the handle as the feet settle."],
	["The heavy attack ends near the floor. The overhead chop needs the axe above the head. The lift between these poses is missing.",
	"Compare the height of the hands. Joining these poses directly would pull the axe up through the fighter’s body.",
	"Give the axe room to travel around the shoulder. Animate a step and a lift, or use the existing underhand swing."],
	["The blade finishes on the opposite side from where the heavy attack begins. Repeating the swing needs a way back.",
	"Follow the tip from the low finish to the raised starting side. A direct cut would make the hands and shoulders jump.",
	"Try a mirrored swing from the finishing side, or design a return that brings the axe around before the fighter strikes again."]
]
const CHECKS := [
	["Weapon position", "Pause where the attacks meet. Can the next swing start at the same height and on the same side of the body?"],
	["Momentum", "Follow the axe head. If it changes direction, give it time to slow down and turn before it speeds up again."],
	["Body rotation", "Look at the hips and shoulders. Can the fighter turn into the next blow without the chest suddenly twisting back?"],
	["Grip", "Watch both hands on the handle. If the next attack needs a different grip, show when the hands slide or switch."],
	["Footwork", "Pick a planted foot and watch it against the ground. If it slides, add a step or shift the fighter’s weight first."],
	["Hit or miss", "A hit can stop the blade early. A miss can carry it farther. Decide which ending allows the next attack and test both."]
]
const ROUTES := [
	["Heavy attack → Underhand", "Direct", "The axe ends low. Push up through the legs and lift the axe from there."],
	["Underhand → Overhead", "On hit", "The upward swing raises the axe for a chop. In this chain, a miss ends the combo."],
	["Heavy attack → Overhead", "Needs setup", "The axe ends low. Add a lift and a weight shift before the chop, or use an underhand to get it there."],
	["Heavy attack → Heavy attack", "Blocked from the same side", "The axe finishes on the far side. Try a swing from that side or animate the return before repeating the heavy."]
]
var links: Array[Button] = []
var back: Button


func _ready() -> void:
	surface(Rect2(0, 0, 1280, 720), Color("080f17"))
	surface(Rect2(0, 0, 1280, 64))
	label(self, Rect2(24, 0, 350, 64), "Combo design guide", 24)
	label(self, Rect2(338, 0, 710, 64), "GREAT AXE    /    DESIGNING A FOLLOW-UP", 13, MINT)
	back = button(self, Rect2(1100, 14, 156, 36), "Back to combo", closed.emit)
	label(self, Rect2(24, 76, 1200, 34), "Start with the last pose of the previous swing", 21)
	_text(self, Rect2(24, 113, 1230, 50), "Choose a follow-up that starts where the weapon, hands and feet finish. If the poses don’t match, add a connecting movement or pick a different attack. Watch the two swings together in slow motion, then at normal speed.", 16)
	for i in CHECKS.size():
		var tile := surface(Rect2(24 + (i % 3) * 414, 176 + int(i / 3) * 126, 404, 116))
		label(tile, Rect2(16, 8, 370, 28), "0%d    %s" % [i + 1, CHECKS[i][0]], 16, MINT)
		_text(tile, Rect2(16, 41, 372, 71), CHECKS[i][1])
	label(self, Rect2(24, 433, 1210, 33), "Which attacks fit together?", 20)
	var colors := [MINT, Color("85c8ff"), GOLD, Color("f49e96")]
	for i in ROUTES.size():
		var tile := surface(Rect2(24 + i * 311, 478, 299, 218))
		surface(Rect2(24 + i * 311, 478, 299, 3), colors[i])
		label(tile, Rect2(16, 12, 270, 30), ROUTES[i][0], 16)
		label(tile, Rect2(16, 44, 270, 24), ROUTES[i][1], 14, colors[i])
		_text(tile, Rect2(16, 74, 267, 122), ROUTES[i][2])
		var link := button(tile, Rect2(16, 175, 267, 35), "Compare poses" if i < 2 else "Study separate poses", compare.emit.bind(i))
		tint(link, i < 2)
		links.append(link)


func _text(parent: Control, rect: Rect2, body: String, px := 14) -> void:
	var line := label(parent, rect, body, px, DIM)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.vertical_alignment = VERTICAL_ALIGNMENT_TOP
