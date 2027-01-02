extends RefCounted
## Compile a weapon and character into the existing animation rig without editing
## source definitions. Values changed with legacy tuning become local overrides.
const Book := preload("res://game_data/library.gd")
const Stats := preload("res://game_data/character_stats.gd")
const S := Book.S
const Preview := preload("res://tools/combat_lab_beta/preview.gd")
const A := Preview.Action
const B := Preview.Balance
const IDS := [A.LIGHT, A.HEAVY, A.DRAW, A.OVERHEAD, A.BASH, A.KICK, A.PARRY, A.DODGE]
const LIVE := ["damage_scale", "push_scale", "stagger_scale", "pause_scale", "cost", "miss_fee", "cancel_fee"]
var book: Book
var weapon: String
var actor: String
var slots: Dictionary
var by_id := {}
var stats: Stats
var before := {}
var action_tuning := preload("res://tools/game_lab/action_tuning.gd").new()
var selected_id := A.HEAVY
var last_parries := 0
var last_dodges := 0
var base_speed := 100.0
var buff_revision := 0
var speed := 100.0
var movement := 100.0
var last_stamina := -1.0
var last_health := -1.0
var consumable := ""
var started := {}
var conditional := {}


func _init(data: Book) -> void:
	book = data
	stats = Stats.new(data)


static func action_id(entry: Dictionary) -> int:
	return IDS[S.CLIPS.find(entry.fields.clip)]


func compile(rig: Preview, item: String, who: String, slot: String, focus := "") -> void:
	weapon = item
	actor = who
	slots = book.slots(item)
	if focus and book.values(focus).get("clip") != "Unassigned":
		# Audition the exact shared definition even if this weapon has a local
		# exception or does not yet include it. Never write this virtual slot.
		var skill := focus if book.rows[focus].kind == "Skills" else ""
		if not skill:
			for id in book.ids("Skills"):
				if book.values(id).animation == focus:
					skill = id
					break
		var fields := Book.Owners.effective(book, skill)
		if not skill:
			for k in S.SKILL: fields[k] = S.SKILL[k][0]
		if focus != skill: fields.animation = focus
		fields.merge(Book.Owners.effective(book, fields.animation), true)
		slot = "@preview"
		slots[slot] = {"skill": skill, "fields": fields, "tuning": book.motion_settings(fields.animation)}
	conditional.clear()
	by_id.clear()
	for k in slots:
		var action := action_id(slots[k])
		if not by_id.has(action) or k == slot: by_id[action] = k
	rig.excluded_actions = IDS.filter(func(id): return not by_id.has(id))
	if slots.has(slot): selected_id = action_id(slots[slot]) as Preview.Action
	elif by_id: selected_id = by_id.keys().front() as Preview.Action
	else: selected_id = A.IDLE
	stats.compute(who, item)
	var values := stats.gear
	var rules := Book.Owners.effective(book, "rules")
	rig.tuning.values.stagger = int(rules.parry_stagger)
	rig.tuning.values.buffer_ms = rules.buffer_ms
	rig.tuning.values.hitstop = rules.hitstop
	rig.npc_edits = book.npcs.duplicate(true)
	var defaults := B.defaults()
	for k in B.WEAPON: rig.balance[k] = values.get(k, defaults[k])
	rig.balance.attack_speed = clampf(rig.balance.attack_speed * stats.stats.get("attack_speed", 100) / 100.0, 60, 160)
	rig.balance.capacity = clampi(stats.stats.get("max_stamina", 100), 10, 500)
	rig.balance.regen = clampi(stats.stats.get("stamina_regen", 20), 0, 100)
	for id in B.DAMAGE:
		var f: Dictionary = slots[by_id[id]].fields if by_id.has(id) else {}
		if f:
			var move: Dictionary = slots[by_id[id]]
			stats.compute(who, item, {}, f, move.skill, by_id[id])
			var result := Book.Targets.evaluate(book, stats.target_context, move.skill, "Skills", f)
			f = result.fields
			if stats.watched or result.trace.any(func(line): return line.has("condition")):
				var scale: float = clampf(f.damage_scale * (1.0 + stats.stats.get("bonus_damage", 0) / 100.0), 0, 300)
				conditional[id] = {"cost":f.cost, "damage":roundf(values.base_damage * scale / 100.0)}
		for key in LIVE:
			var field := balance_key(key, id)
			rig.balance[field] = f.get(key, defaults[field])
		if f:
			rig.balance[B.key("damage_scale", id)] = clampf(f.damage_scale * (1.0 + stats.stats.get("bonus_damage", 0) / 100.0), 0, 300)
		if Preview.PROFILES.has(id):
			var profile: int = Preview.PROFILES[id]
			rig.tuning.profiles[profile] = S.PHASES.map(func(key): return int(f[key])) if f else Preview.Tuning.DEFAULTS[profile].duplicate()
	stats.compute(who, item)
	base_speed = stats.stats.get("attack_speed", 100)
	consumable = book.values(who).consumable
	action_tuning.apply(rig, slots, by_id, selected_id)
	for clip in S.Motions.KEYS:
		var action: int = IDS[S.CLIPS.find(clip)]
		var style: int = S.Motions.DEFAULTS[clip]
		if by_id.has(action):
			var entry: Dictionary = slots[by_id[action]]
			style = S.Motions.style(entry.fields)
			if clip == "Bash" and entry.fields.animation == "bash_motion" and not entry.get("from", {}).has("animation"):
				style = int(entry.tuning.get("bash_style", style))
		rig.tuning.values[S.Motions.KEYS[clip]] = style
	before = rig.snapshot()


