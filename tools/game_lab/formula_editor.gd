extends "res://tools/combat_lab_beta/chrome.gd"
## Staged editor for a shared draft or a copy inside an open modifier.
const Book := preload("res://game_data/library.gd")
const F := Book.Formulas
const Math := F.Math
const Plot := preload("res://tools/game_lab/formula_plot.gd")
const WARN := Color("ffac8f")
var desk
var host
var book: Book
var source := ""
var title := ""
var data := {}
var original := {}
var initial_title := ""
var folded := {}
var visual := true
var compare := []
var chart_start := 0.0
var chart_end := 100.0
var input: LineEdit
var message: Label
var left := Control.new()
var right := Control.new()
var form := ScrollContainer.new()
var preview := ScrollContainer.new()
var y := 0
var r := 0
var apply: Button
var promote: Button
var threshold := 10.0
var last_calibration := ""
var undo := []
var hint: Label


func _ready() -> void:
	hide()
	surface(Rect2(0,0,1280,720),Color("09141e"))
	surface(Rect2(0,0,1280,64))
	label(self,Rect2(24,0,193,64),"Formula editor",22)
	hint = label(self,Rect2(222,0,1032,64),"",15,MINT)
	surface(Rect2(16,78,636,557))
	surface(Rect2(666,78,598,557))
	put(self,form,Rect2(16,78,636,557))
	put(self,preview,Rect2(666,78,598,557))
	for sc in [form,preview]: sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	form.add_child(left)
	preview.add_child(right)
	surface(Rect2(0,650,1280,70))
	message = label(self,Rect2(22,650,692,70),"",14,GOLD)
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button(self,Rect2(728,666,117,38),"Cancel",close)
	promote = button(self,Rect2(855,666,179,38),"Make reusable",commit.bind(true))
	apply = button(self,Rect2(1045,666,211,38),"Apply to draft",commit.bind(false))
	tint(apply,true)


func close() -> void:
	hide()
	host = null
	book = null
	desk = null


func start(d, id := "", index := -1, modifier = null) -> void:
	desk = d
	host = modifier
	book = host.work if host else d.book
	source = id
	title = book.title(id) if id else F.TEMPLATES[maxi(0,index)][0]
	data = book.values(id).duplicate(true) if id else F.preset(maxi(0,index))
	if host and source and host.mod.formula == source and host.mod.arguments:
		var defaults := Math.parameters(data.parameters)
		var args := Math.parameters(host.mod.arguments)
		if not args.error and not defaults.error:
			data.parameters = Math.settings(defaults.values.merged(args.values,true))
	initial_title = title
	original = data.duplicate(true)
	folded.clear()
	compare.clear()
	undo.clear()
	visual = true
	last_calibration = ""
	threshold = 10.0
	_chart_range()
	form.scroll_vertical = 0
	preview.scroll_vertical = 0
	promote.visible = host != null
	apply.text = "Use local copy" if host else "Apply to draft"
	move_to_front()
	show()
	draw()


func commit(reusable := false) -> void:
	get_viewport().gui_release_focus()
	title = title.strip_edges()
	if not title or title.length() > 55:
		message.text = "Enter a name of up to 55 characters."
		return
	var retained := []
	if host:
		var parameters := Math.parameters(data.parameters)
		var copying: bool = source != "" and host.mod.formula == source
		var removed := PackedStringArray()
		for binding in host.mod.argument_sources:
			if copying and not parameters.error and binding.key in parameters.values:
				retained.append(binding)
			else:
				removed.append(binding.key.capitalize())
		if not copying and host.mod.arguments: removed.append("local parameter values")
		if not removed.is_empty():
			host._ask("Replace formula inputs?", "This change will remove " + ", ".join(removed) +
				". Cancel to keep your current inputs.", _apply_formula.bind(reusable, retained))
			return
	_apply_formula(reusable, retained)


func _apply_formula(reusable: bool, retained: Array) -> void:
	if host:
		var id: String
		if reusable:
			id = book.create("Formulas",title)
			if not id: return
			book.rows[id].fields = data.duplicate(true)
		else:
			id = Book.Local._new(book,book.rows[host.host_id],"Formulas",data,title,"")
		host.mod.arguments = ""
		host.mod.argument_sources = retained
		host.mod.formula = id
		host.value_kind = "Formula"
		host.draw()
		close()
		return
	var key := source
	if key:
		book.checkpoint()
		book.rows[key].title = title
	else: key = book.create("Formulas",title)
	if not key: return
	for field in data: book.edit_field(key,field,data[field])
	desk.jump(key)
	desk.refresh_status("Formula added to the draft. Review and save separately.")
	close()


