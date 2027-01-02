extends RefCounted
const Book := preload("res://game_data/library.gd")
const Tags := Book.Tags
var expanded := false
var disabled_open := false


func library(d) -> void:
	var book: Book = d.book
	var id: String = d.selected
	var fields := book.values(id)
	var groups := Tags.categories(book)
	d.label(d.body, Rect2(18,d.y,130,34), "Category", 15)
	d.options(d.body, Rect2(145,d.y,224,34), groups, groups.find(fields.category), func(i):
		book.checkpoint()
		book.edit_field(id, "category", groups[i])
		d.redraw_all())
	var name := LineEdit.new()
	name.max_length = 48
	name.placeholder_text = "New category"
	d.put(d.body, name, Rect2(377,d.y,183,34))
	d.btn(566, 89, "Create", func():
		var value := name.text.strip_edges()
		if not value: return
		book.checkpoint()
		book.edit_field(id, "category", value)
		d.redraw_all())
	d.btn(660,119,"Rename all",func():
		var value := name.text.strip_edges()
		if not value: return
		var affected := book.ids("Tags").filter(func(t): return book.values(t).category == fields.category)
		d.ask("Rename category?", "Move %d tags to %s. Save all after review." % [affected.size(), value], func():
			book.checkpoint()
			for tag in affected: book.edit_field(tag, "category", value)
			d.redraw_all()))
	d.y += 44
	var allowed := Array(fields.applies_to.split(",", false))
	d.btn(15, 755, ("− " if expanded else "+ ") + ("All supported entries can use this tag." if not allowed else "Applicable to " + ", ".join(allowed)), func():
		expanded = not expanded
		d.details()).clip_text = true
	d.y += 40
	if expanded:
		var index := 0
		for k in Book.S.KINDS:
			if not book.properties(k).has("tags"): continue
			var btn = d.btn(16 + 188*(index%4), 181, k, func():
				book.checkpoint()
				if k in allowed: allowed.erase(k)
				else: allowed.append(k)
				book.edit_field(id, "applies_to", ",".join(allowed))
				d.details())
			d.tint(btn, k in allowed)
			index += 1
			if index % 4 == 0: d.y += 38
		if index % 4: d.y += 38
	var refs := book.references(id)
	d.label(d.body, Rect2(18,d.y,420,34), "Used by %d definitions" % refs.size(), 16, d.MINT)
	d.btn(460, 310, "Merge and replace links…", func():
		d.pick("Keep which tag?", book.ids("Tags").filter(func(t): return t != id), func(next): merge(d, id, next)))
	d.y += 42
	for ref in refs:
		d.btn(16, 750, book.title(ref) + "   ·   " + book.rows[ref].kind, d.jump.bind(ref))
		d.y += 39


func merge(d, old: String, next: String) -> void:
	var book: Book = d.book
	var preview := Tags.preview(book, old, next)
	if preview.error:
		d.refresh_status(preview.error)
		return
	var prompt := "Replace %s with %s and remove the old tag from the draft?\n" % [book.title(old), book.title(next)]
	prompt += "Changes in " + ", ".join(preview.affected.map(book.title)) + "\nReview the draft before saving. Published data stays unchanged."
	d.ask("Merge tags", prompt, func():
		book.checkpoint()
		book.install(preview.state)
		d.jump(next)
		d.refresh_status("Merged in draft. Review and Save all, or Undo."))


func assignments(d) -> void:
	var book: Book = d.book
	var id: String = d.selected
	var row: Dictionary = book.rows[id]
	if row.kind in ["Weapons", "Weapon types"]:
		d.field("material", book.properties(row.kind).material, book.values(id).material, book.inherited(id,"material"), book.customised(id,"material"))
	var state := Book.Entries.resolve(book,id,"tags")
	var selected: bool = Book.Entries.rule(row,"tags").get("selected",false)
	d.label(d.body, Rect2(16,d.y,228,34), "%d tags · %d disabled" % [state.ids.size(), state.disabled.size()], 16, d.MINT)
	if not row.fields.has("tags"):
		d.options(d.body, Rect2(245,d.y,190,34), ["Inherit all", "Selected only"], int(selected), func(i):
			book.checkpoint()
			Book.Entries.set_selected(book,id,"tags",i == 1)
			d.details())
	d.btn(449,160,"+ Tag",func():
		var local: Array = row.fields.get("tags",Book.Entries.rule(row,"tags").get("add",[]))
		d.pick("Choose a tag", Tags.candidates(book,row.kind).filter(func(t): return t not in local),func(t):
			book.checkpoint()
			if t in state.ids:
				var changes := Book.Entries.rule(row,"tags")
				changes.get_or_add("add",[]).append(t)
				Book.Entries._store(row,"tags",changes)
			else: book.edit_field(id,"tags",state.ids + [t])
			d.details()))
	d.btn(615,156,"Reset tags",func():
		book.checkpoint()
		book.reset_field(id,"tags")
		d.details()).disabled = not book.customised(id,"tags")
	d.y += 45
	if row.fields.has("tags"): d.info("These tags replace the inherited list. Reset tags to follow the parent again.")
	for grant in state.active + (state.disabled if disabled_open else []):
		var off: bool = grant in state.disabled
		var own: bool = grant.source == id
		d.btn(18,306,book.title(grant.id),d.jump.bind(grant.id))
		d.label(d.body, Rect2(340,d.y,284,34), "Local" if own else book.title(grant.source),14,d.DIM)
		d.btn(630,140,"Remove" if own else ("Enable" if off else "Disable"),func():
			book.checkpoint()
			if own: book.edit_field(id,"tags",state.ids.filter(func(t): return t != grant.id))
			else: Book.Entries.enable(book,id,"tags",grant.source,grant.id,off)
			d.details())
		d.y += 40
	if state.disabled:
		d.btn(18,750,("Hide" if disabled_open else "Show") + " disabled (%d)" % state.disabled.size(),func():
			disabled_open = not disabled_open
			d.details())
		d.y += 40
