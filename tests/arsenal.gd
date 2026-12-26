extends SceneTree
## Sample the actual skinned rig at both ends of the character size range.
const Gear := preload("res://inventory/gear.gd")
const Blade := preload("res://player/one_handed_blade.gd")
const Model := preload("res://player/class_model.gd")
const G := Gear.ITEMS
const KITS := {
	G.Sword: 0.962,
	G.Axe: 0.70,
	G.Dagger: 0.492,
	G.Staff: 1.161,
	G.Sword | G.Staff: 0.962,
	G.Dagger | G.SecondDagger: 0.492,
	G.Greataxe: 1.216,
	G.Greatsword: 1.57,
	G.Sword | G.Shield: 0.962,
	G.Axe | G.Shield: 0.70,
	G.Mace: 0.816,
	G.Mace | G.Shield: 0.816,
}
var failed := {}


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	if not ok and not failed.has(label):
		push_error(label)
		failed[label] = true


func run() -> void:
	for role in ["Warrior", "Rogue", "Mage"]:
		for height in [160, 205]:
			var model := Model.new(role, {"height": height, "fat": 100 if height == 205 else 0})
			root.add_child(model)
			for kit in KITS:
				model.human.wear(kit)
				model.striking_left = false
				check_kit(model, kit, KITS[kit])
				if model.human.off_id in [G.SecondDagger, G.Staff]:
					model.striking_left = true
					check_kit(model, kit, KITS[kit])
			model.free()
	if failed.is_empty():
		print("PASS: 3 classes, %d weapon sets, footwork, breathing, four directions, grips and recovery" % KITS.size())
	quit(0 if failed.is_empty() else 1)