func _text(parent: Control, rect: Rect2, s: String, changed: Callable, limit := 240) -> LineEdit:
	var field := LineEdit.new()
	field.max_length = limit
	field.text = s
	field.add_theme_font_size_override("font_size",14)
	field.text_changed.connect(changed)
	put(parent,field,rect)
	return field


func _note(words: String, color := DIM, h := 32) -> void:
	var item := label(left,Rect2(20,y,580,h),words,14,color)
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item.tooltip_text = words
	y += maxi(h,ceili(item.get_minimum_size().y)) + 4


func _line(key: String, caption: String) -> void:
	label(left,Rect2(20,y,140,33),caption,14,DIM)
	var field := _text(left,Rect2(162,y,437,33),data[key],func(v):
		data[key] = v
		last_calibration = ""
		update_preview())
	if key == "expression": input = field
	y += 39


func _spin(parent: Control, rect: Rect2, n: float, action: Callable) -> SpinBox:
	var field := SpinBox.new()
	field.min_value = -1000000
	field.max_value = 1000000
	field.allow_greater = n > 1000000
	field.allow_lesser = n < -1000000
	field.step = 0.000001
	field.custom_arrow_step = 1
	field.value = n
	field.value_changed.connect(action)
	put(parent,field,rect)
	return field


func _fold(key: String, caption: String) -> bool:
	var opened: bool = folded.get(key,false)
	var btn := button(left,Rect2(18,y,582,33),("−    " if opened else "+    ") + caption,func():
		folded[key] = not opened
		draw())
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	y += 39
	return opened


func _chart_range() -> void:
	chart_start = minf(0,data.sample)
	chart_end = maxf(1,absf(data.sample) * 5)
	var program := F.compile_formula(book,data)
	if not program.error and program.bounds.has("x"):
		chart_start = maxf(chart_start,program.bounds.x[0])
		chart_end = minf(chart_end,program.bounds.x[1])


func _templates() -> void:
	var entries := ["Start from a template…"]
	for p in F.TEMPLATES: entries.append(p[1] + "   /   " + p[0])
	options(left,Rect2(18,y,400,34),entries,0,func(i):
		if not i: return
		data = F.preset(i-1)
		if not source: title = F.TEMPLATES[i-1][0]
		_chart_range()
		last_calibration = ""
		undo.clear()
		draw())
	button(left,Rect2(428,y,172,34),"Restore original",func():
		data = original.duplicate(true)
		title = initial_title
		_chart_range()
		undo.clear()
		last_calibration = ""
		draw())
	y += 42


static func _clear(container: Control) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()


