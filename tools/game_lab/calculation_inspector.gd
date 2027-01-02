extends RefCounted
## Pure preview state. Neither exclusions nor expansion state belong to the book.
const Book := preload("res://game_data/library.gd")
const Calc := Book.S.Calc
const VALUE_NAMES := preload("res://tools/game_lab/editor_layout.gd").VALUE_NAMES
var expanded := {}
var excluded := {}
var sample := ""


func _fold(d, key: String, caption: String, x := 24) -> bool:
	var opened: bool = expanded.get(key, false)
	var b = d.btn(x, 763 - x, ("−    " if opened else "+    ") + caption, func():
		expanded[key] = not opened
		d.details())
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	d.y += 39
	return opened


func _open(d, id: String) -> void:
	if id.begins_with("@"):
		d.jump(Book.Local.owner_of(d.book, id), "Modifiers")
	elif d.book.rows.has(id):
		var section: String = {"Modifiers":"Modifiers", "Stats":"Stat rules"}.get(d.book.rows[id].kind, "Properties")
		d.jump(id, section)


func _source(d, id: String, words: String, x := 44) -> void:
	var b = d.btn(x, 761 - x, words + ("   ›" if id else ""), _open.bind(d, id))
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.disabled = not id
	d.y += 38


func _path(d, graph, value: Dictionary, path: Array) -> void:
	for row in value.lines:
		var dep: Dictionary = row.dependency
		if not dep or row.state != "Applied": continue
		var title: String = d.book.title(dep.owner) + "   /   " + d.book.title(dep.stat)
		var calculation := "%s × %s" % [dep.value, dep.factor]
		if row.formula_trace: calculation = "%s(%s)" % [row.formula_trace.title, dep.value]
		_source(d, dep.stat, "%s    ·    %s %s = %s" % [title, VALUE_NAMES.get(dep.mode,dep.mode), calculation, row.amount], 44 + mini(7, path.size()) * 20)
		var key := [dep.owner, dep.stat]
		if key in path or dep.mode == "Base" or not graph: continue
		var next: Dictionary = graph.resolve(dep.owner, dep.stat, dep.mode == "Persistent")
		if next:
			d.info("%s   =   %s" % [next.formula, next.display], d.DIM, 31)
			_path(d, graph, next, path + [key])


static func tooltip(book, value: Dictionary) -> String:
	var data: Dictionary = book.values(value.stat)
	var words := ["%s    %s %s" % [book.title(value.stat), value.display, data.unit]]
	var suppressed := 0
	for row in value.lines:
		if row.state == "Suppressed": suppressed += 1
		if row.state != "Applied": continue
		var description := Calc.describe(row)
		if row.formula_trace: description += " (" + row.formula_trace.title + ")"
		elif row.dependency:
			var dep: Dictionary = row.dependency
			description += " (%s × %s, %s)" % [book.title(dep.stat), dep.factor, VALUE_NAMES.get(dep.mode,dep.mode)]
		if row.temporary: description += "  ·  temporary"
		words.append("• %s    %s" % [row.source, description])
	if suppressed: words.append("%d suppressed" % suppressed)
	if value.excess: words.append("Limit reached    %s unused" % absf(value.excess))
	return "\n".join(words)


func _compare(d, key: String, graph, value: Dictionary) -> void:
	var choices: Array = excluded.get_or_add(key, [])
	var tokens: Array = value.lines.map(func(line): return line.token)
	for old in choices.duplicate():
		if old not in tokens: choices.erase(old)
	var preview := Book.Graph.new(d.book, graph.actor, graph.weapon, graph.disabled + choices)
	preview.bases = graph.bases
	preview.grants = graph.grants
	var result := preview.resolve(value.owner, value.stat)
	var difference: float = result.effective - value.effective
	d.info("Current    %s       Preview    %s       Change    %s%s    ·    Preview only" % [
		value.display, result.display, "+" if difference > 0 else "", String.num(difference, 8)], d.MINT, 33)
	for line in value.lines:
		var off: bool = line.token in choices
		var b = d.btn(44, 714, ("Restore    " if off else "Exclude    ") + line.source + "   ·   " + Calc.describe(line), func():
			if off: choices.erase(line.token)
			else: choices.append(line.token)
			d.details())
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		d.tint(b, off)
		d.y += 39
	if choices:
		d.btn(44, 245, "Reset comparison", func():
			choices.clear()
			d.details())
		d.y += 40


