extends RefCounted
## Compact, keyboard-accessible inspection of the shared calculation report.
static func _row(ui, item: Dictionary) -> void:
	var current: bool = item.id==ui.comparison.editing
	var title: String = ("Editing   ·   " if current else "")+item.title
	var value: String = item.get("value","")
	var b: Button = ui._button(18,285 if value else 526,title,ui.inspect.bind(item.id,item.hint))
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.tooltip_text = title+"   ·   "+item.hint
	if current: ui.tint(b,true)
	if value:
		var higher: bool = ui.work.Owners.policy(ui.work,ui.mod.stat).higher
		if ui.work.record(item.id).get("kind")=="Stats": higher = ui.work.Owners.policy(ui.work,item.id).higher
		var tone: Color = ui.INK if item.low*item.high<0 or item.low+item.high==0 else (ui.MINT if (item.low+item.high>0)==higher else ui.RED)
		var total: Label = ui.label(ui.body,Rect2(306,ui.y,238,32),value,14,tone)
		total.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		total.tooltip_text = value
		total.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	ui.y += 36
	if not value: ui.help_line(item.hint,ui.GOLD)


static func draw(ui) -> void:
	var report: Dictionary = ui.comparison.get("report",{})
	if not report: return
	for change in report.changed_types:
		if report.changed_types.size()<=2 and not report.notice: continue
		ui.help_line(change.type+" damage    "+change.before+" → "+change.after+"    ("+change.delta+")",ui.INK)
	if report.other:
		ui.help_line("Other bonuses or derived values also changed. Expand What changed? for the sources.")
	if report.notice:
		ui._button(18,526,"Show why    ›",func():
			ui.folded.explain = true
			ui.folded.inactive = true
			ui.folded.suppressed = true
			ui.folded.math = true
			ui.draw()
			var view: ScrollContainer = ui.inline_ui.scroll if ui.inline_ui else ui.scroll
			var offset: int = ui.panel.position.y if ui.inline_ui else 0
			view.set_deferred("scroll_vertical",offset+ui.explanation_y-6)).name = "ShowWhy"
		ui.y += 40
	if ui._fold("changes","What changed?    ·    "+str(report.direct.size()+report.other.size())):
		if not report.direct and not report.other: ui.help_line("No numerical change from the opening values.")
		for key in ["direct","other"]:
			if not report[key]: continue
			ui.help_line("DIRECT CHANGE" if key=="direct" else "OTHER CHANGES",ui.GOLD)
			for item in report[key]: _row(ui,item)
	ui.explanation_y = ui.y
	if not ui._fold("explain","How is the result calculated?"): return
	for category in report.sections:
		var title: String = "Base calculation" if category=="Base" else category+" damage    ·    "+report.grouped.get(category,"")
		if category and not ui._fold("damage_"+category,title): continue
		for item in report.sections[category]: _row(ui,item)
	for status in ["inactive","suppressed"]:
		var list: Array = report[status]
		if list and ui._fold(status,status.capitalize()+" modifiers    ·    "+str(list.size())):
			for item in list: _row(ui,item)
	if ui._fold("math","Show detailed mathematics"):
		for step in report.math: ui.help_line(step,ui.INK)
