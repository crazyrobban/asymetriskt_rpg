extends Control
## The local player owns the overlays. Only redraw when a number, pose or short-lived effect changes.

const ClimbPrompt := preload("res://player/climbing/prompt.gd")
const Style := preload("res://interface/style.gd")
const Subclasses := preload("res://characters/subclasses.gd")
const Gear := preload("res://inventory/gear.gd")
const Tile := preload("res://inventory/item_tile.gd")
const Melee := preload("res://player/melee.gd")
const Blade := preload("res://player/one_handed_blade.gd")
const Stasis := preload("res://spells/stasis.gd")
const Door := preload("res://spells/dimension_door.gd")
const Firebolt := preload("res://spells/firebolt_staff.gd")
const Dodge := preload("res://player/dodge.gd")
const NAMES := ["Health", "Stamina", "Mana", "XP"]

@onready var compact: bool = get_node("/root/Preferences").values.compact_hud
@onready var player: CharacterBody3D = get_parent()
@onready var nickname: String = player.character.get("name", "Player")
@onready var role: String = player.character.get("base_class", "Warrior")
@onready var hotbar := $Hotbar

var level := 1
var subclass := ""
var values := Vector4i.ZERO
var limits := Vector4i.ZERO
var weapon_action := ""
var loadout_height: int:
	get: return (74 if compact else 146) + (36 if player.door else 0)

var _climb_move := 0
var _near_edge := false
var _climb_entry := ""
var _hint_wait := 0.0
var _spell_hint := ""
var _spell_range := 0.0
var _aim := Vector2.INF
var soaked := false
var _enflamed := 0
var _reticle := false
var walking := false
var running := false
var trauma_ready := false
var _reward := ""
var _reward_time := 0.0
var _subclass_ready := false
var _subclass_notice := 0.0
var _damage := 0.0
var _recent_health := 0
var _equipment := -1
var _weapon := ""
var _offhand := ""
var _icon: Texture2D
var _second: Texture2D
var _block := false
var _sneak := false
var _durability := -1
var _recovery := 1.0
var _cooldown := 0.0
var _base_damage := 0


func _ready() -> void:
	# Keep the scaled canvas covering the viewport. The equipment panel
	# and hotbar then keep their original bottom and centre anchors.
	set_anchors_preset(PRESET_TOP_LEFT)
	get_node("/root/Preferences").applied.connect(_fit)
	get_viewport().size_changed.connect(_fit)
	_fit()


func _fit() -> void:
	var prefs := get_node("/root/Preferences")
	compact = prefs.values.compact_hud
	scale = Vector2.ONE * prefs.window_factor()
	size = get_viewport_rect().size / scale
	position = Vector2.ZERO
	var pace := player.get_node("PaceIndicator") as Control
	pace.pivot_offset = Vector2(0.5 * pace.size.x, -pace.offset_top)
	pace.scale = scale
	player.get_node("BlockShield").scale = scale
	player.get_node("TargetLock").scale = scale
	queue_redraw()


func show_reward(amount: int, leveled_up: bool) -> void:
	_reward = "+%d XP" % amount
	if leveled_up:
		_reward += "    ·    Level %d reached" % player.progression.level
	_reward_time = 2.5
	queue_redraw()


