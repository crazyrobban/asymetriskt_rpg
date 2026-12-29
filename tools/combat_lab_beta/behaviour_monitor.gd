extends "res://tools/combat_lab_beta/chrome.gd"
## State changes are recorded by the simulation, including while this panel
## is hidden. Refresh history only on events so scrolling stays independent.
var heading: Label
var inspect: OptionButton
var generation := -1
var current: Label
var prior: Label
var readings := []
var advice: Label
var history := ItemList.new()
var size_text: Label
var seen := -1
var source


func _ready() -> void:
	surface(Rect2(0, 0, 314, 548))
	heading = label(self, Rect2(15, 5, 283, 32), "BEHAVIOUR MONITOR", 13, DIM)
	inspect = options(self, Rect2(12, 4, 290, 32), ["Encounter overview"], 0, func(_i): seen = -1)
	inspect.hide()
	surface(Rect2(12, 40, 290, 70), ACTIVE)
	current = label(self, Rect2(23, 42, 270, 37), "", 21, MINT)
	prior = label(self, Rect2(24, 76, 268, 28), "", 13, INK)
	for i in 6:
		var color: Color = [INK, INK, INK, MINT, GOLD, Color("ff988c")][i]
		readings.append(label(self, Rect2(17, 114 + i * 24, 282, 24), "", 14, color))
	advice = label(self, Rect2(16, 260, 283, 63), "", 13, DIM)
	advice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label(self, Rect2(15, 325, 128, 32), "EVENT HISTORY", 13, DIM)
	size_text = label(self, Rect2(146, 325, 72, 32), "", 12, DIM)
	var clear := button(self, Rect2(226, 327, 76, 27), "Clear", func():
		source.events.clear()
		source.sequence += 1)
	clear.add_theme_font_size_override("font_size", 12)
	history.add_theme_stylebox_override("panel", style(Color("091520"), 4, 7))
	history.add_theme_constant_override("v_separation", 8)
	history.add_theme_font_size_override("font_size", 13)
	history.add_theme_color_override("font_color", INK)
	history.focus_mode = Control.FOCUS_NONE
	put(self, history, Rect2(12, 361, 290, 175))


func group_mode(enabled: bool) -> void:
	heading.visible = not enabled
	inspect.visible = enabled
	if not enabled: generation = -1


func refresh_encounter(group) -> void:
	if generation != group.generation:
		generation = group.generation
		inspect.clear()
		inspect.add_item("Encounter overview")
		for npc in group.members: inspect.add_item(npc.title)
		inspect.select(0)
	if inspect.selected > 0:
		var npc = group.members[inspect.selected - 1]
		refresh(npc)
		readings[1].text = "Health     %d / %d" % [ceili(group.health[inspect.selected - 1]), npc.stats.max_health]
		if npc.dead:
			readings[0].text = "Defeated"
			advice.text = "Choose another enemy or return to the overview to follow the rest of the fight."
		elif npc.setup.fixed:
			advice.text = "This enemy holds its position. Move within attack range to see it swing."
		return
	if not is_instance_valid(source) or source != group:
		source = group
		seen = -1
	var alive := 0
	var attacking := 0
	var chasing := 0
	for npc in group.members:
		if npc.dead: continue
		alive += 1
		if not npc.stopped and npc.state == "Winding up": attacking += 1
		if not npc.stopped and npc.state == "Chasing": chasing += 1
	var trial = group.trial
	current.text = "%d of %d alive" % [alive, group.members.size()]
	prior.text = "%s   ·   %.1f s" % [group.FORMATIONS[group.setup.formation], trial.elapsed / 60.0]
	readings[0].text = "Attacking     %d" % attacking
	readings[1].text = "Chasing     %d" % chasing
	readings[2].text = "Defeated     %d" % (group.members.size() - alive)
	readings[3].text = "Damage dealt     %s" % String.num(trial.damage[0], 1)
	readings[4].text = "Damage received     %s" % String.num(trial.damage[1], 1)
	readings[5].text = "Target     " + (group.focus.title if group.focus else "—")
	advice.text = "Pick a numbered enemy above to follow its decisions. Each enemy chooses when to attack independently."
	_history(group)


