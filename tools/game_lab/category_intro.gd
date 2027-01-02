extends PanelContainer
## One reusable, read-only category guide for both the workspace and About.
const Catalog := preload("res://tools/game_lab/library_catalog.gd")
const Schema := preload("res://game_data/schema.gd")
const EXAMPLES := {
	"Add":"100 + 10 = 110", "Subtract":"100 − 10 = 90", "Percent":"100 increased by 20% = 120",
	"Multiply":"100 × 1.5 = 150", "Override":"Fix the final value at 80",
	"Minimum":"Keep the result at or above 10", "Maximum":"Keep the result at or below 150",
	"Set base":"Start at 80, then apply bonuses"
}
var host
var kind := ""
var scroll := ScrollContainer.new()
var content := VBoxContainer.new()
var related := {}
var toggles := {}
var link: Callable


func setup(source, follow: Callable) -> void:
	host = source
	link = follow
	add_theme_stylebox_override("panel",host.style(host.PANEL,6,16))
	add_child(scroll)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation",13)
	scroll.add_child(content)
	hide()


func _text(parent: Control, words: String, px: int, color: Color) -> Label:
	var line := Label.new()
	line.text = words
	line.add_theme_font_size_override("font_size",px)
	line.add_theme_color_override("font_color",color)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.add_theme_constant_override("line_spacing",3)
	parent.add_child(line)
	return line


func _card(parent: Control, color: Color) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel",host.style(color,6,16))
	parent.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",11)
	panel.add_child(column)
	return column


func _button(parent: Control, title: String, action: Callable) -> Button:
	var b: Button = host.button(parent,Rect2(),title,action)
	b.focus_mode = Control.FOCUS_ALL
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size",14)
	b.custom_minimum_size.y = 37
	return b


func _fold(parent: Control, title: String, words: String) -> void:
	var b := _button(parent,"",func(): pass)
	var explanation := _text(parent,words,14,host.INK)
	explanation.hide()
	b.text = "+  "+title
	b.pressed.connect(func():
		explanation.visible = not explanation.visible
		b.text = ("−  " if explanation.visible else "+  ")+title
		if explanation.visible: _reveal(explanation))
	toggles[title] = b


func _reveal(line: Label) -> void:
	await get_tree().process_frame
	if is_instance_valid(line) and line.is_inside_tree() and line.visible:
		scroll.ensure_control_visible(line)


func display(category: String, indicators: bool, planned: bool) -> void:
	kind = category
	var data: Dictionary = Catalog.PAGES[kind]
	host.empty(content)
	related.clear()
	toggles.clear()
	scroll.scroll_vertical = 0
	var status: String = data.state if indicators else ""
	var section := "GAME DATA"
	for group in Catalog.SECTIONS:
		if kind in Catalog.SECTIONS[group]:
			section = ("Items   /   " if group in Catalog.ITEMS else "")+group
			break
	_text(content,section.to_upper()+("     ·     "+status if status else ""),12,host.GOLD)
	_text(content,kind,30,host.INK)
	_text(content,data.purpose,18,host.MINT)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation",16)
	content.add_child(columns)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation",12)
	columns.add_child(left)
	var right := VBoxContainer.new()
	right.custom_minimum_size.x = 298
	right.add_theme_constant_override("separation",8)
	columns.add_child(right)
	if data.has("use"):
		_text(left,"WHEN TO USE IT",12,host.DIM)
		_text(left,data.use,16,host.INK)
	var example := _card(left,host.DARK)
	_text(example,"ILLUSTRATIVE EXAMPLE",12,host.GOLD)
	if data.has("title"): _text(example,data.title,19,host.INK)
	_text(example,data.example,15,host.INK)
	if data.has("how"): _fold(example,"How is this built?",data.how)
	if data.editor=="planned":
		_text(left,data.support,15,host.GOLD)
	if kind=="Formulas" and self==host.library_nav.intro:
		_button(left,"Browse formula templates  ›",host.library_nav.templates)
	_text(right,"LEARN MORE",12,host.DIM)
	if data.has("compare"): _fold(right,"How does it compare?",data.compare)
	if data.has("owners"): _fold(right,"Which entries can use this?",data.owners)
	if data.editor!="planned": _fold(right,"What is supported?",data.support)
	_text(right,"RELATED CATEGORIES",12,host.DIM)
	for target in data.related:
		if not planned and Catalog.PAGES[target].state=="Planned": continue
		related[target] = _button(right,target+"   ›",link.bind(target))
	if data.editor=="catalogue": _catalogue()
	show()


func _catalogue() -> void:
	_text(content,"MODIFIER CATALOGUE",13,host.GOLD)
	_text(content,"Open an item’s Modifiers section to choose a compatible target and value. The available operations depend on the target.",15,host.INK)
	var lines := PackedStringArray()
	for op in Schema.OPS: lines.append(op+"    ·    "+EXAMPLES.get(op,"Check the target for compatible values."))
	_fold(content,"Numerical operations","\n".join(lines))
	_fold(content,"Values and ranges","Use a fixed amount such as 5, a range such as 4–10, a value scaled from another stat, or a linked formula. Inspect both ends of a range before confirming.")
	_fold(content,"Damage types and conversion",", ".join(Schema.Gear.DAMAGE)+"\nA flat addition can introduce a damage type. A percentage increase needs matching damage. Converting 20% of 100 physical damage to frost leaves 80 physical and 20 frost. Gaining it as extra damage keeps all 100 physical and adds 20 frost.")
	_fold(content,"Targets and calculations","Choose a compatible property on the item, wielder, skill or effect. Check the starting value, calculation order and final value. A missing target leaves the modifier inactive.")
