extends RefCounted
## Local to one lab. Physics ticks stay at 60 Hz even when the clock is slowed.
const PanelData := preload("res://tools/combat_lab/panel.gd")
const Timing := preload("res://player/attack_timing.gd")
const Underhand := preload("res://tools/combat_lab/underhand.gd")
const Swing := preload("res://tools/combat_lab/loaded_swing.gd")
const OVERHEAD := preload("res://tools/combat_lab/grounded_overhead.gd")
const PROFILES := ["Light", "Heavy", "Overhead", "Underhand", "Backhand"]
enum Grip { RIGHT, LEFT }
enum Finisher { JUMP, GROUNDED }
enum Bash { HOP, STEP }
enum Heavy { PREVIOUS, EXPLOSIVE, EXTENDED }
const Rise := Underhand.Stride
const RISE_TIMES := [Underhand.TIMES, Underhand.TWO_STEP_TIMES, Underhand.TWO_STEP_TIMES, Underhand.TWO_STEP_TIMES]
const EXPLOSIVE_TIMES := [180, 460, 175, 175, 210, 620]
const HEAVY_TIMES := [PanelData.LAB_END_GRIP, EXPLOSIVE_TIMES, EXPLOSIVE_TIMES]
const DEFAULTS := [PanelData.Light.EXPLOSIVE_TIMES, HEAVY_TIMES[Heavy.EXTENDED], OVERHEAD.TIMES, Underhand.TWO_STEP_TIMES, Underhand.TIMES]
const OPEN := [0.08, 0.20, 0.0, 0.18, 0.18]
const REACTIONS := ["hit_ms", "miss_ms", "early"]
const OPPONENT := ["knight", "knight_weapon", "knight_attack", "knight_side", "right_parry"]
const RECOVERY := ["buffer_ms", "move_light", "move_heavy", "move_rise", "move_overhead", "move_kick", "move_bash"]
const TRANSFER := ["transfer_ms", "overlap_ms", "advance"]
const LIGHT_TRANSFER := ["light_transfer_ms", "light_overlap_ms", "light_advance"]
const DEFENCE := ["parry_start", "parry_active", "parry_success", "parry_fail", "kick_window", "stagger",
	"dodge_start", "dodge_active", "dodge_land", "dodge_distance"]
const SWITCHES := ["low_finish", "high_finish", "recoil_finish", "miss_finish", "overhead_finish"]
const Rules := preload("res://tools/combat_lab/cancel_rules.gd")
const CANCEL_KEYS := ["cancel_parry", "cancel_light", "cancel_bash", "cancel_dodge"]
const RULES := CANCEL_KEYS + ["refined", "auto_return"]
const PACKAGE := RULES + ["dodge_cooldown", "cancel_penalty"]
# Percent of each opener's authored second phase. A zero window
# preserves preparation-only cancels without disabling the input.
const WINDUP_KEYS := [
	"parry_light_pct", "dodge_light_pct",
	"parry_heavy_pct", "dodge_heavy_pct",
	"parry_rise_pct", "dodge_rise_pct",
	"parry_overhead_pct", "dodge_overhead_pct",
	"parry_bash_pct", "dodge_bash_pct",]
const BOT_DEFENCE := [
	"bot_defend", "bot_read_min", "bot_read_max", "bot_notice", "bot_accuracy",
	"bot_parry", "bot_redirect", "bot_error", "bot_debug"]
const SPARRING := [
	"player_hp", "bot_hp", "player_power", "bot_power", "endless",
	"auto_reset", "bot_pressure", "bot_reaction", "bot_range", "bot_speed",
	"bot_min", "bot_max", "bot_retreat", "bot_seed", "bot_light",
	"bot_heavy", "bot_overhead", "bot_chain", "bot_right"]
