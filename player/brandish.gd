extends AudioStreamPlayer3D
## Track drawn blades on the actor, never on a menu or inventory preview.

const Gear := preload("res://inventory/gear.gd")
const SWORD := preload("res://assets/audio/combat/brandish_blade.ogg")
const DAGGER := preload("res://assets/audio/combat/brandish_dagger.ogg")
const GREATSWORD := preload("res://assets/audio/combat/greatsword_brandish.ogg")

var _drawn := -1


func _init() -> void:
	name = "Brandish"
	bus = &"SFX"
	position.y = 1.15
	unit_size = 5.0
	max_distance = 23.0
	max_db = 0.0
	volume_db = -6.0


func sync(equipment: int, sheathed: bool) -> void:
	var drawn := 0 if sheathed else equipment & Gear.WEAPONS
	# The initial loadout and repeated network snapshots are silent.
	var added := drawn & ~_drawn
	_drawn = drawn
	if added & Gear.ITEMS.Greatsword:
		stream = GREATSWORD
	elif added & Gear.ITEMS.Sword:
		stream = SWORD
	elif added & (Gear.ITEMS.Dagger | Gear.ITEMS.SecondDagger):
		stream = DAGGER
	else:
		return
	play()
