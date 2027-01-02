extends RefCounted
const Conditions := preload("res://tools/game_lab/condition_editor.gd")
const Builder := preload("res://tools/game_lab/weapon_builder.gd")
## A single optional side panel. Read from the owner, never own its draft.
const Book := preload("res://game_data/library.gd")
var ui
var desk
var box := PanelContainer.new()
var body := VBoxContainer.new()
var scroll := ScrollContainer.new()
var current := ""
var pin := ""
var pin_id := ""
var tab := 0
var expanded := false
var sizes := {}
var offsets := {}
var problems := []
var key := ""
var shown := ""
var included := {}
var baseline := {}
var pin_menu := PopupMenu.new()
var pin_button: Button
var size_button: Button
var title: Label
var tabs := ["Used by","Uses","Inheritance","Notes"]
var preview_totals := {}


func setup(host) -> void:
	ui = host
	desk = host.desk
	ui.add_child(box)
	box.name = "SupportingPanel"
	box.add_theme_stylebox_override("panel",ui.style(ui.PANEL,6,9))
	var content := VBoxContainer.new()
	box.add_child(content)
	var top := HBoxContainer.new()
	content.add_child(top)
	title = ui.label(top,Rect2(),"",15,ui.MINT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pin_button = button_at(top,"Pin",pin_options)
	size_button = button_at(top,"Expand",resize)
	button_at(top,"×",close).tooltip_text = "Close panel  ·  Escape"
	content.add_child(scroll)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(body)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",8)
	box.add_child(pin_menu)
	pin_menu.index_pressed.connect(set_pin)
	box.hide()


func button_at(parent: Control, words: String, action: Callable) -> Button:
	var b: Button = ui.button(parent,Rect2(),words,action)
	b.custom_minimum_size = Vector2(30,33)
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_size_override("font_size",13)
	b.tooltip_text = words
	return b


func row(words: String, action: Callable) -> Button:
	var b := button_at(body,words,action)
	b.clip_text = true
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	return b


func line(words: String, color := Color("eaf2f8"), size := 14) -> void:
	var l := Label.new()
	l.text = words
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size",size)
	l.add_theme_color_override("font_color",color)
	body.add_child(l)


func toggle(name: String) -> void:
	switch("" if current==name and current==pin else (pin if current==name else name))


func close() -> void:
	switch(pin if pin!=current else "")


func restore_pin() -> void:
	current = pin
	expanded = false
	key = ""


func switch(name: String) -> void:
	offsets[current+str(tab)] = scroll.scroll_vertical
	current = name
	expanded = sizes.get(desk.category+name,false)
	ui.arrange()
	ui.refresh(true)
	scroll.set_deferred("scroll_vertical",offsets.get(current+str(tab),0))


func resize() -> void:
	expanded = not expanded
	sizes[desk.category+current] = expanded
	ui.arrange()


func pin_options() -> void:
	if pin==current:
		pin = ""
		pin_id = ""
		ui.refresh(true)
		return
	pin_menu.clear()
	pin_menu.add_item("Follow current entry")
	pin_menu.add_item("Keep "+desk.book.title(desk.selected)+" visible")
	pin_menu.popup(Rect2i(Vector2i(pin_button.global_position+Vector2(0,35)),Vector2i.ZERO))


func set_pin(index: int) -> void:
	pin = current
	pin_id = desk.book.rows[desk.selected].uuid if index==1 else ""
	ui.refresh(true)


func diff(id: String) -> Array:
	var result := []
	var before: Dictionary = desk.baseline.rows.get(id,{})
	var now: Dictionary = ui.sessions.rows().get(id,desk.book.rows.get(id,{}))
	for group in ["","fields","entries"]:
		var left: Dictionary = before.get(group,{}) if group else before
		var right: Dictionary = now.get(group,{}) if group else now
		var keys := left.duplicate()
		keys.merge(right)
		for field in keys:
			if not group and field in ["fields","entries","uuid","created","modified"]: continue
			if left.get(field)==right.get(field): continue
			result.append({"group":group,"field":field,"before":left.get(field),"now":right.get(field)})
	return result


func collect(id: String) -> Array:
	var result := []
	if ui.store.conflicts.has(id): result.append("Error · Review conflicting project edits.")
	var view = ui.sessions.views().get(id)
	var book = view.work if view is Builder else desk.book
	if view is Conditions:
		for problem in view.issues:
			if problem.reason not in result: result.append(problem.reason)
	if not book.rows.has(id): return result
	if not book.rows[id].title.strip_edges(): result.append("Error · Enter a name in Identity.")
	if not view or view is Builder:
		for issue in ui.store.outstanding(book,id):
			if issue not in result: result.append(issue)
	if book.rows[id].kind=="Weapons":
		for item in Book.Weapons.damage(book,id).inactive:
			result.append("Inactive · "+str(item))
	return result


func update(force := false) -> void:
	var id: String = desk.selected
	var held: bool = current==pin and pin_id!=""
	var target: String = Book.Targets.name_for(desk.book,pin_id) if held else id
	var rows: Dictionary = ui.sessions.rows()
	var signature := str(hash([id,target,rows,current,tab,pin,pin_id,ui.store.conflicts,included,ui.show_tips]))
	if not force and key==signature: return
	key = signature
	problems = collect(id)
	if not current: return
	var old := scroll.scroll_vertical
	desk.empty(body)
	title.text = current
	size_button.text = "Restore" if expanded else "Expand"
	pin_button.text = "Unpin" if pin==current else "Pin"
	pin_button.tooltip_text = ("Pinned to this definition" if held else "Following the current entry") if pin==current else "Keep this panel open"
	if not desk.book.rows.has(target):
		line("The pinned definition is no longer available. Unpin to follow the current entry.",ui.GOLD)
		return
	shown = target
	line(desk.book.title(target),ui.INK,19)
	if target!=id: row("Open "+desk.book.title(target)+"  ›",go.bind(target))
	match current:
		"Information": information(target)
		"Calculation": calculation(target,rows)
		"Problems":
			var issues: Array = problems if target==id else collect(target)
			for issue in issues:
				line(str(issue),ui.GOLD)
				row("Go to problem  ›",problem_target.bind(target,str(issue)))
			if not issues:
				line("No outstanding problems found.",ui.MINT)
				if ui.show_tips: line("Publication also checks required dependencies.",ui.DIM)
		"Changes":
			var items := diff(target)
			if not items: line("No changes since the last save.",ui.DIM)
			for change in items:
				line(change.field.capitalize(),ui.MINT)
				line(describe(change.before)+" → "+describe(change.now))
				if target==id and not ui.sessions.form() and (change.group=="fields" or change.field in ["title","note"]):
					row("Reset "+change.field.capitalize(),reset.bind(target,change))
		"Reminders":
			var flags := Book.Work.list(desk.book,target)
			for item in flags: line(item.flag.note if item.flag.note else item.flag.name)
			if not flags: line("No reminders on this entry.",ui.DIM)
			row("Manage reminders  ›",desk.work_board.open.bind(desk,target))
	scroll.set_deferred("scroll_vertical",old)


func describe(value: Variant) -> String:
	if value==null: return "Inherited or default"
	if value is String and desk.book.rows.has(value): return desk.book.title(value)
	return str(value).left(105)


func go(id: String) -> void:
	if current!=pin: close()
	ui.sessions.open(id)


func problem_target(id: String, text: String) -> void:
	if id!=desk.selected: ui.sessions.open(id)
	if ui.store.conflicts.has(id):
		ui.review.external()
		return
	if ui.sessions.form() is Conditions:
		var c = ui.sessions.form()
		c.issue_list = true
		c.draw()
	elif desk.weapon_nav.active:
		var b = ui.lab.builder
		if b.modifier_edit: return
		b.open_group("Modifiers" if text.begins_with("Inactive") else "Identity")
		for field in b.fields:
			if text.to_lower().contains(str(field).to_lower()) and b.fields[field] is Control:
				b.scroll.ensure_control_visible(b.fields[field])
				b.fields[field].grab_focus()
	else:
		desk.section = "Properties"
		desk.details()
	if ui.layout.narrow or expanded: switch("")


func information(id: String) -> void:
	var options := HFlowContainer.new()
	body.add_child(options)
	for i in tabs.size():
		var b := button_at(options,tabs[i],select_tab.bind(i))
		ui.tint(b,tab==i)
	if tab==3:
		line("Design notes",ui.MINT)
		var description: String = ui.sessions.rows().get(id,desk.book.rows[id]).note
		line(description if description else "No design note has been added.",ui.DIM)
		return
	var items: Array
	match tab:
		0: items = desk.book.references(id)
		1: items = desk.book.links(id,true)
		2: items = desk.book.lineage(id)
	var seen := {}
	for other in items:
		if seen.has(other) or not desk.book.rows.has(other) or other==id: continue
		seen[other] = true
		row(desk.book.title(other)+"   ·   "+desk.book.rows[other].kind+"  ›",go.bind(other))
	if not seen: line("No related definitions.",ui.DIM)
	if tab==2:
		line("Values set here",ui.MINT)
		line(", ".join(desk.book.rows[id].fields.keys()).replace("_"," "))


func select_tab(index: int) -> void:
	offsets[current+str(tab)] = scroll.scroll_vertical
	tab = index
	update(true)
	scroll.set_deferred("scroll_vertical",offsets.get(current+str(tab),0))


func reset(id: String, change: Dictionary) -> void:
	var book = ui.lab.builder.work if desk.weapon_nav.active else desk.book
	if desk.weapon_nav.active and ui.lab.builder.modifier_edit: return
	var record: Dictionary = book.rows[id]
	if change.group: record = record[change.group]
	if change.before==null: record.erase(change.field)
	elif change.before is Array or change.before is Dictionary: record[change.field] = change.before.duplicate(true)
	else: record[change.field] = change.before
	if desk.weapon_nav.active: ui.lab.builder._refresh()
	else: desk.redraw_all()
	ui.refresh(true)


func calculation(id: String,rows: Dictionary) -> void:
	preview_totals.clear()
	var book = ui.store.clone(desk.baseline)
	if rows.has(id): book.rows[id] = rows[id].duplicate(true)
	if not book.rows.has(id) or book.rows[id].kind!="Weapons":
		line("Choose a weapon for a damage breakdown. Other calculations are available in their editors.",ui.DIM)
		return
	var issue: String = book.validate(true,true)
	if issue:
		line("Calculation unavailable. "+issue,ui.GOLD)
		return
	var deps := {}
	var queue := [id]
	while queue:
		var next: String = queue.pop_back()
		if deps.has(next) or not book.rows.has(next): continue
		deps[next] = true
		queue.append_array(book.links(next))
		queue.append_array(book.lineage(next))
	var current_damage: Dictionary = Book.Weapons.damage(book,id)
	var saved: Dictionary = Book.Weapons.damage(desk.publication.service.working,id) if desk.baseline.rows.has(id) else current_damage
	preview_totals.saved = saved.total
	preview_totals.current = current_damage.total
	line(book.title(id)+" · attack damage    "+amount(current_damage),ui.MINT)
	if amount(saved)!=amount(current_damage): line("Saved damage on "+book.title(id)+"    "+amount(saved))
	var type_id: String = book.type_of(id)
	var type_title: String = book.title(type_id)
	var base = book.values(id).base_damage
	if book.customised(id,"base_damage"):
		var original = book.rows[id].fields.base_damage
		book.rows[id].fields.erase("base_damage")
		var reset_damage: Dictionary = Book.Weapons.damage(book,id)
		book.rows[id].fields.base_damage = original
		preview_totals.inherited = reset_damage.total
		line("Base damage is set to "+str(base)+" on "+book.title(id)+". Changes to "+type_title+" base damage won’t change it.",ui.GOLD)
		line("If you restore inherited base damage, attack damage will be "+amount(reset_damage)+".")
	else:
		line("Base damage    "+str(base)+" · follows "+type_title+(" and the material" if book.values(id).material else ""))
	row("Open weapon type · "+type_title,go.bind(type_id))
	var used := false
	for dep in rows:
		if dep==id or not deps.has(dep): continue
		var tick := CheckBox.new()
		tick.text = "Preview edits to "+book.title(dep)
		tick.clip_text = true
		tick.button_pressed = included.get(id+":"+dep,false)
		body.add_child(tick)
		tick.toggled.connect(toggle_dependency.bind(id+":"+dep))
		if tick.button_pressed:
			book.rows[dep] = rows[dep].duplicate(true)
			used = true
		row("Open "+book.title(dep)+"  ›",go.bind(dep))
	if used:
		issue = book.validate(true,true)
		if issue:
			line("Preview unavailable. "+issue,ui.GOLD)
			return
	var result: Dictionary = Book.Weapons.damage(book,id)
	preview_totals.preview = result.total
	if used: line("Preview with unfinished edits    "+amount(result),ui.GOLD)
	if result.low.size()>1: line("Damage by type",ui.MINT)
	for kind in result.low:
		if result.low.size()==1: line("Damage type    "+str(kind))
		else: line(str(kind)+"    "+amount({"total":result.low[kind],"maximum":result.high[kind]}))
	var material: String = book.values(id).get("material","")
	if material: row("Open material · "+book.title(material),go.bind(material))
	row("Edit damage on "+book.title(id),edit_damage.bind(id))


func amount(report: Dictionary) -> String:
	return str(report.total) if report.total==report.maximum else str(report.total)+" – "+str(report.maximum)


func toggle_dependency(value: bool,token: String) -> void:
	included[token] = value
	update(true)


func edit_damage(id: String) -> void:
	if id!=desk.selected or not desk.weapon_nav.active: ui.sessions.open(id,true,{},"Damage")
	elif not ui.lab.builder.modifier_edit: ui.lab.builder.open_group("Damage")
	if expanded or ui.layout.narrow: switch("")
	var field = ui.lab.builder.fields.get("base_damage")
	if field is SpinBox: field.get_line_edit().grab_focus()
