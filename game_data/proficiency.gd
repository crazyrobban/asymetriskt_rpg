extends RefCounted
## Pure resolution and draws for the draft, editor previews and fighter generation.
const START := [
	{"name": "Untrained", "score": 0, "count": 0, "pools": [], "always": []},
	{"name": "Beginner", "score": 10, "count": 1, "pools": [], "always": []},
	{"name": "Experienced", "score": 30, "count": 2, "pools": [], "always": []},
	{"name": "Expert", "score": 60, "count": 2, "pools": [], "always": []},
	{"name": "Master", "score": 90, "count": 3, "pools": [], "always": []}
]


static func validate(book, levels: Variant) -> String:
	if not levels is Array or not levels: return "Add at least one level."
	var names := []
	var minimum := 0
	for level in levels:
		if not level is Dictionary or not level.get("name") is String: return "Invalid level."
		var caption: String = level.name.strip_edges().to_lower()
		if not caption or caption in names or caption.length() > 32: return "Give each level a different name."
		names.append(caption)
		if not book.valid_field([0, minimum, 100, 1, ""], level.get("score")):
			return "Each score must be higher than the one above."
		if names.size() == 1 and level.score != 0: return "The first level starts at zero."
		minimum = int(level.score) + 1
		if not book.valid_field([0, 0, 100, 1, ""], level.get("count")): return "Check the number of random skills."
		if not book.valid_field([[], "@Skill pools"], level.get("pools")): return "Check the linked skill pools."
		if not book.valid_field([[], "@Skills"], level.get("always")): return "Check the guaranteed skills."
	return ""


static func resolve(book, owner: String) -> Dictionary:
	var data: Dictionary = book.values(owner)
	var profile: String = owner if book.rows[owner].kind == "Proficiency" else data.get("profile", "")
	var source := profile
	# A different profile starts a new branch. A local table replaces all its levels.
	for key in book.lineage(owner):
		var row: Dictionary = book.rows[key]
		if row.fields.has("profile"): source = row.fields.profile
		if row.has("levels"): source = key
	var pool: String = data.get("pool", "")
	if not pool: pool = book.values(profile).get("pool", "")
	return {"profile": profile, "source": source, "pool": pool, "levels": book.rows.get(source, {}).get("levels", [])}


static func level_at(levels: Array, score: int) -> Dictionary:
	var active := {}
	for level in levels:
		if level.score <= score: active = level
	return active


static func weight(book, pool: String, skill: String) -> float:
	var value: float = book.values(skill).ai_weight
	for key in book.lineage(pool):
		value = book.rows[key].get("weights", {}).get(skill, value)
	return value


static func draw(book, rule: Dictionary, score: int, rng: RandomNumberGenerator, weapon := "") -> Dictionary:
	var level := level_at(rule.levels, score)
	var result := {"name": level.get("name", ""), "always": [], "random": [], "missing": 0, "available": 0}
	if not level: return result
	var excluded := {}
	if weapon:
		for entry in book.slots(weapon).values(): excluded[entry.skill] = true
	for skill in level.always:
		if skill not in excluded: result.always.append(skill)
		excluded[skill] = true
	var candidates := []
	var weights := PackedFloat32Array()
	for pool in [rule.pool] + level.pools:
		for skill in book.values(pool).get("skills", []):
			if skill in excluded: continue
			excluded[skill] = true
			var chance := weight(book, pool, skill)
			if chance <= 0: continue
			candidates.append(skill)
			weights.append(chance)
	result.available = candidates.size()
	for i in mini(candidates.size(), int(level.count)):
		var pick := rng.rand_weighted(weights)
		result.random.append(candidates.pop_at(pick))
		weights.remove_at(pick)
	result.missing = int(level.count) - result.random.size()
	return result


static func for_fighter(book, unit: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var rule := resolve(book, unit.weapon) if unit.weapon else {}
	if not rule.get("levels"):
		var rank: Dictionary = book.values(unit.proficiency)
		rule = {"pool": rank.get("pool", ""), "levels": [{"name": book.title(unit.proficiency), "score": 0,
			"count": rank.get("extra_skills", 0), "pools": [], "always": []}]}
	return draw(book, rule, int(unit.proficiency_score), rng, unit.weapon)
