extends SceneTree
## Drive the real skeleton through starts, turns and stops at both size limits.

const Dodge := preload("res://player/dodge.gd")
const Model := preload("res://player/class_model.gd")
const Gear := preload("res://inventory/gear.gd")
const Cloak := preload("res://player/cloak.gd")
const Wind := preload("res://levels/world/wind.gd")
const G := Gear.ITEMS
const HEM := Cloak.HEM
const STEP := 1.0 / 60.0

var failed := false


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok and not failed:
		push_error(message)
		failed = true


func run() -> void:
	for role in ["Warrior", "Mage", "Rogue"]:
		for size in [0, 100]:
			var actor := Model.new(role, {"height": 160 if size == 0 else 205,
					"fat": size, "fit": size, "gender": "Female" if role == "Warrior" else "Male"})
			root.add_child(actor)
			actor.human.wear(Gear.CLOTHES)
			exercise(actor, size)
			for weapon in [Gear.ITEMS.Greatsword, Gear.ITEMS.Greataxe]:
				check_carry(actor, weapon)
			actor.free()
	check_contact()
	check_rate()
	for cape: int in [0, G.Cape]:
		check_roll(cape)
		check_sword_arc(cape)
	check_handoff()
	check_daggers()
	check_sprint()
	for gear in [G.Sword | G.Shield, G.Sword | G.RoundShield, G.Staff, G.Sword | G.Staff]:
		check_mount(gear)
	await check_scenery()
	if not failed:
		print("PASS: cloak drape, body and scenery contact, wind, stowage, tumbles, frame rates, respawn and re-equipping")
	quit(1 if failed else 0)


# Match the level builders. A rotated static body may own many colliders
# such as tree trunks, each at a different offset.
func check_scenery() -> void:
	var scenery := StaticBody3D.new()
	scenery.rotation.y = 0.47
	var wall := BoxShape3D.new()
	wall.size = Vector3(3.0, 3.0, 0.12)
	var tree := CylinderShape3D.new()
	tree.radius = 0.28
	tree.height = 3.0
	var rock := SphereShape3D.new()
	rock.radius = 0.28
	for shape: Shape3D in [wall, tree, rock]:
		var part := CollisionShape3D.new()
		part.shape = shape
		part.position = Vector3(6.0 * scenery.get_child_count(), 0.73, 0)
		scenery.add_child(part)
	root.add_child(scenery)
	await physics_frame
	await physics_frame
	var actor := Model.new("Warrior", {"height": 205, "fit": 100, "fat": 100})
	root.add_child(actor)
	actor.human.wear(G.Robes | G.Cape)
	var cloth := actor.human.cloak
	var body := actor.human.skeleton
	for part: CollisionShape3D in scenery.get_children():
		var extent := wall.size.z * 0.5 if part.shape == wall else tree.radius
		actor.position = part.to_global(Vector3(0, -0.73, -extent - 0.322))
		var gap := INF
		var widest := 0.0
		for tick in 156:
			var spin := smoothstep(35, 56, tick) - 1.0
			spin += smoothstep(80, 112, tick) - smoothstep(145, 155, tick)
			actor.rotation.y = scenery.rotation.y + 1.54 * spin
			actor.animate_motion(0.0, STEP, false, tick >= 105 and tick < 133)
			var to_solid := part.global_transform.affine_inverse() * body.global_transform
			for i in range(Cloak.COLS, Cloak.COUNT):
				var p := to_solid * cloth.points[i]
				var distance := -p.z
				if part.shape == tree:
					distance = Vector2(p.x, p.z).length()
				elif part.shape == rock:
					distance = p.length()
				gap = minf(gap, distance - extent)
				if i % Cloak.COLS:
					widest = maxf(widest, cloth.points[i].distance_to(cloth.points[i - 1]))
		check(gap > 0.009 and gap < 0.032, "Missing contact or cloth through " + part.shape.get_class())
		check(widest < 0.15, "Fold snapped around " + part.shape.get_class())
	actor.free()
	scenery.free()


