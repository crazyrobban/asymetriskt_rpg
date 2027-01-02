extends "res://tools/game_lab/weapon_traits.gd"
const Catalog := preload("res://tools/game_lab/weapon_effect_catalog.gd")
const Filter := preload("res://tools/game_lab/catalog_filter.gd")
var catalog := Catalog.new()
var query := Filter.new()
var grouped := []


func _begin_design() -> void:
	super._begin_design()
	query = Filter.new()
	_collect()


func _collect() -> void:
	grouped = catalog.collect(work,id)
	query.index(catalog.entries)
	fx_count = catalog.issues


func _design_page(title: String) -> bool:
	if title != "Effects":
		if markers.has(title): _collect()
		return super._design_page(title)
	path_stack.clear()
	linked = ""
	_collect()
	_marks()
	_help("Effects","Open an effect to see its trigger, conditions and sources. Only an enabled source can apply it. Click a source to inspect the assignment.",
		"Each shared effect is listed once. Different chances stay separate. Search also checks skills, triggers and conditions.",
		"Timed effects use the existing stat system. Separate status definitions and live activation tests belong to a later step.")
	var edit := _text_input("fx_search","Find an effect, source or condition",query.query,_search,308)
	edit.clear_button_enabled = true
	y -= 43
	_action("Filters"+(" (%d)" % query.filters.size() if query.filters else ""),326,120,func():
		expanded.filters = not expanded.get("filters",false)
		_refresh(),"filters")
	tint(_action("+ Add effect",454,140,_enter.bind("Add effect"),"add_effect"),true)
	y += 45
	if query.active():
		_action("Clear all",10,112,func():
			query.clear()
			open_group("Effects"),"clear")
		y += 42
		for k in query.filters:
			_action(k+"   ·   "+query.filters[k]+"    ×",10,580,_filter.bind(k,""))
			y += 40
	if expanded.get("filters",false):
		for k in query.choices:
			var values: Array = [""] + query.choices[k]
			if values.size()==1: continue
			_choice("filter_"+k,k,values,["All"]+values.slice(1),query.filters.get(k,""),func(v): _filter(k,v))
	if not grouped:
		_line("No effects yet. Add one through a trait or assign a skill with an effect.")
	for i in Catalog.SECTIONS.size(): _section(i)
	return true


func _search(text: String) -> void:
	query.query = text
	var caret: int = fields.fx_search.caret_column
	open_group("Effects")
	fields.fx_search.grab_focus()
	fields.fx_search.caret_column = caret


func _filter(key: String, value: String) -> void:
	if value: query.filters[key] = value
	else: query.filters.erase(key)
	open_group("Effects")


func _section(section: int) -> void:
	var all := grouped.filter(func(item): return item.section == section)
	var shown := all.filter(func(item): return item.sources.any(query.matches))
	var count := str(shown.size())
	if query.active(): count += " of "+str(all.size())
	var caption: String = Catalog.SECTIONS[section]+"   ("+count+")"
	if query.active() and shown: _bar(caption)
	elif not _fold("section_"+str(section),caption,section==0): return
	if not shown:
		_line("No matches." if query.active() else "No "+Catalog.SECTIONS[section].to_lower()+" yet.")
		return
	for col in [[13,"EFFECT"],[203,"TRIGGER"],[326,"CHANCE"],[397,"CONDITIONS"],[493,"SOURCE"]]:
		label(body,Rect2(col[0],y,104,24),col[1],10,DIM)
	y += 26
	for item in shown: _effect_row(item)


