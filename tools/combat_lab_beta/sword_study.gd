extends RefCounted
## Use the two original knight sword curves with the game's swept greatsword
## edge. The axe controller continues to handle guards, dodges and footwork.
const Knight := preload("res://tools/combat_lab/knight.gd")
const A := preload("res://tools/combat_lab/playtest.gd").Action
const Blade := preload("res://player/one_handed_blade.gd")
const G := preload("res://inventory/gear.gd").ITEMS


static func equip(fighter, sword: bool, armour: int) -> void:
	var outfit: int = [G.Shirt | G.Pants | G.Shoes | G.Gloves,
		G.IronChain | G.ChainHelm | G.ChainPants | G.ChainBoots | G.ChainGloves][armour]
	fighter.model.human.wear(outfit | (G.Greatsword if sword else G.Greataxe))


static func begin(fighter, next: int, axis: Vector2) -> void:
	if fighter.action != A.IDLE: return
	var high := next == A.OVERHEAD
	fighter.action = A.OVERHEAD if high else A.LIGHT
	fighter.hit = false
	fighter.reacting = false
	fighter.outcome_tick = -1
	fighter._open_frame = 0
	fighter._close_frame = 0
	fighter.parried = false
	fighter.frame = 0
	fighter.queued = false
	fighter.actor.rotation.y = fighter._heading()
	fighter.grip = int(axis.x < 0)
	fighter.grip_space.basis = Basis.FLIP_X if fighter.grip else Basis.IDENTITY
	if "trim" in fighter.attack:
		fighter.attack.trim = Vector2(0, 100)
		fighter.attack.start_pose = Blade.WINDUP
	fighter.attack.start(G.Greatsword, Blade.Move.OVERHEAD if high else Blade.Move.LEFT)
	fighter.attack.timing = null


static func tick(fighter) -> void:
	var weapon: Node3D = fighter.model.human.weapon
	var previous := weapon.global_transform
	var offset := 2.2 if fighter.action == A.OVERHEAD else 0.0
	var time: float = (fighter.frame - Knight.CONTACT + Knight.Study.ARRIVAL + offset) * 0.01
	var pose := maxf(0, Knight.Study.Slash._sample(Knight.Study.SWORD_PATH, time))
	fighter.attack.progress = pose
	fighter.model.animate_motion(0, fighter.STEP, false, false, pose, false, fighter.attack.move)
	fighter.attack.strike_with_weapon(fighter.actor, previous, weapon.global_transform, fighter.STEP)
	if fighter.frame >= Knight.TOTAL:
		fighter.attack.cancel()
		fighter._idle()


static func guard_pose(fighter) -> void:
	# The game's automatic overhead hook only runs with an axe equipped.
	# Explicitly apply the lab's directional guard to the mounted sword.
	var model = fighter.model
	model.animate_motion(0, fighter.STEP, false, false, 1.0, false, fighter.MOVE)
	var step: Vector3 = fighter.guard.apply(model, 0.0)
	model.human.apply_pose()
	model.position.y = model.human.plant_feet(1.0, 1.0, 0.0, step)
	model.human.shape_knees()
	model.human.fit_weapon()
