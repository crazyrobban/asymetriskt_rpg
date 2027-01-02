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
		for gender in ["Male", "Female"]:
			for height in [160, 205]:
				check_build(role, gender, height)
	if failed.is_empty():
		print("PASS: 3 classes, %d weapon sets, footwork, breathing, four directions, grips and recovery" % KITS.size())
	quit(0 if failed.is_empty() else 1)


func check_build(role: String, gender: String, height: int) -> void:
	var model := Model.new(role, {"height": height, "fat": 100 if height == 205 else 0,
			"gender": gender, "fit": 0 if height == 205 else 100})
	root.add_child(model)
	var stances := {}
	# Exercise both the uncovered palms and fitted gloves on the same sockets.
	var outfit := (G.Shirt | G.Pants | G.Shoes | G.Gloves) if gender == "Female" else 0
	for kit in KITS:
		model.human.wear(kit | outfit)
		model.striking_left = false
		check_kit(model, kit, KITS[kit])
		check_lowering(model, kit)
		var rig := model.human.skeleton
		var ankle := rig.get_bone_global_pose(rig.find_bone("LeftFoot")).origin.snappedf(0.005)
		check(not stances.has(ankle), "Duplicate ready stance for " + str(kit))
		stances[ankle] = kit
		if model.human.off_id in [G.SecondDagger, G.Staff]:
			model.striking_left = true
			check_kit(model, kit, KITS[kit])
	# Replay the lab-only clip through the same multi-size grip and stance checks.
	model.human.wear(G.Greataxe | outfit)
	model.overhead = Model.Overhead.new(preload("res://tools/combat_lab/offset.glb"))
	check_kit(model, G.Greataxe, KITS[G.Greataxe], true)
	model.free()


func check_kit(model: Model, kit: int, length: float, offset := false) -> void:
	var human := model.human
	var rig := human.skeleton
	var name := "%s %s %d cm, %d %s " % [model.base_class, model.appearance.gender,
			model.appearance.height, kit, "left" if model.striking_left else "right"]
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
	if human.off_id in [G.SecondDagger, G.Staff]:
		check_parry(model, length, name)
	var ready := human.weapon.global_transform
	var second := human.off_weapon.global_transform if human.off_weapon else Transform3D.IDENTITY
	check_stance(model, name)
	if kit == G.Greatsword:
		check(ready.basis.y.x > 0.85 and ready.origin.x > 0.1, name + " right-side greatsword")
	if kit == G.Staff:
		check(human.spacing > 0.28, name + " hands too close together")
		var butt := ready * (Vector3.DOWN * 0.812)
		check(ready.basis.y.y > 0.93 and butt.y > 0 and butt.y < 0.22, name + " high staff " + str(butt))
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
		if offset and move != Blade.Move.OVERHEAD:
			continue
		var label: String = name + Blade.Move.keys()[move] + (" offset" if offset else "")
		var start: Vector3
		var finish: Vector3
		var previous := {}
		var chop: bool = kit == G.Greataxe and move == Blade.Move.OVERHEAD
		var apex_height := 0.0
		for i in 101:
			model.animate_motion(0, 0, false, false, i * 0.01, false, move)
			var pose := human.weapon.global_transform
			var expected_step := Vector3.ZERO
			if chop:
				var clip := model.overhead.clip
				expected_step = clip.position_track_interpolate(model.overhead.lead, i * 0.01) * human.scale
				if i == (29 if offset else 23):
					apex_height = model.position.y
				if offset and i == 17:
					var rear := pose * Vector3(-0.268, 1.094, 0)
					check(rear.z > 1.0 and rear.y > 0.0 and rear.y < 0.26, label + " low rear edge")
				if offset and i in [28, 30, 32, 34]:
					var head := rig.to_global(rig.get_bone_global_pose(rig.find_bone("Head")).origin)
					var near := Geometry3D.get_closest_point_to_segment(head, pose * (Vector3.DOWN * 0.577),
							pose * (Vector3.UP * length))
					check(near.x > head.x + 0.22, label + " shaft must pass right of head")
				if i == 23:
					check(expected_step.y > 0.06 and pose.basis.y.z > 0.3, label + " missing loaded lift")
				if i >= 31 and i <= 71:
					check(absf(expected_step.y) < 0.002 and absf(expected_step.z / human.scale.z + 0.14) < 0.002,
							label + " lead foot must stay planted through impact")
				if i == 57:
					check(apex_height - model.position.y > 0.16 and model.torso.rotation.x < -0.75,
							label + " missing weight transfer")
				if i >= 92:
					check(expected_step.length() < 0.002, label + " foot failed to return")
			check_continuity(rig, previous, label, expected_step)
			if i in [41, 59] or i == (31 if chop else 23):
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
			check(tip.y >= 0.0, label + " point below ground")
			if kit & Gear.HEAVY:
				check_handle(model, tip, label)
			if move == Blade.Move.OVERHEAD and kit == G.Greataxe:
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
			if i == (32 if offset else 23):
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
	check_travel(model, length, name)


func check_travel(model: Model, length: float, label: String) -> void:
	var human := model.human
	for i in 112:
		var speed := 6.5 if i < 36 else 0.0
		model.animate_motion(speed, 1.0 / 60.0, false, i >= 44 and i < 88, 1.0, i >= 62 and i < 80)
		if human.off_id == G.Shield:
			check_shield(model, length, label + " moving")
		var pose := human.weapon.global_transform
		var tip := pose * (Vector3.UP * length)
		check(tip.y > 0.0, label + " point below ground in motion")
		if human.weapon_id & Gear.HEAVY:
			check_handle(model, tip, label + " moving")
	if human.off_id in [G.SecondDagger, G.Staff] and not model.striking_left:
		check_sneak_parry(model, length, label)


