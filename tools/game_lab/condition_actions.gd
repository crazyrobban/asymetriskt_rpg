extends RefCounted
## A ticket remembers one structural edit. Undo leaves unrelated settings alone.
const C := preload("res://game_data/condition_tree.gd")
const LABELS := ["At least one","All","None","At least…","At most…","Exactly…","Between…"]


static func active(n: Dictionary) -> Array:
	return n.nodes.filter(func(child): return not child.get("disabled",false))


static func disable(ui, n: Dictionary, remove := false) -> void:
	var p: Dictionary = ui._parent(ui.root,n)
	if not p: return
	ui.undo_steps.append({"root":ui.root.uid,"parent":p.uid,"position":p.nodes.find(n),"node":n,"removed":remove,
		"was_disabled":n.get("disabled",false)})
	if remove: p.nodes.erase(n)
	else: n.disabled = true
	var items := active(p)
	ui.notice = "Requirement removed." if remove else "Requirement disabled."
	if not items and p == ui.root and p.type == "Group" and not p.get("negate",false):
		p.unrestricted = true
		ui.notice = "No restrictions remain. The owner still follows its other rules."
	elif not items:
		ui.notice = "This group has no active requirements. Restore a check or disable the group."
	elif p.op=="All":
		ui.notice = "Fewer requirements now apply."
	elif p.op=="Any":
		ui.notice = "Only the remaining alternatives can qualify."
	elif p.op=="None":
		ui.notice = "One fewer check can prevent this group from passing."
	if C.blockers(ui.book,p): ui.notice = C.blockers(ui.book,p)[0]
	ui._select(p)


static func undo(ui) -> void:
	if not ui.undo_steps: return
	var step: Dictionary = ui.undo_steps.back()
	var p := C.find(ui.root,step.parent)
	if not p or ui.root.uid!=step.root:
		ui.notice = "Return to the original group to undo."
		ui.draw()
		return
	ui.undo_steps.pop_back()
	var n: Dictionary = step.node
	if step.removed:
		if not C.find(ui.root,n.uid): p.nodes.insert(mini(step.position,p.nodes.size()),n)
	else:
		var current := C.find(ui.root,n.uid)
		if current: current.erase("disabled")
	if active(p): p.erase("unrestricted")
	ui.notice = "Restored the original requirement."
	ui._select(p)


static func restore(ui, p: Dictionary, n: Dictionary) -> void:
	n.erase("disabled")
	p.erase("unrestricted")
	ui.undo_steps = ui.undo_steps.filter(func(t): return t.node.uid!=n.uid)
	ui.notice = ""
	ui._select(n)


static func move_to(ui, n: Dictionary, target: Dictionary) -> void:
	if not ui._can_move(Vector2.ZERO,n.uid,target): return
	ui._move(Vector2.ZERO,n.uid,target)
	target.erase("unrestricted")


static func destinations(ui, n: Dictionary, target: Dictionary, result: Array) -> void:
	if n.uid==target.uid: return
	if target.has("nodes") and ui._can_move(Vector2.ZERO,n.uid,target) and target!=ui._parent(ui.root,n):
		result.append(target)
	for child in target.get("nodes",[]): destinations(ui,n,child,result)


static func combine(ui, p: Dictionary) -> void:
	var picked: Array = p.nodes.filter(func(child): return child.uid in ui.group_marks)
	if picked.size()<2: return
	var slot: int = p.nodes.find(picked[0])
	for n in picked: p.nodes.erase(n)
	var nested := C.group(ui.book,picked)
	p.nodes.insert(slot,nested)
	ui.group_marks.clear()
	ui._select(nested)


static func ungroup(ui, n: Dictionary) -> void:
	var parent: Dictionary = ui._parent(ui.root,n)
	var slot: int = parent.nodes.find(n)
	parent.nodes.remove_at(slot)
	for child in n.nodes:
		parent.nodes.insert(slot,child)
		slot += 1
	ui._select(parent)


