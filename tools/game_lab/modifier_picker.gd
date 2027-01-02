extends RefCounted
## Each row represents one property. An operation narrows the rows and
## preselects the same operation in the form after the designer picks one.
const Rules := preload("res://game_data/modifier_rules.gd")
const Weapons := preload("res://tools/game_lab/weapon_layout.gd")
const Armour := preload("res://tools/game_lab/armour_layout.gd")
const Filter := preload("res://tools/game_lab/catalog_filter.gd")
const BASIC := {"Add points":"Add", "Subtract points":"Subtract", "Increase by percentage":"Percent", "Decrease by percentage":"Percent"}
const ADVANCED := {"Multiply":"Multiply", "Set base":"Set base", "Set fixed value":"Override", "Set minimum":"Minimum", "Set maximum":"Maximum"}
const TRANSFERS := {"Convert damage":"Convert damage", "Gain additional damage":"Gain additional damage"}
const APPLICABLE := "Currently applicable"
const INACTIVE := "Currently inactive"

var filter := Filter.new()
var expanded := false
var show_inactive := false
var records := []
var category_groups := {}
var buttons := {}
var controls := {}


func _category(book, kind: String, item: Dictionary) -> String:
	if item.damage: return "Damage"
	var key: String = item.field
	if kind=="Weapons" and key in ["max_effectiveness","effectiveness_loss"]: return "Durability"
	for group in category_groups:
		if key in category_groups[group]: return "Physical properties" if group=="Physical" else group
	if item.id and not key:
		var category: String = book.values(item.id).category
		if category: return category
	return {"Characters":"Character stats","Effects":"Effect properties","Stacking groups":"Group limits","Skills":"Skill properties"}.get(kind,"Other")


func index(book, kind: String, items: Array) -> void:
	category_groups = {}
	if kind=="Weapons": category_groups = Weapons.GROUPS
	if kind=="Armour": category_groups = Armour.groups(kind)
	records.clear()
	for item in items:
		var category := _category(book,kind,item)
		var search: String = item.title+" "+category
		if kind=="Weapons" and item.field: search += " "+Weapons.caption(item.field)
		records.append({"item":item,"search":search,"criteria":{"Category":category}})
	filter.index(records)
	# Keep compatible criteria when moving to another target.
	if filter.filters.get("Category","") not in filter.choices.get("Category",[]): filter.filters.erase("Category")
	_sync_operations()


func _sync_operations() -> void:
	var operations := BASIC.keys()
	var category: String = filter.filters.get("Category","")
	for record in records:
		if category and record.criteria.Category!=category: continue
		var extra := TRANSFERS if record.item.damage else ADVANCED
		for title in extra:
			if title not in operations: operations.append(title)
	filter.choices.Operation = operations
	filter.choices.Availability = [APPLICABLE,INACTIVE]
	if filter.filters.get("Operation","") not in operations: filter.filters.erase("Operation")
	var selection: String = filter.filters.get("Operation","")
	var categories := []
	for record in records:
		if not _supports(record.item,selection): continue
		if record.criteria.Category not in categories: categories.append(record.criteria.Category)
	categories.sort()
	filter.choices.Category = categories


func _supports(item: Dictionary, name: String) -> bool:
	if name in TRANSFERS: return not item.damage.is_empty()
	if name in ADVANCED: return item.damage.is_empty()
	return true


func operation() -> String:
	var name: String = filter.filters.get("Operation","")
	return BASIC.get(name,ADVANCED.get(name,TRANSFERS.get(name,"")))


func matches() -> Dictionary:
	var groups := {}
	var inactive := []
	var name: String = filter.filters.get("Operation","")
	var op := operation()
	for record in records:
		var item: Dictionary = record.item
		if not _supports(item,name): continue
		var missing := Rules.inactive(item,op)
		record.criteria.Operation = name
		record.criteria.Availability = INACTIVE if missing else APPLICABLE
		if not filter.matches(record): continue
		if missing: inactive.append(item)
		else: groups.get_or_add(record.criteria.Category,[]).append(item)
	return {"groups":groups,"inactive":inactive}


