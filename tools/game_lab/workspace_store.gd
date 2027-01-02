extends RefCounted
## Only the selected owners cross the disk boundary. UI sessions and sample inputs
## are never encoded. Keep the existing project store's compare-before-write guard.
const Book := preload("res://game_data/library.gd")
const Reviews := preload("res://tools/game_lab/definition_reviews.gd")
var desk
var conflicts := {}
var incoming: Book
var changes := {}
var issue := ""
var review_needed := false


func setup(source) -> void:
	desk = source


func clone(state: Dictionary) -> Book:
	var copy := Book.new(false)
	copy.install(state.duplicate(true))
	copy.check_npcs = desk.book.check_npcs
	return copy


func edits() -> Dictionary:
	var result := {}
	if desk.book.bound!=desk.baseline.bound:
		var owner: String = desk.book.bound if desk.book.bound else desk.baseline.bound
		if desk.book.rows.has(owner): result[owner] = desk.book.rows[owner]
	for id in desk.book.rows:
		if desk.book.rows[id] != desk.baseline.rows.get(id): result[id] = desk.book.rows[id]
	return result


func prepare(selected: Dictionary) -> Book:
	issue = ""
	var candidate := clone(desk.baseline)
	for id in selected:
		var row: Dictionary = selected[id]
		if conflicts.has(id):
			issue = "Resolve the external changes to "+row.title+" before saving."
			return null
		if candidate.rows.has(id) and candidate.rows[id].uuid != row.uuid:
			issue = "Another definition uses this name. Review the project before saving."
			return null
		candidate.rows[id] = row.duplicate(true)
	if desk.book.bound in selected or (not desk.book.bound and candidate.bound in selected):
		candidate.bound = desk.book.bound
	for id in selected:
		for key in candidate.links(id):
			if key and not candidate.rows.has(key):
				if desk.book.rows.has(key) and Book.Owners.builtin(desk.book,key):
					candidate.rows[key] = desk.book.rows[key].duplicate(true)
					continue
				issue = "Save "+desk.book.title(key)+" first or include it in Save selected."
				return null
	issue = candidate.validate(true,true)
	if issue: return null
	candidate.store = desk.book.store
	return candidate


func outstanding(book: Book, id: String, recursive := false) -> Array:
	var result := []
	var queue := [id]
	var seen := {}
	while queue:
		var key: String = queue.pop_front()
		if seen.has(key) or not book.rows.has(key): continue
		seen[key] = true
		if conflicts.has(key): result.append("Resolve the project conflict for "+book.title(key)+".")
		var row: Dictionary = book.rows[key].duplicate()
		row.internal_name = key
		for problem in Reviews.describe(book,row).missing:
			var line: String = (book.title(key)+" · " if key!=id else "")+str(problem)
			if not line in result: result.append(line)
		if recursive: queue.append_array(book.links(key))
	return result


func save(selected: Dictionary, complete := false, include_npcs := false) -> bool:
	var candidate := prepare(selected)
	if not candidate: return false
	if include_npcs: candidate.npcs = desk.book.npcs.duplicate(true)
	if complete:
		for id in selected:
			var missing := outstanding(candidate,id,true)
			if missing:
				issue = "Still incomplete. "+missing[0]
				return false
	if not desk._commit(candidate):
		issue = desk.book.error
		return false
	for id in selected: desk.book.rows[id] = desk.baseline.rows[id].duplicate(true)
	if include_npcs: desk.book.npcs = candidate.npcs.duplicate(true)
	if complete:
		var selection := {}
		for id in selected:
			var uuid: String = desk.baseline.rows[id].uuid
			var report: Dictionary = desk.publication.service.inspection(uuid)
			if report.missing:
				issue = "Draft saved. "+report.missing[0]
				return false
			if report.pending: selection[uuid] = report.pending
		if selection: issue = desk.publication.service.approve(selection)
		if issue:
			issue = "Draft saved. Confirmation failed. "+issue
			return false
	return true


