extends RefCounted
## Editor choices are separate from persisted targeting. A legacy scope is
## always visible, even when it would no longer be offered for a new grant.
const T := preload("res://game_data/modifier_targets.gd")
const WEAPONS := ["Weapons","Weapon types"]
const ARMOUR := ["Armour","Armour types"]
const SIMPLE := ["Specific","Groups","Tags"]
var mode := ""
var query := ""
var example := ""
var matches := {}
var controls := {}


static func targets(owner: String) -> Array:
	if owner in WEAPONS: return ["Weapons","Characters","Skills","Effects"]
	if owner in ARMOUR: return ["Armour","Characters","Skills","Effects"]
	if owner=="Skills": return ["Skills","Effects","Characters"]
	return T.KINDS.duplicate()


static func caption(owner: String, kind: String) -> String:
	if kind=="Characters" and (owner in WEAPONS or owner in ARMOUR): return "Wielder"
	if owner in WEAPONS and kind=="Weapons": return "This weapon type" if owner=="Weapon types" else "This weapon"
	if owner in ARMOUR and kind=="Armour": return "This armour"
	return kind


static func describe(owner: String, kind: String, name: String) -> String:
	if kind=="Characters" and (owner in WEAPONS or owner in ARMOUR):
		return "Changes the character’s stats while "+name+" is equipped."
	if kind=="Skills" and owner!="Skills": return "Changes properties of skills that match your rules."
	if kind=="Effects" and owner!="Effects": return "Changes matching effects. Choose which direction counts."
	if owner in ["Weapon types","Armour types"] and T.compatible(kind,owner):
		return "Items that inherit this bonus from "+name+" will change."
	if T.compatible(kind,owner): return "Changes properties of "+name+" itself."
	return "Changes matching "+kind.to_lower()+" granted this bonus."


static func fresh(owner: String, kind: String) -> Dictionary:
	var cfg := T.rule(kind)
	if kind=="Effects" and (owner in WEAPONS or owner in ARMOUR):
		cfg.direction = "Incoming" if owner in ARMOUR else "Outgoing"
		cfg.reach = "While equipped" if owner in ARMOUR else "By direction"
	return cfg


func _menu(ui, key: String, title: String, entries: Array, index: int, change: Callable) -> void:
	ui._label(title)
	controls[key] = ui._choice(163,381,entries,index,change)
	controls[key].name = key
	ui.y += 39


func _method(ui, next: String) -> void:
	if mode==next: return
	var cfg: Dictionary = ui.cfg
	var apply := func():
		mode = next
		cfg.mode = "Custom" if next=="Groups" else next
		cfg.include = []
		if next=="Specific": cfg.exclude = []
		ui.mod.selection = ""
		ui.draw()
	if next=="Custom":
		mode = next
		ui.draw()
		return
	if cfg.include or ui.mod.selection or (next=="Specific" and cfg.exclude):
		ui._ask("Change matching rules?","This clears the current inclusions and selection link. Specific entries also replace exclusions.",apply)
	else: apply.call()


func _pick(ui, key: String, kind: String) -> void:
	var cfg: Dictionary = ui.cfg
	var candidates: Array
	if kind=="groups": candidates = ui.work.Selections.groups_for(ui.work,cfg.kind)
	elif kind=="tags": candidates = ui.work.ids("Tags")
	else: candidates = ui.work.ids(cfg.kind)
	var entries: Array = cfg[key]
	var first: Dictionary = entries.front() if entries else {}
	var available := candidates.filter(func(id):
		var uuid: String = ui.work.rows[id].uuid
		return not entries.any(func(e): return e.get("id","")==uuid or uuid in e.get(kind,[])))
	if not available:
		ui._ask("No more choices","Create more "+("groups for "+cfg.kind.to_lower() if kind=="groups" else ("tags" if kind=="tags" else cfg.kind.to_lower()))+" in Game Data.",func(): pass)
		return
	ui._pick_value("Choose "+kind,available,func(id):
		if kind=="definition":
			ui._add(key,T.one(ui.work,id,false))
			return
		var uuid: String = ui.work.rows[id].uuid
		if key=="include" and mode in ["Groups","Tags"] and first.has(kind):
			first[kind].append(uuid)
			ui.draw()
		else: ui._add(key,{kind:[uuid],"all":false}))