func _process(delta: float) -> void:
	if not visible:
		return
	var hint := ""
	var reticle: bool = player.door != null and player.model.human.drawn_id == Gear.ITEMS.FireboltStaff \
			and player.health > 0 and not player.spell_ready and not player.target_lock.target \
			and not player.climb.active and not player.hands_busy
	if _reticle != reticle:
		_reticle = reticle
		queue_redraw()
	var seconds := ceili(player.enflamed)
	if seconds != _enflamed:
		_enflamed = seconds
		queue_redraw()
	if player.spell_ready:
		hint = player.stasis.hint() if player.stasis.armed else _door_hint()
	var reach: float = player.door.distance if player.door and player.door.armed else 0.0
	var aim := Vector2.INF
	if player.stasis and player.stasis.armed and not player.focusing and not player.target_lock.target:
		var enemy: CharacterBody3D = player.stasis.target
		if is_instance_valid(enemy):
			var point: Vector3 = enemy.get_node("Collision").global_position
			aim = get_global_transform().affine_inverse() * get_viewport().get_camera_3d().unproject_position(point).round()
	if hint != _spell_hint or reach != _spell_range or aim != _aim:
		_aim = aim
		_spell_hint = hint
		_spell_range = reach
		queue_redraw()
	var progress = player.progression
	if _subclass_ready != progress.can_choose_subclass():
		_subclass_ready = progress.can_choose_subclass()
		_subclass_notice = 8.0 if _subclass_ready else 0.0
		queue_redraw()
	# Let the XP reward finish before showing the level 10 invitation.
	if _subclass_notice > 0.0 and _reward_time <= 0.0 and not player.seated:
		_subclass_notice = maxf(0.0, _subclass_notice - delta)
		if _subclass_notice < 0.5:
			queue_redraw()
	var current := Vector4i(player.health, floori(player.stamina.current), player.mana, progress.xp)
	var maximum := Vector4i(player.MAX_HEALTH, player.stamina.MAXIMUM, player.MAX_MANA, progress.xp_goal)
	if current.x < values.x:
		_recent_health = values.x
		_damage = 0.85
	if _reward_time > 0.0 or _damage > 0.0:
		_reward_time = maxf(0.0, _reward_time - delta)
		_damage = maxf(0.0, _damage - delta)
		queue_redraw()
	var sprint: bool = Input.is_action_pressed("sprint") and not player.sneaking
	var walk: bool = player.slow_walk_enabled and not sprint and not player.sneaking
	if current != values or maximum != limits or level != progress.level or subclass != progress.subclass \
			or soaked != player.soaked or sprint != running \
			or walk != walking or _sneak != player.sneaking or _block != player.is_blocking:
		level = progress.level
		subclass = progress.subclass
		values = current
		limits = maximum
		soaked = player.soaked
		running = sprint
		walking = walk
		_sneak = player.sneaking
		_block = player.is_blocking
		queue_redraw()
	if role == "Rogue":
		_hint_wait -= delta
		if _hint_wait <= 0.0 or (_climb_entry and not player.is_on_floor()):
			_hint_wait = 0.09
			var cue := ClimbPrompt.hint(player)
			if _climb_entry != cue:
				_climb_entry = cue
				queue_redraw()
	if _climb_move != player.climb.pose.move or _near_edge != player.climb.near_edge \
			or _climb_move == ClimbPrompt.Motion.BRACE:
		_climb_move = player.climb.pose.move
		_near_edge = player.climb.near_edge
		queue_redraw()
	_equipped()
	trauma_ready = _recovery >= 1.0 and player.trauma_move() >= 0
	hotbar.visible = values.x > 0 and not player.spell_ready and not player.hands_busy and not player.climb.active
	if hotbar.visible:
		hotbar.sync(player, trauma_ready, delta)


func _equipped() -> void:
	var human = player.model.human
	var action := ""
	if human.weapon_id:
		action = "Draw" if human.sheathed else "Sheathe"
	if _equipment != human.equipment or action != weapon_action:
		_equipment = human.equipment
		weapon_action = action
		_weapon = Gear.ITEMS.find_key(human.weapon_id) if human.weapon_id else ""
		_offhand = Gear.ITEMS.find_key(human.off_id) if human.off_id else ""
		_icon = Tile.weapon_icon(_weapon) if _weapon else null
		_second = Tile.weapon_icon(_offhand) if _offhand else null
		_cooldown = Melee.attack_cooldown(human.drawn_id, role == "Rogue")
		_base_damage = Blade.base_damage(human.drawn_id) if human.drawn_id else Melee.DAMAGE
		queue_redraw()
	var condition := -1
	if player.gear and _offhand in Gear.SHIELD_STATS:
		condition = player.gear.durability[_offhand]
	if _durability != condition or _recovery != player.attack.progress:
		_durability = condition
		_recovery = player.attack.progress
		queue_redraw()