func draw() -> void:
	_clear(left)
	input = null
	y = 14
	hint.text = "Local formula    /    Apply the modifier to keep this change in the draft." if host else "Shared formula    /    Experiment here before applying changes to the draft."
	_templates()
	label(left,Rect2(20,y,125,34),"Name",14,DIM)
	_text(left,Rect2(162,y,437,34),title,func(v): title = v,55)
	y += 42
	_note("Use this when   ·   " + data.purpose, INK,40)
	_note("Useful for   ·   " + data.uses, MINT,35)
	_note("Example   ·   " + data.example,DIM,41)
	label(left,Rect2(20,y,138,33),data.input_label + "  (x)",14,DIM)
	_spin(left,Rect2(162,y,175,33),data.sample,func(v): data.sample = v; last_calibration = ""; update_preview())
	label(left,Rect2(351,y,243,33),"Example input" if data.input_unit == "Any" else "Example input   ·   " + data.input_unit,13,DIM)
	y += 41
	var args := Math.parameters(data.parameters)
	if not args.error:
		for key in args.values:
			label(left,Rect2(20,y,136,33),"Half benefit at" if key == "rating" and data.expression == F.CURVE else key.capitalize(),14,DIM)
			_spin(left,Rect2(162,y,175,33),args.values[key],func(v):
				args.values[key] = v
				data.parameters = Math.settings(args.values)
				last_calibration = ""
				update_preview())
			var stock := Math.parameters(original.parameters)
			if not stock.error and stock.values.has(key):
				button(left,Rect2(351,y,152,33),"Reset   " + str(stock.values[key]),func():
					args.values[key] = stock.values[key]
					data.parameters = Math.settings(args.values)
					last_calibration = ""
					draw())
			y += 39
		if data.expression == F.CURVE and args.values.has("maximum") and args.values.has("rating"):
			_calibrate(args.values)
	if _fold("editor","Customize formula"):
		_builder(args)
	if _fold("description","Purpose, units and search"):
		for key in ["purpose","uses","example","category","keywords","input_label"]: _line(key,key.capitalize())
		for key in ["input_unit","output_unit"]:
			label(left,Rect2(20,y,134,33),key.capitalize(),14,DIM)
			options(left,Rect2(162,y,200,33),F.UNITS,F.UNITS.find(data[key]),func(i):
				data[key] = F.UNITS[i]
				draw())
			y += 39
	if source and not host:
		var direct := book.references(source)
		var indirect := F.indirect(book,source)
		if _fold("references","Used directly by %d entries   ·   %d more through links" % [direct.size(),indirect.size()]):
			for id in direct: _note(book.title(id), MINT)
			for entry in indirect: _note(book.title(entry.id) + "   via   " + book.title(entry.via))
	left.custom_minimum_size = Vector2(607,y + 18)
	update_preview()


func _calibrate(values: Dictionary) -> void:
	if not _fold("calibration","Set protection for this example"):
		return
	_note("At the example input above, how much protection should the player gain?", INK,37)
	_spin(left,Rect2(20,y,178,34),threshold,func(v): threshold = v)
	button(left,Rect2(211,y,245,34),"Calculate the rating",func():
		var result := F.rating(values.maximum,data.sample,threshold)
		if result.error:
			message.text = result.error
			return
		values.rating = result.value
		data.parameters = Math.settings(values)
		last_calibration = "Maximum ÷ desired protection = %s ÷ %s = %s. Rating = %s × that result − %s = %s." % [values.maximum,threshold,values.maximum/threshold,data.sample,data.sample,result.value]
		folded.explain = true
		draw()).name = "CalculateRating"
	y += 42


func _builder(args: Dictionary) -> void:
	for i in 2:
		var b := button(left,Rect2(18 + i * 187,y,180,33),["Visual editor","Expression editor"][i],func():
			visual = i == 0
			draw())
		tint(b, visual == (i == 0))
	button(left,Rect2(404,y,194,33),"Undo visual change",func():
		data.expression = undo.pop_back()
		draw()).disabled = undo.is_empty()
	y += 41
	if visual and not args.error:
		var parsed := Math.new().parse(data.expression,args.values,data.calls)
		if parsed.error: _note(parsed.error + " Switch to Expression editor.",WARN,47)
		else:
			_note(data.expression,MINT,38)
			_note("Choose an input or calculation. Use + to add another part.",DIM)
			_node(parsed.tree,parsed.tree,["x"] + args.values.keys(),0)
	else:
		_line("expression","Expression")
		var tokens := ["x"] + Math.PRECEDENCE.keys() + ["(",")",","]
		if not args.error: tokens.append_array(args.values.keys())
		for op in Math.FUNCTIONS: tokens.append(op + "(")
		for index in data.calls.size(): tokens.append("f%d(" % (index+1))
		var menu := options(left,Rect2(162,y,437,33),["Insert input or operation…"] + tokens,0,func(i):
			if i:
				input.grab_focus()
				input.insert_text_at_caret(tokens[i-1])
				data.expression = input.text
				update_preview())
		menu.tooltip_text = "Functions take numbers. Use if(test, value, fallback) for conditions."
		y += 41
	if _fold("params","Parameter names and limits"):
		_note("Use x for the main input. Give each other input a numeric default. Example: rate=2, bonus=5",DIM,43)
		_line("parameters","Defaults")
		_line("bounds","Ranges")
		_note("Optional ranges use name:min:max, separated by commas.",DIM)
		button(left,Rect2(162,y,210,33),"Refresh parameter fields",draw)
		y += 40
	if _fold("calls","Linked formulas   ·   " + str(data.calls.size())):
		_note("Pass a number into another formula, for example f1(x). It uses its own defaults.", DIM,42)
		for i in data.calls.size():
			_note("f%d(x)    ·    %s" % [i+1,book.title(data.calls[i])],MINT)
		var choices := book.ids("Formulas").filter(func(id):return id != source and id not in data.calls)
		options(left,Rect2(18,y,368,33),["Link shared formula…"] + choices.map(book.title),0,func(i):
			if i:
				data.calls.append(choices[i-1])
				draw())
		button(left,Rect2(399,y,200,33),"Unlink last",func():
			data.calls.pop_back()
			draw()).disabled = data.calls.is_empty()
		y += 40