const BASE := {
	"bot_defend": 1, "bot_read_min": 250, "bot_read_max": 400,
	"bot_notice": 85, "bot_accuracy": 85, "bot_parry": 60,
	"bot_redirect": 60, "bot_error": 85, "bot_debug": 0,
	"player_hp": 150, "bot_hp": 150, "player_power": 100, "bot_power": 100,
	"endless": 0, "auto_reset": 1, "bot_pressure": 60, "bot_reaction": 350,
	"bot_range": 200, "bot_speed": 100, "bot_min": 500, "bot_max": 1500,
	"bot_retreat": 20, "bot_seed": 42, "bot_light": 50, "bot_heavy": 35,
	"bot_overhead": 15, "bot_chain": 40, "bot_right": 40,
	"parry_light_pct": 40, "dodge_light_pct": 25,
	"parry_heavy_pct": 40, "dodge_heavy_pct": 25,
	"parry_rise_pct": 40, "dodge_rise_pct": 25,
	"parry_overhead_pct": 40, "dodge_overhead_pct": 25,
	"parry_bash_pct": 40, "dodge_bash_pct": 25,
	"refined": 1, "auto_return": 1, "cancel_parry": 1, "cancel_light": 1, "cancel_bash": 1, "cancel_dodge": 1,
	"dodge_cooldown": 21, "cancel_penalty": 9,
	"parry_start": 11,
	"parry_active": 12,
	"parry_success": 37,
	"parry_fail": 37,
	"kick_window": 16,
	"stagger": 30,
	"dodge_start": 2,
	"dodge_active": 16,
	"dodge_land": 6,
	"dodge_distance": 1.65,
	"low_finish": 0,
	"high_finish": 0,
	"recoil_finish": 0,
	"miss_finish": 0,
	"overhead_finish": 0,
	"overhead_switch_ms": 850.0, "miss_switch_ms": 700.0, "recoil_ms": 550.0, "high_ms": 950.0, "high_miss": 250.0, "low_ms": 850.0, "light_transfer_ms": 400.0, "light_overlap_ms": 275.0, "light_advance": 0.27,
	"transfer_ms": 550.0, "overlap_ms": 250.0, "advance": 0.40,
	"grip": Grip.RIGHT, "buffer_ms": 175.0, "move_light": 200.0, "move_heavy": 125.0, "move_rise": 150.0,
	"move_overhead": 125.0, "move_kick": 200.0, "move_bash": 100.0,
	"knight": 0, "knight_weapon": 0, "knight_attack": 0, "knight_side": 1, "right_parry": 0,
	"finisher": Finisher.GROUNDED, "bash_style": Bash.STEP, "rise_style": Rise.WEIGHTED,
	"heavy_style": Heavy.EXTENDED, "cut_style": PanelData.Light.Cut.EXPLOSIVE, "hit_ms": 250.0, "miss_ms": 350.0, "early": 0.0,
	"drill": 0.0, "speed": 1.0, "range": 2.0, "hold": 200.0, "miss": 300.0, "step": 0.0,
	"resistance": 75.0, "hitstop": 15.0, "height": 100.0, "width": 100.0}