func draw(d, value: Dictionary, graph, prefix := "") -> void:
	var stat: String = value.stat
	var key := "/".join([d.selected, d.section, prefix, value.owner, stat])
	var title: String = prefix + d.book.title(stat)
	if not _fold(d, key, "Calculation    ·    %s     %s %s" % [title, value.display, d.book.values(stat).unit]): return
	if value.has("problem"): d.info(value.problem, d.RED)
	d.info("Base    %s      /      Calculated    %s      /      Rounded    %s      /      Final    %s" % [
		value.base, value.calculated, value.rounded, value.effective], d.MINT, 35)
	if value.excess: d.info("Limit reached    ·    %s unused" % absf(value.excess), d.GOLD, 30)
	if _fold(d, key + "/formula", "Formula and limits", 40):
		var cfg := Book.Owners.policy(d.book, stat)
		d.info(value.formula + "  =  " + str(value.calculated), d.INK, 52)
		_source(d, stat, "Rounding %s    ·    Limits %s … %s    ·    Display %s decimals" % [
			cfg.rounding, cfg.floor if cfg.floor != null else "−∞", cfg.ceiling if cfg.ceiling != null else "∞", cfg.decimals])
	for state in ["Applied", "Suppressed", "Inactive"]:
		var lines: Array = value.lines.filter(func(line): return line.state == state)
		if not lines: continue
		if not _fold(d, key + "/" + state, "%s    ·    %d" % [state, lines.size()], 40): continue
		for row in lines:
			_source(d, row.origin, row.source + "   ·   " + Calc.describe(row))
			if state == "Applied":
				if row.formula_trace:
					_source(d, row.formula_trace.id, row.formula_trace.title + "   ·   Input " + str(row.formula_trace.input))
					for step in row.formula_trace.steps: d.info(step, d.DIM, 28)
				d.info("%s      %s → %s%s" % [row.stage, row.before, row.after, "   ·   Temporary" if row.temporary else ""], d.DIM, 28)
			else: d.info(row.reason, d.GOLD, 33)
	if value.lines.any(func(line): return not line.dependency.is_empty()) and _fold(d, key + "/sources", "Which other stats affect this value?", 40):
		_path(d, graph, value, [])
	if graph and value.lines and _fold(d, key + "/compare", "Compare modifiers", 40):
		_compare(d, key, graph, value)
	if _fold(d, key + "/tooltip", "Player tooltip preview", 40):
		var words := tooltip(d.book, value)
		d.info(words, d.MINT, 30 * (words.count("\n") + 1) + 10)


func sample_effect(d, stats) -> void:
	var ids: Array = [""]
	for id in d.book.ids("Effects"):
		var fx: Dictionary = d.book.values(id)
		if fx.duration > 0 and not fx.interval and fx.stat not in ["health", "stamina"]: ids.append(id)
	if ids.size() == 1: return
	if sample not in ids: sample = ""
	d.options(d.body, Rect2(18, d.y, 352, 33), ids.map(func(id): return d.book.title(id) if id else "No sample effect"), ids.find(sample), func(i):
		sample = ids[i]
		d.details())
	d.label(d.body, Rect2(382, d.y, 380, 33), "Preview one active effect on this character", 13, d.DIM)
	d.y += 40
	if sample:
		var fx: Dictionary = d.book.values(sample)
		fx.target = "Self"
		stats.pending[sample] = [fx]
