extends RefCounted
## Existing humanoid great axe controllers. Indices mirror the rig's style enums.
## The stable reference is the animation record ID, independent of the display name.
const GROUPS := {
	"Light attacks": ["Light"],
	"Heavy attacks": ["Heavy", "Underhand", "Overhead"],
	"Secondary attacks": ["Bash", "Kick"],
	"Defence": ["Parry", "Dodge"]
}
const STYLES := {
	"Light": ["Original cut", "Weighted cut", "Explosive cut"],
	"Heavy": ["Original diagonal", "Explosive diagonal", "Extended follow-through"],
	"Underhand": ["Original underhand", "Two-step", "Grounded long step", "Weighted long step"],
	"Overhead": ["Grounded overhead"], "Bash": ["Hop back", "Stepping bash"],
	"Kick": ["Front kick"], "Parry": ["Parry"], "Dodge": ["Dodge"]
}
const KEYS := {"Light": "cut_style", "Heavy": "heavy_style", "Underhand": "rise_style", "Bash": "bash_style"}
const DEFAULTS := {"Light": 2, "Heavy": 2, "Underhand": 3, "Bash": 1}
const FAMILIES := {"Light": "Light attack", "Heavy": "Heavy diagonal", "Underhand": "Underhand swing",
	"Overhead": "Heavy overhead", "Bash": "Shaft bash", "Kick": "Front kick", "Parry": "Parry", "Dodge": "Dodge"}


static func group(clip: String) -> String:
	for name in GROUPS:
		if clip in GROUPS[name]: return name
	return "Unassigned"


static func compatible(base: String, clip: String) -> bool:
	# The three heavy swings use the same six-phase attack model. A parry,
	# dodge, kick or bash needs its own controller, even within a category.
	return base == clip or (base in GROUPS["Heavy attacks"] and clip in GROUPS["Heavy attacks"])


static func style(fields: Dictionary) -> int:
	var index := int(fields.style)
	return DEFAULTS.get(fields.clip, 0) if index < 0 else index
