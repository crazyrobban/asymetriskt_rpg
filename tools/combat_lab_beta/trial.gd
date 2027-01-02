extends RefCounted
## Temporary controls and results. All time in this class follows the arena's
## fixed 60 Hz clock, independently of the animation clocks of the two actors.
signal damage_tick(side: int, amount: float)
const BASE := {
	"speed": 100, "player_move": 100, "dummy_move": 100, "player_attack": 100, "dummy_attack": 100,
	"dealt": 100, "taken": 100, "dummy_dealt": 100, "dummy_taken": 100,
	"armor": 0, "ignore_armor": false, "criticals": false, "invulnerable": false,
	"endless": true, "unlimited": true, "weight": 0, "capacity": 60,
	"behavior": 0, "weapon": 0, "move": 0, "side": 1, "delay": 1.5, "gap": 2.2,
	"face": true, "return_home": true, "follow": false, "dummy_endless": true,
	"target": 1, "effect": 0, "duration": 10.0, "interval": 1.0, "power": 100,
	"tick_damage": 5, "stacks": 1, "effects": true, "cue": true, "grid": true,
	"volumes": false, "numbers": true
}
const EFFECTS := ["Bleeding", "Burning", "Poison", "Movement slow", "Attack slow", "Stun",
	"Weakness", "Regeneration", "Stamina drain"]
const ATTACKS := [["Heavy attack", "Overhead", "Light attack"], ["Sweeping cut", "Overhead"]]
const BEHAVIORS := ["Passive", "Repeat action", "Random actions", "On command"]
const BASE_HP := [150.0, 500.0]
# Group effects apply once to each living participant.
var group_effect: Callable
var profile_factor: Callable
var options := BASE.duplicate()
var hp_cap := BASE_HP.duplicate()
var hp := BASE_HP.duplicate()
var active := {}
var elapsed := 0
var damage := [0.0, 0.0]
var hits := [0, 0]
var attempts := 0
var parries := 0
var dodges := 0
var cancels := 0
var spent := 0.0
var stamina := 0.0
var maximum := 100.0
var rest := 0.0
var feedback := ""
var feedback_ticks := 0
var last_amount := [0.0, 0.0]
var flash := [0, 0]
var finished: bool:
	get: return hp[0] <= 0 or hp[1] <= 0


func restart(pool: float) -> void:
	hp_cap = BASE_HP.duplicate()
	hp = hp_cap.duplicate()
	active.clear()
	elapsed = 0
	damage = [0.0, 0.0]
	hits = [0, 0]
	attempts = 0
	parries = 0
	dodges = 0
	cancels = 0
	spent = 0
	maximum = pool
	stamina = pool
	rest = 0
	feedback = ""
	feedback_ticks = 0
	last_amount = [0.0, 0.0]
	flash = [0, 0]


func say(text: String) -> void:
	feedback = text
	feedback_ticks = 65


func load_ratio() -> float:
	return clampf(float(options.weight) / options.capacity, 0, 1)


func movement(side: int) -> float:
	var rate: float = options.dummy_move if side else options.player_move
	return rate * 0.01 * factor(side, 3) * (1.0 if side else 1.0 - 0.5 * load_ratio())


func attack_rate(side: int) -> float:
	var rate: float = options.dummy_attack if side else options.player_attack
	return rate * 0.01 * factor(side, 4)


func factor(side: int, kind: int) -> float:
	var entry: Dictionary = active.get(side * 10 + kind, {})
	if not options.effects: return 1.0
	var rate: float = profile_factor.call(side, kind) if profile_factor.is_valid() else 1.0
	if entry.is_empty(): return rate
	if kind == 5:
		return 0.0
	return rate * maxf(0.0, 1.0 - entry.power * 0.01)


func spend(points: float, delay: float) -> void:
	if points == 0: return
	spent += points
	if not options.unlimited:
		stamina = maxf(0.0, stamina - points)
	rest = delay


func strike(side: int, base: float, limit := INF, victim_name := "Dummy") -> void:
	var modifier: float = options.dealt * options.dummy_taken if side == 0 else options.dummy_dealt * options.taken
	hits[side] += 1
	var amount := base * modifier / 10000.0 * factor(side, 6)
	if side == 0 and not options.ignore_armor:
		amount *= 1.0 - options.armor * 0.01
	var critical: bool = options.criticals and hits[side] % 5 == 0
	if critical: amount *= 1.5
	_harm(1 - side, minf(limit, roundf(amount)))
	say((victim_name if side == 0 else "Player") + "  −%s" % String.num(last_amount[1 - side], 1) + ("   Critical" if critical else ""))


func _harm(victim: int, amount: float) -> void:
	if victim == 0 and options.invulnerable:
		amount = 0.0
	last_amount[victim] = amount
	flash[victim] = 38
	damage[1 - victim] += amount
	var infinite: bool = options.dummy_endless if victim else options.endless
	if not infinite:
		hp[victim] = maxf(0.0, hp[victim] - amount)


func calculate() -> Dictionary:
	# Round to milliseconds before counting ticks. The first is one interval in.
	var period := roundi(options.interval * 1000)
	var duration := roundi(options.duration * 1000)
	var ticks := floori(float(duration) / period)
	var amount: float = options.tick_damage * options.stacks * options.power * 0.01
	return {"kind": options.effect, "side": options.target, "power": options.power,
		"period": period * 60, "remaining": duration * 60, "next": period * 60,
		"ticks": ticks, "amount": amount, "total": ticks * amount, "dps": ticks * amount / options.duration}


func apply() -> void:
	if not options.effects or finished:
		return
	var spec := calculate()
	if spec.kind == 8 and spec.side == 1:
		say("Stamina drain needs a player")
		return
	active[spec.side * 10 + spec.kind] = spec
	say(EFFECTS[spec.kind] + ((" on group" if group_effect.is_valid() else " on dummy") if spec.side else " on player"))


func tick(regen: float) -> void:
	elapsed += 1
	feedback_ticks = maxi(0, feedback_ticks - 1)
	for i in 2:
		flash[i] = maxi(0, flash[i] - 1)
	if options.unlimited:
		stamina = maximum
	elif rest > 0:
		rest = maxf(0.0, rest - 1000.0 / 60)
	else:
		stamina = minf(maximum, stamina + regen / 60.0)
	if not options.effects: return
	for key in active.keys():
		var e: Dictionary = active[key]
		e.remaining -= 1000
		e.next -= 1000
		if e.next <= 0 and e.ticks > 0:
			e.next += e.period
			e.ticks -= 1
			if e.side == 1 and group_effect.is_valid() and e.kind in [0, 1, 2, 7]:
				group_effect.call(e.amount, e.kind == 7)
			else:
				_apply_tick(e)
		if e.remaining <= 0:
			active.erase(key)
		if finished: break


func _apply_tick(e: Dictionary) -> void:
	match e.kind:
		0, 1, 2:
			_harm(e.side, e.amount)
			damage_tick.emit(e.side, last_amount[e.side])
		7: hp[e.side] = minf(hp_cap[e.side], hp[e.side] + e.amount)
		8: spend(e.amount, 500)
