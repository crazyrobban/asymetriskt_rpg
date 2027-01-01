extends RefCounted
## Animate only the portrait rig. No input injection, hit detection or stamina spending.

const Dodge := preload("res://player/dodge.gd")
const Blade := preload("res://player/one_handed_blade.gd")
const Melee := preload("res://player/melee.gd")
const Gear := preload("res://inventory/gear.gd")
const Model := preload("res://player/class_model.gd")

enum Action { DODGE, GUARD, SWING, OVERHEAD, STAB, SWEEP, SNEAK, JUMP, TRAUMA }
const WINDUP := 0.4
const ATTACKS := {Action.SWING: Blade.Move.LEFT, Action.OVERHEAD: Blade.Move.OVERHEAD,
		Action.STAB: Blade.Move.STAB, Action.SWEEP: Blade.Move.SWEEP, Action.TRAUMA: Blade.Move.TRAUMA}

var action := Action.DODGE
var kind := Dodge.Kind.NONE
var equipped := 0
var _gear: Gear
var sample := false
var weapon := 0
var offhand := 0
var cooldown := 0.0
var slow := false
var playing := true
var _dodge := Dodge.new()
var _clock := 0.0
var _other_side := false
var _sneak_speed := 0.0
var _jump_speed := 0.0
var _gravity := 0.0


func setup(player: CharacterBody3D) -> void:
	var role: String = player.model.base_class
	kind = Dodge.kind_for(role, player.character.get("teleport_dodge", false))
	_gear = player.gear
	equipped = _gear.worn
	_sneak_speed = player.sneak_speed
	_jump_speed = player.jump_speed
	_gravity = absf(player.get_gravity().y)


func select(next: Action, model: Model) -> void:
	# Show a temporary weapon in the preview when a skill needs different gear.
	var loadout := equipped
	if next == Action.TRAUMA and Gear.main_hand(equipped) != Gear.ITEMS.Dagger:
		loadout = (equipped & ~Gear.WEAPONS) | Gear.ITEMS.Dagger
	elif next == Action.SWEEP and not Gear.main_hand(equipped):
		loadout |= Gear.ITEMS.Sword
	sample = loadout != equipped
	weapon = Gear.main_hand(loadout)
	offhand = Gear.off_hand(loadout)
	cooldown = Melee.attack_cooldown(weapon, model.base_class == "Rogue")
	var finish := _gear.tailoring(loadout)
	if model.human.equipment != loadout or model.human.tailoring != finish:
		model.human.wear(loadout, finish)
	model.human.sheathed = false
	model.human.stow = 0.0
	model.striking_left = false
	model.animate_motion(0.0, 0.35, false, false)
	_clock = 0.0
	action = next
	_other_side = false
	playing = true


func low_arc() -> bool:
	return action == Action.DODGE and kind == Dodge.Kind.ROLL


func field_of_view() -> float:
	# Fixed for the whole loop so the camera never pumps during each swing.
	# Angles cover the furthest limb or weapon tip at any turntable rotation.
	var wide := action in ATTACKS or action in [Action.DODGE, Action.JUMP]
	match weapon:
		Gear.ITEMS.Staff, Gear.ITEMS.Greatsword:
			return 69.0 if wide else 55.0
		Gear.ITEMS.Greataxe:
			return 62.0 if wide else 46.0
		Gear.ITEMS.Sword:
			return 52.0 if wide else 44.0
		Gear.ITEMS.Mace, Gear.ITEMS.Axe:
			return 49.0 if wide else 36.0
	if action in [Action.DODGE, Action.JUMP, Action.OVERHEAD, Action.TRAUMA]:
		return 40.0
	return 36.0 if weapon else 31.0


func advance(model: Model, delta: float) -> void:
	if not playing:
		return
	delta = minf(delta, 0.05) * (0.5 if slow else 1.0)
	_clock += delta
	if _clock > 2.1:
		_clock -= 2.1
		_other_side = not _other_side
	var t := _clock - WINDUP
	var attack := 1.0
	var move := Blade.Move.LEFT
	_dodge.move = 0
	model.striking_left = false
	if action == Action.DODGE and t >= 0.0 and t < Dodge.DURATION[kind]:
		_dodge.move = kind * (-1 if _other_side else 1)
		_dodge.phase = t / Dodge.DURATION[kind]
	elif action in ATTACKS and t >= 0.0:
		move = ATTACKS[action]
		if action == Action.SWING and _other_side:
			move = Blade.Move.RIGHT
		model.striking_left = _other_side and action not in [Action.SWEEP, Action.TRAUMA] and offhand in [
			Gear.ITEMS.SecondDagger, Gear.ITEMS.Staff]
		var duration := Melee.attack_cooldown(offhand, false) if model.striking_left else cooldown
		attack = minf(1.0, t / duration)
		model.striking_left = model.striking_left and attack < Melee.RECOVERED
	var sneak := action == Action.SNEAK
	var pace := _sneak_speed if sneak else 0.0
	var lift := maxf(0.0, _jump_speed * t - _gravity * t * t * 0.5) if action == Action.JUMP else 0.0
	var guard := action == Action.GUARD and t >= 0.0 and t < 1.17
	model.animate_motion(pace, delta, lift > 0.0, sneak, attack, guard, move,
			-model.global_basis.z * pace, _dodge)
	# Compress travel to keep the feet over the turntable.
	model.position.y += lift * 0.45