func _entries(ui, key: String) -> void:
	var entries: Array = ui.cfg[key]
	for entry in entries:
		if entry.has("slot") or entry.has("id"):
			ui._button(18,402,T.label(ui.work,entry),func():
				if entry.has("id"): ui.inspect(T.name_for(ui.work,entry.id))).disabled = entry.has("slot")
			ui._button(426,118,"Remove",func():
				entries.erase(entry)
				ui.draw())
			ui.y += 38
			continue
		var kind := "groups" if entry.has("groups") else "tags"
		var list: Array = entry[kind]
		for uuid in list:
			var id := T.name_for(ui.work,uuid)
			ui._button(18,402,(ui.work.title(id) if id else "Missing reference")+"    ·    "+kind.trim_suffix("s"),ui.inspect.bind(id))
			ui._button(426,118,"Remove",func():
				list.erase(uuid)
				if not list: entries.erase(entry)
				ui.draw())
			ui.y += 38
		if list.size()>1:
			_menu(ui,"Match"+key,"Match",["Any selected "+kind.trim_suffix("s"),"All selected "+kind],int(entry.get("all",false)),func(i):
				entry.all = i==1
				ui.draw())


func _scope(ui, owner: String) -> void:
	var cfg: Dictionary = ui.cfg
	var equipment: bool = owner in WEAPONS or owner in ARMOUR
	if cfg.kind=="Effects":
		var directions := ["Outgoing","Incoming","Both"]
		if cfg.direction=="Automatic": directions.push_front("Automatic")
		_menu(ui,"Direction","Direction",directions,directions.find(cfg.direction),func(i):
			cfg.direction = directions[i]
			ui.draw())
		ui.help_line({"Incoming":"Effects received while equipped.","Both":"Sent or received. A self-targeted effect counts once."}.get(cfg.direction,"Effects applied by the source."))
	if owner in WEAPONS and cfg.kind in ["Skills","Effects"] and cfg.reach in ["Automatic","Using weapon","By direction","While equipped"]:
		var scopes := ["Automatic","While equipped"] if cfg.kind=="Skills" else ["By direction","While equipped"]
		var names := ["Skills used with this weapon","All matching skills while equipped"] if cfg.kind=="Skills" else ["Outgoing with weapon · incoming equipped","All matching effects while equipped"]
		if cfg.reach not in scopes:
			scopes.append(cfg.reach)
			names.append("Using this weapon (saved)")
		_menu(ui,"Scope","Scope",names,scopes.find(cfg.reach),func(i):
			cfg.reach = scopes[i]
			ui.draw())
	elif not equipment or cfg.reach not in ["Automatic","While equipped"]:
		ui._setting("reach","Source",T.REACH.filter(func(s): return s!="By direction" or cfg.reach==s))
		if cfg.reach in ["Sources","Source tags"]: ui._list("sources","Source")
	elif cfg.reach=="While equipped": ui.help_line("Applies while equipped.")


