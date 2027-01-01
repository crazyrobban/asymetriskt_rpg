extends RefCounted
## Compact and detailed editors use the same controls, bounds and defaults.
const Preview := preload("res://tools/combat_lab_beta/preview.gd")
const A := Preview.Action
const Balance := Preview.Balance
const Tune := Preview.Tuning
# Keep stored variants and their timing defaults. Expose the picker again
# when the beta has multiple player-facing variants per attack.
const SHOW_SWING_STYLE := false
const SPEEDS := [0.1, 0.25, 0.5, 0.75, 1.0, 1.5, 2.0]
const CHOICES := {
	"cut_style": ["Original light", "Weighted light", "Explosive light"],
	"heavy_style": ["Original diagonal", "Explosive diagonal", "Extended follow-through"],
	"rise_style": ["Original underhand", "Two-step", "Grounded long step", "Weighted long step"],
	"bash_style": ["Hop back", "Stepping bash"],
	"early": ["After hit or miss", "Early input"],
	"grip": ["Right grip", "Left grip"],
	"speed": ["0.1×", "0.25×", "0.5×", "0.75×", "1×", "1.5×", "2×"],
}
const TIPS := {
	"Hit window": "0% is the start of the blade’s striking path. 100% is the end. The orange bar shows when a hit is possible.",
	"Combo window": "The green bar shows when you can press the next attack. 100% marks the point where the next move can begin.",
	"Recovery": "The input buffer remembers an early button press. Movement shows when you can start walking again.",
	"Movement": "Try a longer step with the dummy just out of reach. This affects both light and heavy attacks.",
	"Parry": "The gold bar shows when you can catch a blow. One frame (f) is about 17 milliseconds (ms).",
	"Dodge": "The purple bar shows when you can avoid a hit. One frame (f) is about 17 milliseconds (ms).",
	"Preview setup": "Change the practice setup. Slow playback to inspect the same move without changing its timing.",
	"Swing style": "Compare how the character swings. Changing style keeps the phase times you adjusted.",
	"Bash style": "Compare a short hop with a step toward the target. Watch where your feet land after contact."
}
# Name, what the control does, and how an adjustment affects the player.
const INFO := {
	"hitstop": ["Hitstop", "A brief pause when a blow lands. The animation timeline skips the pause so you can still step through each pose.", "Increase it to see the moment of contact more clearly. At 0 ms the swing continues without stopping. Each attack can use a different share of this pause."],
	"hold": ["Pull hold", "How long the heavy attack lingers as you pull back.", "Increase it to give the opponent more warning before the axe comes forward."],
	"miss": ["Extra on miss", "Extra time to bring the axe back after a missed heavy attack.", "Increase it to make missing leave you open longer. A hit still takes the usual time."],
	"cut_style": ["Light style", "How you start and carry the light attack.", "Compare the original cut with a slower buildup or a quicker burst through the target."],
	"heavy_style": ["Heavy style", "How you swing diagonally from guard.", "Choose Extended follow-through to see the arm reach farther as you finish the swing."],
	"rise_style": ["Rising style", "How you step into the rising swing.", "Try a long step to cover more ground. The character shortens the step near the dummy."],
	"bash_style": ["Bash style", "How you shove with the axe handle.", "Choose Stepping bash to move toward the dummy. Hop back keeps the opening step shorter."],
	"hit_open": ["Start hitting", "Where the axe can first hit along its path.", "Raise this to skip the first part of the swing. A target you pass early may escape the hit."],
	"hit_close": ["Stop hitting", "Where the axe stops being able to hit.", "Lower this to stop hits earlier. Raise it to let the later part of the swing connect too."],
	"combo_open": ["Start input", "How soon you can ask for a follow-up.", "Lower this to give yourself the option to press sooner. The next swing still starts at the usual point."],
	"combo_close": ["Stop input", "How late you can ask for a follow-up.", "Raise this to give yourself more time to decide. It does not delay a follow-up you already chose."],
	"early": ["Input timing", "Whether to wait for the light attack to hit or miss.", "Choose Early input to request a follow-up before you know the result. Otherwise you can react to the outcome."],
	"hit_ms": ["After hit", "Time to choose your next attack after a light attack connects.", "Increase this to give yourself more time after a hit. It can stretch the return to guard."],
	"miss_ms": ["After miss", "Time to choose your next attack after a light attack misses.", "Increase this to give yourself more time after a miss. It does not change the time you get after a hit."],
	"buffer_ms": ["Input buffer", "How early you can press the next action before recovery ends.", "More time makes early presses easier to catch. Too much can queue an action you no longer want. Shared across attacks."],
	"move": ["Move early", "How early you can start walking again during recovery.", "Raise this to regain control sooner. You still have to finish any planted step. This applies to this action only."],
	"step": ["Step forward", "How far you move forward as the axe swings.", "A longer step can reach a distant target but also brings you closer to danger. Light and heavy attacks share this value."],
	"parry_start": ["Startup", "Time from starting a parry to being able to catch a blow.", "Increase it and you need to press parry sooner. Decrease it to give yourself more time to react."],
	"parry_active": ["Catch a blow", "How long your parry can catch an incoming blow.", "Increase it so you can press a little early and still catch the blow. Shorter times demand more precise timing."],
	"parry_success": ["After success", "Time to return to guard after you catch a blow.", "A shorter return lets you act sooner. Leave enough time for the counterattack you want to allow."],
	"parry_fail": ["After a miss", "Time to return to guard if you do not catch a blow.", "Increase this to leave yourself open longer after a missed parry. Successful parries are unaffected."],
	"kick_window": ["Counter time", "How long you have to press kick after a successful parry.", "Increase it to give yourself more time to decide whether to kick. You can press just as early as before."],
	"dodge_start": ["Startup", "How long you can still be hit as you start dodging.", "Shorten this to be able to dodge closer to the incoming blow."],
	"dodge_active": ["Avoid hits", "How long the dodge protects you from being hit.", "Increase it so you can dodge a little early and still avoid the blow."],
	"dodge_land": ["Landing", "How long you take to settle after protection ends.", "Shorten this to let yourself act again sooner. You can still be hit while landing."],
	"dodge_distance": ["Distance", "How far you travel during a dodge.", "More distance helps you get clear but can put the opponent out of reach of your next attack."],
	"range": ["Dummy gap", "How far apart you and the practice dummy start.", "Move the dummy farther away to test a miss. Move it closer to check the start of the swing."],
	"height": ["Height", "How tall the dummy is compared with its original size.", "Reduce this to see whether a high swing passes over a shorter target."],
	"width": ["Width", "How wide the dummy is compared with its original size.", "Increase this to make the target easier to clip with the edge of a swing."],
	"grip": ["Starting grip", "Which side you hold the axe on when you start.", "Switch hands to compare the same move from the other side. The attack timing stays the same."],
	"speed": ["Playback", "How fast the preview plays on screen.", "Slow playback to inspect individual movements. Combat timings and the number of frames stay the same."]
}


