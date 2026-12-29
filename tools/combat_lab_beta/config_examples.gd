extends RefCounted
## Illustrative design notes and numbers only. Keep these out of the tuning file.
const A := preload("res://tools/combat_lab_beta/preview.gd").Action
const WEAPONS := [
	["Great axe", preload("res://assets/inventory/greataxe.png"), 100, "2.1 m", "8.5 kg", "1.0×", "1.3×", "15%", "1.5×"],
	["Sword", preload("res://assets/inventory/sword.png"), 60, "1.1 m", "1.3 kg", "1.3×", "0.8×", "5%", "0.7×"],
	["Great sword", preload("res://assets/inventory/greatsword.png"), 90, "1.8 m", "3.2 kg", "1.1×", "1.2×", "10%", "1.2×"]
]
const WEAPON_INFO := [
	["Base damage", "Damage before an attack changes it.", "A higher base raises the damage of every strike that uses this weapon."],
	["Reach", "How far the weapon can reach from the fighter.", "A longer blade could hit earlier. Check the actual animation against the dummy."],
	["Weight", "How heavy the weapon feels in the fighter’s hands.", "A heavier weapon could take longer to reverse direction after a miss."],
	["Attack speed", "How fast the weapon would perform an attack.", "Above 1× the action would take less time. Check that the swing still feels heavy."],
	["Stamina cost", "How much effort an attack takes with this weapon.", "At 1.3× a strike that costs 10 stamina would cost 13."],
	["Armour penetration", "How much of a target’s protection a hit could ignore.", "A higher value makes the weapon more effective against armour."],
	["Stagger strength", "How strongly a hit could throw a target off balance.", "At 1.5× a hit would apply half as much stagger again."]
]
# Base damage is shared with the chain example. The other fields describe a
# possible attack type, stamina cost, stagger strength, effect and condition.
const ATTACKS := {
	A.LIGHT: [60, "Slash", 10, "Low", "Bleeding", "Blade hits exposed flesh"],
	A.HEAVY: [100, "Slash", 24, "High", "Stagger", "Blade lands a clean hit"],
	A.DRAW: [70, "Slash", 16, "Medium", "Stagger", "Edge connects on the lift"],
	A.OVERHEAD: [120, "Chop", 28, "High", "Armour damage", "Blade hits armour"],
	A.BASH: [25, "Blunt", 12, "High", "Stagger", "Handle connects"],
	A.KICK: [15, "Blunt", 10, "High", "Knockdown", "Target is off balance"]
}
const EFFECTS := {
	"Bleeding": ["Lose health over time after a cut.", "Exposed flesh", "5 s", "3 health / s", "Refresh duration", "Bandage the wound"],
	"Burning": ["Flames keep causing damage after the first hit.", "Fire damage", "4 s", "5 health / s", "Keep strongest", "Roll or enter water"],
	"Poison": ["A poisoned target loses health gradually.", "Poisoned weapon", "8 s", "2 health / s", "Up to 3 doses", "Use an antidote"],
	"Stagger": ["A hit briefly interrupts the target’s movement.", "Loss of balance", "0.4 s", "Interrupt action", "Brief immunity", "Regain balance"],
	"Knockdown": ["The target falls and needs time to stand up.", "Heavy impact", "2 s", "Fall to the ground", "No stacking", "Stand back up"],
	"Armour damage": ["A damaged piece protects its wearer less.", "Hit on armour", "Until repaired", "−10% protection", "Per armour piece", "Repair the armour"],
	"Exhaustion": ["A tired fighter recovers stamina more slowly.", "Empty stamina bar", "3 s", "−25% recovery", "Refresh duration", "Rest"]
}
const IDEAS := {
	"Stamina": [
		["Maximum stamina", "100", "Energy available for attacks and dodges.", "More stamina would let the fighter keep attacking for longer."],
		["Recovery per second", "12", "Energy regained each second while resting.", "Raise this to shorten the break between attacks."],
		["Recovery delay", "0.8 s", "Time before energy starts to return.", "A longer delay would reward leaving space between attacks."]],
	"Targeting": [
		["Follow target", "During windup", "When an attack can turn toward the target.", "Following for longer would make it easier to track a moving enemy."],
		["Turn limit", "35°", "How far the fighter can turn once a swing begins.", "A smaller angle would make a sidestep more effective."]],
	"Impact feedback": [
		["Pause on hit", "50 ms", "A brief pause that makes contact easier to see.", "A longer pause can make a blow feel heavier but may break the rhythm."],
		["Camera shake", "Low", "How much the view moves when a blow lands.", "Lower this to keep the view steady through several hits."]],
	"Combo compatibility": [
		["Heavy attack → Underhand", "Direct", "Start the lift where the heavy attack finishes.", "In Combos, open Animation design to compare the two poses."],
		["Underhand → Overhead", "On hit", "The lift sets up a downward chop.", "A miss ends this example chain. Watch the full sequence in Chain builder."],
		["Heavy attack → Heavy attack", "Needs a return", "The next attack starts on the opposite side from where the axe finished.", "Try the separate pose study in Animation design to see the gap."]],
	"Hit and miss": [
		["After a hit", "Allow follow-up", "A clean hit can open a different follow-up.", "Check whether the fighter can start the next attack from the contact pose."],
		["After a miss", "Recover", "A missed swing can leave the fighter open for longer.", "For the actual heavy attack, adjust Extra on miss under Actions → Recovery."]]
}


