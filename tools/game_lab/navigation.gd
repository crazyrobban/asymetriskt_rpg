extends RefCounted
## Menu ordering only. Unlisted kinds remain valid in files and references.
const DEDICATED := ["Characters"]
const GROUPS := {
	"Equipment": ["Weapons", "Weapon types", "Armour", "Armour types", "Materials", "Accessories", "Consumables"],
	"Abilities": ["Skills", "Movesets", "Animations", "Proficiency", "Skill pools"],
	"Mechanics": ["Effects", "Modifiers", "Stacking groups", "Selections", "Conditions", "Triggers", "Combat rules"],
	"Calculations": ["Formulas"],
	"General": ["Stats", "Stat sets", "Tags", "Resource pools", "Progression"],
	"Characters": ["Races", "Classes", "Subclasses", "Traits", "Perks"],
	"Intelligence": ["Behaviour", "Personalities", "Strategies", "Perception"]
}
