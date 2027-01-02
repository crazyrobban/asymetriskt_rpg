extends RefCounted
## Only the example session stores edited values. Both reports use the same inputs.
const Stats := preload("res://game_data/character_stats.gd")
const C := Stats.Library.Conditions
const P := Stats.Library.Checks
const Numbers := preload("res://tools/game_lab/numerical_value_editor.gd")
const SUBJECTS := {"Actor":"actor","Weapon used":"weapon","Skill":"skill","Target":"target","Source":"source"}
const RESULTS := {-1:"Cannot check yet",0:"Not met",1:"Met"}


static func collect(n: Dictionary, inputs: Dictionary, people: Array, gear: Array) -> void:
	if n.get("disabled",false): return
	if n.get("type")=="Collection":
		if n.subject not in gear: gear.append(n.subject)
		if n.subject not in people: people.append(n.subject)
	for side in ["left","right"]:
		if not n.has(side): continue
		var o: Dictionary = n[side]
		if o.subject not in SUBJECTS: continue
		if o.subject not in people: people.append(o.subject)
		inputs[P.input_key(o)] = o
	for child in n.get("nodes",[]): collect(child,inputs,people,gear)


static func context(ui, people: Array) -> Dictionary:
	var ctx: Dictionary = ui.example.context(ui.context)
	ctx.layers = {}
	ctx.default_read = "Equipped" if ui.scope_note else "Current"
	for slot in ui.book.slots(ctx.weapon).values():
		if slot.skill == ctx.skill:
			ctx.skill_fields = slot.fields
			break
	for subject in ["Actor","Target"]:
		if subject not in people: continue
		var actor: String = ctx[SUBJECTS[subject]]
		if not actor: continue
		var candidate: String = ctx.weapon if ui.scope_note and subject=="Actor" else ""
		var weapon: String = ctx.weapon if subject=="Actor" else ui.book.values(actor).weapon
		var key := [actor,weapon,candidate,subject,JSON.stringify(ctx.equipment)]
		if not ui.layer_cache.has(key):
			var source = ui.book
			if ctx.equipment.has(subject):
				source = Stats.Library.new(false)
				source.install(ui.book.snapshot())
				var items: Array = ctx.equipment[subject]
				weapon = ""
				for id in items:
					if source.record(id).kind=="Weapons": weapon=id
				for field in ["armour","accessories"]:
					source.edit_field(actor,field,items.filter(func(id): return source.record(id).kind.to_lower()==field))
			var stats := Stats.new(source)
			stats.compute(actor,weapon)
			ui.layer_cache[key] = stats.graph.character_layers(candidate)
		ctx.layers[actor] = ui.layer_cache[key]
	return ctx


static func equipment(ui, subject: String) -> void:
	var actor: String = ui.context[SUBJECTS[subject]]
	var unit: Dictionary = ui.book.values(actor)
	var items: Array = unit.get("armour",[]).duplicate()
	items.append_array(unit.get("accessories",[]))
	var weapon: String = ui.context.weapon if subject=="Actor" else unit.get("weapon","")
	if weapon: items.append(weapon)
	var chosen: Array = ui.example.equipment.get(subject,items).duplicate()
	var all_items: Array = ui.book.ids("Weapons")+ui.book.ids("Armour")+ui.book.ids("Accessories")
	ui._label("Equipment on "+(ui.book.title(actor) if actor else ui._subject_name(subject).to_lower()),ui.MINT)
	ui._choose("Add or remove",[""]+all_items,"",func(id):
		if not id: return
		if id in chosen: chosen.erase(id)
		else:
			var kind: String = ui.book.record(id).kind
			if kind=="Weapons": chosen = chosen.filter(func(k): return ui.book.record(k).kind!="Weapons")
			if kind=="Armour": chosen = chosen.filter(func(k): return ui.book.values(k).get("slot")!=ui.book.values(id).slot)
			chosen.append(id)
		ui.example.equipment[subject] = chosen,
		["Select an item…"]+all_items.map(func(k): return ("✓  " if k in chosen else "")+ui.book.title(k)))
	ui._label(", ".join(chosen.map(ui.book.title)) if chosen else "No items equipped",ui.DIM,46)
	if ui.example.equipment.has(subject):
		ui._action("Restore equipment",func():
			ui.example.equipment.erase(subject)
			ui.draw())


