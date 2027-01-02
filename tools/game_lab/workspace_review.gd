extends RefCounted
## One review flow for the project menu, window close and external reload.
var ui
var desk
var dialog := ConfirmationDialog.new()
var closing := ConfirmationDialog.new()
var discard_all := ConfirmationDialog.new()
var body := VBoxContainer.new()
var notice: Label
var boxes := {}
var external_fields := {}
var external_mode := false
var exit_after := false
var scroll := ScrollContainer.new()


func setup(host) -> void:
	ui = host
	desk = host.desk
	ui.add_child(dialog)
	dialog.add_child(scroll)
	scroll.custom_minimum_size = Vector2(700,360)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(body)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",10)
	dialog.dialog_hide_on_ok = false
	dialog.confirmed.connect(accept)
	dialog.canceled.connect(func(): exit_after = false)
	ui.add_child(closing)
	closing.title = "Unfinished work"
	closing.get_ok_button().text = "Save and close"
	closing.add_button("Discard and close",true,"discard")
	closing.custom_action.connect(func(_key):
		closing.hide()
		discard_all.popup_centered(Vector2i(530,165)))
	closing.confirmed.connect(func(): open(true))
	ui.add_child(discard_all)
	discard_all.title = "Discard all unfinished work?"
	discard_all.dialog_text = "Unsaved edits and local components will be lost. Saved drafts remain in the project."
	discard_all.get_ok_button().text = "Discard and close"
	discard_all.confirmed.connect(func(): ui.get_tree().quit())


func line(words: String) -> Label:
	var item := Label.new()
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item.text = words
	item.add_theme_font_size_override("font_size",15)
	body.add_child(item)
	return item


func start(title: String, action: String) -> void:
	desk.empty(body)
	boxes.clear()
	external_fields.clear()
	dialog.title = title
	dialog.get_ok_button().text = action
	scroll.scroll_vertical = 0


func show_review() -> void:
	notice = line("")
	notice.add_theme_color_override("font_color",ui.GOLD)
	if not dialog.visible: dialog.popup_centered(Vector2i(746,464))


func open(quit_after := false) -> void:
	ui.get_viewport().gui_release_focus()
	exit_after = quit_after
	external_mode = false
	start("Review unfinished work","Save selected and close" if exit_after else "Save selected")
	line("Select the drafts to save. Shared definitions need an explicit selection. Publishing is separate.")
	var views: Dictionary = ui.sessions.views()
	var rows: Dictionary = ui.sessions.rows()
	for id in ui.sessions.unfinished():
		var entry: Dictionary = rows.get(id,desk.book.rows.get(id,{}))
		if not entry: continue
		var pending: bool = views.has(id) and ui.sessions.local_pending(views[id])
		var group := HBoxContainer.new()
		body.add_child(group)
		var tick := CheckBox.new()
		tick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tick.clip_text = true
		tick.text = entry.title+"   ·   "+entry.kind+("   ·   Finish local edit" if pending else "")
		tick.tooltip_text = tick.text
		tick.disabled = pending or ui.store.conflicts.has(id)
		group.add_child(tick)
		boxes[id] = tick
		if desk.book.rows.has(id):
			var resume := Button.new()
			resume.text = "Resume"
			group.add_child(resume)
			resume.pressed.connect(resume_entry.bind(id))
			var remove := Button.new()
			remove.text = "Discard…"
			group.add_child(remove)
			remove.pressed.connect(ask_discard.bind(id))
	if desk.book.npcs!=desk.baseline.npcs:
		var tick := CheckBox.new()
		tick.text = "NPC settings"
		body.add_child(tick)
		boxes["#npcs"] = tick
	if not boxes: line("No unfinished definitions.")
	show_review()


func ask_discard(id: String) -> void:
	dialog.hide()
	desk.ask("Discard changes?", "Discard "+desk.book.title(id)+" and its local edits?",ui.sessions.discard.bind(id))


func resume_entry(id: String) -> void:
	dialog.hide()
	exit_after = false
	if not desk.visible or desk.characters: ui.lab.go(2)
	ui.sessions.open(id,false)