func _select(ui, key: String, value: String) -> void:
	if value: filter.filters[key] = value
	else: filter.filters.erase(key)
	if key in ["Category","Operation"]: _sync_operations()
	show_inactive = not filter.query.strip_edges().is_empty() or filter.filters.get("Availability","")==INACTIVE
	render(ui)


func _clear_all(ui) -> void:
	filter.clear()
	ui.search.clear()
	show_inactive = false
	_sync_operations()
	render(ui)
	ui.search.grab_focus()


func _control(ui, key: String, caption: String, x: int, width: int) -> void:
	var values: Array = [""]+filter.choices.get(key,[])
	var labels: Array = values.duplicate()
	labels[0] = caption
	var pick: OptionButton = ui.options(ui.suggestions,Rect2(x,0,width,34),labels,values.find(filter.filters.get(key,"")),func(i):
		_select(ui,key,values[i]))
	pick.fit_to_longest_item = false
	pick.clip_text = true
	pick.add_theme_font_size_override("font_size",13)
	pick.tooltip_text = key+"   ·   "+filter.filters.get(key,caption)
	controls[key] = pick


func _row(ui, item: Dictionary, top: int, inactive: bool) -> void:
	var words: String = item.title+("   ·   Inactive" if inactive else "")
	var pick: Button = ui.button(ui.suggestions,Rect2(18,top,528,33),words,ui.choose.bind(item))
	pick.alignment = HORIZONTAL_ALIGNMENT_LEFT
	pick.clip_text = true
	pick.tooltip_text = words
	buttons[item.title] = pick


func render(ui) -> void:
	ui._clear(ui.suggestions)
	controls.clear()
	buttons.clear()
	var count := filter.filters.size()
	ui.filters_button.text = ("− Filters" if expanded else "+ Filters")+("  ·  "+str(count) if count else "")
	var top := 0
	if expanded:
		_control(ui,"Category","All categories",18,157)
		_control(ui,"Operation","All operations",181,196)
		_control(ui,"Availability","Availability",383,163)
		top += 41
	if filter.filters:
		var x := 18
		for key in filter.filters:
			var words: String = filter.filters[key]
			var width := mini(420,42+ceili(ui.search.get_theme_font("font").get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x))
			if x+width>439:
				x = 18
				top += 36
			var chip: Button = ui.button(ui.suggestions,Rect2(x,top,width,31),words+"   ×",_select.bind(ui,key,""))
			chip.add_theme_font_size_override("font_size",13)
			chip.tooltip_text = "Remove "+key.to_lower()+" filter"
			controls["remove_"+key] = chip
			x += width+6
		controls.clear_all = ui.button(ui.suggestions,Rect2(445,top,101,31),"Clear all",_clear_all.bind(ui))
		top += 37
	var result := matches()
	var categories: Array = result.groups.keys()
	categories.sort()
	if "Damage" in categories:
		categories.erase("Damage")
		categories.push_front("Damage")
	for category in categories:
		ui.label(ui.suggestions,Rect2(18,top,528,28),category.to_upper()+"    ·    "+str(result.groups[category].size()),12,ui.GOLD)
		top += 30
		for item in result.groups[category]:
			_row(ui,item,top,false)
			top += 37
	if result.inactive:
		var toggle: Button = ui.button(ui.suggestions,Rect2(18,top,528,33),("− " if show_inactive else "+ ")+"Inactive properties   ·   "+str(result.inactive.size()),func():
			show_inactive = not show_inactive
			render(ui))
		controls.inactive = toggle
		toggle.tooltip_text = "You can add these now. They start working once the required value is available."
		top += 38
		if show_inactive:
			for item in result.inactive:
				_row(ui,item,top,true)
				top += 37
	elif not result.groups:
		ui.label(ui.suggestions,Rect2(18,top,528,33),"No matching properties. Try a different search or clear the filters.",14,ui.DIM)
		top += 38
	ui.suggestions.size.y = top
	ui.summary.text = "Choose a property or narrow the list by operation first."
	ui._layout(ui.y+top+8)
