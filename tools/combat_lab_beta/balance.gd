extends RefCounted
## Beta-only values. Store attack modifiers by stable Action id, never by display name.
const Stamina := preload("res://tools/combat_lab_beta/stamina_preview.gd")
const A := preload("res://tools/combat_lab/playtest.gd").Action
const WEAPON := ["base_damage", "reach", "mass", "attack_speed", "handling", "push", "stagger"]
const DAMAGE := {A.LIGHT: 60, A.HEAVY: 100, A.DRAW: 70, A.OVERHEAD: 120, A.BASH: 25, A.KICK: 15}
const MASS := 8.5
const LENGTH := 121.6
# Default, minimum, maximum, step, unit.
static var FIELDS := Stamina.FIELDS.merged({
	"base_damage": [100, 0, 500, 1, "pts"],
	"reach": [LENGTH, 85.0, 165.0, 0.1, "cm"],
	"mass": [MASS, 1.0, 20.0, 0.1, "kg"],
	"attack_speed": [100, 60, 160, 1, "%"],
	"handling": [100, 60, 160, 1, "%"],
	"push": [20, 0, 80, 1, "cm"],
	"stagger": [300, 0, 600, 10, "ms"],
	"damage_scale": [100, 0, 300, 1, "%"],
	"push_scale": [100, 0, 200, 1, "%"],
	"stagger_scale": [100, 0, 200, 1, "%"],
	"pause_scale": [100, 0, 200, 1, "%"]
})
static var HELP := Stamina.HELP.merged({
	"base_damage": ["Base damage", "The starting number of damage points for the great axe moveset.",
		"Raise this to make every hit stronger. An attack set to 150% deals 150 points when the base is 100. The dummy shows the result on contact."],
	"reach": ["Reach", "The distance from the axe grip to the tip. Your arms and step add to your total reach.",
		"Increase this to reach a more distant dummy. Try a swing that just misses. Watch for the white hit dot. Bash and kick keep their own reach."],
	"mass": ["Weapon weight", "How heavy the axe is. This test uses weight to change the push from a hit.",
		"Double the weight to push twice as far. Set Handling separately to test a heavy axe that still feels quick. A kick ignores axe weight."],
	"attack_speed": ["Attack speed", "How fast the four axe swings move through their six animation phases.",
		"Raise this to strike sooner. At 150%, a 300 ms phase takes 200 ms. Separate pauses and grip changes keep their timing. Playback speed stays independent."],
	"handling": ["Handling", "How quickly the fighter gets into position and pulls the axe back before swinging.",
		"Raise this to spend less time preparing. Lower it to give an opponent more warning. It works alongside attack speed and leaves the strike itself alone."],
	"push": ["Knockback", "How far a normal hit pushes the dummy at the starting weight of 8.5 kg.",
		"Increase this to create more space after a hit. Watch where the dummy stops. A long push could put the next attack out of reach."],
	"stagger": ["Stagger strength", "How long the dummy reels from a normal hit before standing upright.",
		"Raise this to keep the dummy off balance longer. Set it to zero for no recoil. This is a visual test of the reaction."],
	"damage_scale": ["Damage multiplier", "The share of the weapon’s base damage this attack deals on a hit.",
		"Use 100% for normal damage, 50% for half or 150% for one and a half times as much. Other attacks keep their own values."],
	"push_scale": ["Knockback", "How much of the weapon’s push this move uses. A kick uses the base push without the axe weight.",
		"Raise this to push the dummy farther with this move. Set it to zero to leave the dummy in place."],
	"stagger_scale": ["Stagger strength", "How long the dummy reels compared with the weapon’s usual reaction.",
		"Raise this to make this blow leave the dummy off balance longer. Set it to zero to see the same hit without the recoil."],
	"pause_scale": ["Hitstop", "The share of the pause from General → Impact feedback used by this attack.",
		"Raise this to hold the contact pose longer during playback. Set it to zero for a smooth swing through the hit. Misses never pause."]
})


static func key(name: String, id: int) -> String:
	return "%s:%d" % [name, id]


static func field(id: String) -> String:
	return id.get_slice(":", 0)


static func defaults() -> Dictionary:
	var values := Stamina.defaults()
	for name in WEAPON:
		values[name] = FIELDS[name][0]
	for id in DAMAGE:
		values[key("damage_scale", id)] = DAMAGE[id]
		values[key("push_scale", id)] = 150 if id in [A.KICK, A.BASH] else 100
		values[key("stagger_scale", id)] = 50 if id == A.LIGHT else 100
		values[key("pause_scale", id)] = 100
	return values


static func valid(data: Variant) -> bool:
	if not data is Dictionary:
		return false
	var stock := defaults()
	for id in data:
		if not stock.has(id):
			return false
		var n = data[id]
		var spec: Array = FIELDS[field(id)]
		if not (n is float or n is int) or not is_finite(n) or n < spec[1] or n > spec[2]:
			return false
	return true


static func times(values: Dictionary, authored: Array) -> Array:
	var result := authored.duplicate()
	for i in result.size():
		var rate: float = values.attack_speed * 0.01
		if i < 2:
			rate *= values.handling * 0.01
		result[i] = maxi(1, roundi(authored[i] / rate))
	return result


static func impact(values: Dictionary, id: int, pause_ms: float) -> Dictionary:
	var weight: float = 1.0 if id == A.KICK else values.mass / MASS
	return {
		"damage": roundi(values.base_damage * values[key("damage_scale", id)] * 0.01),
		"push": values.push * weight * values[key("push_scale", id)] * 0.01,
		"stagger": roundi(values.stagger * values[key("stagger_scale", id)] * 0.01),
		"pause": roundi(pause_ms * values[key("pause_scale", id)] * 0.01)
	}