func refresh(study) -> void:
	if not is_instance_valid(source) or source != study:
		source = study
		seen = -1
	current.text = "Stunned" if study.stopped and not study.dead else study.state
	prior.text = "Previous    " + (study.previous if study.previous else "—")
	var rig = study.rig
	var dist: float = rig.actor.position.distance_to(study.enemy.position if study.grouped and not study.dead else rig.target.position)
	var lines := ["Distance     %.2f m" % dist, "", "", "", "", ""]
	var s: Dictionary = study.stats
	if study.resident:
		lines[1] = "Routine     " + study.title
		lines[2] = "Source     " + study.Data.records[study.id].role
		lines[3] = "No combat or hit reaction"
		advice.text = study.resident.guide()
	elif study.dead:
		lines[1] = "Health     0 / %d" % s.max_health
		advice.text = "Reset NPC keeps your player and history. Reset restarts the whole test."
	else:
		var enemy = study.enemy
		lines[1] = "Target     " + ("Player" if enemy.state != study.State.IDLE else "None")
		lines[2] = study.action_name
		if enemy.state == study.State.SWING:
			lines[2] += "    ·    " + study.remaining() + " to hit"
		elif enemy.state == study.State.RECOVER:
			lines[2] += "    ·    " + study.remaining() + " rest"
		var sense: float = s.sight_range * (s.sneak_multiplier if study.setup.sneak else 1.0)
		lines[3] = "Detection     %.2f m   ·   %s" % [sense, "Inside" if study.sensed else "Outside"]
		lines[4] = "Starts attack     %.2f m" % s.attack_distance
		lines[5] = "Hit reach     %.2f m" % s.reach
		advice.text = "Walk into detection range to start pursuit. An alerted enemy can keep chasing outside that range."
		if study.setup.fixed:
			advice.text = "Use T to trigger a swing. Try standing between the gold and red rings to test reach."
			if study.setup.attack == 2: advice.text = "Attacks are off. Test the player's swings against a fixed target."
		elif study.id == "imp":
			advice.text = "Try a bash up close or swing from 2 m. The Imp can step back if it sees a swing coming."
	for i in 6: readings[i].text = lines[i]
	_history(study)


func refresh_knight(duel) -> void:
	if not is_instance_valid(source) or source != duel:
		source = duel
		seen = -1
	current.text = duel.state
	prior.text = "Previous    " + (duel.previous if duel.previous else "—")
	var v: Dictionary = duel.player.tuning.values
	var gap: float = duel.player.actor.position.distance_to(duel.bot.actor.position)
	readings[0].text = "Distance   %.2f m     ·     Goal   %.2f m" % [gap, v.bot_range / 100.0]
	readings[1].text = "Knight     " + ("Greatsword" if duel.bot.sword else "Great axe")
	readings[2].text = "Player     " + duel.move_name(duel.player)
	readings[3].text = (duel.defence.message if duel.defence.message else "Watching") if v.bot_defend else "Defence disabled"
	readings[4].text = "Damage    You %d   ·   Knight %d" % [duel.player.trial.damage[0], duel.player.trial.damage[1]]
	readings[5].text = "Rest   %.2f s    ·    Reaction   %.2f s" % [duel._delay / 60.0, duel._reaction / 60.0]
	advice.text = "Change the knight's reactions under Defence. The history shows what the AI noticed and how it responded."
	if duel.finished: advice.text = duel.hint()
	_history(duel)


func _history(study) -> void:
	if seen == study.sequence: return
	seen = study.sequence
	var scroll := history.get_v_scroll_bar()
	var offset := scroll.value
	var old := history.item_count
	history.clear()
	for i in range(study.events.size() - 1, -1, -1):
		var line: String = study.events[i]
		history.add_item(line)
		history.set_item_tooltip(history.item_count - 1, line)
		if i == study.events.size() - 1: history.set_item_custom_fg_color(0, MINT)
	size_text.text = "%d / %d" % [history.item_count, study.LIMIT]
	if offset > 0 and history.item_count >= old:
		scroll.set_deferred("value", offset + 26 * (history.item_count - old))
	else:
		scroll.value = 0