func balance_key(key: String, id: int) -> String:
	if key in ["cost", "miss_fee", "cancel_fee"]: return key + ":0:" + str(id)
	return B.key(key, id)


func capture(rig: Preview) -> bool:
	if before.is_empty() or not weapon in book.rows: return false
	var now := rig.snapshot()
	if now == before: return false
	var old := book.snapshot()
	for id in by_id:
		var patch := action_tuning.changes(id, before, now)
		if not patch: continue
		var key: String = by_id[id]
		var record: Dictionary
		if key == "@preview":
			record = book.rows[slots[key].fields.animation]
		else:
			record = book.rows[weapon].get_or_add("action_settings",{}).get_or_add(key,{"for_skill":book.slots(weapon)[key].skill})
		record.get_or_add("tuning", {}).merge(patch, true)
	for key in B.WEAPON:
		if now.balance[key] != before.balance[key]: book.rows[weapon].fields[key] = now.balance[key]
	for id in by_id:
		if not id in B.DAMAGE: continue
		var slot: String = by_id[id]
		var virtual := slot == "@preview"
		for key in LIVE:
			var field := balance_key(key, id)
			if now.balance[field] != before.balance[field]:
				if virtual:
					if slots[slot].skill: book.rows[slots[slot].skill].fields[key] = now.balance[field]
				else: book.patch(weapon, slot, key, "Override", now.balance[field])
		if not Preview.PROFILES.has(id): continue
		var p: int = Preview.PROFILES[id]
		for i in 6:
			if before.profiles[p][i] != now.profiles[p][i]:
				if virtual: book.rows[slots[slot].fields.animation].fields[S.PHASES[i]] = now.profiles[p][i]
				else: book.patch(weapon, slot, S.PHASES[i], "Override", now.profiles[p][i])
	for key in ["buffer_ms", "hitstop", "stagger"]:
		if now.settings[key] != before.settings[key]:
			book.rows.rules.fields["parry_stagger" if key == "stagger" else key] = now.settings[key]
	if now.npcs != before.npcs: book.npcs = now.npcs.duplicate(true)
	if old != book.data():
		book.past.append(old)
		if book.past.size() > 40: book.past.pop_front()
		book.future.clear()
	before = now
	return true


func prepare(arena) -> void:
	var unit := book.values(actor)
	var fighter: Dictionary = arena.fighters.values
	fighter.player_hp = clampi(stats.stats.get("max_health", 150), 1, 2000)
	fighter.player_stamina = clampi(stats.stats.get("max_stamina", 100), 10, 500)
	fighter.bot_seed = int(unit.seed)
	var behaviour := book.values(unit.behaviour)
	if not behaviour:
		# Combine weapon, class and race only when the individual has no explicit profile.
		var profiles: Array = []
		for source in [weapon, unit.class_id, unit.subclass, unit.race]:
			var profile: String = book.values(source).get("behaviour", "")
			if profile and not profile in profiles: profiles.append(profile)
		if profiles:
			for key in ["aggression", "parry", "reaction", "accuracy", "preferred_gap"]:
				var total := 0.0
				for id in profiles: total += book.values(id)[key]
				behaviour[key] = total / profiles.size()
	if behaviour:
		var personality := book.values(unit.personality)
		for pair in [["aggression", "bot_pressure"], ["parry", "bot_parry"], ["reaction", "bot_reaction"], ["accuracy", "bot_accuracy"]]:
			var k: String = pair[0]
			fighter[pair[1]] = roundi(lerpf(behaviour[k], personality.get(k, behaviour[k]), 0.5))
		fighter.bot_range = roundi(behaviour.preferred_gap * 100.0)
	arena.rig.lab_profile = self
	arena.rig.trial.profile_factor = factor
	arena.header.get_node("DraftTitle").text = book.title(weapon) + "   ·   " + ("U to use " + book.title(consumable) if consumable else "Project library")
	arena._reset()
	if arena.fighters.visible: arena.fighters.show_setup(arena.editing_player)


func reset(rig) -> void:
	started = {}
	stats.pending.clear()
	stats.rng.seed = int(book.values(actor).seed)
	last_parries = 0
	last_dodges = 0
	last_health = -1
	refresh_stats(rig)
	for fx in stats.trigger("While equipped", stats.stats): apply_fx(rig, fx)
	if buff_revision != stats.revision: refresh_stats(rig)