static func value_editor(ui, ctx: Dictionary, o: Dictionary) -> void:
	var spec := P.describe(ui.book,o)
	if not spec: return
	var original := P.read(ui.book,o,ctx.merged({"examples":{}},true))
	var token := P.input_key(o)
	var old = original.get("value")
	var value = ui.example.values.get(token,{}).get("value",old)
	var heading := C.caption(ui.book,o)
	var label: Label = ui.label(ui.right,Rect2(18,ui.y,290,36),heading,13,ui.DIM)
	label.tooltip_text = heading
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var note: Label = ui.label(ui.right,Rect2(312,ui.y,104,36),C.display(ui.book,old) if old!=null else "Missing",13,ui.DIM)
	note.tooltip_text = original.get("source","")
	var update := func(v):
		ui.example.put(token,v,old)
		ui.draw()
	if spec.type=="number":
		var spin := Numbers.number(ui.right,Rect2(420,ui.y,148,35),value if value!=null else 0,spec.unit,-1e10,1e10,update)
		spin.name = "Example_"+str(token.hash())
		spin.get_line_edit().select_all_on_focus = true
		if value==null:
			spin.get_line_edit().placeholder_text="Enter value"
			spin.get_line_edit().text=""
			spin.get_line_edit().text_submitted.connect(func(t):
				if t.is_valid_float() and t.to_float()==0: update.call(0.0))
	else:
		var items: Array = [true,false] if spec.type=="bool" else spec.choices.duplicate()
		if spec.ref: items = ui.book.ids(spec.ref).map(func(id): return ui.book.rows[id].uuid)
		var choice: OptionButton = ui.options(ui.right,Rect2(420,ui.y,148,35),items.map(func(v):
			return ("✓ " if value is Array and v in value else "")+C.display(ui.book,v)),
			items.find(value),func(i):
				if spec.type!="list": update.call(items[i])
				else:
					var picked: Array = value.duplicate() if value is Array else []
					if items[i] in picked: picked.erase(items[i])
					else: picked.append(items[i])
					update.call(picked))
		choice.focus_mode = Control.FOCUS_ALL
	ui._action("Reset",func():
		ui.example.values.erase(token)
		ui.draw(),78,576).disabled = token not in ui.example.values
	ui.y += 41


static func draw(ui) -> void:
	var book = ui.book
	var people := []
	var inputs := {}
	var gear := []
	var expanded := C.expanded(book,ui.root)
	collect(expanded,inputs,people,gear)
	if ui.opening: collect(C.expanded(book,ui.opening),inputs,people,gear)
	ui._label("Temporary example   ·   Changes here are never saved.",ui.MINT)
	var source: String = ui._source_kind(expanded)
	for subject in people:
		var key: String = SUBJECTS[subject]
		var kind: String = source if key=="source" else P.ROOTS[subject]
		if not kind: continue
		var ids: Array = [""]+book.ids(kind)
		if key=="source" and not ui.context.has(key): ui.context.source = ui.context.weapon if kind=="Weapons" else ""
		var caption: String = {"Actor":"Character","Weapon used":"Weapon","Skill":"Skill","Source":"Entry to check"}.get(subject,subject)
		ui._choose(caption,ids,ui.context.get(key,""),func(id):
			ui.context[key] = id,
			ids.map(func(k): return book.title(k) if k else "Use temporary values"))
	if ui.error: return
	if ui.scope_note: ui._label("When equipping   ·   Other equipment counts. This weapon’s own bonuses are excluded.",ui.DIM,44)
	elif ui.d.category=="Skills": ui._label("When using the skill   ·   Before paying the cost.",ui.DIM)
	elif ui.d.category=="Effects": ui._label("When the effect is applied.",ui.DIM)
	var ctx := context(ui,people)
	var before := C.evaluate(book,ui.opening,ctx) if ui.opening else {}
	var after := C.evaluate(book,ui.root,ctx)
	ui.last_preview = {"before":before,"after":after}
	if before:
		ui._label("When opened   "+RESULTS[before.state]+"      →      Draft   "+RESULTS[after.state],ui.INK)
	var amount: int = ui.example.values.size()+ui.example.equipment.size()
	ui._action(("−" if ui.example_edit else "+")+"  Adjust example values   ·   "+str(amount)+" changed",func():
		ui.example_edit = not ui.example_edit
		ui.draw(),460).name = "AdjustExample"
	ui._action("Reset all",func():
		ui.example.reset()
		ui.draw(),166,487).disabled = amount==0
	ui.y += 44
	if ui.example_edit:
		ui._label("Property                                              Original                 Example",ui.DIM)
		for o in inputs.values(): value_editor(ui,ctx,o)
		for who in gear: equipment(ui,who)
	trace(ui,after,0)
	if before and ui._action(("−" if ui.show_before else "+")+"  Opening requirements",func():
		ui.show_before = not ui.show_before
		ui.draw()) and ui.show_before: trace(ui,before,0,true)