func check_kit(model: Model, kit: int, length: float) -> void:
	var human := model.human
	var rig := human.skeleton
	var name := model.base_class + " " + str(kit) + (" left " if model.striking_left else " right ")
	for bone in ["Torso", "LeftArm", "RightArm"]:
		var joint := rig.find_bone(bone)
		var low := INF
		var high := -INF
		for i in 24:
			model.animate_motion(0, 0.15, false, false)
			var height := rig.get_bone_global_pose(joint).origin.y
			low = minf(low, height)
			high = maxf(high, height)
		check(high - low > 0.01 and high - low < 0.02, name + bone + " breathing")
	var ready := human.weapon.global_transform
	var second := human.off_weapon.global_transform if human.off_weapon else Transform3D.IDENTITY
	check_stance(model, name)
	if kit == G.Greatsword:
		check(ready.basis.y.x > 0.85 and ready.origin.x > 0.1, name + " right-side greatsword")
	if kit == G.Staff:
		check(human.spacing > 0.28, name + " hands too close together")
	elif human.off_id == G.Staff:
		check(human.spacing == 0.0, name + " paired staff must stay one-handed")
	if human.off_id == G.SecondDagger:
		model.animate_motion(0, 0.5, false, false, 1.0, true)
		var a := human.weapon.global_transform
		var b := human.off_weapon.global_transform
		var right_tip := a * (Vector3.UP * length)
		var left_tip := b * (Vector3.UP * length)
		check(a.origin.x > 0 and b.origin.x < 0 and right_tip.x < -0.07 and left_tip.x > 0.07,
				name + " blades must cross in front of the chest")
		var near := Geometry3D.get_closest_points_between_segments(a.origin, right_tip, b.origin, left_tip)
		var gap := near[0].distance_to(near[1])
		check(gap > 0.015 and gap < 0.12, name + " crossed blade separation")
		check_stance(model, name)
		model.animate_motion(0, 0.5, false, false)
		ready = human.weapon.global_transform
		second = human.off_weapon.global_transform
	if human.off_id == G.Shield:
		var rest := human.off_weapon.global_position
		model.animate_motion(0, 0.5, false, false, 1.0, true)
		var raised := human.off_weapon.global_position
		check(raised.y > rest.y + 0.12 and absf(raised.x) < 0.24, name + " block")
		check_stance(model, name)
		check_shield(model, length, name + " block")
		model.animate_motion(0, 0.5, false, false)
		check(human.off_weapon.global_position.distance_to(rest) < 0.02, name + " lower")
		ready = human.weapon.global_transform
		second = human.off_weapon.global_transform
	for move in [Blade.Move.LEFT, Blade.Move.RIGHT, Blade.Move.OVERHEAD, Blade.Move.STAB]:
		var label: String = name + Blade.Move.keys()[move]
		var start: Vector3
		var finish: Vector3
		for i in 101:
			model.animate_motion(0, 0, false, false, i * 0.01, false, move)
			var pose := human.weapon.global_transform
			if i in [23, 41, 59]:
				check_stance(model, label)
			if human.off_weapon:
				var hand_l := rig.get_bone_global_pose(rig.find_bone("LeftHand"))
				var center := rig.to_global(hand_l * human.grip_offset(-1.0))
				check(center.distance_to(human.off_weapon.global_position) < 0.002, label + " off-hand grip")
			if kit & G.Dagger:
				check_knives(model, label)
			if kit & G.Staff:
				var pole := human.weapons.Staff as Node3D
				var hip := rig.to_global(rig.get_bone_global_pose(rig.find_bone("Torso")).origin)
				var neck := rig.to_global(rig.get_bone_global_pose(rig.find_bone("Head")).origin)
				var ends := Geometry3D.get_closest_points_between_segments(hip, neck,
						pole.to_global(Vector3.DOWN * 0.812), pole.to_global(Vector3.UP * 1.161))
				check(ends[0].distance_to(ends[1]) > 0.20, label + " staff through body " + str(i))
			if kit & Gear.HEAVY or kit == G.Staff:
				var left := rig.get_bone_global_pose(rig.find_bone("LeftHand"))
				var palm_left := rig.to_global(left * human.grip_offset(-1.0))
				var haft := pose * (Vector3.DOWN * (human.spacing + human.grip_slide))
				check(haft.distance_to(palm_left) < 0.006, label + " second grip " + str(i))
			if human.off_id == G.Shield:
				check_shield(model, length, label + " frame " + str(i))
			var tip := pose * (Vector3.UP * length)
			if human.off_id == G.Staff:
				var off := human.off_weapon.global_transform
				var crystal := off * (Vector3.UP * 1.161)
				var pair := Geometry3D.get_closest_points_between_segments(pose.origin, tip,
						off * (Vector3.DOWN * 0.812), crystal)
				check(pair[0].distance_to(pair[1]) > 0.10, label + " sword hit staff " + str(i))
				if model.striking_left:
					tip = crystal
			if human.off_id == G.SecondDagger:
				var off := human.off_weapon.global_transform
				var other := off * (Vector3.UP * 0.492)
				var pair := Geometry3D.get_closest_points_between_segments(pose.origin, tip, off.origin, other)
				check(pair[0].distance_to(pair[1]) > 0.065, label + " crossed blades " + str(i))
				if model.striking_left:
					tip = other
			if move == Blade.Move.OVERHEAD:
				check(tip.y >= 0.0, label + " point below ground")
				if kit == G.Greataxe:
					var edge := pose * Vector3(0.268, 1.094, 0)
					check(edge.y >= 0.0, label + " axe edge below ground")
			if i == 41 and kit & (G.Axe | G.Greataxe):
				var edge := pose.basis.x
				if move == Blade.Move.LEFT:
					check(edge.x < -0.85, label + " cutting edge")
				if move == Blade.Move.RIGHT:
					check(edge.x > 0.85, label + " cutting edge")
				if move == Blade.Move.OVERHEAD:
					check(edge.y < -0.85, label + " cutting edge")
			if i == 23:
				start = tip
			if i == 59:
				finish = tip
			var hand := rig.get_bone_global_pose(rig.find_bone("RightHand"))
			var palm := rig.to_global(hand * human.grip_offset(1.0))
			check(palm.distance_to(pose * (Vector3.DOWN * human.grip_slide)) < 0.002, label + " grip")
		match move:
			Blade.Move.LEFT:
				check(start.x - finish.x > 0.6, label + " forehand")
			Blade.Move.RIGHT:
				check(finish.x - start.x > 0.6, label + " backhand")
			Blade.Move.OVERHEAD:
				check(start.y - finish.y > 0.45, label + " chop")
			Blade.Move.STAB:
				check(start.z - finish.z > 0.22, label + " thrust")
		check(human.weapon.global_transform.is_equal_approx(ready), label + " recovery")
		if human.off_weapon:
			check(human.off_weapon.global_transform.is_equal_approx(second), label + " off-hand recovery")
	human.sheathed = true
	for i in 30:
		model.animate_motion(0, 1.0 / 60.0, false, false)
		if kit == G.Greatsword:
			check(human.weapon.to_global(Vector3.UP * length).y > 0.0, name + " sheathing below floor")
			if human.stow < 0.55:
				var hand := rig.get_bone_global_pose(rig.find_bone("RightHand"))
				var palm := rig.to_global(hand * human.grip_offset(1.0))
				check(palm.distance_to(human.weapon.global_position) < 0.002, name + " lost stow grip")
	check(human.drawn_id == 0 and human.main_target == Transform3D.IDENTITY
			and human.left_target == Transform3D.IDENTITY, name + " stow")
	if kit == G.Greatsword:
		var tip := human.weapon.to_global(Vector3.UP * length)
		check(human.weapon.global_basis.y.y < -0.7 and tip.y > 0 and tip.z > 0.1, name + " back carry")
	human.sheathed = false
	for i in 30:
		model.animate_motion(0, 1.0 / 60.0, false, false)
	check(human.weapon.global_position.distance_to(ready.origin) < 0.025, name + " redraw")