func check_carry(actor: Model, weapon: int, cloth := 0) -> void:
	var human := actor.human
	human.wear(weapon)
	# The uncovered support follows the torso now. Compare at rest on
	# both sides of the swap, never against a drawn weapon stance.
	human.sheathed = true
	for tick in 45:
		actor.animate_motion(0.0, STEP, false, false)
	var bare := human.carrier.transform
	human.sheathed = false
	for tick in 45:
		actor.animate_motion(0.0, STEP, false, false)
	var thickness := 0.072 if weapon == Gear.ITEMS.Greatsword else 0.0662
	human.wear(weapon | Gear.ITEMS.Cape, cloth)
	human.sheathed = true
	for tick in 180:
		var speed := 6.5 if tick >= 40 and tick < 100 else 0.0
		if tick >= 80 and tick < 100:
			actor.rotate_y(0.1)
		actor.position -= actor.basis.z * speed * STEP
		actor.animate_motion(speed, STEP, false, tick >= 105 and tick < 145)
		if not human.carrier.visible:
			check(human.stow < 1.0, "Missing carrier")
			continue
		check(human.weapon.global_transform.is_equal_approx(human.carrier.global_transform), "Loose weapon")
		# Compare the cloth with the weapon's inner face, including the shader folds.
		var to_weapon := human.weapon.global_transform.affine_inverse() * human.skeleton.global_transform
		for point in human.cloak.points:
			check((to_weapon * point).z + 0.018 * human.scale.z < -thickness, "Cloak through weapon")
		if weapon == Gear.ITEMS.Greatsword:
			check(human.weapon.to_global(Vector3.UP * 1.57).y > 0.0, "Stowed blade below floor")
	human.wear(weapon)
	check(human.carrier.transform.is_equal_approx(bare), "Removing cloak left weapon floating")
	human.wear(weapon | Gear.ITEMS.Cape, cloth)
	human.sheathed = false
	for tick in 30:
		actor.animate_motion(0.0, STEP, false, false)
	check(human.stow == 0.0 and not human.carrier.visible, "Carrier visible after drawing")
	var hand := human.skeleton.get_bone_global_pose(human.skeleton.find_bone("RightHand"))
	var grip := human.skeleton.to_global(hand * human.grip_offset(1.0))
	check(grip.distance_to(human.weapon.global_position) < 0.002, "Lost grip after drawing")


func exercise(actor: Model, size: int) -> void:
	var cloth := actor.human.cloak
	var skeleton := actor.human.skeleton
	var torso := skeleton.find_bone("Torso")
	var pins := cloth.points.slice(0, Cloak.COLS)
	var rest := Vector3.ZERO
	var turning := 0.0
	for tick in 420:
		var speed := 6.5 if tick >= 50 and tick < 137 else 0.0
		if tick >= 105 and tick < 124:
			actor.rotate_y(0.10)
		if tick == 131:
			actor.rotate_y(PI)
		actor.position -= actor.basis.z * speed * STEP
		var jump := actor.base_class == "Rogue" and tick >= 160 and tick < 217
		actor.animate_motion(speed, STEP, jump, tick >= 220 and tick < 260)
		var pose := skeleton.get_bone_global_pose(torso) * skeleton.get_bone_global_rest(torso).affine_inverse()
		for col in Cloak.COLS:
			check(cloth.points[col].is_equal_approx(pose * pins[col]), "Shoulder pin slipped")
		for i in range(Cloak.COLS, Cloak.COUNT):
			var p := cloth.points[i]
			var above := cloth.points[i - Cloak.COLS]
			check(p.is_finite() and p.y <= above.y and p.distance_to(above) < 0.22, "Cloth flipped or stretched")
			check(p.y * actor.human.scale.y + actor.position.y > 0.0, "Hem went underground")
		if tick % 2 == 0:
			check_legs(skeleton, cloth, size)
		var hem := cloth.points[HEM]
		if tick == 49:
			rest = hem
		if tick == 100:
			check(hem.z > rest.z + 0.14, "Running should lift the hem away from the back")
		if tick >= 105 and tick < 137:
			turning = maxf(turning, absf(hem.x - rest.x))
		if tick == 137:
			check(hem.z > rest.z + 0.08, "Hem snapped to rest when movement stopped")
		if tick == 404:
			rest = hem
	check(turning > 0.06, "Turning should swing the hem sideways")
	check(rest.distance_to(cloth.points[HEM]) < 0.005, "Hem did not settle")
	actor.position += Vector3(20, 0, 0)
	actor.animate_motion(0, STEP, false, false)
	check(cloth.points[HEM].length() < 1.0, "Respawn stretched cloth across the level")
	actor.human.wear(0)
	check(not is_instance_valid(cloth), "Hidden cloth should stop simulating")
	actor.human.wear(Gear.ITEMS.Cape)
	check(actor.human.cloak.points.size() == Cloak.COUNT, "Re-equipping failed")


