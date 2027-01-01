extends RefCounted
## Only the explanation buttons and links navigate. All numbers are labels.
const Balance := preload("res://tools/combat_lab_beta/balance.gd")
const IMPACT := {
	"interruption":["Interruption","A hit can stop an action before it finishes. The planned check compares interrupt strength with resistance during that phase of the action."],
	"stagger":["Stagger","How long a target reels after a hit. A longer stagger gives allies more time to follow up."],
	"structural_damage":["Structural damage","Repeated hits can make a character less stable. This can make them easier to interrupt, stagger or knock down. Their armour keeps its protection and the weapon keeps its durability."],
	"push":["Pushback","How far a normal hit pushes the target away. The weapon value is a starting distance, before the move and weapon weight affect the hit."],
	"knockdown":["Knockdown","A hit can bring the target to the ground. The planned check depends on the force of the hit and how well the target can stay on their feet."]
}
const DEFENCE := {
	"block_efficiency":["Block efficiency","How effectively a guard handles a hit. The planned guard rules will also check direction, coverage and stamina. A rating alone cannot grant Block."],
	"parry_efficiency":["Parry efficiency","The strength of a successful parry compared with its usual result. 100% means normal strength. Timing determines whether the parry succeeds."]
}


static func draw(ui, title: String) -> void:
	var impact := title == "Impact"
	var topics := IMPACT if impact else DEFENCE
	var rows: Dictionary = ui.Design.overview(ui.work,ui.id,ui.Gear.GROUPS[title])
	if impact:
		ui._help("Impact","Impact describes how a hit disrupts or moves its target. Open an outcome to see what it means and where its value comes from.",
			"These are weapon values. Skills and the target can change the result of a hit in Playtest.",
			"Playtest currently uses pushback and stagger. The shared impact score and the other three outcomes are planned.")
	else:
		ui._help("Defence","These ratings describe the weapon’s defensive properties. Open a rating for its meaning and source.",
			"Check Skills for the available defensive actions. A weapon can have a block rating without a Block skill.",
			"These efficiency ratings are saved for balancing. Their effect on combat is planned.")
	ui._line("Read-only   ·   "+("Weapon values before the attack" if impact else "Planned defence ratings"),ui.MINT)
	for col in [[11,210,"OUTCOME" if impact else "PROPERTY"],[245,104,"BASE"],[361,108,"CHANGE"],[485,110,"TOTAL"]]:
		ui.label(ui.body,Rect2(col[0],ui.y,col[1],26),col[2],11,ui.DIM)
	ui.y += 28
	for key in topics:
		_outcome(ui,key,topics[key],rows.get(key,{}))
	_sources(ui,rows,topics)
	if impact: _impact_help(ui)
	else: _defence_help(ui)


static func _toggle(ui, name: String, caption: String, width := 590) -> bool:
	var show: bool = ui.expanded.get(name,false)
	var button: Button = ui._action(("−   " if show else "+   ")+caption,7,width,func():
		ui.expanded[name] = not show
		ui._refresh()
		if not show: _reveal(ui,ui.fields[name]),name)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	return show


static func _reveal(ui, button: Button) -> void:
	# The scroll range is recomputed after the expanded text has been laid out.
	await button.get_tree().process_frame
	if not is_instance_valid(button) or not button.is_visible_in_tree(): return
	var scroll: ScrollContainer = ui.scroll
	var top := int(button.position.y)
	var bottom := int(ui.body.custom_minimum_size.y)
	for node in ui.body.get_children():
		if node is Button and node.position.y > top:
			bottom = int(node.position.y)
			break
	var needed := mini(top,bottom-int(scroll.size.y)+6)
	if needed > scroll.scroll_vertical: scroll.scroll_vertical = needed


static func _help_section(ui, key: String, caption: String) -> bool:
	var opened := _toggle(ui,key,caption)
	ui.y += 40
	return opened


