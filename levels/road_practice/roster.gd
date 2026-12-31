extends RefCounted

enum Kind { GOBLIN, WOLF, BANDIT, ARCHER, RAT }

# Framing gives the height of the shot, centre above the ground and turn
# toward the open side. Detail gives the face framing in metres from Head.
# Attack overrides allow for vertical reach and the length of a tail.
const FOES := [
	{
		"scene": preload("res://enemies/road/goblin.tscn"),
		"icon": preload("res://enemies/road/portraits/goblin.jpg"),
		"outline": preload("res://enemies/road/portraits/goblin.tres"),
		"frame": Vector3(2.08, 0.652, 0.45),
		"alternate": Vector2(1.34, 0.18),
		"detail": Vector3(0.81, 0.08, 0.04), "weapon": "Cleaver",
		"tell": "Watch the blade drop behind its shoulder.",
		"counter": "Step back as the goblin slashes.",
		"second": "The goblin springs up with its cleaver raised.",
		"respond": "Sidestep as its feet leave the ground.",
	},
	{
		"scene": preload("res://enemies/road/dire_wolf.tscn"),
		"icon": preload("res://enemies/road/portraits/dire_wolf.jpg"),
		"outline": preload("res://enemies/road/portraits/dire_wolf.tres"),
		"frame": Vector3(2.62, 0.72, 0.94), "tail": 0.136,
		"detail": Vector3(0.88, 0.035, 0.18), "weapon": "Fangs",
		"tell": "The wolf crouches before it lunges.",
		"counter": "Dodge sideways as its forepaws lift.",
		"second": "The wolf twists its head for a low bite.",
		"respond": "Block early. The snap comes faster than the lunge.",
	},
	{
		"scene": preload("res://enemies/road/bandit.tscn"),
		"icon": preload("res://enemies/road/portraits/bandit.jpg"),
		"outline": preload("res://enemies/road/portraits/bandit.tres"),
		"frame": Vector3(2.90, 0.967, 0.36),
		"attack": Vector2(1.21, 0.14),
		"detail": Vector3(0.68, 0.065, 0.04), "weapon": "Falchion",
		"tell": "The blade rises above his shield.",
		"counter": "Block the cut, then strike as he recovers.",
		"second": "A point held low by his hip signals a thrust.",
		"respond": "Dodge to the side when his shield swings out.",
	},
	{
		"scene": preload("res://enemies/road/bandit_archer.tscn"),
		"icon": preload("res://enemies/road/portraits/bandit_archer.jpg"),
		"outline": preload("res://enemies/road/portraits/bandit_archer.tres"),
		"frame": Vector3(2.78, 0.931, -0.53),
		"detail": Vector3(0.65, 0.072, 0.04), "weapon": "Bow",
		"tell": "The archer takes aim and holds the draw.",
		"counter": "Move when the aim locks. Close in as he reloads.",
		"second": "He crouches and turns the bow on its side.",
		"respond": "This draw is shorter. Strafe as he takes aim.",
	},
	{
		"scene": preload("res://enemies/road/giant_rat.tscn"),
		"icon": preload("res://enemies/road/portraits/giant_rat.jpg"),
		"outline": preload("res://enemies/road/portraits/giant_rat.tres"),
		"frame": Vector3(2.0, 0.452, 0.94), "tail": 0.173,
		"detail": Vector3(0.73, 0.038, 0.116), "weapon": "Bite",
		"tell": "A twitch of the tail signals a pounce.",
		"counter": "Face the rat to angle your swings down.",
		"second": "The rat rears up, then darts at your ankles.",
		"respond": "Back away as its front paws drop.",
	},
]

const RESTORE := 25
const WAVES := [[Kind.RAT, Kind.GOBLIN], [Kind.WOLF], [Kind.BANDIT, Kind.ARCHER]]