func check_legs(skeleton: Skeleton3D, cloth: Cloak, size: int) -> void:
	# Measure independently against the two animated leg axes in skeleton space.
	for side in ["Left", "Right"]:
		var hip := skeleton.get_bone_global_pose(skeleton.find_bone(side + "Thigh")).origin
		var knee := skeleton.get_bone_global_pose(skeleton.find_bone(side + "Shin")).origin
		var ankle := skeleton.get_bone_global_pose(skeleton.find_bone(side + "Foot")).origin
		for i in range(4 * Cloak.COLS, Cloak.COUNT):
			var p := cloth.points[i]
			var thigh := Geometry3D.get_closest_point_to_segment(p, hip, knee)
			var shin := Geometry3D.get_closest_point_to_segment(p, knee, ankle)
			check(p.distance_to(thigh) > 0.15 + size * 0.0007, "Fabric inside thigh")
			check(p.distance_to(shin) > 0.09 + size * 0.0003, "Fabric inside shin")


func check_contact() -> void:
	var actor := Model.new("Mage", {"gender": "Female"})
	root.add_child(actor)
	var human := actor.human
	human.wear(G.IronScale | G.Cape)
	var cloth := human.cloak
	var body := human.skeleton
	for s: int in [-1, 1]:
		var thigh := body.find_bone("LeftThigh" if s < 0 else "RightThigh")
		body.set_bone_pose_rotation(thigh, Quaternion(Vector3.RIGHT, -0.6))
		for tick in 60:
			cloth.advance(STEP, 0.0, 0.04)
		var offset := cloth.points[HEM + 2 * s].z - cloth.points[HEM - 2 * s].z
		check(offset > 0.085, "Raised leg should deflect its side independently")
		check_legs(body, cloth, 0)
		body.set_bone_pose_rotation(thigh, Quaternion.IDENTITY)
		cloth.reset()
	# Teleport into a low pose and deliberately stall. Pins stay attached,
	# the hem respects the floor, and changing chest doesn't restart cloth.
	actor.position.x += 8.0
	cloth.advance(0.2, 0.0, 0.68)
	for p in cloth.points:
		check(p.y >= 0.679 and p.is_finite(), "Stall ignored floor")
	human.wear(G.Cape | G.Robes)
	check(human.cloak == cloth, "Chest swap discarded the drape")
	check(Wind.at(body) == Vector3.ZERO, "Wind in a test room")
	var preview := SubViewport.new()
	preview.own_world_3d = true
	root.add_child(preview)
	var ground := Node3D.new()
	preview.add_child(ground)
	ground.add_to_group(Wind.GROUP)
	check(Wind.at(body) == Vector3.ZERO, "Wind leaked between viewports")
	ground.reparent(root)
	var gust := 0.0
	for i in 12:
		actor.position.x = float(i)
		gust = maxf(gust, Wind.at(body).length())
	check(gust > 0.3, "Missing valley wind")
	ground.free()
	preview.free()
	actor.free()


