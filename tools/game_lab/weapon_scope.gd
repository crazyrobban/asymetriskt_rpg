extends RefCounted
## A weapon draft can contain several shared edits. Keep the current owner
## separate from the set of records that the outer Save will commit.
const HELP := {
	"Override": "Change one value here. Other values still follow their source. Restore inherited to follow the source again.",
	"Local copy": "Copy the current rules into this weapon or type. Future changes to the shared table will no longer update this copy.",
	"Local effect": "The effect belongs to the trait. Every weapon using that trait can receive it. For one weapon, create a variant of the trait first.",
	"Create a variant": "Create a separate reusable trait from the values shown here and use it in place of the original. Other weapons keep the original. Linked effects can still be shared.",
	"Replace": "Use a different existing trait here. The original trait and its other assignments stay unchanged.",
	"Restore inherited": "Remove your change and follow the source again, including future updates.",
	"Edit shared definition": "Change the source for everyone who uses it. Linked definitions can inherit changes directly or indirectly. Overrides may keep their own values."
}

var badge: Label
var detail: Label
var shared_button: Button
var pending_names := []
var save_label := ""
var users := {}
var explanation: AcceptDialog


func setup(ui) -> void:
	if ui.is_type: index_links(ui.work)
	save_label = "Apply to draft" if ui.nested_type else ui.next_button.text
	ui.step_label.size.x = 480
	ui.step_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	ui.step_label.tooltip_text = ui.step_label.text
	badge = ui.label(ui.stage,Rect2(650,3,510,29),"",15,ui.MINT)
	detail = ui.label(ui.stage,Rect2(650,31,510,25),"",13,ui.DIM)
	for item in [badge,detail]:
		item.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		item.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	ui.button(ui.stage,Rect2(1175,12,85,38),"Scope ?",explain.bind(""))
	ui.menu.size.y = 490
	shared_button = ui.button(ui.stage,Rect2(24,587,219,38),"Shared definitions   ›",toggle.bind(ui))
	shared_button.add_theme_color_override("font_color",ui.GOLD)
	shared_button.tooltip_text = "Inspect the sources used by this draft. Opening a definition won’t change it."
	explanation = AcceptDialog.new()
	ui.stage.add_child(explanation)


func toggle(ui) -> void:
	if ui.group == "Shared definitions": ui._return_page()
	else: ui._enter("Shared definitions")


func explain(topic: String) -> void:
	explanation.title = topic if topic else "What am I changing?"
	var parts := PackedStringArray()
	if not topic:
		parts.append(badge.text+"\n"+detail.text)
		if pending_names: parts.append("Also saved with this draft\n"+", ".join(pending_names))
		parts.append("Cancel discards the entire draft, including shared changes.")
	if topic: parts.append(HELP[topic])
	else:
		parts.append("Local changes stay on this weapon. Shared changes can affect other definitions. View only lets you inspect a source safely.")
		for key in ["Override","Local copy","Create a variant","Replace","Restore inherited","Edit shared definition"]:
			parts.append(key+"\n"+HELP[key])
	explanation.dialog_text = "\n\n".join(parts)
	explanation.dialog_autowrap = true
	explanation.popup_centered(Vector2i(760,190 if topic else 660))


func info(ui, x: int, topic: String) -> void:
	var b: Button = ui._action("?",x,35,explain.bind(ui,topic))
	b.tooltip_text = topic+"\n"+HELP[topic]
	b.accessibility_name = "About "+topic


func pending(ui) -> void:
	pending_names.clear()
	for k in ui.work.rows:
		if k != ui.id and ui.live.rows.get(k) != ui.work.rows[k]:
			pending_names.append(ui.ModifierNames.title(ui.work,k))
	ui.next_button.text = save_label
	if pending_names:
		ui.next_button.text += " + %d shared" % pending_names.size()
	shared_button.text = "Shared definitions   ›" if not pending_names else "Shared definitions   • %d" % pending_names.size()
	refresh(ui)


func owner(ui, key: String) -> String:
	return ui.Book.Local.owner_of(ui.work,key) if key.begins_with("@") else key


func refresh(ui) -> void:
	if ui.group=="Shared definitions": shared_button.text = "‹   Back to previous page"
	var target: String = ui.id
	var mode := "EDITING"
	var reading: bool = ui.group in ["Definition","Shared definitions"]
	if ui.group in ["Definition","Edit definition","Edit trait","New effect","Materials"] and ui.linked:
		target = owner(ui,ui.linked)
	var shared: bool = target != ui.id or ui.is_type
	if reading: mode = "VIEW ONLY"
	elif ui.group in ["New trait","Create a variant"] or (ui.group=="Materials" and not ui.linked):
		mode = "CREATING"
		shared = true
	elif shared and not ui.live.rows.has(target): mode = "NEW"
	var subject: String = ui.ModifierNames.title(ui.work,target) if target else ""
	if mode=="CREATING": subject = "Material" if ui.group=="Materials" else "Trait"
	if ui.group=="Shared definitions": subject = "Shared definitions"
	elif shared: subject = "Shared   ·   "+subject
	else: subject = "Local   ·   "+(subject if subject else "New weapon")
	badge.text = mode+"     /     "+subject
	badge.tooltip_text = badge.text
	badge.add_theme_color_override("font_color",ui.GOLD if shared or reading else ui.MINT)
	var hint := "Changes here belong to this weapon."
	if ui.group=="Shared definitions": hint = "Select a definition to inspect it."
	elif mode=="CREATING": hint = "Creates a reusable definition when you save the draft."
	elif shared:
		hint = count_text(target)+"   ·   Changes can affect other definitions."
		if ui.linked.begins_with("@"): hint = "Stored inside this shared definition   ·   "+count_text(target)
	elif reading: hint = "Inspecting a local entry."
	if pending_names:
		hint = (count_text(target)+"   ·   " if shared and mode in ["EDITING","NEW"] else "")+"Pending   ·   "+", ".join(pending_names)
	detail.text = hint
	detail.tooltip_text = hint
	detail.add_theme_color_override("font_color",ui.GOLD if pending_names else ui.DIM)