static func trace(ui, row: Dictionary, depth: int, previous := false, optional := false) -> void:
	var prefix := "    ".repeat(mini(depth,5))
	var title: String = row.get("label","Requirement")
	var name: String = "Not needed" if optional else RESULTS[row.state]
	var colour: Color = ui.DIM if optional else {1:ui.MINT,0:ui.RED,-1:ui.GOLD}[row.state]
	var node := C.find(ui.opening if previous else ui.root,row.get("uid",""))
	if node.get("type")=="Group" and node.op in ["All","Any"] and row.get("children",[]).size()==1 and not node.get("negate",false) and not node.get("title",""):
		trace(ui,row.children[0],depth,previous,optional)
		return
	for token in ["Character","Target"]:
		var id: String = ui.context.get("actor" if token=="Character" else "target","")
		if id: title = title.replace(token+"'s ",ui.book.title(id)+"'s ")
	if node.get("type")=="Test" and node.op in ["At least","At most","Above","Below","Equal","Between","Outside"]:
		title = title.replace(" is "," must be ")
	var text: String = prefix+name+"   ·   "+title
	if node and not previous:
		var button: Button = ui._action(text,ui._select.bind(node))
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.add_theme_color_override("font_color",colour)
		button.tooltip_text = text+"   ·   Edit this requirement"
	else: ui._label(text,colour,40)
	var detail: String = row.get("reason","")
	if row.has("matches") and not detail: detail = "%d of %d met" % [row.matches,row.total]
	if row.has("left") and row.left.exists:
		var source: Dictionary = row.left
		var unit: String = source.unit
		var suffix: String = unit if unit in ["","%"] else " "+unit
		detail = C.display(ui.book,source.value)+suffix+"   ·   "+source.source
		if row.has("right") and row.right.exists:
			detail += "   /   "+C.display(ui.book,row.right.value)+suffix+" from "+row.right.source
			if row.has("calculation"): detail += "   →   "+C.display(ui.book,row.required)+suffix
		elif row.state==P.UNKNOWN: detail += "   ·   "+row.reason
		if row.state==P.NO and row.get("difference",0)>0 and not node.get("negate",false):
			detail += "   ·   "+C.display(ui.book,row.difference)+(" percentage points" if unit=="%" else suffix)+" "+("short" if source.value<row.required else "over")
	if detail: ui._label(prefix+"   "+detail,ui.DIM,45 if detail.length()>68 else 28)
	for child in row.get("children",[]):
		var unnecessary: bool = row.state==P.YES and node.get("op")=="Any" and child.state==P.NO and not node.get("negate",false)
		trace(ui,child,depth+1,previous,unnecessary)