func context(rig) -> Dictionary:
	return {"health": 100.0 * rig.trial.hp[0] / rig.trial.hp_cap[0], "stamina": 100.0 * rig.trial.stamina / rig.trial.maximum}


func refresh_stats(rig) -> void:
	buff_revision = stats.revision
	last_health = rig.trial.hp[0]
	last_stamina = rig.trial.stamina
	stats.compute(actor, weapon, context(rig))
	speed = stats.stats.get("attack_speed", 100)
	movement = stats.stats.get("movement_speed", 100)


func use_item(rig) -> void:
	if not consumable or rig.trial.finished or not rig.opts.effects: return
	stats.compute(actor, weapon, context(rig), book.values(consumable))
	for fx in stats.trigger("On use", stats.stats): apply_fx(rig, fx)
	if buff_revision != stats.revision: refresh_stats(rig)


func factor(side: int, kind: int) -> float:
	var stat: String = {3: "movement_speed", 4: "attack_speed", 6: "bonus_damage"}.get(kind, "")
	if not stat: return 1.0
	var n := 100.0
	if not side and kind == 3: n = movement
	if not side and kind == 4: n = 100.0 * speed / maxf(1, base_speed)
	if side: n = stats.adjusted("Enemy", stat, n)
	elif kind == 6: n = stats.adjusted("Self", stat, n)
	return clampf(n * 0.01, 0, 4)


# Only attacks with conditional grants need live sampling. Keep the rig's
# tuning offsets and never write per-swing changes back into its balance data.
func _sample(rig, id: int, impact: bool) -> Dictionary:
	if rig.sword or not conditional.has(id): return {}
	var event := {"inputs":context(rig)}
	if impact and started and started.slot == by_id[id]: event.start = started
	return Stats.new(book).attack(actor,weapon,by_id[id],event)


func live_cost(rig, id: int, cost: float) -> float:
	var sample := _sample(rig,id,false)
	if not sample: return cost
	return maxf(0.0,cost + sample.cost - conditional[id].cost)


func live_damage(rig, id: int, damage: float) -> float:
	var sample := _sample(rig,id,true)
	if not sample: return damage
	return maxf(0.0,damage + roundf(sample.damage) - conditional[id].damage)


func eligible(rig, id: int) -> bool:
	if not by_id.has(id): return true
	var move: Dictionary = slots[by_id[id]]
	if not move.fields.requires: return true
	var ctx := stats.begin_attack(actor,weapon,by_id[id],context(rig))
	if not ctx: return false
	return Book.Conditions.check_id(book,move.fields.requires,ctx).state == 1


func event(rig, event_name: String, id: int) -> void:
	if rig.sword or not by_id.has(id): return
	if event_name == "On attack":
		started = stats.begin_attack(actor,weapon,by_id[id],context(rig)) if conditional.has(id) else {}
	if not rig.opts.effects: return
	var extra: Dictionary = slots[by_id[id]].fields
	var inputs := context(rig)
	stats.compute(actor, weapon, inputs, extra, slots[by_id[id]].skill, by_id[id])
	for fx in stats.trigger(event_name, stats.stats): apply_fx(rig, fx)
	if buff_revision != stats.revision: refresh_stats(rig)


func tick(rig) -> void:
	var t = rig.trial
	if last_health != t.hp[0] or ("stamina" in stats.watched and last_stamina != t.stamina): refresh_stats(rig)
	if not t.options.effects: return
	if t.parries > last_parries: event(rig, "On parry", A.PARRY)
	if t.dodges > last_dodges: event(rig, "On dodge", A.DODGE)
	last_parries = t.parries
	last_dodges = t.dodges
	for fx in stats.advance(1.0 / 60): apply_fx(rig, fx)
	if stats.revision != buff_revision: refresh_stats(rig)


func apply_fx(rig, fx: Dictionary) -> void:
	var t = rig.trial
	var side := int(fx.target == "Enemy")
	if fx.stat == "stamina" and side == 0:
		t.stamina = clampf(Book.change(t.stamina, fx.operation, fx.amount), 0, t.maximum)
	elif fx.stat == "health":
		if side == 1 and (rig.encounter or (rig.study and rig.study.resident)): return
		var hp: float = t.hp[side]
		var next := clampf(Book.change(hp, fx.operation, fx.amount), 0, t.hp_cap[side])
		if next < hp:
			t._harm(side, hp - next)
			t.damage_tick.emit(side, t.last_amount[side])
		elif hp > 0: t.hp[side] = next
	elif fx.stat in ["movement_speed", "attack_speed", "bonus_damage"] and fx.duration > 0:
		t.say(book.title(fx.id))
		return
	elif fx.stat == "poise" and side == 1 and not rig.encounter and not rig.study:
		var frames := roundi(fx.duration * 60)
		if rig.duelling: rig.duel._stagger = maxi(rig.duel._stagger, frames)
		else: rig._stagger = maxi(rig._stagger, frames)
	else: return
	t.say(book.title(fx.id))