static func _outcome(ui, key: String, topic: Array, row: Dictionary) -> void:
	var show := _toggle(ui,"explain_"+key,topic[0],224)
	if not row:
		ui.label(ui.body,Rect2(245,ui.y,345,34),"Planned",13,ui.GOLD)
	else:
		var delta: float = row.total - row.base
		var change := "—"
		if not is_zero_approx(delta):
			change = ("+" if delta>0 else "")+ui._value(delta,"points" if row.unit=="%" else row.unit)
		for col in [[245,ui._value(row.base,row.unit),ui.INK],[361,change,ui.DIM],[485,ui._value(row.total,row.unit),ui.MINT]]:
			var value: Label = ui.label(ui.body,Rect2(col[0],ui.y,109,34),col[1],14,col[2])
			value.tooltip_text = col[1]
			value.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	ui.y += 41
	if not show: return
	ui._line(topic[1],ui.INK)
	if row:
		var source: String = ui.work.title(row.source) if row.source else "Default"
		if row.source and row.source != ui.id:
			var page := "Trait" if ui.work.record(row.source).kind == "Traits" else "Definition"
			ui._action("Base from "+source+"   ›",10,565,ui._enter.bind(page,row.source),"base_source_"+key)
			ui.y += 40
		else:
			ui._line("Base from "+source+"   ·   "+ui._value(row.base,row.unit))
		if row.unit=="%": ui._line("Changes are shown in percentage points.")
		if row.calculation:
			var calc: Dictionary = row.calculation
			ui._line("Calculation   ·   "+calc.formula+" = "+ui._value(calc.calculated,row.unit))
			if not is_equal_approx(calc.calculated,calc.effective):
				ui._line("After rounding and limits   ·   "+ui._value(calc.effective,row.unit),ui.MINT)
	ui.y += 6


static func _sources(ui, rows: Dictionary, topics: Dictionary) -> void:
	var any := false
	for key in rows:
		var row: Dictionary = rows[key]
		for change in row.changes:
			if not any: ui._bar("What changes these values?")
			any = true
			var source: String = change.source
			var page := "Trait" if ui.work.record(source).get("kind")=="Traits" else "Definition"
			var link: Button = ui._action(ui.ModifierNames.title(ui.work,source)+"   ›",7,224,ui._enter.bind(page,source),"source_"+key+"_"+source)
			link.alignment = HORIZONTAL_ALIGNMENT_LEFT
			link.tooltip_text = ui.ModifierNames.title(ui.work,source)+"   ·   "+ui.ModifierNames.title(ui.work,change.modifier)
			var text: String = topics[key][0]+"    "+ui._value(change.before,row.unit)+" → "+ui._value(change.after,row.unit)
			var detail: Label = ui.label(ui.body,Rect2(245,ui.y,350,34),text,13,ui.INK)
			detail.tooltip_text = text
			detail.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			ui.y += 41
	if not any: ui._line("No active modifiers change these values.")
	ui.y += 8


static func _impact_help(ui) -> void:
	if _help_section(ui,"impact_systems","What else affects impact?"):
		ui._line("Skills set how much push and stagger a move uses. A trait can change one outcome without changing the others.",ui.INK)
		ui._line("Animation and defence   ·   Planned",ui.GOLD)
		ui._line("Speed and direction affect the hit. Armour and blocking can soften it. Stance, footing and structural damage affect the target’s response.")
	if _help_section(ui,"impact_math","How is impact calculated?"):
		ui._line("Current Playtest",ui.MINT)
		ui._line("Stagger time × the move’s stagger percentage. For example, 300 ms at 50% gives 150 ms.")
		ui._line("Pushback distance × the move’s push percentage. For axe attacks, multiply again by weapon weight divided by %s kg. Kicks skip this step." % Balance.MASS)
		ui._line("Shared impact score   ·   Planned",ui.GOLD)
		ui._line("Weapon mass × contact speed. For example, 5 kg × 8 m/s gives 40. Each outcome would use its own modifiers and target resistance.")


static func _defence_help(ui) -> void:
	if _help_section(ui,"defence_systems","How do block, parry and dodge work together?"):
		ui._line("Dodge moves the defender out of danger. A timed parry can deflect a strike. A raised guard can block a hit that reaches it. Dodge has no weapon rating here.",ui.INK)
		ui._line("Guard and armour   ·   Planned",ui.GOLD)
		ui._line("A block depends on coverage, stance and stamina. Armour protects against damage that gets through. Repeated impacts can destabilise the defender even when the guard prevents injury.")
	if _help_section(ui,"defence_math","How are defence ratings calculated?"):
		ui._line("Each rating starts with the weapon’s base value. The Change column shows the combined effect of its active modifiers.")
		ui._line("Example   ·   50% block efficiency plus 10 percentage points gives 60%. A relative 10% increase would give 55%.",ui.INK)
		ui._line("These are ratings. The planned combat rules will determine the damage absorbed and stamina spent on a particular hit.",ui.GOLD)