# Build the reverse graph once per inspection. Count each possible user
# once even if two paths reach it, or references form a cycle.
func index_links(book) -> void:
	users.clear()
	for k in book.rows:
		for ref in book.links(k):
			if not users.has(ref): users[ref] = []
			users[ref].append(k)


func linked_users(target: String) -> Array:
	var seen := {target:true}
	var result := []
	var queue := [target]
	while queue:
		var current = queue.pop_back()
		for k in users.get(current,[]):
			if seen.has(k): continue
			seen[k] = true
			result.append(k)
			queue.append(k)
	return result


func count_text(target: String) -> String:
	var n := linked_users(target).size()
	return "%d linked definition%s" % [n,"" if n==1 else "s"]


func directory(ui) -> void:
	ui._back_row()
	ui._help("Shared definitions","Choose a source to inspect it. You can return without losing your weapon changes.",
		"The count includes direct and indirect links. Some users may have their own overrides.",
		"Use a local value or a trait variant when the change belongs to this weapon.")
	index_links(ui.work)
	var keys := [ui.id]
	for k in ui.work.rows:
		if k != ui.id and ui.live.rows.get(k) != ui.work.rows[k]: keys.append(k)
	var i := 0
	while i < keys.size():
		var key = keys[i]
		i += 1
		if key != ui.id and ui.work.rows[key].kind not in ["Weapon types","Traits","Skills","Movesets","Materials"]: continue
		for ref in ui.work.links(key):
			if ui.work.rows.has(ref) and ref not in keys: keys.append(ref)
	keys.erase(ui.id)
	if not keys: ui._line("No shared definitions are linked to this draft.")
	for k in keys:
		var changed: bool = ui.live.rows.get(k) != ui.work.rows[k]
		var caption: String = ("•  " if changed else "") + ui.ModifierNames.title(ui.work,k) + "   /   " + ui.work.rows[k].kind
		var b: Button = ui._action(caption,10,363,ui._enter.bind("Definition",k),"inspect_"+k)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		ui.label(ui.body,Rect2(383,ui.y,210,34),count_text(k),13,ui.GOLD)
		ui.y += 41

func preview(ui, key: String) -> void:
	var kind: String = ui.work.record(key).kind
	var target := owner(ui,key)
	var local: bool = target == ui.id and not ui.is_type
	index_links(ui.work)
	var refs := linked_users(target)
	var names := ", ".join(refs.slice(0,5).map(ui.work.title))
	if refs.size()>5: names += " and %d more" % (refs.size()-5)
	var summary := count_text(target)
	if names: summary += "   ·   "+names
	ui._help(kind+"   /   View only","Back returns to your draft without losing changes.",
		"Linked definitions may use this source directly or through other definitions. Some values may be overridden.",
		"Changes stay in the draft until you save it.")
	if key.begins_with("@"): ui._line("Stored inside "+ui.work.title(target),ui.MINT if local else ui.GOLD)
	if not local: ui._line(summary,ui.GOLD)
	if kind=="Proficiency":
		for level in ui.work.rows[key].get("levels",[]):
			ui._line("%s   ·   %s points" % [level.name,level.score])
	if kind not in ["Traits","Materials","Effects","Modifiers","Triggers","Skills","Conditions","Proficiency","Weapon types"] or key==ui.id:
		ui._line("Inspect the values below. The full editor is in Game Data.")
		return
	if local:
		ui._action("Edit local entry",10,225,edit.bind(ui,key),"edit_local")
	else:
		ui._action("Edit shared definition…",10,230,func():
			ui._confirm("Edit shared definition?",
				"Changes to "+ui.ModifierNames.title(ui.work,target)+" can affect other definitions.\n"+summary+"\n\nSave the original draft to keep these edits.",
				edit.bind(ui,key)),"edit_shared")
		info(ui,250,"Edit shared definition")
	ui.y += 46


func edit(ui, key: String) -> void:
	match ui.work.record(key).kind:
		"Traits": ui._enter("Edit trait",key)
		"Proficiency": ui._edit_rules(key)
		"Conditions": ui._edit_rule(key)
		"Weapon types":
			# Apply only to the outer private book. The original editor owns
			# the single project save, undo checkpoint and cancellation.
			var child = ui.get_script().new()
			child.name = "TypeEditor"
			child.nested_type = true
			ui.put(ui,child,Rect2(0,0,1280,720))
			ui.stage.hide()
			child.applied.connect(func(_key): ui._refresh())
			child.visibility_changed.connect(func():
				if child.visible: return
				ui.stage.show()
				child.queue_free())
			child.start(ui.work,"Weapon types",key)
		_: ui._enter("Edit definition",key)
