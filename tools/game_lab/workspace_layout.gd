extends RefCounted
const Conditions := preload("res://tools/game_lab/condition_editor.gd")
const Builder := preload("res://tools/game_lab/weapon_builder.gd")
## Existing forms retain their controls and focus. Reflow them within the shared
## content rectangle. Compact panes switch views without rebuilding the draft.
var ui
var desk
var contents := {}
var last_key := ""
var narrow := false
var focus_mode := -1
var menu_closed := false
var guide_closed := false
var preview_only := false


func setup(host) -> void:
	ui = host
	desk = host.desk


func place(node: Control,x: float,y: float,w: float,h: float) -> void:
	node.position = Vector2(x,y)
	node.size = Vector2(w,h)


func arrange() -> void:
	if not desk or not ui.ready_for_input: return
	var nav = desk.library_nav
	var active: bool = not desk.characters and not nav.choosing() and desk.selected!=""
	var form = ui.sessions.form()
	var embedded: bool = desk.weapon_nav.active
	ui.bar.visible = active
	ui.footer.visible = active and not form
	ui.support.box.visible = active and ui.support.current!=""
	desk.inspector.visible = not nav.choosing() and not embedded and not form
	desk.selection_actions.visible = not nav.choosing() and not embedded and not form
	desk.inspector.scale = Vector2.ONE
	if not active:
		if desk.characters:
			desk.inspector.position.y = 56
			desk.guidance.position.y = 56
			desk.guidance.size = Vector2(465,602)
			desk.guidance.get_child(0).size = desk.guidance.size
			desk.guidance.get_node("Tip").position.y = 400
		else: desk.guidance.hide()
		return
	var x: int = nav.content_left
	var end := 1278
	var available := end-x
	ui.position_bar(x,available)
	if ui.support.box.visible:
		var min_width := 700 if form else (636 if embedded else 811)
		var room := available-min_width
		narrow = room<315
		var width := available if ui.support.expanded or narrow else mini(371,room-4)
		place(ui.support.box,end-width,127, width,529)
		if width<available: end -= width+4
	var b = ui.lab.builder
	if embedded:
		b.stage.visible = not form
		if not form: weapon(b,x,end)
	if form:
		desk.guidance.hide()
		form.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if form is Conditions: condition(form,x,end)
		else: modifier(form,x,end)
	elif not embedded:
		place(desk.inspector,x,127,811,602)
		desk.inspector.scale.y = 0.88
		desk.guidance.visible = end-x>=1010 and not guide_closed
		if desk.guidance.visible:
			place(desk.guidance,x+815,127,end-x-815,530)
			desk.guidance.get_child(0).size = desk.guidance.size
			desk.focused.size.x = desk.guidance.size.x-26
			desk.guidance.get_node("Tip").size.x = desk.focused.size.x
			desk.guidance.get_node("Tip").position.y = 339


func weapon(b, x: int, end: int) -> void:
	b.top_bar.hide()
	b.menu.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	b.heading.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.scope.shared_button.clip_text = true
	b.scope.badge.hide()
	b.scope.detail.hide()
	b.scope.info_button.hide()
	desk.guidance.hide()
	var w := end-x
	var menu: int = 0 if menu_closed or w<794 else mini(215,w-638)
	var start := x+menu+4
	var guide: bool = end-start>=970 and not guide_closed
	b.guide.visible = guide
	if guide:
		end -= 351
		place(b.guide,end+6,127,338,564)
		b.guide.scale.y = 0.935
	for node in [b.menu_panel,b.menu,b.scope.shared_button]: node.visible = menu>0
	if menu:
		place(b.menu_panel,x,127,menu,530)
		place(b.menu,x+3,132,menu-6,471)
		b.fit_menu()
		place(b.scope.shared_button,x+5,609,menu-10,40)
	var mid := int((start+end-624)/2.0)
	place(b.body_panel,start,127,end-start,530)
	b.step_label.hide()
	place(b.heading,mid+10,131,447,38)
	place(b.scroll,mid,175,624,477)
	var button = desk.weapon_nav.guide_button
	place(button,end-152,130,140,36)
	button.visible = not guide or desk.weapon_nav.previous_mode>=0
	button.text = "Restore panels" if desk.weapon_nav.previous_mode>=0 else "Field guide  ›"
	if ui.support.box.visible:
		button.visible = false
	b.next_button.text = "Save draft"


func condition(c, x: int, end: int) -> void:
	var w := end-x
	c.narrow_workspace = w<1125
	var tree: bool = c.narrow_workspace and c.tree_only
	var two: bool = not c.narrow_workspace and not c.compact
	c.backdrop.hide()
	c.header_panel.show()
	c.title_label.hide()
	c.left_panel.visible = two or tree
	c.left_scroll.visible = two or tree
	c.right_scroll.visible = not tree
	c.right_panel.visible = not tree
	place(c.header_panel,x,127,w,43)
	place(c.heading,x+10,127,w-342,42)
	place(c.preview_button,end-326,130,155,36)
	place(c.size_button,end-162,130,154,36)
	c.size_button.text = "Compact view" if two else "Expand editor"
	if c.narrow_workspace: c.size_button.text = "Edit details" if tree else "Requirements"
	var side := 503 if two else 0
	place(c.left_panel,x,171,w if tree else side,432)
	place(c.left_scroll,x,171,541,432)
	c.left_scroll.scale.x = 0.922
	var mid: int = x+side+maxi(0,(w-side-694)/2)
	place(c.right_panel,x+side,171,w-side,432)
	place(c.right_scroll,mid,171,694,432)
	place(c.summary,x+10,604,w-18,53)
	place(c.footer_panel,0,660,1280,60)
	place(c.message,16,660,674,57)
	place(c.review_button,14,672,520,36)
	place(c.cancel_button,697,671,114,39)
	place(c.apply_button,818,671,224,39)
	var shared: bool = not c.field and not c.scope_note and not c.parents
	c.workspace_apply = ui.save_active if shared else Callable()
	if not c.parents:
		c.apply_button.text = "Save draft" if shared else "Apply to "+desk.book.title(desk.selected)
		c.apply_button.clip_text = true
		c.apply_button.tooltip_text = c.apply_button.text
	ui.footer.visible = shared
	ui.footer_buttons(shared,true)


func modifier(m, x: int, end: int) -> void:
	var w := end-x
	var two := w>=1128
	for node in m.get_children():
		if node is Panel or node is Label: node.hide()
	m.heading.show()
	m.summary.show()
	place(m.heading,x+10,127,w-221,38)
	var toggle = m.get_node_or_null("SwitchPane")
	if not toggle:
		toggle = ui.button(m,Rect2(),"",func():
			preview_only = not preview_only
			arrange())
		toggle.name = "SwitchPane"
	toggle.visible = not two
	toggle.text = "Back to editing" if preview_only else "Calculation"
	place(toggle,end-180,128,172,35)
	m.scroll.visible = two or not preview_only
	place(m.scroll,x+7,168,575,479)
	m.preview.visible = two or preview_only
	var edge := x+577 if two else x+8
	place(m.preview,edge,168,573,156)
	for node in m.get_children():
		if node is ScrollContainer and node!=m.scroll:
			node.visible = m.preview.visible
			place(node,edge,327,573,320)
		if node is Button and node.text=="Cancel": place(node,903,670,120,40)
	place(m.summary,12,660,875,59)
	place(m.apply_button,1030,670,237,40)
	m.apply_button.text = "Apply to "+desk.book.title(desk.selected)
	m.apply_button.clip_text = true
