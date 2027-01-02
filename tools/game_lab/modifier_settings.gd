extends RefCounted
## Show only choices that can affect the current operation. Exceptions are
## deliberate until a designer resets them or confirms a conflicting change.
const Calc := preload("res://game_data/stat_calculation.gd")
const ORDER := ["Automatic","Before percentage bonuses","After percentage bonuses and multipliers"]


static func exceptions(mod: Dictionary) -> Array:
	var result := []
	for key in ["stage","assignment","polarity"]:
		if mod[key]!="Automatic": result.append(key)
	if mod.force_base: result.append("force_base")
	return result


static func reset(mod: Dictionary, key: String) -> void:
	if key=="assignment": mod.stack_group = ""
	if key=="force_base": mod.force_base = false
	else: mod[key] = "Automatic"


static func incompatible(book, mod: Dictionary) -> Array:
	var keys := []
	if mod.stage!="Automatic" and (mod.damage_mode!="None" or mod.operation not in ["Add","Subtract"]): keys.append("stage")
	if mod.operation!="Set base":
		if mod.polarity!="Automatic": keys.append("polarity")
		if mod.force_base: keys.append("force_base")
	if mod.assignment=="Manual":
		var group: Dictionary = book.values(mod.stack_group)
		if mod.damage_mode!="None" or not group or not book.Groups.compatible(group,mod): keys.append("assignment")
	return keys


static func _reset(ui, key: String) -> void:
	ui._button(474,70,"Reset",func():
		reset(ui.mod,key)
		ui.draw()).name = "Reset_"+key


static func _option(ui, key: String, title: String, names: Array, values: Array, active: String, task: Callable) -> void:
	var changed := active!="Automatic"
	ui._label(title,ui.GOLD if changed else ui.DIM)
	ui._choice(163,305 if changed else 381,names,values.find(active),task).name = "Setting_"+key
	if changed: _reset(ui,key)
	ui.y += 39


static func draw(ui) -> void:
	var mod: Dictionary = ui.mod
	var book = ui.work
	var modified := exceptions(mod)
	var points: bool = mod.damage_mode=="None" and mod.operation in ["Add","Subtract"]
	var groups := []
	if mod.damage_mode=="None":
		groups = book.ids(book.Groups.KIND).filter(func(k): return book.Groups.compatible(book.values(k),mod))
	var invalid := incompatible(book,mod)
	var found: Dictionary = book.Groups.find_group(book,"",mod) if groups or mod.stack_group else {}
	if not points and not groups and mod.operation!="Set base" and not modified: return
	if invalid or found.get("error",""): ui.folded.calculation = true
	var suffix := "    •    %d custom" % modified.size() if modified else "    ·    Automatic"
	if not ui._fold("calculation","Calculation settings"+suffix): return
	for key in invalid:
		ui._label("Check saved "+key.replace("_"," ")+" · incompatible setting",ui.GOLD,18,445)
		_reset(ui,key)
		ui.y += 39
	if points and "stage" not in invalid:
		ui.help_line("When should points be "+("added to " if mod.operation=="Add" else "subtracted from ")+book.title(mod.stat)+"?")
		_option(ui,"stage","Order",ORDER,Calc.STAGES,mod.stage,func(i):
			ui.try_settings({"stage":Calc.STAGES[i]}))
		if mod.stage=="Final": ui.help_line("Applied after multipliers. Minimum and maximum limits still apply.")
		else: ui.help_line("Points are applied first. Percentages and multipliers affect them too.")
		if ui._fold("order_example","Compare both orders"):
			for stage in ["Flat","Final"]:
				var shown: Dictionary = ui.stage_result(stage)
				var result: String = ui._range(shown.low,shown.high) if shown.has("low") else "Needs context"
				var caption: String = ORDER[Calc.STAGES.find(stage)]
				var pick: Button = ui._button(18,526,caption+"    ·    "+result,ui.try_settings.bind({"stage":stage}))
				pick.name = "UseOrder_"+stage
				pick.focus_mode = Control.FOCUS_ALL
				ui.tint(pick, mod.stage==stage or (mod.stage=="Automatic" and stage=="Flat"))
				ui.y += 39
	if mod.operation=="Set base":
		_option(ui,"polarity","Classification",Calc.TYPES,Calc.TYPES,mod.polarity,func(i):
			mod.polarity = Calc.TYPES[i]
			ui.draw())
		var row: Dictionary = ui.comparison.get("current",{})
		if row.has("negative"):
			var direction: String = "lower" if not book.Owners.policy(book,mod.stat).higher else "higher"
			var kind := "Negative" if row.negative else "Positive"
			var why: String = "For "+book.title(mod.stat)+", "+direction+" is better." if mod.polarity=="Automatic" else "Set manually."
			ui.help_line(kind+"    ·    "+why,ui.MINT)
		ui._button(18,446,"Priority within this classification    ·    "+("On" if mod.force_base else "Off"),func():
			mod.force_base = not mod.force_base
			ui.draw())
		if mod.force_base: _reset(ui,"force_base")
		ui.y += 39
		ui.help_line("Priority wins within the same classification. Negative changes still take precedence.")
		var competing: Array = ui.comparison.get("after",{}).get("calc",{}).get("lines",[]).filter(func(line): return line.stage=="Set base")
		if competing and ui._fold("competing","Competing base changes    ·    "+str(competing.size())):
			for line in competing:
				ui.help_line(line.source+"    "+str(line.amount)+"    "+(line.reason if line.reason else line.state),ui.MINT if line.state=="Applied" else ui.DIM)
	if (groups or mod.assignment!="Automatic") and "assignment" not in invalid:
		var ids := ["Automatic","Excluded"]+groups
		var names := ["Automatic","Exclude from stacking groups"]+groups.map(book.title)
		var active: String = mod.stack_group if mod.assignment=="Manual" else mod.assignment
		_option(ui,"assignment","Stacking rules",names,ids,active,func(i):
			mod.assignment = ids[i] if i<2 else "Manual"
			mod.stack_group = "" if i<2 else ids[i]
			ui.draw())
		if found.get("id",""):
			var group: Dictionary = book.values(found.id)
			var rule: String = group.method
			if group.capped: rule += " up to "+str(group.strength_cap)+book.Groups.unit(book,group)
			ui._button(18,526,"Inspect "+book.title(found.id)+"    ›",ui.inspect.bind(found.id,found.reason))
			ui.y += 39
			ui.help_line(rule+"    ·    "+found.reason)
			var lines: Array = ui.comparison.get("after",{}).get("calc",{}).get("lines",[]).filter(func(line): return line.group==book.title(found.id))
			if lines and ui._fold("stacked","Matching modifiers    ·    "+str(lines.size())):
				for line in lines: ui.help_line(line.source+"    ·    "+line.usage)
		elif found.get("error",""): ui.help_line(found.error,ui.GOLD)
		else: ui.help_line("No group matches. Ordinary limits still apply." if mod.assignment=="Automatic" else "Excluded from stacking groups. Ordinary limits still apply.")
	if modified.size()>1:
		ui._button(392,152,"Reset all",func():
			for key in modified: reset(mod,key)
			ui.draw())
		ui.y += 39