func check_sprint() -> void:
	# A raised heel used to lift one corner of the long robe into the
	# elbow, trapping the whole hem under a stowed staff for a stride.
	var actor := Model.new("Rogue", {"height": 205, "fat": 100, "fit": 100})
	root.add_child(actor)
	actor.human.wear(G.Robes | G.Cape | G.Staff)
	actor.human.sheathed = true
	var cloth := actor.human.cloak
	for tick in 225:
		var speed := 0.0 if tick < 45 else 6.5
		actor.position -= actor.basis.z * speed * STEP
		actor.animate_motion(speed, STEP, false, false)
		check(cloth.points[HEM].y < 0.90, "Hem trapped under staff")
		for i in range(Cloak.COUNT - Cloak.COLS, Cloak.COUNT):
			check(cloth.points[i].y < 1.02, "Corner caught on elbow")
	actor.free()


func check_rate() -> void:
	# Leave the pose fixed to measure integration error independently
	# of frame sampling in the animation controller.
	var reference := PackedVector3Array()
	for rate: int in [60, 30, 120, 144, 90]:
		# Test one in-place preview at a non-integral step ratio.
		var in_place := rate == 90
		var actor := Model.new("Warrior", {"gender": "Female", "fat": 100, "fit": 100})
		root.add_child(actor)
		actor.human.wear(G.Cape | G.IronPlate)
		var cloth := actor.human.cloak
		var dt := 1.0 / rate
		for second in 4:
			for i in rate:
				var speed := 6.5 if second == 1 else 0.0
				if not in_place:
					actor.position -= actor.basis.z * speed * dt
				cloth.advance(dt, speed, 0.04)
				if (i + 1) % (rate / 2) != 0:
					continue
				var hem := cloth.points[HEM]
				if rate == 60:
					reference.append(hem)
				else:
					var index := 2 * second + int(i == rate - 1)
					check(hem.distance_to(reference[index]) < 0.02, "Hem drift at %d Hz" % rate)
		actor.free()


func check_sword_arc(cape: int) -> void:
	# While crouched, the chest is well in front of the hip. The long
	# pommel passes it twice on the way to and from the shoulder strap.
	var actor := Model.new("Rogue", {"height": 160, "fat": 0, "fit": 12})
	root.add_child(actor)
	var human := actor.human
	human.wear(G.SteelPlate | G.SteelHelm | G.SteelGloves | cape | G.Greatsword)
	var rig := human.skeleton
	var spine := rig.find_bone("Torso")
	var rest := rig.get_bone_global_rest(spine).affine_inverse()
	var previous := Vector3.ZERO
	for tick in range(-23, 67):
		human.sheathed = tick >= 0 and tick < 32
		actor.position -= actor.basis.z * 1.4 * STEP
		actor.animate_motion(1.4, STEP, false, true)
		var sword := human.weapon.global_transform
		var tip := sword * (Vector3.UP * 1.57)
		check(tip.y > 0.0, "Crouched greatsword through ground")
		var point := rig.to_local(tip)
		if tick >= 0:
			check(point.distance_to(previous) < 0.65, "Greatsword jumped between hand and sling")
			var chest := rig.get_bone_global_pose(spine) * rest
			var to_sword := sword.affine_inverse() * rig.global_transform * chest
			for i in range(11, 16):
				var center := to_sword * (Vector3.UP * i * 0.1)
				var hilt := Vector3.UP * clampf(center.y, -0.405, 0.14)
				check(center.distance_to(hilt) > 0.20, "Greatsword grip crossed chest")
		previous = point
	actor.free()