static func attack_rows(id: int, section: String) -> Array:
	var a: Array = ATTACKS[id]
	match section:
		"Damage":
			return [
				["Weapon base", "100", "Starting damage from the great axe.", "This value comes from Weapons. Changing a weapon’s base would affect every attack that uses it.", "Inherited"],
				["Damage multiplier", "%.2f×" % (a[0] / 100.0), "How much of the weapon’s base damage this attack would deal.",
					"Multiply 100 by %.2f to get %d damage before armour. A higher multiplier would make the hit stronger." % [a[0] / 100.0, a[0]]],
				["Damage type", a[1], "The kind of impact the attack makes.", "A blunt strike could stagger an armoured enemy even when a blade would glance off."],
				["Armour penetration", "15%", "The share of armour the great axe could ignore.", "This example takes its value from Weapons.", "Inherited"]]
		"Stamina":
			return [["Cost per attack", str(a[2]), "How much energy it takes to perform this attack.", "Higher costs would force longer breaks between attacks."],
				["Extra cost on miss", "5", "Extra effort to regain control after missing.", "A larger penalty would make a missed swing more risky."]]
		"Physical effects":
			return [["Stagger strength", a[3], "How easily the hit could upset the target’s balance.", "A stronger stagger could give a teammate time to attack."],
				["Knockback", "0.5 m" if id in [A.KICK, A.BASH] else "0.2 m", "How far a target could be pushed.", "Too much push can leave the target outside the reach of your next swing."]]
		"Status effects":
			return [["Effect", a[4], EFFECTS[a[4]][0], "Open Status effects to inspect how this effect might behave."],
				["Trigger", a[5], "What must happen before the effect can apply.", "The same hit could cause a different effect depending on what the weapon touches."]]
		"Combo effects":
			var bonus := 7 if id == A.DRAW else (30 if id == A.OVERHEAD else 0)
			return [["Used alone", "%d damage" % a[0], "Base damage of this action outside a chain.", "Compare this with the result in Chain builder."],
				["In the heavy chain", "%d damage" % (a[0] + bonus) if id in [A.HEAVY, A.DRAW, A.OVERHEAD] else "Outside this chain",
				"A later strike could gain a bonus because of its place in a chain.",
				{A.HEAVY: "The opener keeps its normal damage.", A.DRAW: "The second strike gains 7 damage and extra stagger.", A.OVERHEAD: "The finisher gains 30 damage and could damage armour."}.get(id, "This attack is outside the three-hit example.")]]
	return [["Contact", a[5], "Where the blow needs to land for its extra effect.", "A hit outside this condition could still deal normal damage."]]