const BOUNDS := {
	"bot_defend": Vector2(0, 1), "bot_read_min": Vector2(0, 800),
	"bot_read_max": Vector2(0, 800), "bot_notice": Vector2(0, 100),
	"bot_accuracy": Vector2(0, 100), "bot_parry": Vector2(0, 100),
	"bot_redirect": Vector2(0, 100), "bot_error": Vector2(0, 300),
	"bot_debug": Vector2(0, 1),
	"player_hp": Vector2(25, 500), "bot_hp": Vector2(25, 500), "player_power": Vector2(0, 250),
	"bot_power": Vector2(0, 250), "endless": Vector2(0, 1), "auto_reset": Vector2(0, 1),
	"bot_pressure": Vector2(0, 100), "bot_reaction": Vector2(0, 1200), "bot_range": Vector2(100, 260),
	"bot_speed": Vector2(25, 150), "bot_min": Vector2(0, 3000), "bot_max": Vector2(0, 3000),
	"bot_retreat": Vector2(0, 100), "bot_seed": Vector2(1, 999), "bot_light": Vector2(0, 100),
	"bot_heavy": Vector2(0, 100), "bot_overhead": Vector2(0, 100), "bot_chain": Vector2(0, 100), "bot_right": Vector2(0, 100),
	"parry_light_pct": Vector2(0, 100), "dodge_light_pct": Vector2(0, 100),
	"parry_heavy_pct": Vector2(0, 100), "dodge_heavy_pct": Vector2(0, 100),
	"parry_rise_pct": Vector2(0, 100), "dodge_rise_pct": Vector2(0, 100),
	"parry_overhead_pct": Vector2(0, 100), "dodge_overhead_pct": Vector2(0, 100),
	"parry_bash_pct": Vector2(0, 100), "dodge_bash_pct": Vector2(0, 100),
	"refined": Vector2(0, 1), "auto_return": Vector2(0, 1), "cancel_parry": Vector2(0, 1), "cancel_light": Vector2(0, 1),
	"cancel_bash": Vector2(0, 1), "cancel_dodge": Vector2(0, 1),
	"dodge_cooldown": Vector2(0, 90), "cancel_penalty": Vector2(0, 60),
	"parry_start": Vector2(3, 24),
	"parry_active": Vector2(2, 24),
	"parry_success": Vector2(12, 60),
	"parry_fail": Vector2(12, 60),
	"kick_window": Vector2(1, 36),
	"stagger": Vector2(0, 90),
	"dodge_start": Vector2(1, 12),
	"dodge_active": Vector2(2, 30),
	"dodge_land": Vector2(2, 24),
	"dodge_distance": Vector2(0.5, 3),
	"low_finish": Vector2(0, 1),
	"high_finish": Vector2(0, 1),
	"recoil_finish": Vector2(0, 1),
	"miss_finish": Vector2(0, 1),
	"overhead_finish": Vector2(0, 1),
	"overhead_switch_ms": Vector2(650, 1150), "miss_switch_ms": Vector2(550, 950), "recoil_ms": Vector2(425, 800), "high_ms": Vector2(750, 1250), "high_miss": Vector2(50, 500),
	"low_ms": Vector2(650, 1150), "light_transfer_ms": Vector2(350, 600), "light_overlap_ms": Vector2(75, 300),
	"light_advance": Vector2(0.15, 0.35),
	"transfer_ms": Vector2(400, 800), "overlap_ms": Vector2(50, 250), "advance": Vector2(0.20, 0.50),
	"grip": Vector2(0, 1), "buffer_ms": Vector2(0, 350), "move_light": Vector2(0, 300),
	"move_heavy": Vector2(0, 300), "move_rise": Vector2(0, 300), "move_overhead": Vector2(0, 300),
	"move_kick": Vector2(0, 200), "move_bash": Vector2(0, 125),
	"knight": Vector2(0, 1), "knight_weapon": Vector2(0, 1),
	"knight_attack": Vector2(0, 2), "knight_side": Vector2(0, 1), "right_parry": Vector2(0, 1),
	"finisher": Vector2(0, 1), "bash_style": Vector2(0, 1), "rise_style": Vector2(0, 3),
	"heavy_style": Vector2(0, 2), "cut_style": Vector2(0, 2), "hit_ms": Vector2(50, 600), "miss_ms": Vector2(50, 600), "early": Vector2(0, 1),
	"drill": Vector2(0, 3), "speed": Vector2(0.1, 2), "range": Vector2(0.9, 3.5), "hold": Vector2(0, 400),
	"miss": Vector2(0, 600), "step": Vector2(0, 0.6), "resistance": Vector2(0, 100),
	"hitstop": Vector2(0, 200), "height": Vector2(60, 150), "width": Vector2(55, 160)}
var values := BASE.duplicate()
var profiles := DEFAULTS.duplicate(true)
# Custom boundaries are fractions of the time before the transition.
# The same window therefore follows changes to the strike and miss timing.
var windows := {}
var path := "user://greataxe_workbench.cfg"


func apply_rules(mode: int) -> void:
	values.merge(Rules.preset(mode), true)


func rule_mode() -> int:
	for i in Rules.NAMES.size():
		var rules := Rules.preset(i)
		var matches := true
		for field in rules:
			if values[field] != rules[field]:
				matches = false
				break
		if matches:
			return i
	return -1


func _init() -> void:
	apply_rules(Rules.Mode.BALANCED)
	if OS.get_cmdline_user_args().has("--previous"):
		values.refined = 0


static func frames(ms: float) -> int:
	return ceili(ms * 0.06 - 0.0001)


# Swap stock phase durations but keep the user's custom slider values.
func light_times_for(style: int) -> Array:
	return _style_times(0, PanelData.Light.CUT_TIMES, values.cut_style, style)


func heavy_times_for(style: int) -> Array:
	return _style_times(1, HEAVY_TIMES, values.heavy_style, style)


func rise_times_for(style: int) -> Array:
	return _style_times(3, RISE_TIMES, values.rise_style, style)


func _style_times(profile: int, defaults: Array, source: int, style: int) -> Array:
	var times: Array = profiles[profile].duplicate()
	var current: Array = defaults[source]
	var target: Array = defaults[style]
	for i in times.size():
		if times[i] == current[i]:
			times[i] = target[i]
	return times