static func sections(rig: Preview) -> Array:
	var result := []
	var a := rig.selected
	if a in Preview.SOURCES:
		result.append("Cancellation")
	if rig.profile >= 0:
		result.append("Animation")
		if SHOW_SWING_STYLE and rig.profile != 2:
			result.append("Swing style")
		result.append("Hit window")
		if rig.profile != 2:
			result.append("Combo window")
	if a in [A.PARRY, A.KICK]:
		result.append("Parry")
	if a == A.DODGE:
		result.append("Dodge")
	if a == A.BASH and rig.edit_scope.is_empty():
		result.append("Bash style")
	if a in Preview.SOURCES or a == A.KICK:
		result.append("Recovery")
	if a in [A.LIGHT, A.HEAVY]:
		result.append("Movement")
	result.append("Preview setup")
	return result


static func keys(rig: Preview, section: String) -> Array:
	match section:
		"Impact feedback": return ["hitstop"]
		"Input timing": return ["buffer_ms"]
		"Swing style":
			if rig.profile == 1: return ["heavy_style"]
			return ["cut_style" if rig.profile == 0 else "rise_style"]
		"Bash style": return ["bash_style"]
		"Hit window": return ["hit_open", "hit_close"]
		"Combo window":
			if rig.profile != 0: return ["combo_open", "combo_close"]
			if rig.tuning.values.early: return ["early", "combo_open", "combo_close"]
			return ["early", "hit_ms", "miss_ms"]
		"Parry": return ["parry_start", "parry_active", "parry_success", "parry_fail", "kick_window"]
		"Dodge": return ["dodge_start", "dodge_active", "dodge_land", "dodge_distance"]
		"Recovery":
			var move: int = {A.HEAVY: A.RETURN, A.DRAW: A.RISE}.get(rig.selected, rig.selected)
			var result := [Preview.MOVE_KEYS[move]]
			# Game Lab edits the shared input buffer under Combat rules.
			if rig.edit_scope.is_empty(): result.push_front("buffer_ms")
			if rig.selected == A.HEAVY:
				result.append("miss")
			return result
		"Movement": return ["step"]
		"Preview setup": return ["range", "height", "width", "grip", "speed"]
	return []


