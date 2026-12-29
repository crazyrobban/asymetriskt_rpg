extends RefCounted
## Stable save IDs. An empty entry reserves an unplayable place in the gallery.

const UNLOCK_LEVEL := 10
const OPTIONS := {
	"Warrior": ["defender", "berserker", ""],
	"Mage": ["wizard", "sorcerer", "battle_mage"],
	"Rogue": ["assassin", "ranger", "trickster"],
}


static func valid(role: String, id: Variant) -> bool:
	return id is String and not id.is_empty() and role in OPTIONS and id in OPTIONS[role]


static func title(id: String) -> String:
	return id.capitalize() if not id.is_empty() else "Undecided"


static func label(role: String, id: String) -> String:
	return role + " · " + title(id) if valid(role, id) else role
