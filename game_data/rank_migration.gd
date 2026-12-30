extends RefCounted
## One-time import of the single-rank records used in Game Lab drafts 1–3.
const STOCK := ["Novice", "Trained", "Experienced", "Expert", "Master", "Grandmaster"]
const SCORES := [0, 10, 30, 60, 90, 100]


static func upgrade(book) -> String:
	var rows: Dictionary = book.rows
	for row in rows.values():
		if not row is Dictionary or not row.get("fields") is Dictionary or not row.get("kind") is String or not row.get("parent") is String or not row.get("title") is String:
			return "Invalid legacy definition"
	var ranks: Dictionary = {}
	var custom := false
	for key in book.ids("Proficiencies"):
		var rank := {"tier": 1, "extra_skills": 0, "pool": ""}
		for base in book.lineage(key): rank.merge(rows[base].fields, true)
		if not book.valid_field([1, 1, 10, 1, ""], rank.tier) or not book.valid_field([0, 0, 10, 1, ""], rank.extra_skills) or not book.valid_field(["", "@Skill pools"], rank.pool):
			return "Invalid legacy rank"
		var index := int(rank.tier) - 1
		if index >= STOCK.size() or key != "rank_" + str(index) or book.title(key) != STOCK[index] or rank.pool != "mastery" or rank.extra_skills != [0, 0, 1, 1, 2, 3][index]:
			custom = true
		ranks[key] = rank

	var weapons := []
	var learners := {}
	# Read inherited assignments before removing any keys or changing a parent's rules.
	for key in book.ids("Characters") + book.ids("Weapon types") + book.ids("Weapons"):
		var data: Dictionary = book.values(key)
		var old = data.get("proficiency", "")
		if not old: continue
		if old not in ranks: return "Missing legacy rank"
		var character: bool = rows[key].kind == "Characters"
		var weapon = data.weapon if character else key
		if not weapon is String or not rows.has(weapon): return "Missing weapon"
		if character:
			for field in ["modifiers", "effects", "tags"]:
				if not data[field] is Array or not ranks[old].get(field, []) is Array: return "Invalid rank links"
				var links: Array = data[field].duplicate()
				for link in ranks[old].get(field, []):
					if link not in links: links.append(link)
				if links != data[field]: rows[key].fields[field] = links
		if book.Rewards.resolve(book, weapon).levels: continue
		if weapon not in weapons: weapons.append(weapon)
		if character: learners[key] = old

	for key in book.ids("Characters") + book.ids("Weapon types") + book.ids("Weapons"):
		rows[key].fields.erase("proficiency")
	if not weapons.is_empty() or custom:
		var issue := _make_profile(book, ranks, weapons, learners)
		if issue: return issue
	for key in ranks: rows.erase(key)
	return ""


static func _make_profile(book, ranks: Dictionary, weapons: Array, learners: Dictionary) -> String:
	var keys := ranks.keys()
	keys.sort_custom(func(a, b): return ranks[a].tier < ranks[b].tier)
	var levels := []
	var profile := "imported_training"
	while book.rows.has(profile): profile += "_"
	var pools := []
	for key in keys:
		if ranks[key].pool not in pools: pools.append(ranks[key].pool)
	var main: String = pools[0] if pools.size() == 1 else ""
	var scores := {}
	var names := {}
	if ranks[keys.front()].extra_skills > 0:
		levels.append({"name": "Untrained", "score": 0, "count": 0, "pools": [], "always": []})
		names["untrained"] = true
	if levels.size() + keys.size() > 101: return "Too many legacy levels for a 0–100 profile"
	for key in keys:
		var rank: Dictionary = ranks[key]
		var caption: String = book.title(key).strip_edges().left(32)
		var base := caption.left(26)
		var suffix := 1
		while caption.to_lower() in names:
			suffix += 1
			caption = base + " " + str(suffix)
		names[caption.to_lower()] = true
		var point := levels.size()
		if keys.size() == STOCK.size() and point == scores.size(): point = SCORES[point]
		scores[key] = point
		var extra := [rank.pool] if rank.pool and not main else []
		levels.append({"name": caption, "score": point, "count": rank.extra_skills, "pools": extra, "always": []})
	book.rows[profile] = {"kind": "Proficiency", "title": "Imported training", "note": "", "parent": "",
		"moves": {}, "fields": {"pool": main}, "levels": levels}
	# Migrate parent types first to keep descendants linked to their inherited rules.
	for weapon in book.weapon_types() + book.ids("Weapons"):
		if weapon not in weapons: continue
		var fields: Dictionary = book.rows[weapon].fields
		if book.values(weapon).profile != profile: fields.profile = profile
		if book.values(weapon).pool != main: fields.pool = ""
	for actor in learners: book.rows[actor].fields.proficiency_score = scores[learners[actor]]
	return ""