static func relationship(ui, n: Dictionary) -> void:
	var children := active(n)
	if children.size()<=1 and n.op=="All": return
	var modes := C.COUNTS if n.type=="Group" else C.GROUPS
	ui._choose("Which must be met?",modes,n.op,func(op):
		n.op = op
		if n.type=="Group" and op not in C.GROUPS:
			n.get_or_add("min",1)
			n.get_or_add("max",maxi(1,children.size())),
		modes.map(func(mode): return LABELS[C.COUNTS.find(mode)]))
	if n.type=="Group" and n.op not in C.GROUPS:
		ui._spin("Minimum" if n.op=="Between" else "How many?",n,"min","",true)
		if n.op=="Between": ui._spin("Maximum",n,"max","",true)
	ui._label(C.relationship(n)+" of the "+str(children.size())+" enabled requirements must be met"+(" for each item." if n.type=="Collection" else "."))


static func controls(ui, n: Dictionary) -> void:
	var name := LineEdit.new()
	name.name = "GroupName"
	name.text = n.get("title","")
	name.placeholder_text = C.suggested_title(n)
	name.clear_button_enabled = true
	name.max_length = 55
	name.tooltip_text = "Optional group name. Clear it to restore the suggestion."
	name.text_changed.connect(func(t):
		if t.strip_edges(): n.title = t
		else: n.erase("title")
		ui._update())
	ui.put(ui.right,name,Rect2(18,ui.y,636,34))
	ui.y += 41
	relationship(ui,n)
	ui._action("+ Requirement",func():
		var entry: Dictionary = ui._new_test()
		entry.erase("value")
		ui.add(n,entry)
		ui._browse(entry,"left"),200).name = "NewCheck"
	ui._action("+ Group",func(): ui.add(n,C.group(ui.book)),200,228).name = "NewGroup"
	ui._action("+ Equipment",func():
		ui.add(n,C.node(ui.book,"Collection",{"op":"All","nodes":[],"subject":"Actor","collection":"Armour","count":"Any","min":1,"max":3})),214,440).name = "NewEquipment"
	ui.y += 42
	var marked := active(n).filter(func(child): return child.uid in ui.group_marks)
	if marked.size()>=2:
		ui._action("Group selected requirements  ("+str(marked.size())+")",combine.bind(ui,n)).name = "GroupSelected"
	for child in active(n):
		var inherited := C.find(ui.base,child.uid)
		var btn: Button = ui._action(C.summary(ui.book,child,false),ui._select.bind(child),530,18)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if not inherited:
			var mark: bool = child.uid in ui.group_marks
			ui._action("Selected" if mark else "Select",func():
				if child.uid in ui.group_marks: ui.group_marks.erase(child.uid)
				else: ui.group_marks.append(child.uid)
				ui.draw(),100,554)
		ui.y += 40
	var muted: Array = n.nodes.filter(func(child): return child.get("disabled",false))
	if muted:
		var key: String = "hidden_"+n.uid
		ui._action("Disabled here  ("+str(muted.size())+")",func():
			ui.folded[key] = not ui.folded.get(key,false)
			ui.draw())
		if ui.folded.get(key,false):
			for child in muted:
				ui._action("Restore  ·  "+C.summary(ui.book,child,false),restore.bind(ui,n,child))


static func actions(ui, n: Dictionary, inherited: Dictionary) -> void:
	ui._action("Duplicate",func(): ui.add(ui._parent(ui.root,n),C.fresh(ui.book,n)),200)
	ui._action("Disable",disable.bind(ui,n),200,228).name = "DisableCheck"
	if not inherited: ui._action("Remove",disable.bind(ui,n,true),214,440).name = "RemoveCheck"
	ui.y += 42
	if not ui.advanced: return
	var groups := []
	destinations(ui,n,ui.root,groups)
	if groups:
		var ids := [""]+groups.map(func(v): return v.uid)
		ui._choose("Move to group",ids,"",func(id):
			if id: move_to(ui,n,C.find(ui.root,id)),["Choose a group…"]+groups.map(func(v): return C.summary(ui.book,v,false)))
	if n.type=="Group" and not inherited:
		var p: Dictionary = ui._parent(ui.root,n)
		ui._action("Ungroup…",func():
			ui._ask("Keep the requirements without this group?",
				"These "+str(n.nodes.size())+" checks will use the parent rule ("+C.relationship(p)+"). This removes the group's own rule ("+C.relationship(n)+").",ungroup.bind(ui,n)))
