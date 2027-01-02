extends RefCounted
const Data := preload("res://game_data/definition_inspection.gd")
var pane: ScrollContainer
var path := []
var hidden := []
var box: VBoxContainer


func close() -> void:
	if is_instance_valid(pane):
		pane.get_parent().remove_child(pane)
		pane.queue_free()
	for child in hidden:
		if is_instance_valid(child): child.show()
	hidden.clear()
	path.clear()
	pane = null


func _words(ui, words: String, tone: Color, size := 14) -> void:
	if not words: return
	var info := Label.new()
	info.text = words
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_theme_font_size_override("font_size",size)
	info.add_theme_color_override("font_color",tone)
	box.add_child(info)


func _button(ui, title: String, callback: Callable) -> void:
	var link: Button = ui.button(box,Rect2(0,0,254,34),title,callback)
	link.custom_minimum_size.y = 34
	link.clip_text = true
	link.tooltip_text = title


func show_entry(ui, id: String, reason: String, back := false) -> void:
	var book = ui.reading if ui.reading and ui.reading.record(id) else ui.work
	var detail := Data.describe(book,id,ui.host_id)
	if not detail: return
	var parent: Control = ui.inline_ui.guide if ui.inline_ui else ui.preview.get_parent()
	if not is_instance_valid(pane):
		if ui.inline_ui:
			for child in parent.get_children():
				if child.visible:
					hidden.append(child)
					child.hide()
		pane = ScrollContainer.new()
		pane.name = "SourceInspection"
		pane.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		ui.put(parent,pane,Rect2(14,12,310,536) if ui.inline_ui else Rect2(691,80,573,555))
		var background := StyleBoxFlat.new()
		background.bg_color = Color("101e2b")
		pane.add_theme_stylebox_override("panel",background)
	if not back:
		if path: path.back().offset = pane.scroll_vertical
		path.append({"id":id,"reason":reason,"offset":0,"users":false})
	ui._clear(pane)
	box = VBoxContainer.new()
	box.add_theme_constant_override("separation",10)
	box.custom_minimum_size.x = 284 if ui.inline_ui else 539
	pane.add_child(box)
	_words(ui,"FIELD GUIDE    /    VIEW ONLY",ui.GOLD,12)
	_button(ui,"‹ Back" if path.size()>1 else "‹ Back to modifier",func():
		path.pop_back()
		if not path: close()
		else: show_entry(ui,path.back().id,path.back().reason,true))
	_words(ui,detail.name,ui.MINT,20)
	_words(ui,detail.kind+"    ·    "+detail.origin,ui.DIM)
	_words(ui,detail.description,ui.INK)
	if reason:
		_words(ui,"WHY IT APPEARS",ui.GOLD,12)
		_words(ui,reason,ui.INK)
	for item in ui.comparison.get("report",{}).get("items",{}).values():
		if item.id==id: _words(ui,item.title+"    "+item.value,ui.MINT)
	var target: String = detail.owner
	if target!=ui.host_id and ui.work.rows.has(target) and not ui.legacy_target:
		_words(ui,"SHARED DEFINITION",ui.GOLD,12)
		_button(ui,"Confirm and inspect "+book.title(target)+"  ›",func():
			ui._ask("Keep this edit in the draft?","Confirm the modifier and open "+book.title(target)+" for inspection. Cancel to continue editing.",func():
				var builder = ui.inline_ui
				var desk = ui.d
				ui.commit()
				if builder: builder._enter("Definition",target)
				else: desk.jump(target)))
	if detail.links:
		_words(ui,"LINKED DEFINITIONS",ui.GOLD,12)
		for link in detail.links: _button(ui,book.title(link)+"  ›",show_entry.bind(ui,link,"Linked by "+detail.name))
	_button(ui,("− " if path.back().users else "+ ")+"Used by    ·    "+str(detail.users.size()),func():
		path.back().users = not path.back().users
		path.back().offset = pane.scroll_vertical
		show_entry(ui,id,reason,true))
	if path.back().users:
		for link in detail.users: _button(ui,book.title(link)+"  ›",show_entry.bind(ui,link,"Uses "+detail.name))
	pane.set_deferred("scroll_vertical",path.back().offset)