func _replace(tree: Dictionary, node: Dictionary, next: Dictionary) -> void:
	var saved := node.duplicate(true)
	node.clear()
	node.merge(next)
	var expression := Math.expression(tree)
	if expression.length() > 240:
		node.clear()
		node.merge(saved)
		message.text = "This change would exceed 240 characters."
		return
	undo.append(data.expression)
	data.expression = expression
	draw()


func _node(tree: Dictionary, node: Dictionary, names: Array, depth: int) -> void:
	var op: String = node.op
	var children: Array = node.args
	var indent := mini(8,depth) * 17
	var choices := names + ["Number"] + Math.PRECEDENCE.keys() + Math.FUNCTIONS.keys() + ["neg", "pos"]
	for i in data.calls.size(): choices.append("f%d" % (i+1))
	var numeric := op.is_valid_float()
	label(left,Rect2(20+indent,y,26,32),"↳" if depth else "=",15,MINT)
	options(left,Rect2(49+indent,y,229-indent,32),choices,choices.find("Number" if numeric else op),func(i):
		var choice: String = choices[i]
		var count: int = Math.FUNCTIONS.get(choice, 2 if choice in Math.PRECEDENCE else (0 if choice in names or choice == "Number" else 1))
		var items: Array = children.slice(0, count)
		while items.size() < count:
			items.append({"op":"x" if items.is_empty() else "1","args":[]})
		_replace(tree,node,{"op":"1" if choice == "Number" else choice,"args":items}))
	if numeric:
		var number := _text(left,Rect2(285,y,121,32),op,func(_v): pass)
		number.text_submitted.connect(func(v):
			if v.is_valid_float(): _replace(tree,node,{"op":v,"args":[]}))
		number.tooltip_text = "Press Enter to apply the number."
	elif children:
		button(left,Rect2(285,y,121,32),"Keep first",func(): _replace(tree,node,children[0].duplicate(true)))
	button(left,Rect2(414,y,183,32),"+ Add operation",func():
		_replace(tree,node,{"op":"+","args":[node.duplicate(true),{"op":"1","args":[]}]}))
	y += 38
	for child in children: _node(tree,child,names,depth+1)


func _info(words: String, color := DIM, h := 31, px := 14) -> void:
	var note := label(right,Rect2(19,r,544,h),words,px,color)
	note.tooltip_text = words
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r += maxi(h,ceili(note.get_minimum_size().y)) + 4


func _section(key: String, caption: String) -> bool:
	var opened: bool = folded.get(key,false)
	var btn := button(right, Rect2(18,r,546,34),("−    " if opened else "+    ") + caption,func():
		folded[key] = not opened
		update_preview())
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	r += 41
	return opened


func update_preview() -> void:
	_clear(right)
	r = 12
	var program := F.compile_formula(book,data,[source] if source else [])
	var out := Math.evaluate(program,data.sample,{},true)
	message.text = "Example values only. Applying changes the draft. Publishing is separate."
	if out.error:
		message.text = "Incomplete draft    /    " + out.error
		_info("Cannot calculate this example",WARN,40,19)
		_info(out.error,WARN,68)
	else:
		_info("Result     %s %s" % [String.num(out.value,6), "" if data.output_unit == "Any" else data.output_unit],MINT,38,22)
		var more := Math.evaluate(program,data.sample+1)
		var change := "Outside the valid range" if more.error else String.num(more.value-out.value,6)
		_info("%s = %s     ·     Change if x increases by 1    %s" % [data.input_label,data.sample,change],INK)
		var previous := Math.evaluate(F.compile_formula(book,original), data.sample)
		if not previous.error and not is_equal_approx(previous.value,out.value):
			_info("Original at this input    %s     →     Proposed    %s" % [String.num(previous.value,5),String.num(out.value,5)],GOLD)
		if _section("explain","Explain calculation"):
			_info("Starting values   ·   Invented for this example",GOLD)
			_info("x = %s      %s" % [data.sample,data.parameters],INK,43)
			if data.expression == F.CURVE:
				_info("The rating is how much armour gives half the maximum protection. Raise it to require more armour for the same protection.",DIM,50)
			if last_calibration: _info(last_calibration,GOLD,60)
			_info(data.expression,MINT,45)
			for step in out.steps: _info(step,INK,30)
			if data.expression == F.CURVE:
				_info("A 100 damage hit would deal %s damage." % String.num(100 - out.value, 3),GOLD)
		if _section("graph","Graph and comparison"):
			_graph(program)
	right.custom_minimum_size = Vector2(570,r + 15)