func external() -> void:
	external_mode = true
	exit_after = false
	start("Review external changes","Reload reviewed changes")
	var local: Dictionary = ui.sessions.rows()
	for id in ui.sessions.unfinished():
		if not local.has(id) and desk.book.rows.has(id): local[id] = desk.book.rows[id]
	if not ui.store.scan(local):
		line(ui.store.issue)
		show_review()
		return
	line("Reload project changes and keep unrelated edits. Conflicting definitions stay blocked until you choose a version.")
	var combined: Dictionary = ui.store.conflicts.duplicate()
	combined.merge(ui.store.changes,true)
	if not combined: line("No changes to definitions on disk.")
	for id in combined:
		var change: Dictionary = combined[id]
		var item := line(change.after.get("title",change.before.get("title",id))+"   ·   "+change.status)
		if change.conflict:
			item.add_theme_color_override("font_color",ui.GOLD)
			var options := OptionButton.new()
			for caption in ["Decide later","Keep my unfinished version","Use project version and discard my edits"]:
				options.add_item(caption)
			external_fields[id] = options
			body.add_child(options)
			var mine: Dictionary = local.get(id,{})
			compare_fields(change.before,mine,change.after)
	show_review()


func compare_fields(original: Dictionary, mine: Dictionary, project: Dictionary, prefix := "") -> void:
	var fields := original.duplicate()
	fields.merge(mine)
	fields.merge(project)
	for key in fields:
		if not prefix and key in ["uuid","modified","created"]: continue
		var old = original.get(key)
		var edited = mine.get(key)
		var fresh = project.get(key)
		if old==edited and old==fresh: continue
		var label: String = prefix+str(key).capitalize()
		if not prefix and key in ["fields","entries","local_entries"] and fields[key] is Dictionary:
			compare_fields(original.get(key,{}),mine.get(key,{}),project.get(key,{}),label+" · ")
			continue
		line(label+"\nOriginal    "+ui.support.describe(old)+"\nMine    "+ui.support.describe(edited)+"\nProject    "+ui.support.describe(fresh))


func accept() -> void:
	if external_mode:
		var decisions := {}
		for key in external_fields:
			decisions[key] = ["later","mine","disk"][external_fields[key].selected]
		if "disk" in decisions.values():
			dialog.hide()
			desk.ask("Discard the selected edits?", "Use the project versions for the entries marked for discard?",reload_changes.bind(decisions))
		else: reload_changes(decisions)
		return
	var ids := []
	for id in boxes:
		if boxes[id].button_pressed and id!="#npcs": ids.append(id)
	var npc: bool = boxes.has("#npcs") and boxes["#npcs"].button_pressed
	if not ids and not npc:
		notice.text = "Select at least one draft or resume an unfinished component."
		return
	if not ui.save_ids(ids,false,npc):
		notice.text = ui.feedback
		return
	dialog.hide()
	if exit_after: close_requested()


func reload_changes(decisions: Dictionary) -> void:
	var local: Dictionary = ui.store.edits()
	for id in ui.sessions.unfinished():
		if not local.has(id) and desk.book.rows.has(id): local[id] = desk.book.rows[id]
	if not ui.store.merge_external(local,decisions):
		notice.text = ui.store.issue
		if not dialog.visible: dialog.popup_centered(Vector2i(746,464))
		return
	dialog.hide()
	for id in decisions:
		if decisions[id]=="disk": ui.sessions.discard(id)
	ui.sessions.rebase()
	desk.redraw_all()
	ui.refresh(true)
	ui.notify_user("Reloaded. "+str(ui.store.conflicts.size())+" conflicts remain.")


func close_requested() -> void:
	ui.get_viewport().gui_release_focus()
	if ui.lab.beta.visible and ui.lab.beta.unsaved:
		ui.lab.beta._guard(close_requested)
		return
	if ui.blocked() or dialog.visible:
		desk.ask("Finish the open editor","Finish or cancel the open form before closing Game Lab.",func(): pass)
		return
	var names := []
	for id in ui.sessions.unfinished(): names.append(desk.book.title(id))
	if desk.book.npcs!=desk.baseline.npcs: names.append("NPC settings")
	if not names:
		ui.get_tree().quit()
		return
	closing.dialog_text = "Closing without saving permanently discards these edits.\n\n"+", ".join(names)
	closing.popup_centered(Vector2i(630,210))
