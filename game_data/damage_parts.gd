extends RefCounted
## All transfers read one frozen pool per original type. Keep portions
## separate until each eligible percentage has been counted exactly once.
const Rules := preload("res://game_data/modifier_rules.gd")
const Gear := preload("res://game_data/weapon_properties.gd")


static func _matches(category: String, kind: String) -> bool:
	return category in [kind,"All damage","All physical damage" if kind in Gear.PHYSICAL else "All elemental damage"]


static func _add(pool: Dictionary, key: String, value: Vector2) -> void:
	pool[key] = pool.get(key,Vector2.ZERO)+value


static func _amount(line: Dictionary, rng: RandomNumberGenerator) -> Vector2:
	var data: Dictionary = line.data
	var mod: Dictionary = line.get("calculated",{"operation":"Add","amount":data.damage_amount,
		"amount_max":data.damage_max,"ranged":data.damage_rule=="Add damage" and data.damage_max>0})
	if rng:
		var roll := Rules.roll(mod,rng)
		return Vector2.ONE*roll*(-1 if mod.operation=="Subtract" else 1)
	return Vector2(Rules.endpoint(mod,false),Rules.endpoint(mod,true))*(-1 if mod.operation=="Subtract" else 1)


static func _record(line: Dictionary, basis: Vector2, delta: Vector2, origin: String, dest: String) -> void:
	line.parts.append({"origin":origin,"type":dest,"base":basis,"delta":delta})
	line.matched = true
	line.low += delta.x
	line.high += delta.y
	line.basis_low += basis.x
	line.basis_high += basis.y


static func resolve(report: Dictionary, primary: String, rng: RandomNumberGenerator) -> void:
	var base: Dictionary = report.base_row
	var start := {primary:Vector2(base.total,base.get("calculation",{}).get("maximum",base.total))}
	report.primary = primary
	report.starting_types = []
	report.bonus_types = []
	var rates := []
	var transfers := []
	var points := []
	for line in report.rules:
		line.parts = []
		if line.reason: continue
		line.value = _amount(line,rng)
		var data: Dictionary = line.data
		match data.damage_rule:
			"Add damage":
				_add(start,data.damage_type,line.value)
				_record(line,Vector2.ZERO,line.value,data.damage_type,data.damage_type)
				report.sources.get_or_add(data.damage_type,[]).append(line.id)
			"Points": points.append(line)
			"Increase or decrease": rates.append(line)
			_: transfers.append(line)
	for source in start:
		var initial: Vector2 = start[source]
		if initial.y<=0: continue
		var pool := initial
		for line in points:
			if not _matches(line.data.damage_source,source): continue
			pool += line.value
			_record(line,initial,line.value,source,source)
		pool = pool.max(Vector2.ZERO)
		if pool.y<=0:
			_portion(report,source,source,pool,rates)
			continue
		report.starting_types.append(source)
		var requested := Vector2.ZERO
		for line in transfers:
			if line.data.damage_rule=="Convert damage" and _matches(line.data.damage_source,source):
				requested += line.value.max(Vector2.ZERO)
		var denominator := requested.max(Vector2(100,100))
		var left := pool
		for line in transfers:
			if not _matches(line.data.damage_source,source): continue
			var share: Vector2 = line.value.max(Vector2.ZERO)/100.0
			if line.data.damage_rule=="Convert damage":
				share = line.value.max(Vector2.ZERO)/denominator
				line.shares[source] = share*100.0
				line.limited = line.limited or requested.x>100 or requested.y>100
				report.conflict = report.conflict or line.limited
				left -= pool*share
			var moved := pool*share
			_record(line,pool,moved,source,line.data.damage_type)
			report.sources.get_or_add(line.data.damage_type,[]).append(line.id)
			_portion(report,source,line.data.damage_type,moved,rates)
		_portion(report,source,source,left.max(Vector2.ZERO),rates)
	for line in report.rules:
		if line.matched: continue
		report.inactive.append(line.id)
		if line.reason or line.data.damage_rule not in ["Points","Convert damage","Gain additional damage"]: continue
		if report.bonus_types.any(func(t): return _matches(line.data.damage_source,t)):
			line.reason = "Only starting damage counts here. Converted or gained damage can receive percentage bonuses."


static func _portion(report: Dictionary, source: String, dest: String, initial: Vector2, rates: Array) -> void:
	if initial.y>0:
		for kind in [source,dest]:
			if kind not in report.bonus_types: report.bonus_types.append(kind)
	var percent := Vector2.ZERO
	var bonuses := []
	for line in rates:
		var category: String = line.data.damage_source
		if initial.y<=0 or not (_matches(category,source) or _matches(category,dest)): continue
		bonuses.append(line.id)
		var before := percent
		percent += line.value
		var floor_rate := Vector2(-100,-100)
		if percent.x < -100 or percent.y < -100: line.limited = true
		_record(line,initial,initial*(percent.max(floor_rate)-before.max(floor_rate))/100.0,source,dest)
		var origins: Array = report.sources.get_or_add(dest,[])
		if line.id not in origins: origins.append(line.id)
	var amount := initial*(Vector2.ONE+percent/100.0).max(Vector2.ZERO)
	report.portions.append({"origin":source,"type":dest,"initial":initial,"bonuses":bonuses,"result":amount})
	report.low[dest] = report.low.get(dest,0.0)+amount.x
	report.high[dest] = report.high.get(dest,0.0)+amount.y
	report.total += amount.x
	report.maximum += amount.y