func check_handoff() -> void:
	# Inspect the whole path between mounts. Straight interpolation
	# cuts through the cloak and the inner edge of the arm mid-transfer.
	var actor := Model.new("Rogue", {"height": 160, "fat": 0, "fit": 0})
	root.add_child(actor)
	var human := actor.human
	for gear: int in [G.Sword | G.Shield, G.Axe | G.RoundShield, G.Sword | G.Staff, G.Staff]:
		human.wear(G.SteelPlate | G.Cape | gear)
		var shield := bool(gear & Gear.SHIELDS)
		var item := human.off_weapon if human.off_weapon else human.weapon
		var rig := human.skeleton
		var elbow := rig.get_bone_parent(rig.find_bone("LeftHand"))
		for tick in 96:
			# Reverse once before reaching the mount, then finish a cycle.
			human.sheathed = (tick >= 12 and tick < 30) or (tick >= 39 and tick < 67)
			actor.animate_motion(1.4, STEP, false, true)
			var to_item := item.global_transform.affine_inverse() * rig.global_transform
			if shield:
				var joint := to_item * rig.get_bone_global_pose(elbow).origin
				check(joint.z > 0.045 or absf(joint.x) > 0.34, "Shield trapped the elbow")
			else:
				check(item.to_global(Vector3.DOWN * 0.812).y > 0.0, "Staff through floor")
				if not human.off_weapon and human.carrier.visible:
					check(item.global_transform.is_equal_approx(human.carrier.global_transform), "Floating staff fitting")
			for point in human.cloak.points:
				var p := to_item * point
				if shield:
					check(absf(p.x) > 0.31 or absf(p.y) > 0.42 or p.z > 0.043 or p.z < -0.19,
							"Shield crossed the cloak in transit")
				elif p.y > -0.82 and p.y < 1.17:
					var width := 0.14 if p.y > 0.84 else 0.05
					check(Vector2(p.x, p.z).length() > width, "Staff crossed the cloak in transit")
			if failed:
				break
		var sling := human.skeleton.get_node_or_null("BackSling") as Node3D
		check(sling != null and not sling.visible, "Sling remained after reversing draw")
	actor.free()


func check_daggers() -> void:
	var kit := G.Cape | G.Dagger
	for item in Gear.SETS.Cutthroat:
		kit |= Gear.ITEMS[item]
	for size in [0, 100]:
		var actor := Model.new("Rogue", {"height": 160 if size == 0 else 205,
				"gender": "Male" if size == 0 else "Female", "fat": size, "fit": size})
		root.add_child(actor)
		var human := actor.human
		human.wear(kit)
		human.wear(kit | G.SecondDagger)
		human.sheathed = true
		var second: MeshInstance3D = human.carrier.get_node("OffHandCase")
		check(second.mesh == human.carrier.get_child(0).mesh, "Mismatched dagger cases")
		for tick in 154:
			var speed := 4.0 if tick in range(40, 100) else 1.25
			actor.position -= actor.basis.z * speed * STEP
			actor.rotate_y(.04)
			actor.animate_motion(speed, STEP, false, tick >= 100)
			if human.stow < 1:
				continue
			var blade := human.off_weapon.global_transform
			check(second.is_visible_in_tree() and blade.origin.is_equal_approx(second.global_position)
					and blade.basis.y.is_equal_approx(second.global_basis.y)
					and is_equal_approx(blade.basis.determinant(), 1), "Loose off-hand dagger")
			for item: Node3D in [human.weapon, human.off_weapon]:
				var local := item.global_transform.affine_inverse() * human.skeleton.global_transform
				for point in human.cloak.points:
					var p := local * point
					if p.y >= .14 and p.y < .52:
						check(Vector2(p.x, p.z).length() > .052, "Dagger case through cloak")
			if failed:
				break
		human.wear(kit)
		check(not second.visible, "Left a second sheath on a single dagger")
		actor.free()