func end_tick(profile: int, timing) -> int:
	match profile:
		0: return frames(Swing.time_at(timing, Timing.Blade.FOLLOW))
		1: return frames(Swing.time_at(timing, Underhand.JOIN) + values.hold)
		3, 4:
			# Preserve the original height at which the jump can start.
			var base := Timing.new(Underhand.TIMES)
			var crest := base.pose_at(Swing.Bound.RISE_TICKS / (0.06 * base.total_ms))
			return roundi(Swing.time_at(timing, crest) * 0.06)
	return 0


func bounds(profile: int, timing, delay := 0) -> Vector2i:
	if profile == 2:
		return Vector2i.ZERO
	var end := end_tick(profile, timing)
	var slow: float = values.hold if profile == 1 else 0
	var first := frames(Swing.time_at(timing, OPEN[profile]) + slow)
	if windows.has(profile):
		var fractions: Vector2 = windows[profile]
		first = clampi(roundi(end * fractions.x), 0, end - 1)
		end = clampi(roundi(end * fractions.y), first + 1, end)
	return Vector2i(first + delay, end + delay)


# Keep custom slider values when opening a comparison preset in the moveset.
func use_moveset() -> void:
	profiles[0] = light_times_for(BASE.cut_style)
	profiles[1] = heavy_times_for(BASE.heavy_style)
	if profiles[2] == PanelData.LAB_OVERHEAD:
		profiles[2] = OVERHEAD.TIMES.duplicate()
	profiles[3] = rise_times_for(BASE.rise_style)
	for key in ["cut_style", "heavy_style", "rise_style", "finisher", "bash_style"]:
		values[key] = BASE[key]


func reset() -> void:
	values = BASE.duplicate()
	apply_rules(Rules.Mode.BALANCED)
	if OS.get_cmdline_user_args().has("--previous"):
		values.refined = 0
	profiles = DEFAULTS.duplicate(true)
	windows.clear()


func save(slot: int) -> bool:
	var file := ConfigFile.new()
	file.load(path)
	var section := str(slot)
	file.set_value(section, "settings", values)
	file.set_value(section, "profiles", profiles)
	file.set_value(section, "windows", windows)
	return file.save(path) == OK


func load_slot(slot: int) -> bool:
	var file := ConfigFile.new()
	var section := str(slot)
	if file.load(path) != OK or not file.has_section(section):
		return false
	var settings = file.get_value(section, "settings", {})
	var curves = file.get_value(section, "profiles", [])
	var input = file.get_value(section, "windows", {})
	if not settings is Dictionary or not curves is Array or not input is Dictionary:
		return false
	if not settings.has("finisher"):
		settings.finisher = Finisher.JUMP
	if not settings.has("bash_style"):
		settings.bash_style = Bash.HOP
	if not settings.has("rise_style"):
		settings.rise_style = Rise.PREVIOUS
		# Older presets used one profile for both rising attacks.
		if curves.size() == 4 and curves[3] is Array:
			curves.append(curves[3].duplicate())
		if input.has(3):
			input[4] = input[3]
	if not settings.has("heavy_style"):
		settings.heavy_style = Heavy.PREVIOUS
	if not settings.has("cut_style"):
		settings.cut_style = settings.get("weighted", 0.0)
		settings.erase("weighted")
	if not settings.has("refined"):
		settings.refined = 0
	if not settings.has("bot_defend"):
		settings.bot_defend = 0
	for key in BOT_DEFENCE + SPARRING + WINDUP_KEYS + PACKAGE + DEFENCE + SWITCHES + OPPONENT + RECOVERY + TRANSFER + LIGHT_TRANSFER + ["grip", "low_ms", "high_ms", "high_miss", "recoil_ms", "miss_switch_ms", "overhead_switch_ms"]:
		if not settings.has(key):
			settings[key] = BASE[key]
	# Older slots have only the percentage-based queue.
	for key in REACTIONS:
		if not settings.has(key):
			settings[key] = 1.0 if key == "early" else BASE[key]
	return _apply(settings, curves, input)


