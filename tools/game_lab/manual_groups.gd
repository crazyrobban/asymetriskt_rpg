extends RefCounted
## Edits from the entity side are explicitly confirmed against the shared group.
## Editing the group itself uses the ordinary definition draft and Undo history.
static func change(d, group: String, id: String, include: bool, shared := false) -> void:
	var book = d.book
	var apply := func():
		if not book.Selections.set_member(book,group,id,include): return
		if shared:
			if not d.save_edits([group],false,true):
				book.travel(true)
				book.future.clear()
		d.details()
		d.refresh_status("Group updated. Save the draft to keep it." if not shared else ("Saved shared group." if not book.error else book.error))
	if not shared:
		apply.call()
		return
	var action: String = "Add "+book.title(id)+" to " if include else "Remove "+book.title(id)+" from "
	d.ask("Save shared group?",action+book.title(group)+"? This saves this group’s draft and affects %d referencing definitions. Publishing is separate." % book.references(group).size(),apply)


static func page(d) -> void:
	var book = d.book
	var key: String = d.selected
	var data: Dictionary = book.values(key)
	var kinds: Array = book.properties("Groups").member_type.choices
	var refs: Array = book.references(key)
	d.info("Choose the members yourself. Changes apply to everyone using this group.",d.MINT)
	d.label(d.body,Rect2(16,d.y,135,34),"Member type",14)
	var pick: OptionButton = d.options(d.body,Rect2(154,d.y,259,34),kinds,kinds.find(data.member_type),func(i):
		book.checkpoint()
		book.edit_field(key,"member_type",kinds[i])
		d.details())
	pick.name = "MemberType"
	pick.disabled = not data.members.is_empty() or not refs.is_empty()
	if pick.disabled: pick.tooltip_text = "Remove all members and references before changing the type."
	d.btn(432,330,"Used by %d " % refs.size()+("definition" if refs.size()==1 else "definitions"),d.jump.bind(key,"References"))
	d.y += 44
	var description := LineEdit.new()
	description.placeholder_text = "What is this group for? (optional)"
	description.text = data.description
	description.max_length = 220
	description.name = "GroupDescription"
	d.put(d.body,description,Rect2(16,d.y,746,36))
	description.text_changed.connect(func(words):
		if not description.has_meta("started"):
			book.checkpoint()
			description.set_meta("started",true)
		book.edit_field(key,"description",words)
		d.refresh_status("Description changed. Save the draft to keep it."))
	d.y += 54
	d.label(d.body,Rect2(16,d.y,420,34),"MEMBERS    ·    "+str(data.members.size()),13,d.GOLD)
	var available: Array = book.ids(data.member_type).filter(func(id): return book.rows[id].uuid not in data.members)
	d.btn(552,210,"+ Add member",func():
		d.pick("Add to "+book.title(key),available,func(id): change(d,key,id,true))).name = "AddMember"
	d.y += 44
	for uuid in data.members:
		var id: String = book.Targets.name_for(book,uuid)
		d.btn(16,606,book.title(id),d.jump.bind(id))
		d.btn(634,128,"Remove",change.bind(d,key,id,false))
		d.y += 39
	if not data.members: d.info("This group is empty. Choose Add member to include a "+data.member_type.to_lower().trim_suffix("s")+".")
	d.info("Only the selected definitions belong. Tags and new definitions never add members automatically.")


static func memberships(d) -> void:
	var book = d.book
	var key: String = d.selected
	var ids: Array = book.Selections.groups_for(book,d.category)
	var current: Array = ids.filter(func(k): return book.rows[key].uuid in book.values(k).members)
	var available: Array = ids.filter(func(k): return k not in current)
	d.label(d.body,Rect2(16,d.y,477,34),"Manual groups    ·    "+str(current.size()),16,d.MINT)
	d.btn(550,210,"+ Add to group",func():
		if not available:
			d.refresh_status("Create a group for "+d.category.to_lower()+" under Game Data → Groups first.")
			return
		d.pick("Choose a shared group",available,func(group): change(d,group,key,true,true))).name = "AddToGroup"
	d.y += 40
	for group in current:
		d.btn(16,606,book.title(group),d.jump.bind(group))
		d.btn(634,128,"Remove",change.bind(d,group,key,false,true))
		d.y += 39
	d.info("Membership is stored on the shared group. You will be asked before saving it.")
