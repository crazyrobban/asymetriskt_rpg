extends "res://tools/combat_lab_beta/chrome.gd"
## Disposable examples. No sample state or toggles become part of a group.
const G := preload("res://game_data/stacking_groups.gd")
const M := G.Math
var editor
var examples := []
var original := {}
var actor := ""
var next := 0
var expanded := false
var advanced := false
var start_value := 100.0
var summary := ""
var problem := ""
var outcome := {}
var compare := {}
var scroll := ScrollContainer.new()
var body := Control.new()
var report := Control.new()
var header := Control.new()
var y := 0


func _ready() -> void:
	surface(Rect2(0,0,605,562))
	put(self,header,Rect2(0,0,605,101))
	put(self,scroll,Rect2(0,102,605,454))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(body)


func format_value(n: float) -> String:
	return String.num(n,2) + G.unit(editor.work, editor.data)


func start() -> void:
	advanced = false
	expanded = false
	scroll.scroll_vertical = 0
	reset_all()


func add_example(title: String, strength: float, count := 1, priority := 0, token := "") -> void:
	next += 1
	var id := token if token else "example-%03d" % next
	var row := {"name":title,"token":id,"strength":strength,"count":count,"enabled":true,
		"priority":priority,"sequence":next,"stack_method":"Add together"}
	examples.append(row)
	original[id] = row.duplicate(true)


func reset_all() -> void:
	actor = ""
	next = 0
	start_value = 100
	examples.clear()
	original.clear()
	if G.is_slow(editor.data) and not editor.source:
		add_example("Chilled",15,3)
		add_example("Frostbound",40)
		draw()
		return
	load_effects()


func load_effects() -> void:
	examples.clear()
	original.clear()
	next = 0
	for entry in editor.members:
		if entry.conflict: continue
		var fx: Dictionary = editor.work.values(entry.id)
		add_example(editor.work.title(entry.id),absf(fx.amount),1,fx.stack_priority,editor.work.rows[entry.id].uuid)

	if not examples:
		if G.is_slow(editor.data):
			add_example("Chilled",15,3)
			add_example("Frostbound",40)
		else:
			add_example("First effect",20)
			add_example("Second effect",10)
	draw()


func inputs() -> Array:
	var result := []
	for row in examples:
		var copies := []
		for i in int(row.count): copies.append({"token":str(i),"amount":row.strength,"sequence":i})
		var stacks := M.combine(editor.work,M.preset(row.stack_method,false),copies)
		var entry: Dictionary = row.duplicate(true)
		entry.amount = stacks.get("value",0)
		if stacks.error: entry.reason = stacks.error
		result.append(entry)
	return result


func _number(value: float, minimum: float, maximum: float, step: float, x: int, width: int, change: Callable) -> void:
	var field := SpinBox.new()
	field.min_value = minimum
	field.max_value = maximum
	field.step = step
	field.custom_arrow_step = 1
	field.value = value
	field.value_changed.connect(func(v):
		change.call(v)
		calculate()
		editor._update())
	put(body,field,Rect2(x,y,width,34))


func _sample(row: Dictionary) -> void:
	var toggle := CheckBox.new()
	toggle.button_pressed = row.enabled
	toggle.tooltip_text = "Include this example"
	toggle.toggled.connect(func(v):
		row.enabled = v
		calculate()
		editor._update())
	put(body,toggle,Rect2(12,y,36,33))
	var title := LineEdit.new()
	title.text = row.name
	title.max_length = 36
	title.text_changed.connect(func(v):
		row.name = v
		calculate())
	put(body,title,Rect2(50,y,165,33))
	_number(row.strength,0,100000,0.01,222,127,func(v): row.strength = v)
	_number(row.count,1,100,1,357,81,func(v): row.count = int(v))
	button(body,Rect2(445,y,81,33),"Reset",func():
		row.merge(original[row.token],true)
		draw())
	button(body,Rect2(533,y,41,33),"×",func():
		examples.erase(row)
		draw()).tooltip_text = "Remove example"
	y += 39
	if advanced:
		var methods := ["Add together","Remaining percentage","Strongest wins"]
		options(body,Rect2(50,y,199,34),methods,methods.find(row.stack_method),func(i):
			row.stack_method = methods[i]
			calculate())
		_number(row.sequence,0,10000,1,257,105,func(v): row.sequence = int(v))
		_number(row.priority,-10000,10000,1,371,109,func(v): row.priority = int(v))
		y += 41


func draw() -> void:
	if report.get_parent(): report.get_parent().remove_child(report)
	editor.d.empty(body)
	y = 3
	label(body,Rect2(18,y,266,32),"Example inputs only",17,MINT)
	button(body,Rect2(288,y,144,31),"+ Add example",func():
		add_example("Effect " + str(next+1),10)
		draw())
	button(body,Rect2(440,y,134,31),"Reset preview",reset_all).tooltip_text = "Restore the starting examples and clear the preview target. Your group rules stay unchanged."
	y += 36
	label(body,Rect2(50,y,158,30),"Effects to test",14,DIM)
	label(body,Rect2(224,y,130,30),"Per stack · " + G.unit(editor.work,editor.data),14,DIM)
	label(body,Rect2(361,y,87,30),"Stacks",14,DIM)
	y += 30
	for row in examples: _sample(row)
	button(body,Rect2(16,y,558,33),("−   " if advanced else "+   ") + "Example settings   ·   target, stack rules and order",func():
		advanced = not advanced
		draw()).alignment = HORIZONTAL_ALIGNMENT_LEFT
	y += 40
	if advanced:
		label(body,Rect2(18,y,550,30),"Below each example, set how stacks combine, arrival order and priority.",14,DIM)
		y += 33
		var ids: Array = [""] + editor.work.ids("Characters")
		label(body,Rect2(18,y,163,34),"Use modifiers from",14)
		options(body,Rect2(190,y,221,34),ids.map(editor.work.title),ids.find(actor),func(i):
			actor = ids[i]
			calculate())
		y += 39
		label(body,Rect2(18,y,165,34),"Starting value",14)
		_number(start_value,0,100000,0.01,190,170,func(v): start_value = v)
		var load_examples := button(body,Rect2(375,y,198,33),"Use matching effects",load_effects)
		load_examples.tooltip_text = "Replace these examples with copies of matching effects. This leaves the effects unchanged."
		load_examples.disabled = not editor.members
		y += 42
	button(body,Rect2(16,y,558,33),("−   " if expanded else "+   ") + "Show calculation and limits",func():
		expanded = not expanded
		draw()).alignment = HORIZONTAL_ALIGNMENT_LEFT
	y += 39
	put(body,report,Rect2(0,y,578,100))
	calculate()
	editor._update()