func detect() -> bool:
	var store = desk.book.store
	if not store is Book.Project or not store._path: return false
	review_needed = not store.current()
	return review_needed


func scan(local: Dictionary) -> bool:
	issue = ""
	changes.clear()
	incoming = Book.new(false)
	incoming.check_npcs = desk.book.check_npcs
	if not incoming.read_file(desk.library_path):
		issue = incoming.error
		incoming = null
		return false
	var old_ids := {}
	var new_ids := {}
	for id in desk.baseline.rows: old_ids[desk.baseline.rows[id].uuid] = id
	for id in incoming.rows: new_ids[incoming.rows[id].uuid] = id
	var union := old_ids.duplicate()
	union.merge(new_ids)
	for uuid in union:
		var old: String = old_ids.get(uuid,"")
		var next: String = new_ids.get(uuid,"")
		var prior: Dictionary = desk.baseline.rows.get(old,{})
		var updated: Dictionary = incoming.rows.get(next,{})
		if prior==updated and old==next: continue
		var status := "Changed"
		if not old: status = "Added"
		elif not next: status = "Deleted"
		elif old!=next or prior.title!=updated.title: status = "Renamed"
		var key: String = old if old else next
		changes[key] = {"before":prior,"after":updated,"status":status,"next":next,
			"conflict":local.has(key) or (next!="" and local.has(next))}
	return true


func merge_external(local: Dictionary, choices: Dictionary) -> bool:
	# choices are per definition. Unresolved collisions remain in memory only.
	issue = ""
	if not incoming or not incoming.store.current():
		issue = "Project changed again. Review it again before reloading."
		return false
	var base := incoming.snapshot()
	var candidate := clone(base)
	var blocked := conflicts.duplicate(true)
	for key in local:
		if choices.get(key)=="disk":
			blocked.erase(key)
			continue
		if choices.get(key)=="mine": blocked.erase(key)
		if changes.has(key) and changes[key].conflict:
			var info: Dictionary = changes[key]
			if info.next!=key or not candidate.rows.has(key) or local[key].uuid!=candidate.rows[key].uuid:
				issue = "The original entry was removed or moved. Keep working here or explicitly choose the project version."
				return false
			if choices.get(key)=="mine": blocked.erase(key)
			else: blocked[key] = info
		candidate.rows[key] = local[key].duplicate(true)
	if desk.book.npcs!=desk.baseline.npcs:
		if base.npcs!=desk.baseline.npcs:
			issue = "NPC settings changed on both sides. Resolve those edits before reloading."
			return false
		candidate.npcs = desk.book.npcs.duplicate(true)
	if desk.book.bound!=desk.baseline.bound:
		if base.bound!=desk.baseline.bound:
			issue = "The default weapon changed on both sides. Resolve it before reloading."
			return false
		candidate.bound = desk.book.bound
	issue = candidate.validate(true,true)
	if issue: return false
	# All validation precedes installation. Rebase compatible undo snapshots only.
	for stack in [desk.book.past,desk.book.future]:
		for i in range(stack.size()-1,-1,-1):
			var snapshot: Dictionary = stack[i]
			var safe: bool = snapshot.npcs==desk.baseline.npcs and snapshot.bound==desk.baseline.bound
			for key in changes:
				if snapshot.rows.get(key)!=desk.baseline.rows.get(key): safe = false
			if not safe:
				stack.remove_at(i)
				continue
			for key in changes:
				snapshot.rows.erase(key)
				var fresh: String = changes[key].next
				if fresh: snapshot.rows[fresh] = base.rows[fresh].duplicate(true)
			snapshot.npcs = base.npcs.duplicate(true)
			snapshot.bound = base.bound
	desk.baseline = base
	desk.book.install(candidate.data())
	desk.book.store = incoming.store
	desk.publication.service.open(desk.publish_path,desk.book.check_npcs)
	desk.publication.service.saved(base,incoming.store)
	conflicts = blocked
	incoming = null
	review_needed = false
	desk.draft_replaced.emit()
	return true
