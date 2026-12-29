extends RefCounted
## Preserve lab-specific controls per moveset slot, even for two skills sharing a clip.
## The legacy working preset supplies defaults only. Time, grip and camera setup
## remain session controls and are deliberately absent from the draft.
const Preview := preload("res://tools/combat_lab_beta/preview.gd")
const Rules := Preview.Tuning.Rules
const A := Preview.Action
const SPECIFIC := {
	A.HEAVY: ["hold", "miss", "move_heavy", "step"],
	A.LIGHT: ["early", "hit_ms", "miss_ms", "move_light", "step"],
	A.DRAW: ["move_rise"], A.OVERHEAD: ["move_overhead"],
	A.BASH: ["move_bash", "bash_style"], A.KICK: ["move_kick", "parry_start", "parry_active", "parry_success", "parry_fail", "kick_window"],
	A.PARRY: ["parry_start", "parry_active", "parry_success", "parry_fail", "kick_window"],
	A.DODGE: ["dodge_start", "dodge_active", "dodge_land", "dodge_distance"]
}
var defaults := {}
var active_id: int = A.IDLE


func keys_for(id: int) -> Array:
	var keys: Array = SPECIFIC.get(id, []).duplicate()
	if id in Preview.SOURCES:
		var source: String = Preview.SOURCES[id]
		for target in Rules.TARGETS:
			if source == target: continue
			for part in ["allow", "prep", "wind", "blend"]:
				keys.append(Rules.key(source, target, part))
	return keys


func unbind(data: Dictionary) -> void:
	if not defaults: return
	for id in SPECIFIC:
		for key in keys_for(id):
			if defaults.settings.has(key): data.settings[key] = defaults.settings[key]
	data.windows = defaults.windows.duplicate()
	data.cuts = defaults.cuts.duplicate()


func apply(rig: Preview, slots: Dictionary, mapping: Dictionary, selected: int) -> void:
	if not defaults:
		defaults = rig.snapshot()
		rig.working_filter = unbind
	var clean := rig.snapshot()
	unbind(clean)
	rig.restore(clean)
	active_id = selected
	var active_keys := keys_for(selected)
	for id in mapping:
		var settings: Dictionary = slots[mapping[id]].get("tuning", {})
		for key in keys_for(id):
			if key not in settings or not defaults.settings.has(key): continue
			# Some controls are shared by more than one animation in the old rig.
			if id != selected and key in active_keys: continue
			var bounds: Vector2 = Preview.Tuning.BOUNDS.get(key, Vector2(0, 100))
			if key.begins_with("allow_"): bounds.y = 1
			if key.begins_with("blend_"): bounds.y = 24
			var n := clampf(settings[key], bounds.x, bounds.y)
			if defaults.settings[key] is int: rig.tuning.values[key] = roundi(n)
			else: rig.tuning.values[key] = n
		if id in Preview.PROFILES:
			_set_pair(rig.cuts, id, settings, "hit")
			_set_pair(rig.tuning.windows, Preview.PROFILES[id], settings, "combo")


func _set_pair(pairs: Dictionary, index: int, settings: Dictionary, name: String) -> void:
	if not settings.has(name): return
	var v: Array = settings[name]
	if v.is_empty(): pairs.erase(index)
	else: pairs[index] = Vector2(v[0], v[1])


func changes(id: int, before: Dictionary, now: Dictionary) -> Dictionary:
	var patch := {}
	var active_keys := keys_for(active_id)
	for key in keys_for(id):
		if id != active_id and key in active_keys: continue
		if before.settings.get(key) != now.settings.get(key): patch[key] = now.settings[key]
	if id in Preview.PROFILES:
		_record_pair(patch, before.cuts, now.cuts, id, "hit")
		_record_pair(patch, before.windows, now.windows, Preview.PROFILES[id], "combo")
	return patch


func _record_pair(patch: Dictionary, before: Dictionary, now: Dictionary, index: int, name: String) -> void:
	if before.get(index) == now.get(index): return
	patch[name] = [now[index].x, now[index].y] if now.has(index) else []