func _context(book) -> Dictionary:
	if not actor or not book.rows.has(actor): return {}
	var values := {}
	for stat in book.stat_ids():
		var resolved: Dictionary = book.Owners.resolve(book,actor,stat)
		if resolved.active: values[stat] = resolved.base
	return book.Targets.context(book,actor,book.values(actor).weapon,"","",values)


func calculate() -> void:
	var data: Dictionary = editor.data
	var rows := inputs()
	outcome = G.evaluate(editor.work,editor.id,data,rows,_context(editor.work))
	problem = outcome.error
	var saved: bool = editor.saved.rows.has(editor.id)
	var baseline: Dictionary = editor.saved.values(editor.id) if saved else data.merged(editor.base,true)
	var library = editor.saved if saved else editor.work
	var compare_id: String = editor.id
	var comparison := "Saved settings" if saved else "Preset defaults"
	if editor.previous_group:
		compare_id = editor.previous_group
		library = editor.d.book
		baseline = library.values(compare_id)
		comparison = "Existing group"
	compare = G.evaluate(library,compare_id,baseline,rows,_context(library))
	editor.d.empty(header)
	editor.d.empty(report)
	var title := "Combined slow" if G.is_slow(data) else "Combined change"
	label(header,Rect2(18,9,292,27),title,16,MINT)
	label(header,Rect2(332,9,252,27),comparison,15,DIM).tooltip_text = library.title(compare_id)
	var current := "—" if problem else format_value(outcome.value)
	var previous := "—" if compare.error else String.num(compare.value,2) + G.unit(library,baseline)
	label(header,Rect2(18,33,295,41),current,30,INK)
	label(header,Rect2(332,33,250,41),previous,25,DIM).tooltip_text = compare.error
	var warning := ""
	if not problem:
		var delta: float = outcome.value * (start_value/100.0 if data.basis == "Percent" else 1.0)
		var after: float = start_value + (delta if data.direction == "Increase" else -delta)
		summary = "Example " + editor.work.title(data.stat) + "   " + String.num(start_value,2) + " → " + String.num(after,2)
		if outcome.excess: warning = "Limit applied   ·   " + format_value(outcome.total) + " → " + current
	else: summary = problem
	label(header,Rect2(18,73,559,28),warning if warning else summary,15,GOLD if warning or problem else DIM).tooltip_text = summary
	var at := 0
	if not problem:
		if compare.error:
			label(report,Rect2(18,at,550,33),"Comparison unavailable · " + compare.error,14,GOLD)
			at += 35
		for line in outcome.lines:
			var note: String = line.reason
			if not note and line.has("applied"): note = format_value(line.applied) + " applied"
			if not note: note = "Used in formula"
			var row_text := str(line.name, "   ·   ", format_value(line.amount))
			var item := label(report,Rect2(18,at,281,30),row_text,15,DIM if line.reason else INK)
			item.tooltip_text = row_text
			label(report,Rect2(305,at,270,30),note,14,GOLD if line.reason else MINT).tooltip_text = note
			at += 30
			if expanded:
				var desc := "%d %s at %s   ·   %s" % [line.count,"stack" if line.count == 1 else "stacks",format_value(line.strength),line.stack_method]
				label(report,Rect2(34,at,533,27),desc,14,DIM)
				at += 29
		if expanded:
			var details := [editor.Layout.stacking_hint(data.method),"Which effects count first   ·   " + " → ".join(M.order_for(data)) + " → Entry ID"]
			if data.method == "Reduced additional values":
				for line in outcome.lines:
					if line.has("applied") and line.applied != line.amount:
						details.append("%s × %s%% = %s added before limits" % [format_value(line.amount),String.num(outcome.settings.secondary_rate,2),format_value(line.applied)])
			if outcome.count:
				var operands := []
				for line in outcome.lines:
					if line.has("applied"): operands.append(format_value(line.applied))
				if operands: details.append(" + ".join(operands) + " = " + format_value(outcome.total))
			details.append_array(outcome.steps)
			for item in outcome.trace:
				details.append("%s   ·   %s   %s → %s" % [item.source,item.reason,item.get("before",""),item.get("after","")])
			details.append("Before limits   " + format_value(outcome.total) + "    /    Final   " + current)
			details.append(summary + " before other modifiers and stat limits.")
			for message in details:
				var hint := label(report,Rect2(18,at,546,44),message,14,DIM)
				hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				hint.tooltip_text = message
				at += 47
	report.size.y = at
	body.custom_minimum_size = Vector2(581,y+at+8)
