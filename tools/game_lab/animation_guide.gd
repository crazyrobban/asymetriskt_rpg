extends "res://tools/combat_lab_beta/chrome.gd"
## Instructions only. The lab cannot turn an arbitrary imported clip into a rig controller.
var heading: Label
var request := TextEdit.new()
var panels: Array[Label] = []
var copied: Button


func _ready() -> void:
	position = Vector2(0, 55)
	size = Vector2(1280, 665)
	surface(Rect2(0, 0, 1280, 665), Color("09141f"))
	label(self, Rect2(38, 17, 860, 24), "ANIMATION CREATION GUIDE     /     HUMANOID     /     GREAT AXES", 13, MINT)
	heading = label(self, Rect2(37, 45, 995, 43), "", 25)
	button(self, Rect2(1088, 29, 152, 40), "Close guide", hide)
	var titles := ["01   Design the move", "02   Animate in Blender", "03   Export and import", "04   Register and test"]
	for i in titles.size():
		var card := surface(Rect2(37 + (i % 2) * 605, 106 + floori(i / 2.0) * 163, 594, 152))
		label(card, Rect2(17, 9, 555, 28), titles[i], 16, GOLD)
		var words := label(card, Rect2(17, 42, 552, 103), "", 14)
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		panels.append(words)
	label(self, Rect2(38, 440, 900, 32), "Animation request   /   Edit this text before copying it to Codex", 15, MINT)
	request.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	request.add_theme_font_size_override("font_size", 14)
	put(self, request, Rect2(37, 482, 1200, 102))
	copied = button(self, Rect2(960, 597, 277, 43), "Copy animation request", func():
		DisplayServer.clipboard_set(request.text)
		copied.text = "Copied")
	tint(copied, true)
	request.text_changed.connect(func(): copied.text = "Copy animation request")
	label(self, Rect2(38, 601, 905, 34), "This guide writes no files. The beta previews registered controllers only.", 14, DIM)
	hide()


func open(book, id: String, weapon: String, slot: String) -> void:
	var fields: Dictionary = book.values(id)
	var clip: String = fields.clip
	var motions = book.S.Motions
	var group: String = motions.group(clip)
	var title: String = book.title(id)
	var name_id := id + "_alt" if clip != "Unassigned" else id
	var folder := group.to_snake_case() if clip != "Unassigned" else "<category>"
	var path := "animations/humanoid/great_axe/" + folder + "/" + name_id + ".glb"
	var duration := 0
	if clip in book.S.CLIPS.slice(0, 4):
		for phase in book.S.PHASES: duration += int(fields[phase])
	var timing := "%d ms before speed adjustments" % duration if duration else "check the timing in Actions"
	var link := "choose a matching skill"
	var slots: Dictionary = book.slots(weapon)
	for key in slots:
		var entry: Dictionary = slots[key]
		if entry.fields.animation == id or entry.fields.clip == clip:
			link = book.title(entry.skill) + " (" + entry.skill + ")"
			if key == slot: break
	var transition := "Start in guard and return to a stable pose."
	if clip == "Heavy": transition = "Finish low enough to begin the underhand swing without a jump."
	if clip == "Underhand": transition = "Begin at the end of the heavy diagonal and finish ready for overhead."
	heading.text = title + "    /    " + group
	panels[0].text = "Use " + book.title(weapon) + ". Target skill — " + link + ". Reference — " + timing + ". Mark the windup, contact and recovery. " + transition
	panels[1].text = "Use player/human.glb as the rig reference. Keep bone names, rest pose and scale. Give each move its own Blender Action. Keep both hands on the shaft and check planted feet. Let the game handle travel once."
	panels[2].text = "Export just the selected Action with its skeleton as a glTF binary. Suggested new path — " + path + ". Let Godot import it. Check the clip name, bone tracks and grip on the player rig."
	panels[3].text = "In Animations, click + New, name the variation, pick a motion and click Register variation. New GLBs need a playback binding in code first. Assign it in Weapons → Moveset. Save the entry, then check Actions, Combos and Playtest."
	for words in panels: words.tooltip_text = words.text
	request.text = "Create a variation of %s [%s] for %s [%s]. Target skill — %s. Use the humanoid rig in player/human.glb. %s Reference timing — %s. Check both grips, feet and contact. Export as %s. Bind the new clip to the great axe controller, register it in game_data/motions.gd and game_data/defaults.gd and verify it in Game Lab. Keep the existing damage, cost and effects." % [title, id, book.title(weapon), weapon, link, transition, timing, path]
	copied.text = "Copy animation request"
	show()
