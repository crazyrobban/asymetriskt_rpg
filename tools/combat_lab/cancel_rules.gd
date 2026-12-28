extends RefCounted
## Cancellation settings only. Preset slots also include the rest of the lab.
enum Mode { COMMITTED, DELIBERATE, BALANCED, RESPONSIVE, FREE }
const NAMES := ["Committed", "Deliberate", "Balanced", "Responsive", "Free combat"]
const SOURCES := ["light", "heavy", "rise", "overhead", "bash"]
const LABELS := ["Light cut", "Heavy diagonal", "Underhand", "Grounded overhead", "Shaft bash"]
const TARGETS := ["parry", "dodge", "light", "bash", "heavy"]
const TITLES := ["Parry", "Dodge", "Light cut", "Shaft bash", "Heavy"]
const LEGACY := ["cancel_parry", "cancel_dodge", "cancel_light", "cancel_bash",
		"dodge_cooldown", "cancel_penalty"]
const LIMITS := {"cancels": 1, "cancel_attacks": 1, "cancel_heavy": 1, "cancel_grip": 1,
	"cancel_recovery": 1, "cancel_multiple": 1, "cancel_cap": 5, "recovery_pct": 100, "parry_delay": 30}


static func key(source: String, target: String, field: String) -> String:
	# Keep the existing ten defensive windup keys for v1 profiles.
	if field == "wind":
		return target + "_" + source + "_pct"
	return field + "_" + source + "_" + target


static func preset(mode: int) -> Dictionary:
	var free := mode == Mode.FREE
	var responsive := mode == Mode.RESPONSIVE
	var parry := [0, 0, 40, 65, 100]
	var dodge := [0, 0, 25, 50, 100]
	var rules := {
		"cancels": int(mode != Mode.COMMITTED), "cancel_attacks": 1,
		"cancel_parry": 1, "cancel_dodge": 1, "cancel_light": 1, "cancel_bash": 1,
		"cancel_heavy": int(free), "cancel_grip": int(mode >= Mode.BALANCED),
		"cancel_recovery": int(responsive or free), "recovery_pct": 0 if free else 65,
		"cancel_multiple": int(free), "cancel_cap": 5 if free else 2,
		"parry_delay": [15, 15, 15, 9, 0][mode],
		"dodge_cooldown": [21, 21, 21, 15, 0][mode],
		"cancel_penalty": [9, 9, 9, 5, 0][mode]}
	for source in SOURCES:
		for target in TARGETS:
			if source == target:
				continue
			rules[key(source, target, "allow")] = 1
			rules[key(source, target, "prep")] = 100
			var wind := 100 if free else 0
			if target == "parry":
				wind = parry[mode]
			elif target == "dodge":
				wind = dodge[mode]
			rules[key(source, target, "wind")] = wind
			rules[key(source, target, "blend")] = 4 if free else (6 if responsive else 7)
	return rules


static func enabled(v: Dictionary, source: String, target: String) -> bool:
	if not v.cancels or source == target or not v["cancel_" + target]:
		return false
	if target not in ["parry", "dodge"] and not v.cancel_attacks:
		return false
	return bool(v[key(source, target, "allow")])


static func cap(v: Dictionary) -> int:
	return v.cancel_cap if v.cancel_multiple else 1


# Load the entire additional group or migrate a pre-matrix profile.
# Validate before touching live play or the selected user slot.
static func validate(settings: Dictionary, base: Dictionary) -> bool:
	var defaults := preset(Mode.BALANCED)
	var present := 0
	var count := 0
	for field in defaults:
		if base.has(field):
			continue
		count += 1
		if not settings.has(field):
			settings[field] = defaults[field]
			continue
		present += 1
		var value = settings[field]
		if typeof(value) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(value) or value != int(value):
			return false
		var limit: int = LIMITS.get(field, 100)
		if field.begins_with("allow_"):
			limit = 1
		elif field.begins_with("blend_"):
			limit = 24
		if value < (2 if field == "cancel_cap" else 0) or value > limit:
			return false
		settings[field] = int(value)
	return present in [0, count] and settings.size() == base.size() + count