func _draw() -> void:
	if not limits.x or player.seated:
		return
	if _reticle:
		var center := get_global_transform().affine_inverse() * get_viewport().get_visible_rect().get_center()
		var color := Color("ffbf57") if values.z >= Firebolt.COST else Color("aba598")
		for i in 4:
			var axis := Vector2.RIGHT.rotated(i * PI / 2.0)
			draw_line(center + axis * 5, center + axis * 10, Style.INK, 3.5, true)
			draw_line(center + axis * 5, center + axis * 10, color, 1.5, true)
		draw_circle(center, 1.8, color)
	draw_set_transform(Vector2(20, size.y - (151 if compact else 190)))
	_identity()
	for i in NAMES.size():
		_meter(i, 53 + i * 21 if compact else 66 + i * 27)
	if soaked or _enflamed > 0:
		var y := -78 if _reward_time > 0.0 or _subclass_notice > 0.0 or player.progression.save_error != OK else -34
		draw_rect(Rect2(0, y, 294, 28), Color(Style.INK, 0.94))
		var tint := Color("ff9f56") if _enflamed else Style.AQUA
		var message := "Enflamed   ·   %ds   ·   Find water" % _enflamed if _enflamed else "Soaked    ·    Stamina recovery −30%"
		draw_rect(Rect2(0, y, 3, 28), tint)
		Style.text(self, message, 14, y + 14, 273, 15, tint)
	if player.progression.save_error != OK or _reward_time > 0.0 or _subclass_notice > 0.0:
		_reward_banner()
	if values.x <= 0 or player.hands_busy:
		return
	if _near_edge or player.climb.active or _climb_entry:
		ClimbPrompt.draw(self, player, _climb_entry)
		if player.climb.active:
			return
	if _spell_hint:
		if _aim.is_finite():
			draw_set_transform(_aim)
			Style.diamond(self, Vector2.ZERO, 12, Style.INK)
			Style.diamond(self, Vector2.ZERO, 10, Style.AQUA)
			Style.diamond(self, Vector2.ZERO, 6, Style.INK)
		draw_set_transform(Vector2(size.x - 436, size.y - 168))
		_casting()
		return
	draw_set_transform(Vector2(size.x - 436, size.y - 20 - loadout_height))
	_loadout()
	if not compact:
		_shortcuts()