func _graph(program: Dictionary) -> void:
	var curves := [{"name":title,"program":program}]
	for entry in compare: curves.append({"name":entry.title,"program":F.compile_formula(book,entry.data)})
	for i in curves.size():
		if curves[i].program.error: curves[i].name = "Invalid   ·   " + curves[i].name
		var note := label(right,Rect2(20 + (i%2)*272,r + (i/2)*29,232,28),curves[i].name,13,Plot.COLORS[i])
		note.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		note.tooltip_text = curves[i].program.error if curves[i].program.error else curves[i].name
		if i: button(right,Rect2(254 + (i%2)*272,r + (i/2)*29,28,26),"×",func():
			compare.remove_at(i-1)
			update_preview())
	r += 33 if curves.size() <= 2 else 62
	if chart_start < chart_end:
		var plot := Plot.new()
		put(right,plot,Rect2(18,r,546,241))
		plot.configure(curves,chart_start,chart_end,data.sample)
		plot.picked.connect(func(x):
			data.sample = x
			last_calibration = ""
			draw())
		r += 246
	else: _info("Choose a start below the end of the range.",WARN)
	var candidates := [{"title":"Original","data":original}]
	for i in F.TEMPLATES.size(): candidates.append({"title":F.TEMPLATES[i][0],"data":F.preset(i)})
	for id in book.ids("Formulas"): candidates.append({"title":book.title(id),"data":book.values(id)})
	var pin := button(right,Rect2(387,r,176,32),"Keep this curve",func():
		var caption: String = data.parameters if data.parameters else title
		if data.expression == F.CURVE and program.defaults.has("rating"):
			caption = "Half benefit at " + str(program.defaults.rating)
		compare.append({"title":caption,"data":data.duplicate(true)})
		update_preview())
	pin.disabled = curves.size() >= 4
	var menu := options(right,Rect2(18,r,358,32),["Compare another formula…"] + candidates.map(func(c):return c.title),0,func(i):
		if i:
			compare.append(candidates[i-1])
			update_preview())
	menu.disabled = curves.size() >= 4
	r += 40
	_info("Horizontal axis    x     ·     Vertical axis    result     ·     Click a point to try it.",DIM,26,13)
	label(right,Rect2(18,r,64,33),"From",14,DIM)
	_spin(right,Rect2(83,r,188,33),chart_start,func(v): chart_start = v; update_preview())
	label(right,Rect2(298,r,60,33),"To",14,DIM)
	_spin(right,Rect2(358,r,200,33),chart_end,func(v): chart_end = v; update_preview())
	r += 43


func catalogue(d) -> void:
	if d.selected:
		var item: Dictionary = d.book.values(d.selected)
		d.info(item.purpose, MINT)
		d.info(item.example)
		d.btn(17, 352, "Edit and compare", start.bind(d,d.selected))
		d.y += 46
	d.info("Templates   ·   Open a copy to experiment. Search by use or name.", GOLD)
	var matches := 0
	for i in F.TEMPLATES.size():
		var entry: Array = F.TEMPLATES[i]
		if d.query and not " ".join(entry.slice(0,6)).containsn(d.query): continue
		var b: Button = d.btn(17, 263, entry[0], start.bind(d,"",i))
		b.tooltip_text = entry[4]
		var desc := label(d.body,Rect2(295,d.y,468,40),entry[2],14,INK)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.tooltip_text = entry[3]
		d.y += 47
		matches += 1
	if not matches: d.info("No matching templates. Clear the search to see them all.")