func draw(ui) -> void:
	controls.clear()
	var cfg: Dictionary = ui.cfg
	var owner: String = ui.work.rows[ui.host_id].kind
	var direct: bool = (owner in WEAPONS or owner in ARMOUR) and cfg.kind in ["Weapons","Armour","Characters"]
	if cfg.kind not in targets(owner) or cfg.activation!="Automatic":
		ui.help_line("Saved targeting is preserved. Choose a new property to change it.",ui.GOLD)
	elif direct and cfg.mode=="All" and not ui.mod.selection and not cfg.exclude and cfg.reach=="Automatic":
		if cfg.kind=="Characters": ui.help_line("The wearer gains this change while the item is equipped.")
		return
	if not mode:
		mode = cfg.mode
		if ui.mod.selection or (cfg.mode=="Specific" and cfg.exclude): mode = "Custom"
		elif cfg.mode=="Custom" and cfg.include.size()==1 and cfg.include[0].has("groups"): mode = "Groups"
		elif cfg.mode=="Tags" and cfg.include.size()>1: mode = "Custom"
	var modes := ["All","Specific","Groups","Tags","Custom"]
	var noun: String = cfg.kind.to_lower()
	var names := ["All "+noun,"Specific "+noun,noun.capitalize().trim_suffix("s")+" groups",noun.capitalize()+" with selected tags","Custom selection"]
	_menu(ui,"Which","Which "+noun+"?",names,modes.find(mode),func(i): _method(ui,modes[i]))
	if mode in SIMPLE:
		_entries(ui,"include")
		var what: String = {"Specific":"definition","Groups":"groups","Tags":"tags"}[mode]
		ui._button(163,381,"+ Add "+(noun.trim_suffix("s") if what=="definition" else what.trim_suffix("s")),_pick.bind(ui,"include",what))
		ui.y += 39
	if mode=="Custom":
		ui._selection()
		ui.help_line("Limit the selection further by definition, tag or slot. Custom mixes these choices.")
		ui._membership()
		if cfg.mode=="Custom":
			ui._button(163,381,"+ Include manual group",_pick.bind(ui,"include","groups"))
			ui.y += 39
	_scope(ui,owner)
	if mode not in ["Specific","Custom"]:
		var count := 0
		for e in cfg.exclude: count += e.get("tags",e.get("groups",[1])).size()
		if ui._fold("exclude","Exclusions    ·    "+str(count)):
			_entries(ui,"exclude")
			ui._button(18,170,"+ "+noun.capitalize().trim_suffix("s"),_pick.bind(ui,"exclude","definition"))
			ui._button(194,170,"+ Group",_pick.bind(ui,"exclude","groups"))
			ui._button(370,174,"+ Tag",_pick.bind(ui,"exclude","tags"))
			ui.y += 39
	_overview(ui,noun)


func _overview(ui, noun: String) -> void:
	matches = T.overview(ui.work,ui.mod)
	var ids: Array = matches.Matching.map(func(row): return row.id)
	if example not in ids: example = ids.front() if ids else ""
	if not matches.Matching: ui.help_line("No matching "+noun+" yet. You can save the draft.",ui.GOLD)
	if not ui._fold("matches","Matching "+noun+"    ·    "+str(matches.Matching.size())): return
	ui.help_line("Game Data checks definitions. Test equipment and active effects in Playtest.")
	if ids and ui.cfg.kind in ["Skills","Effects"] and ui.cfg.kind!=ui.work.rows[ui.host_id].kind:
		_menu(ui,"ExampleTarget","Preview with",ids.map(ui.work.title),ids.find(example),func(i):
			example = ids[i]
			ui.draw())
	var search := LineEdit.new()
	search.text = query
	search.placeholder_text = "Find a definition or reason"
	search.clear_button_enabled = true
	ui.put(ui.body,search,Rect2(18,ui.y,526,34))
	ui.y += 40
	search.name = "FindMatches"
	for section in matches:
		var list: Array = matches[section].filter(func(e): return not query or (ui.work.title(e.id)+" "+e.reason).findn(query)>=0)
		if section!="Matching" and not ui._fold("results"+section,section+"    ·    "+str(list.size())): continue
		for entry in list:
			var words: String = ui.work.title(entry.id)+"    ·    "+entry.reason
			var button: Button = ui._button(18,526,words,ui.inspect.bind(entry.id,entry.reason))
			button.alignment = HORIZONTAL_ALIGNMENT_LEFT
			button.tooltip_text = words
			ui.y += 38
	search.text_changed.connect(func(value):
		query = value
		var pos := search.caret_column
		ui.draw()
		var field: LineEdit = ui.body.get_node("FindMatches")
		field.grab_focus()
		field.caret_column = pos)