func _effect_row(item: Dictionary) -> void:
	var token: String = item.identity
	var active: Array = item.sources.filter(func(e): return not e.disabled)
	var use: Array = active if active else item.sources
	var many: bool = item.sources.size()>1
	var condition := Catalog.common(use,"condition")
	if condition != "Varies": condition = "1" if use.front().data.get("condition","") else "None"
	var key := "fx_"+token
	var is_open: bool = expanded.get(key,false)
	var title := work.title(token)
	var issue: bool = item.sources.any(func(e): return e.severity in ["Error","Warning"])
	var b := _action(("−  " if is_open else "+  ")+title,8,186,func():
		expanded[key] = not is_open
		_refresh(),key)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	if issue: b.add_theme_color_override("font_color",GOLD)
	for col in [[203,114,Catalog.common(use,"trigger")],[326,65,Catalog.common(use,"chance")],[397,82,condition]]:
		var l := label(body,Rect2(col[0],y,col[1],34),col[2],13)
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.tooltip_text = col[2]
	var first: Dictionary = use.front()
	if many:
		_action("%d sources" % item.sources.size(),485,110,func():
			expanded[key] = not is_open
			_refresh())
	else: _source_button(first,485,110)
	y += 41
	if issue and not is_open:
		for e in item.sources:
			if e.severity in ["Error","Warning"]: _issue(e.severity,e.message,work.title(e.owner))
	if not is_open: return
	if many:
		_line("%d active, %d disabled" % [active.size(),item.sources.size()-active.size()],MINT)
	for n in item.sources.size():
		var entry: Dictionary = item.sources[n]
		if many:
			var source_key := key+"_"+str(n)
			var matched := query.active() and query.matches(entry)
			var text := "%s%s   ·   %s   ·   %s   ·   %s" % ["Disabled   /   " if entry.disabled else "",
				work.title(entry.owner),entry.trigger,entry.chance,entry.condition]
			var show := _fold(source_key,text)
			if matched: fields[source_key].add_theme_color_override("font_color",MINT)
			if not show: continue
		_details(entry,"explain_"+key+"_"+str(n))


func _source_button(entry: Dictionary, x: int, width: int) -> void:
	var page := "Trait" if entry.kind=="Trait" and not entry.disabled else "Definition"
	_action(work.title(entry.owner),x,width,_enter.bind(page,entry.owner))


func _details(e: Dictionary, key: String) -> void:
	var data: Dictionary = e.data
	if e.message:
		_issue(e.severity,e.message,work.title(e.owner))
		if not Book.Work.list(work,id).any(func(item): return item.flag.note == e.message):
			_action("Flag for later",10,175,func():
				Book.Work.assign(work,id,"effects",e.message,false)
				_refresh())
			y += 42
		else: _line("Flagged for later. Review this reminder in Work.")
	_line("%s   /   %s   ·   %s" % [e.kind,work.title(e.owner),work.title(e.origin)],MINT)
	if e.severity != "Error":
		_line("Target    %s      ·      %s" % [e.criteria.Target,Catalog.action_text(e)],INK)
		if data.duration:
			_line("Duration    %ss%s    ·    %s" % [data.duration,"   /   every %ss" % data.interval if data.interval else "",data.stacking])
		for k in ["chance","duration","amount"]:
			if e.params.has(k):
				_line("%s    %s → %s   ·   Changed" % [k.capitalize(),work.values(e.identity)[k],data[k]],MINT)
		if data.condition:
			_action("Condition   ·   "+e.condition,10,562,_enter.bind("Definition",data.condition))
			y += 42
	_action("Open effect",10,140,_enter.bind("Definition",e.token))
	_source_button(e,161,200)
	_action("Explanation",372,160,func():
		expanded[key] = not expanded.get(key,false)
		_refresh(),key)
	y += 41
	if expanded.get(key,false): _line(Catalog.explanation(e),INK)
	if e.kind=="Trait" and not e.disabled:
		for assignment in Book.Entries.resolve(work,id,"traits").active:
			if assignment.id==e.owner and assignment.source==e.origin:
				_effect_params(assignment,e.token)
		_action("Open trait assignment  ›",10,232,_enter.bind("Trait",e.owner))
		_action("Create a variant",258,188,_new_trait_page.bind(e.owner,false))
		scope.info(self,455,"Create a variant")
		y += 42
	elif e.disabled:
		_action("Review source  ›",10,256,open_group.bind("Skills" if e.kind=="Skill" else "Traits"))
		y += 42
	y += 10