func _identity() -> void:
	var border := Style.RED if values.x <= 25 else Style.BRASS
	var title := Subclasses.title(subclass) if subclass else role
	if compact:
		Style.panel(self, Rect2(0, 0, 300, 131), border)
		Style.mark(self, Style.role_icon(role), Vector2(26, 20), 25, Style.ROLE[role])
		Style.nameplate(self, nickname, 49, 20, 148, 18, Style.TITLE)
		if subclass:
			Style.text(self, title, 202, 12, 81, 13, Style.DIM, HORIZONTAL_ALIGNMENT_RIGHT)
		Style.text(self, "Lv %d" % level, 202, 27 if subclass else 20, 81, 15, Style.GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
		Style.rule(self, 17, 38, 266)
		return
	Style.panel(self, Rect2(0, 0, 373, 170), border)
	var center := Vector2(36, 26)
	Style.diamond(self, center, 24, Style.BRASS)
	Style.diamond(self, center, 22, Style.INK)
	Style.diamond(self, center, 20, Color(Style.ROLE[role], 0.2))
	Style.mark(self, Style.role_icon(role), center, 26)
	Style.nameplate(self, nickname, 69, 26, 182 if level >= 100 or subclass else 201, 22, Style.TITLE)
	Style.text(self, title, 257, 16, 98, 14, Style.DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	Style.text(self, "Level %d" % level, 254, 35, 101, 15, Style.GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	Style.rule(self, 17, 49, 338)


func _meter(i: int, y: int) -> void:
	draw_texture_rect_region(Style.RESOURCES, Rect2(16, y - 10, 20, 20), Rect2(i * 32, 0, 32, 32))
	var low := (i == 0 and values.x <= 25) or (i == 1 and values.y < Dodge.COST)
	if not compact:
		Style.text(self, NAMES[i], 44, y, 72, 15, Style.RED if low else Style.PAPER)
	var ratio := float(values[i]) / limits[i]
	var text := "%d / %d" % [values[i], limits[i]]
	var font := get_theme_default_font()
	var pixels := Style.fit(font, text, 83, 14)
	var width := maxf(83, font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x)
	var right := 283 if compact else 356
	var left := 46 if compact else 119
	var area := Rect2(left, y - 5, right - left - 7 - width, 10)
	Style.bar(self, area, ratio, Style.TINT[i])
	if i == 0 and _damage > 0.0 and _recent_health > values.x:
		var start := roundf(area.size.x * ratio)
		var loss := area.size.x * (_recent_health - values.x) / limits.x
		var amount := smoothstep(0.0, 0.6, _damage)
		draw_rect(Rect2(area.position + Vector2(start, 0), Vector2(loss * amount, 10)),
				Color("ffc79d", 0.42 + 0.58 * amount))
	if i == 1:
		# The notch shows the next dodge's stamina cost.
		var x := area.position.x + area.size.x * Dodge.COST / limits.y
		draw_rect(Rect2(x - 1, y - 5, 2, 10), Style.INK)
		Style.diamond(self, Vector2(x, y - 6), 3.5, Style.RED if low else Style.GOLD)
	Style.text(self, text, right - width, y, width, pixels, Style.RED if low and compact else Style.PAPER,
			HORIZONTAL_ALIGNMENT_RIGHT)


func _reward_banner() -> void:
	var error: bool = player.progression.save_error != OK
	var message := "Could not save XP" if error else _reward
	var alpha := 1.0 if error else smoothstep(0.0, 0.45, _reward_time)
	if not error and _reward_time <= 0.0:
		message = "Subclass ready    ·    Press P to choose"
		alpha = smoothstep(0.0, 0.45, _subclass_notice)
	var accent := Color(Style.RED if error else Style.GOLD, alpha)
	var width := get_theme_default_font().get_string_size(message, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
	draw_rect(Rect2(0, -47, width + 60, 39), Color(Style.INK, alpha * 0.93))
	draw_rect(Rect2(0, -47, 3, 39), accent)
	Style.mark(self, Style.Mark.STAR, Vector2(24, -27), 25, accent)
	Style.text(self, message, 45, -27, width + 2, 17, accent)


func _loadout() -> void:
	Style.panel(self, Rect2(0, 0, 416, loadout_height))
	if _icon:
		draw_texture_rect(_icon, Rect2(10, 7, 52, 52), false)
		if _second:
			draw_texture_rect(_second, Rect2(41, 22, 38, 38), false)
	else:
		Style.mark(self, Style.Mark.GUARD, Vector2(42, 33), 42)
	var title := Gear.item_name(_weapon) if _weapon else "Unarmed"
	var detail := "%d damage   ·   %.2f s" % [_base_damage, _cooldown]
	if weapon_action == "Draw":
		detail = "Stowed   ·   Punch %d" % Melee.DAMAGE
	elif _weapon == "FireboltStaff" and player.door:
		detail = "LMB   ·   %d fire   ·   %d mana" % [Firebolt.DAMAGE, Firebolt.COST]
		if values.z < Firebolt.COST:
			detail = "Need %d more mana" % (Firebolt.COST - values.z)
	elif _durability >= 0:
		detail = "Shield   ·   %d / %d" % [_durability, Gear.MAX_DURABILITY] if _durability else "Shield broken"
	elif _offhand:
		detail = "+ " + Gear.item_name(_offhand)
	Style.text(self, title, 87, 22, 209, 18, Style.PAPER, HORIZONTAL_ALIGNMENT_LEFT, Style.TITLE)
	Style.text(self, detail, 87, 46, 209, 14, Style.RED if not _durability else Style.DIM)
	if weapon_action:
		_hint(309, 33, "H", weapon_action)
	else:
		Style.text(self, "Punch", 318, 33, 75, 15, Style.GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	if not compact or player.door:
		Style.rule(self, 17, 66, 382)
	if player.door:
		Style.key(self, "1", 17, 86, 22, false, values.z > 0)
		Style.mark(self, Style.Mark.DOOR, Vector2(63, 86), 23, Style.AQUA)
		Style.text(self, "Dimension Door", 84, 86, 145, 16)
		Style.key(self, "2", 243, 86, 22, false, values.z > 0)
		Style.mark(self, Style.Mark.STAR, Vector2(288, 86), 23, Style.AQUA)
		Style.text(self, "Stasis", 310, 86, 91, 16)
		if not compact:
			Style.rule(self, 17, 102, 382)
	if _recovery < 1.0:
		Style.bar(self, Rect2(17, 64, 382, 4), _recovery, Style.GOLD)


func _door_hint() -> String:
	var door: Door = player.door
	if not door.channeling:
		if not player.is_on_floor():
			return "Stand on solid ground"
		if not door.entrance.visible:
			return "No room for a door"
		return "Aim the first door"
	if door.blocked:
		return "Path blocked"
	if not door.linked:
		return "Aim away to link"
	var meters := player.global_position.distance_to(door.exit.global_position)
	return "Linked   ·   %.1f m" % meters


func _casting() -> void:
	var door: Door = player.door
	var freeze: bool = player.stasis.armed
	var rate := Stasis.DRAIN if freeze else Door.DRAIN
	var blocked := not is_instance_valid(player.stasis.target) if freeze else door.blocked or not door.entrance.visible
	blocked = blocked or not player.is_on_floor()
	var color := Style.RED if blocked else Style.AQUA
	Style.panel(self, Rect2(0, 0, 416, 148), color)
	Style.mark(self, Style.Mark.STAR if freeze else Style.Mark.DOOR, Vector2(44, 37), 44, color)
	Style.text(self, "Stasis" if freeze else "Dimension Door", 82, 25, 236, 20, Style.PAPER, HORIZONTAL_ALIGNMENT_LEFT, Style.TITLE)
	Style.text(self, _spell_hint, 82, 52, 220, 16, color)
	Style.text(self, "%d mana" % values.z, 294, 24, 102, 16, Style.AQUA, HORIZONTAL_ALIGNMENT_RIGHT)
	Style.text(self, "%d mana/s" % rate, 284, 51, 112, 14, Style.DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	Style.bar(self, Rect2(18, 75, 380, 5), float(values.z) / limits.z, Style.TINT[2])
	var action := "Release to close" if door.channeling else "Hold to open"
	if freeze:
		action = "Release to end" if player.focusing else "Hold to freeze"
	Style.key(self, "LMB", 17, 101, 45, player.focusing)
	Style.text(self, action, 72, 101, 172, 15)
	if freeze and player.focusing:
		Style.text(self, "Rooted", 245, 101, 150, 15, Style.GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	elif freeze:
		Style.key(self, "Tab", 235, 101, 45)
		Style.text(self, "Target", 293, 101, 90, 15)
	else:
		Style.key(self, "Wheel", 235, 101, 61)
		Style.text(self, "%.1f m" % _spell_range, 307, 101, 90, 15)
	Style.key(self, "2 / RMB" if freeze else "1 / RMB", 17, 129, 75)
	Style.text(self, "Cancel", 102, 129, 104, 15)
	var time := ceili(values.z / rate)
	var duration := "%d s remaining" % time if player.focusing else "Up to %d s" % time
	Style.text(self, duration, 223, 129, 173, 15, Style.AQUA, HORIZONTAL_ALIGNMENT_RIGHT)


func _shortcuts() -> void:
	if player.door:
		draw_set_transform(Vector2(size.x - 436, size.y - 166))
	_hint(17, 86, "V", "Walk", walking)
	_hint(105, 86, "Shift", "Sprint", running)
	_hint(228, 86, "C", "Sneak", _sneak)
	_hint(311, 86, "RMB", "Block", _block)
	draw_line(Vector2(17, 105), Vector2(399, 105), Color("a6885888"))
	_hint(17, 124, "P", "Subclass" if _subclass_ready else "Character", _subclass_ready)
	_hint(128, 124, "I", "Inventory")
	_hint(235, 124, "K", "Skills")
	_hint(311, 124, "B", "Spell Book")


func _hint(x: int, y: int, code: String, caption: String, active := false) -> void:
	var width := 22 if code.length() == 1 else 45
	Style.key(self, code, x, y, width, active)
	Style.text(self, caption, x + width + 6, y, 83, 14, Style.GOLD if active else Style.PAPER)