func check_mount(gear: int) -> void:
	var actor := Model.new("Mage", {"height": 205, "gender": "Female", "fat": 100, "fit": 100})
	root.add_child(actor)
	var human := actor.human
	human.wear(G.Robes | G.Cape | gear)
	human.sheathed = true
	var cloth := human.cloak
	var back := human.off_weapon if human.off_weapon else human.weapon
	for tick in 151:
		var speed := 6.5 if tick > 44 and tick < 115 else 0.0
		if tick in range(72, 104):
			actor.rotate_y(0.094)
		actor.position -= actor.basis.z * speed * STEP
		actor.animate_motion(speed, STEP, false, tick > 122)
		if human.stow < 1.0:
			continue
		var buckle := human.skeleton.get_node_or_null("BackSling") as Node3D
		check(buckle != null and buckle.visible, "Loose back mount")
		var to_mount := back.global_transform.affine_inverse() * human.skeleton.global_transform
		var to_hip := human.carrier.global_transform.affine_inverse() * human.skeleton.global_transform
		for i in Cloak.COUNT:
			var point := cloth.points[i]
			if i >= Cloak.COLS:
				var previous := cloth.points[i - Cloak.COLS]
				check(point.distance_to(previous) < 0.155, "Stowed gear stretched the fabric")
			var p := to_mount * point
			# The shields face out and have a short handle on the inside.
			if gear & Gear.SHIELDS:
				if absf(p.x) < 0.33 and absf(p.y) < 0.44:
					check(p.z > 0.05, "Shield handle through cloak")
			elif absf(p.x) < 0.14:
				check(-p.z > (0.134 if p.y > 0.80 else 0.064), "Staff through cloak")
			if gear & G.Sword:
				var q := to_hip * point
				var nearest := Geometry3D.get_closest_point_to_segment(q, Vector3.UP * 0.14, Vector3.UP * 0.99)
				check(q.distance_to(nearest) > 0.066, "Hip scabbard through cloak")
	human.sheathed = false
	for i in 31:
		actor.animate_motion(0.0, STEP, false, false)
	var sling := human.skeleton.get_node_or_null("BackSling") as Node3D
	check(sling != null and not sling.visible, "Empty strap after drawing")
	actor.free()


# Test the whole weapon, including the pommel, guard, axe edge or shield
# rim. The grip or the blade tip alone can miss contact with the floor.
func vertices(item: Node3D) -> PackedVector3Array:
	var surface := PackedVector3Array()
	for child: MeshInstance3D in item.find_children("*", "MeshInstance3D", true, false):
		var local := item.global_transform.affine_inverse() * child.global_transform
		for i in child.mesh.get_surface_count():
			surface.append_array(local * child.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX])
	check(not surface.is_empty(), "Missing weapon geometry")
	return surface


func check_roll(cape: int) -> void:
	var dodge := Dodge.new()
	for size in [0, 100]:
		var actor := Model.new("Rogue", {"height": 160 if size == 0 else 205,
				"fat": size, "fit": size, "gender": "Male" if size == 0 else "Female"})
		root.add_child(actor)
		var human := actor.human
		for gear in [G.Greatsword, G.Greataxe, G.Staff, G.Sword | G.Shield, G.Mace, G.Dagger | G.SecondDagger]:
			human.wear(G.Robes | cape | gear)
			human.sheathed = true
			var item := human.off_weapon if human.off_weapon else human.weapon
			var surface := vertices(item)
			for side: int in [-1, 1]:
				var normal := Vector3(0.3, 1.0, 0.22 * side).normalized()
				for i in 36:
					actor.animate_motion(4.0, STEP, false, false, 1.0, false, 0, Vector3.ZERO, null, normal)
				dodge.move = side * Dodge.Kind.ROLL
				for tick in 39:
					dodge.advance_pose(STEP)
					actor.animate_motion(0.0, STEP, false, false, 1.0, false, 0, Vector3.ZERO, dodge, normal)
					var floor_plane := item.global_transform.affine_inverse() * Plane(normal, 0.0)
					for vertex in surface:
						if floor_plane.distance_to(vertex) < -0.001:
							check(false, "%s through ground at roll frame %d" % [item.name, tick])
							break
					if not cape:
						continue
					var points := human.cloak.points
					for i in Cloak.COUNT:
						var p := points[i]
						check(human.skeleton.to_global(p).dot(normal) > 0.0, "Cloak below slope")
						if i >= Cloak.COLS:
							check(p.distance_to(points[i - Cloak.COLS]) < 0.2, "Roll stretched fabric")
			if failed:
				break
		actor.free()