static func info(key: String) -> Array:
	if Balance.field(key) in Balance.FIELDS:
		return Balance.HELP[Balance.field(key)]
	return INFO["move" if key.begins_with("move_") else key]


static func is_edge(key: String) -> bool:
	return key.ends_with("_open") or key.ends_with("_close")


static func window(rig: Preview, hit: bool, defaults := false) -> Vector2:
	if hit:
		return Vector2(0, 100) if defaults else rig.cuts.get(rig.selected, Vector2(0, 100))
	var t := rig.tuning
	var p := rig.profile
	if not defaults and t.windows.has(p):
		return t.windows[p] * 100.0
	# Derive the opening from the current clip, even after its duration changes.
	var stock := Tune.new()
	stock.values.hold = t.values.hold
	var clock := Tune.Timing.new(Balance.times(rig.balance, t.profiles[p]))
	return Vector2(stock.bounds(p, clock)) * 100.0 / stock.end_tick(p, clock)


static func value(rig: Preview, key: String, defaults := false) -> float:
	if key in rig.balance:
		return Balance.defaults()[key] if defaults else rig.balance[key]
	if is_edge(key):
		var pair := window(rig, key.begins_with("hit"), defaults)
		return pair.x if key.ends_with("open") else pair.y
	return Tune.BASE[key] if defaults else rig.tuning.values[key]


static func limits(rig: Preview, key: String) -> Vector2:
	if key in rig.balance:
		var spec: Array = Balance.FIELDS[Balance.field(key)]
		return Vector2(spec[1], spec[2])
	if is_edge(key):
		var pair := window(rig, key.begins_with("hit"))
		return Vector2(0, ceilf(pair.y) - 1) if key.ends_with("open") else Vector2(floorf(pair.x) + 1, 100)
	var result: Vector2 = Tune.BOUNDS[key]
	if key == "kick_window": result.y = rig.tuning.values.parry_success
	if key == "parry_success": result.x = rig.tuning.values.kick_window
	return result


static func increment(key: String) -> float:
	if Balance.field(key) in Balance.FIELDS:
		return Balance.FIELDS[Balance.field(key)][3]
	return 0.05 if unit(key) == "m" else 1.0


static func unit(key: String) -> String:
	if Balance.field(key) in Balance.FIELDS:
		return Balance.FIELDS[Balance.field(key)][4]
	if is_edge(key) or key in ["height", "width"]: return "%"
	if key in ["step", "range", "dodge_distance"]: return "m"
	if key.begins_with("parry_") or key.begins_with("dodge_") or key == "kick_window": return "f"
	return "ms"


static func write(rig: Preview, key: String, n: float) -> void:
	if key in rig.balance:
		# Preserve the exact numeric representation used by the preset so
		# resetting the last field clears the shared unsaved indicator.
		if increment(key) == 0.1:
			rig.balance[key] = roundi(n * 10) / 10.0
		else:
			rig.balance[key] = roundi(n)
		return
	var t := rig.tuning
	var p := rig.profile
	if is_edge(key):
		var hit := key.begins_with("hit")
		var pair := window(rig, hit)
		var stock := window(rig, hit, true)
		var edge := 0 if key.ends_with("open") else 1
		pair[edge] = n
		var data := rig.cuts if hit else t.windows
		var index := int(rig.selected) if hit else p
		if pair.is_equal_approx(stock):
			data.erase(index)
		else:
			data[index] = pair if hit else pair / 100
		return
	match key:
		"cut_style": t.profiles[0] = t.light_times_for(int(n))
		"heavy_style": t.profiles[1] = t.heavy_times_for(int(n))
		"rise_style": t.profiles[3] = t.rise_times_for(int(n))
	var decimal := key == "speed" or (key not in CHOICES and unit(key) in ["ms", "m"])
	t.values[key] = n if decimal else roundi(n)


static func reset(rig: Preview, section: String) -> void:
	if section == "Combo window":
		rig.tuning.windows.erase(rig.profile)
		if rig.profile == 0:
			for id in Tune.REACTIONS:
				rig.tuning.values[id] = Tune.BASE[id]
	elif section == "Hit window":
		rig.cuts.erase(rig.selected)
	else:
		for key in keys(rig, section):
			write(rig, key, Tune.BASE[key])


