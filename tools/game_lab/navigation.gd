extends RefCounted
## Menu ordering only. Unlisted kinds remain valid in files and references.
const DEDICATED := ["Characters"]
const GROUPS := {
	"Equipment": ["Weapons", "Weapon types", "Armour", "Armour types", "Materials", "Accessories", "Consumables"],
	"Abilities": ["Skills", "Movesets", "Animations", "Proficiency", "Skill pools"],
	"Mechanics": ["Effects", "Groups", "Stacking groups", "Selections", "Conditions", "Triggers", "Combat rules"],
	"Calculations": ["Formulas"],
	"General": ["Stats", "Stat sets", "Tags", "Resource pools", "Progression"],
	"Characters": ["Races", "Classes", "Subclasses", "Traits", "Perks"],
	"Intelligence": ["Behaviour", "Personalities", "Strategies", "Perception"]
}


## One per editor session. Pinning affects automatic navigation only.
## Opening a panel manually never changes the saved preference.
class Panels:
	var library_pinned := false
	var list_pinned := false

	static func mode(library: bool, entries: bool) -> int:
		if entries: return 0 if library else 1
		return 3 if library else 2

	func after_category() -> int:
		return mode(library_pinned,true)

	func after_selection() -> int:
		return mode(library_pinned,list_pinned)