func check_sneak_parry(model: Model, length: float, label: String) -> void:
	var human := model.human
	var rig := human.skeleton
	var staff := human.off_id == G.Staff
	for i in 152:
		# Alternate the block independently of the gait. Catch the low
		# point on both entry and release as each knee comes forward.
		var dir := Vector3.LEFT if i < 76 else Vector3.FORWARD
		model.animate_motion(1.65, 1.0 / 60.0, false, true, 1.0, i % 34 >= 17, 0, dir * 1.65)
		var primary := human.weapon.global_transform
		var second := human.off_weapon.global_transform
		var low := second * (Vector3.DOWN * (0.812 if staff else 0.0))
		var high := second * (Vector3.UP * (1.161 if staff else 0.492))
		var tip := primary * (Vector3.UP * length)
		var pair := Geometry3D.get_closest_points_between_segments(primary.origin, tip, low, high)
		check(pair[0].distance_to(pair[1]) > (0.10 if staff else 0.035), label + " crouched parry overlap")
		if staff:
			check(low.y > 0.0, label + " staff below ground while sneaking")
		else:
			var hip := rig.to_global(rig.get_bone_global_pose(rig.find_bone("RightThigh")).origin)
			var knee := rig.to_global(rig.get_bone_global_pose(rig.find_bone("RightShin")).origin)
			var near := Geometry3D.get_closest_points_between_segments(hip, knee, primary.origin, tip)
			check(near[0].distance_to(near[1]) > 0.10, label + " dagger crossed bent knee")
	model.animate_motion(0.0, 0.5, false, false)


func check_handle(model: Model, tip: Vector3, label: String) -> void:
	var human := model.human
	var rig := human.skeleton
	var hip := rig.to_global(rig.get_bone_global_pose(rig.find_bone("Torso")).origin)
	var neck := rig.to_global(rig.get_bone_global_pose(rig.find_bone("Head")).origin)
	var length := 0.405 if human.weapon_id == G.Greatsword else 0.577
	var pommel := human.weapon.to_global(Vector3.DOWN * length)
	var near := Geometry3D.get_closest_points_between_segments(hip, neck, pommel, tip)
	check(near[0].distance_to(near[1]) > 0.19, label + " handle through torso")


func check_continuity(rig: Skeleton3D, previous: Dictionary, label: String, step: Vector3) -> void:
	# Sample both arms, including the supporting hand. A correct grip at each
	# endpoint can still hide a wrist flip or an elbow popping through the chest.
	for side in ["Left", "Right"]:
		var wrist := rig.get_bone_global_pose(rig.find_bone(side + "Hand")).basis.get_rotation_quaternion()
		var elbow := rig.get_bone_global_pose(rig.find_bone(side + "Forearm")).origin
		var foot := rig.to_global(rig.get_bone_global_pose(rig.find_bone(side + "Foot")).origin)
		if side == "Left":
			foot -= step
		if previous.has(side):
			var last: Dictionary = previous[side]
			check(wrist.angle_to(last.wrist) < deg_to_rad(35), label + " " + side + " wrist snap")
			check(elbow.distance_to(last.elbow) < 0.13, label + " " + side + " elbow snap")
			check(foot.distance_to(last.foot) < 0.003, label + " " + side + " planted foot slid")
		else:
			previous[side] = {"foot": foot}
		previous[side].wrist = wrist
		previous[side].elbow = elbow


func check_parry(model: Model, length: float, label: String) -> void:
	var human := model.human
	var staff := human.off_id == G.Staff
	for i in 48:
		model.animate_motion(0, 1.0 / 120.0, false, false, 1.0, i < 21)
		var a := human.weapon.global_transform
		var b := human.off_weapon.global_transform
		var pair := Geometry3D.get_closest_points_between_segments(a.origin, a * (Vector3.UP * length),
				b * (Vector3.DOWN * (0.812 if staff else 0.0)), b * (Vector3.UP * (1.161 if staff else 0.492)))
		check(pair[0].distance_to(pair[1]) > (0.10 if staff else 0.035), label + " parry overlap")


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


func check_lowering(model: Model, kit: int) -> void:
	# The endpoints can look right while the in-between poses sink through
	# the floor. A ready stance gathers the feet one at a time.
	var rig := model.human.skeleton
	for sneak in [true, false]:
		var steps := {}
		for tick in 20:
			model.animate_motion(0.0, 1.0 / 60.0, false, sneak)
			var floor_height := INF
			for side in ["Left", "Right"]:
				var heel := rig.global_transform * rig.get_bone_global_pose(rig.find_bone(side + "Foot"))
				var toes := rig.global_transform * rig.get_bone_global_pose(rig.find_bone(side + "Toes"))
				var contact := minf((heel * Vector3(0, -0.092, 0.068)).y, (toes * Vector3(0, -0.020, -0.074)).y)
				if contact > 0.012:
					steps[side] = true
				floor_height = minf(floor_height, contact)
			check(absf(floor_height) < 0.002, "Lost ground contact while toggling sneak with %d" % kit)
		check(steps.size() == 2, "Slid into or out of a crouch with %d" % kit)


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
