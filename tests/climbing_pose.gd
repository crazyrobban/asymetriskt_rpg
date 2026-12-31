extends "res://tests/climbing.gd"
## Follow the actual scaled rig and controller for the full ascent and descent.

const Gear := preload("res://inventory/gear.gd")
const G := Gear.ITEMS
const KIT := G.Shirt | G.Pants | G.Gloves | G.Shoes
const ARMOR := G.IronPlate | G.IronGloves | G.IronPants | G.IronBoots
const BUILDS := [
	[{"gender": "Female", "hair": "Ponytail", "height": 160}, G.Shirt | G.Pants | G.Torch],
	[{"height": 180, "fit": 95}, KIT | G.Dagger | G.SecondDagger],
	[{"height": 205, "fat": 91, "hair": "LongBraid"}, ARMOR | G.Cape | G.Sword | G.Shield],
]
const BONES := ["Hand", "Forearm", "Arm", "Shin", "Foot", "Toes", "Thigh"]
var _rotations := {}
var _ticks := 0


func run() -> void:
	Slots.directory = saves.get_current_dir()
	for i in BUILDS.size():
		if Slots.create(i, "Rook", "Rogue", BUILDS[i][0]) != OK:
			quit(1)
			return
		change_scene_to_file("res://levels/test_level.tscn")
		await scene_changed
		player = current_scene.player
		pose = player.climb.pose
		court = Court.new()
		current_scene.add_child(court)
		player.gear.worn = BUILDS[i][1]
		player.refresh_gear()
		var equipped: int = player.model.human.equipment
		var drawn: int = player.model.human.drawn_id
		await place(Vector3(0, 0, 5.57))
		_rotations.clear()
		physics_frame.connect(sample)
		key(KEY_W, true)
		await tap(KEY_SPACE)
		await until(Motion.HANG)
		key(KEY_W, false)
		await frames(36)
		await tap(KEY_D)
		await until(Motion.HANG)
		await tap(KEY_SPACE)
		await until(Motion.FREE)
		await frames(24)
		await place(Vector3.UP * Court.DECK)
		await brace(KEY_A)
		await frames(9)
		key(KEY_D, true)
		await tap(KEY_SPACE)
		key(KEY_D, false)
		await until(Motion.HANG)
		await frames(15)
		await tap(KEY_SPACE)
		await until(Motion.FREE)
		await frames(15)
		await tap(KEY_CTRL)
		await until(Motion.HANG)
		await tap(KEY_CTRL)
		await until(Motion.FREE)
		await frames(32)
		if i == 0:
			await _glancing_catch(true)
		await _glancing_catch()
		await _free_hang()
		physics_frame.disconnect(sample)
		await frames(38)
		check(player.is_on_floor() and player.model.crouch < 0.02, "Did not rise from landing")
		check(player.model.human.equipment == equipped and player.model.human.drawn_id == drawn,
				"Did not restore equipment after lowering")
		if equipped & G.Torch:
			check(player.model.human.off_weapon.visible, "Lost the torch on landing")
		if failed:
			break
	check(_ticks > 1800, "Missing animation samples")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	if not failed:
		print("PASS: %d climbing poses, grips, extension, knee and foot clearance, equipped loadouts and landings" % _ticks)
	quit(1 if failed else 0)


func _glancing_catch(steer_away := false) -> void:
	# A boot grazing the rim cancels velocity into the wall before the
	# hands reach it. Keep aiming across the gap, slightly off centre.
	await place(Vector3(6.8, Court.EAST, 0), deg_to_rad(10))
	key(KEY_SHIFT, true)
	key(KEY_A, true)
	for i in 64:
		if player.position.x <= 3.4:
			break
		await physics_frame
	await tap(KEY_SPACE)
	if steer_away:
		for i in 78:
			if player.climb._skimming:
				break
			await physics_frame
		check(player.climb._skimming and not pose.active, "Hands attached at knee height")
		key(KEY_A, false)
		key(KEY_SHIFT, false)
		key(KEY_D, true)
		await frames(24)
		key(KEY_D, false)
		await frames(50)
		check(not pose.active and player.is_on_floor() and absf(player.position.y - Court.DECK) < 0.02,
				"Steering away did not cancel a glancing catch")
		return
	var caught := await until(Motion.HANG)
	key(KEY_A, false)
	key(KEY_SHIFT, false)
	if not caught:
		return
	check(player.climb.ledge.wall == court.get_node("WestTower"), "Missed the rim at an angle")
	await tap(KEY_SPACE)
	await until(Motion.FREE)
	await frames(24)
	check(player.is_on_floor() and absf(player.position.y - Court.WEST) < 0.01, "Failed the angled crossing")


func _free_hang() -> void:
	# Leave the street open beneath a thin timber stage.
	Court.climbable(current_scene, Vector3(15, 2.72, 0), Vector3(6, 0.42, 4), "Beam", &"wood")
	await place(Vector3(15, 0, 4.07))
	key(KEY_W, true)
	await tap(KEY_SPACE)
	await until(Motion.HANG)
	key(KEY_W, false)
	check(pose.open_below, "No free hang on the beam")
	await frames(132)
	await tap(KEY_A)
	await until(Motion.HANG)
	await tap(KEY_SPACE)
	await until(Motion.FREE)
	await frames(18)
	await tap(KEY_CTRL)
	await until(Motion.HANG)
	await tap(KEY_CTRL)
	await until(Motion.FREE)


func sample() -> void:
	if not pose.active or failed:
		_rotations.clear()
		return
	_ticks += 1
	var human = player.model.human
	var rig: Skeleton3D = human.skeleton
	if human.off_id == G.Torch:
		check(not human.off_weapon.visible, "The torch stayed in the climbing hand")
	check(human.stow > 0.99, "A weapon remained drawn")
	var edge = player.climb.ledge
	var support := pose.move in [Motion.HANG, Motion.PULL, Motion.LOWER]
	var catch_settled := pose.move == Motion.CATCH and pose.phase > 0.39
	var braced := pose.move == Motion.BRACE and pose.phase > 0.33
	var grip := (support and pose.ascent < 0.48) or catch_settled
	for side in ["Left", "Right"]:
		for part in BONES:
			var id := rig.find_bone(side + part)
			var joint := rig.get_bone_pose_rotation(id)
			check(joint.is_finite(), "Invalid joint " + side + part)
			if _rotations.has(id) and (support or catch_settled):
				check(_rotations[id].angle_to(joint) < deg_to_rad(38), "Joint flipped " + side + part)
			_rotations[id] = joint
			var point := rig.to_global(rig.get_bone_global_pose(id).origin)
			if braced and (part == "Hand" or (part == "Toes" and side == "Right")):
				var distance: float = (point - player.global_position).dot(player.climb.normal) + 0.32
				check(distance > 0.0 and distance < 0.085, "Missed wall plant " + side + part)
			if not edge or not (support or catch_settled):
				continue
			var offset: Vector3 = point - edge.lip
			var depth := offset.dot(edge.normal)
			if offset.y < 0.0:
				check(depth > -0.003, "Joint crossed the wall " + side + part)
			if part == "Foot" and pose.open_below and pose.move == Motion.HANG:
				check(depth > 0.38, "Missing leg swing " + side)
			if part == "Hand" and grip:
				check(absf(offset.y - 0.04) < 0.027 and absf(depth - 0.042) < 0.028,
						"Lost hand contact " + side)
