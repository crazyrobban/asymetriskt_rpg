extends RefCounted
## The base-class strip and subclass grid use different class orders.

const Slots := preload("res://characters/slots.gd")
const Subclasses := preload("res://characters/subclasses.gd")
const BASE := preload("res://assets/menu/classes.png")
const GALLERY := preload("res://assets/menu/subclasses.png")
const ROW := {"Warrior": 0, "Mage": 1, "Rogue": 2}


static func for_character(role: String, id: String) -> AtlasTexture:
	if Subclasses.valid(role, id):
		return option(role, Subclasses.OPTIONS[role].find(id))
	var art := AtlasTexture.new()
	var side := BASE.get_height()
	art.atlas = BASE
	art.region = Rect2(Slots.CLASSES.find(role) * side, 0, side, side)
	art.filter_clip = true
	return art


static func option(role: String, column: int) -> AtlasTexture:
	var art := AtlasTexture.new()
	var cell := GALLERY.get_size() / 3.0
	art.atlas = GALLERY
	art.region = Rect2(Vector2(column, ROW[role]) * cell, cell).grow(-3)
	art.filter_clip = true
	return art