func check_shield(model: Model, length: float, label: String) -> void:
	var human := model.human
	var relative := human.off_weapon.global_transform.affine_inverse() * human.weapon.global_transform
	var plate := AABB(Vector3(-0.31, -0.44, -0.21), Vector3(0.62, 0.82, 0.17))
	check(plate.intersects_segment(relative.origin, relative * (Vector3.UP * length)) == null,
			label + " crossed shield")
	if human.weapon_id == G.Mace:
		check(plate.grow(0.10).intersects_segment(relative * (Vector3.UP * 0.546),
				relative * (Vector3.UP * 0.75)) == null, label + " mace head crossed shield")
	if human.weapon_id == G.Axe:
		check(plate.intersects_segment(relative * Vector3(0, 0.54, 0), relative * Vector3(0.26, 0.54, 0)) == null,
				label + " axe edge crossed shield")


func check_knives(model: Model, label: String) -> void:
	var human := model.human
	var rig := human.skeleton
	for side in ["Left", "Right"]:
		var knife := human.off_weapon if side == "Left" else human.weapon
		if not knife:
			continue
		var palm := rig.get_bone_global_pose(rig.find_bone(side + "Hand"))
		var thumb := (rig.global_basis * -palm.basis.z).normalized()
		var alignment := thumb.dot(knife.global_basis.y)
		check(alignment < -0.95 if model.base_class == "Rogue" else alignment > 0.95, label + " grip direction")


func check_stance(model: Model, label: String) -> void:
	var rig := model.human.skeleton
	var left := rig.get_bone_global_pose(rig.find_bone("LeftFoot"))
	var right := rig.get_bone_global_pose(rig.find_bone("RightFoot"))
	check(right.origin.x - left.origin.x > 0.45, label + " feet too narrow")
	check(absf(left.origin.z - right.origin.z) > 0.34, label + " missing stagger")
	if model.human.off_id == G.Shield:
		check(left.origin.z < right.origin.z, label + " wrong foot ahead of shield")
	for side in ["Left", "Right"]:
		var id := rig.find_bone(side + "Foot")
		var pose := rig.get_bone_global_pose(id)
		var sole := rig.to_global(pose.origin).y - rig.get_bone_global_rest(id).origin.y * model.human.scale.y
		check(absf(sole) < 0.002 and pose.basis.y.dot(Vector3.UP) > 0.999, label + " sole off ground")
		check(absf(pose.basis.z.x) > 0.09, label + " toes facing straight ahead")
		check(rig.get_bone_pose_rotation(rig.get_bone_parent(id)).get_angle() > 0.38, label + " knee locked")
