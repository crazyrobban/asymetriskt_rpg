extends RefCounted
## A deterministic rehearsal. Each clip starts full and can be scrubbed in either direction.
const PlayerPool := preload("res://player/stamina.gd")
const A := preload("res://tools/combat_lab/playtest.gd").Action
const GENERAL := ["capacity", "regen", "rest_ms", "exhaustion"]
const COSTS := [
	{A.LIGHT: 10, A.HEAVY: 24, A.DRAW: 16, A.OVERHEAD: 28, A.BASH: 12, A.KICK: 10},
	{"Light attack": 8, "Heavy attack": 18, "Thrust": 12, "Pommel strike": 9},
	{"Light attack": 14, "Heavy attack": 26, "Sweeping cut": 22}
]
const SCALE := [130, 80, 120]
const FIELDS := {
	"capacity": [int(PlayerPool.MAXIMUM), 10, 500, 1, "pts"],
	"regen": [int(PlayerPool.RECOVERY), 0, 100, 1, "pts/s"],
	"rest_ms": [int(PlayerPool.REST * 1000), 0, 5000, 10, "ms"],
	"exhaustion": [20, 0, 100, 1, "%"],
	"effort": [100, 0, 250, 1, "%"],
	"cost": [0, 0, 150, 1, "pts"],
	"miss_fee": [5, 0, 100, 1, "pts"],
	"cancel_fee": [0, 0, 100, 1, "pts"]
}
const HELP := {
	"capacity": ["Maximum stamina", "How much energy the fighter starts with.", "Increase it to fit more attacks into a full bar. Each preview starts full, even after a miss."],
	"regen": ["Regeneration", "How many points return each second after the delay.", "Increase it to refill faster. Try zero to see the total cost without any recovery."],
	"rest_ms": ["Recovery delay", "How long to wait after the hit or miss before energy starts returning.", "Lower it to start recovering sooner. Try 100 ms and watch the green bar grow as the weapon returns."],
	"exhaustion": ["Exhaustion", "The share of the full bar where the fighter starts to feel tired.", "Raise it to show the tired warning sooner. It is a warning in the preview. It never blocks an animation."],
	"effort": ["Stamina cost", "The share of every move’s base cost paid with this weapon.", "At 100% a move costing 20 uses 20 points. At 150% it uses 30. Extra fees are added after this calculation."],
	"cost": ["Base cost", "The energy needed for this attack before the weapon changes it.", "Raise this to make this move more tiring. The bar shows what a successful hit takes from a full pool."],
	"miss_fee": ["Extra on miss", "Extra points spent when the last chance to hit has passed.", "Increase this to make missing more costly. A hit still costs the same."],
	"cancel_fee": ["Cancel fee", "Extra points for stopping the move early. You keep the cost of the phases already started.", "Raise it to discourage frequent switches. The estimate below assumes you stop after the first payment."]
}


static func scale_key(weapon: int) -> String:
	return "effort:%d" % weapon


static func keys(weapon: int, id: Variant) -> Array:
	var suffix := ":%d:%s" % [weapon, str(id)]
	return ["cost" + suffix, "miss_fee" + suffix, "cancel_fee" + suffix]


static func defaults() -> Dictionary:
	var data := {}
	for field in GENERAL:
		data[field] = FIELDS[field][0]
	for weapon in COSTS.size():
		data[scale_key(weapon)] = SCALE[weapon]
		for id in COSTS[weapon]:
			var fields := keys(weapon, id)
			data[fields[0]] = COSTS[weapon][id]
			data[fields[1]] = FIELDS.miss_fee[0]
			data[fields[2]] = FIELDS.cancel_fee[0]
	return data


static func cost(v: Dictionary, weapon: int, id: Variant) -> Dictionary:
	var fields := keys(weapon, id)
	var charge := roundi(v[fields[0]] * v[scale_key(weapon)] * 0.01)
	return {"base": v[fields[0]], "scale": v[scale_key(weapon)], "hit": charge,
		"miss": charge + v[fields[1]], "cancel": roundi(charge / 6.0) + v[fields[2]]}


static func sample(rig) -> Array:
	var move: int = rig.selected
	if not move in COSTS[0]:
		return []
	var v: Dictionary = rig.balance
	var amounts := cost(v, 0, move)
	var first := 0
	var second: int
	var third: int
	if move == A.KICK:
		first = rig.phases.find("Kick")
		if first < 0: return []
		second = first + 8
		third = first + 16
	elif move == A.BASH:
		third = rig.phases.find("Drive")
		second = maxi(1, third / 2)
	else:
		var names: Array = rig.phase_names()
		second = rig.phases.find(names[1])
		third = rig.phases.find(names[2])
	var contact: int = rig.contact
	var resolved: int = contact if contact >= 0 else rig.tracks.Hit.rfind(true) + 1
	resolved = maxi(resolved, third + 1)
	var samples := []
	var remaining: float = v.capacity
	var paid := 0
	var last := "Ready"
	for tick in rig.length + 1:
		var total := 0
		if tick >= first: total = roundi(amounts.hit / 6.0)
		if tick >= second: total = roundi(amounts.hit / 2.0)
		if tick >= third: total = amounts.hit
		if contact < 0 and tick >= resolved: total = amounts.miss
		if total > paid:
			var phase: String = rig.phases[mini(tick, rig.length - 1)]
			if contact < 0 and tick >= resolved: phase = "Miss"
			last = "%s  −%d" % [phase, total - paid]
			paid = total
		var recover: float = maxf(0.0, (tick - resolved) / 60.0 - v.rest_ms / 1000.0) * v.regen
		remaining = minf(v.capacity, maxf(0.0, v.capacity - paid) + recover)
		var message := "Refilling" if recover > 0 else last
		if paid > v.capacity and remaining == 0:
			message = "Short by %d" % (paid - v.capacity)
		elif remaining <= v.capacity * v.exhaustion * 0.01:
			message = "Tired  ·  " + message
		samples.append([remaining, maxi(0, amounts.hit - paid) if tick >= first else 0, message, paid])
	return samples