func _apply(settings: Dictionary, curves: Array, input: Dictionary) -> bool:
	if not Rules.validate(settings, BASE):
		return false
	for key in BASE:
		var value = settings.get(key)
		if typeof(value) not in [TYPE_FLOAT, TYPE_INT] or not is_finite(value) \
				or value < BOUNDS[key].x or value > BOUNDS[key].y:
			return false
	for key in BOT_DEFENCE + SPARRING + WINDUP_KEYS + PACKAGE + DEFENCE + SWITCHES + ["drill", "early"]:
		if key != "dodge_distance":
			if settings[key] != int(settings[key]):
				return false
			settings[key] = int(settings[key])
	if settings.bot_read_min > settings.bot_read_max:
		return false
	if settings.bot_min > settings.bot_max or settings.bot_light + settings.bot_heavy + settings.bot_overhead == 0:
		return false
	if settings.kick_window > settings.parry_success:
		return false
	if settings.knight_weapon == 1 and settings.knight_attack > 1:
		return false
	for key in OPPONENT + ["grip", "cut_style", "heavy_style", "rise_style", "bash_style", "finisher"]:
		if settings[key] != int(settings[key]):
			return false
		settings[key] = int(settings[key])
	if curves.size() != DEFAULTS.size():
		return false
	for curve in curves:
		if not curve is Array or curve.size() != 6:
			return false
		for ms in curve:
			if not ms is int or ms < 40 or ms > 1000:
				return false
	for index in input:
		var pair = input[index]
		if index not in [0, 1, 3, 4] or not pair is Vector2 or not pair.is_finite() \
				or pair.x < 0 or pair.y > 1 or pair.x >= pair.y:
			return false
	values = settings
	profiles = curves
	windows = input
	return true

# Share plain JSON only. No engine objects or encoded variants are read from player files.
const FORMAT := "greataxe-lab/v1"


func export_profile(filename: String) -> bool:
	var chains := {}
	var attacks := {}
	for i in PROFILES.size():
		attacks[PROFILES[i]] = profiles[i]
		if windows.has(i):
			chains[PROFILES[i]] = [windows[i].x, windows[i].y]
	var data := {"format": FORMAT, "ticks_per_second": 60, "settings": values,
			"phase_ms": attacks, "chain_fractions": chains}
	var file := FileAccess.open(filename, FileAccess.WRITE)
	if not file:
		return false
	file.store_line(JSON.stringify(data, "\t", true, true))
	file.flush()
	return file.get_error() == OK


func import_profile(filename: String) -> bool:
	var file := FileAccess.open(filename, FileAccess.READ)
	if not file or file.get_length() > 131072:
		return false
	var json := JSON.new()
	if json.parse(file.get_as_text()) != OK or not json.data is Dictionary:
		return false
	var data: Dictionary = json.data
	if data.get("format") != FORMAT or data.get("ticks_per_second") != 60:
		return false
	var settings = data.get("settings")
	var attacks = data.get("phase_ms")
	var chains = data.get("chain_fractions")
	if not settings is Dictionary or not attacks is Dictionary or not chains is Dictionary:
		return false
	# Both older v1 layouts lack all ten windup settings. Reject a
	# partially populated group instead of silently repairing an edit.
	if not BOT_DEFENCE.any(func(key): return settings.has(key)):
		for key in BOT_DEFENCE:
			settings[key] = BASE[key]
		settings.bot_defend = 0
	if not SPARRING.any(func(key): return settings.has(key)):
		for key in SPARRING:
			settings[key] = BASE[key]
	var base_count := 0
	for field in BASE:
		if settings.has(field):
			base_count += 1
	var old_size := BASE.size() - WINDUP_KEYS.size()
	if base_count in [old_size, old_size - PACKAGE.size()]:
		for key in WINDUP_KEYS:
			if settings.has(key):
				return false
			settings[key] = BASE[key]
		base_count += WINDUP_KEYS.size()
	# Original v1 exports predate the package. Accept only the complete old schema.
	if base_count == BASE.size() - PACKAGE.size():
		for key in PACKAGE:
			if settings.has(key):
				return false
			settings[key] = BASE[key]
		settings.refined = 0
	if attacks.size() != PROFILES.size():
		return false
	for key in BASE:
		if not settings.has(key):
			return false
	var curves := []
	for label in PROFILES:
		var times = attacks.get(label)
		if not times is Array or times.size() != 6:
			return false
		for i in times.size():
			var n = times[i]
			if typeof(n) not in [TYPE_FLOAT, TYPE_INT] or not is_finite(n) or n != int(n):
				return false
			times[i] = int(n)
		curves.append(times)
	var pairs := {}
	for label in chains:
		var pair = chains[label]
		if not pair is Array or pair.size() != 2:
			return false
		for n in pair:
			if typeof(n) not in [TYPE_FLOAT, TYPE_INT]:
				return false
		pairs[PROFILES.find(label)] = Vector2(pair[0], pair[1])
	return _apply(settings, curves, pairs)