static func choice_index(key: String, n: float) -> int:
	return SPEEDS.find(n) if key == "speed" else int(n)


static func formatted(key: String, n: float) -> String:
	if key in CHOICES:
		return CHOICES[key][choice_index(key, n)]
	if increment(key) == 0.1:
		return "%.1f %s" % [n, unit(key)]
	if unit(key) == "m":
		return "%.2f m" % n
	return "%d %s" % [roundi(n), unit(key)]


static func tracks(rig: Preview, section: String) -> Array:
	var candidates: Array
	match section:
		"Combo window": candidates = ["Combo", "Hit"]
		"Recovery": candidates = ["Input buffer", "Movement"]
		"Parry": candidates = ["Parry", "Counter", "Hit"]
		"Dodge": candidates = ["Evade"]
		_: candidates = ["Hit", "Parry", "Evade", "Combo", "Movement"]
	return candidates.filter(func(id): return rig.tracks.has(id)).slice(0, 2)


static func interval(rig: Preview, track: String) -> String:
	var samples: Array = rig.tracks.get(track, [])
	var first := samples.find(true)
	if first < 0:
		return "No open frames"
	return "%d–%d ms" % [roundi(first / 0.06), roundi((samples.rfind(true) + 1) / 0.06)]


static func example(rig: Preview, key: String) -> String:
	var n := value(rig, key)
	var current := formatted(key, n)
	var hit := rig.contact >= 0
	var result := "The axe misses." if not hit else "Contact occurs at %d ms." % roundi(rig.contact / 0.06)
	if key in CHOICES:
		if key == "early":
			return "%s. You can request the next attack during %s." % [current, interval(rig, "Combo")]
		if key == "speed":
			return "At %s, this %d ms action takes %.2f seconds to watch." % [current, roundi(rig.length / 0.06), rig.length / (60.0 * n)]
		return "%s is selected. Choose Expanded to watch the movement." % current
	if key.begins_with("move_") or key == "buffer_ms":
		var buffer := key == "buffer_ms"
		var track := "Input buffer" if buffer else "Movement"
		var count: int = rig.tracks.get(track, []).count(true)
		var verb := "queue your next action" if buffer else "start walking"
		if not count:
			return "Wait until the action finishes before you %s." % verb
		var time := roundi(count / 0.06)
		var reason := "The game counts whole frames." if time >= n else "The remaining recovery limits this time."
		return "You can %s during the last %d ms (%d frames). %s" % [verb, time, count, reason]
	if key in ["hit_ms", "miss_ms"] or key.begins_with("combo_"):
		if (key == "hit_ms" and not hit) or (key == "miss_ms" and hit):
			return "This swing %s. Try a %s dummy to see the effect of this setting." % ["hit" if hit else "missed", "more distant" if hit else "closer"]
		return "You can request a follow-up during %s of this swing. Watch the green Combo bar." % interval(rig, "Combo")
	if key.begins_with("hit_"):
		return "Hit window · %s. %s The blade still has to reach the target." % [interval(rig, "Hit"), result]
	if unit(key) == "f":
		var time := "One frame takes about 17 ms." if n == 1 else "%d frames take about %d ms." % [int(n), roundi(n / 0.06)]
		if key == "kick_window" and rig.selected == A.KICK:
			return time + " The preview asks for a kick as soon as the parry succeeds."
		if key == "parry_fail":
			return time + " Move the dummy farther away to try missing the parry."
		if key == "parry_success":
			return time + " Keep this at least as long as the counter time."
		if key == "dodge_active":
			return time + " You can avoid hits during " + interval(rig, "Evade") + "."
		if key == "parry_active":
			return time + " You can catch a blow during " + interval(rig, "Parry") + "."
		return time + " Try changing this by three frames to compare a 50 ms difference."
	match key:
		"height", "width":
			if n == 100: return "The dummy is at its normal %s. Try 80%% to make it smaller." % key
			return "The dummy’s %s is %s of its normal size. Reset to 100%% to compare." % [key, current]
		"range": return "You start %s apart. Try 2 m, then 3.5 m, and compare the two previews." % current
		"step": return "You step forward %.0f cm. %s" % [n * 100, result]
		"dodge_distance": return "You aim to travel %s. The dummy or the edge of the arena can shorten the dodge." % current
		"miss": return "This swing hit. Move the dummy farther away to see the extra recovery." if hit else "This miss adds %s to the return to guard." % current
		"hold": return "The heavy pull adds %s before the swing. The chart includes that time." % current
	return current
