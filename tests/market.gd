extends SceneTree
## Build the actual stalls with a player-sized visitor and approach both counters.

const Market := preload("res://levels/world/north_road/market.gd")
const Keeper := preload("res://levels/world/north_road/shopkeeper.gd")
# Outfitter, Provisions and the next town RNG state before the RPG-116 art pass.
const LAYOUTS := {
	1: [Vector3(6.318825, 0, 19.15696), Vector3(-5.976016, 0, 19.30245), -6601621430933965922],
	2: [Vector3(-6.328757, 0, 18.62319), Vector3(5.893676, 0, 19.51904), 8346275229860364535],
	667: [Vector3(5.904841, 0, 18.87619), Vector3(-6.01967, 0, 18.99649), 5902498928641797416],
	681: [Vector3(-6.272977, 0, 18.78457), Vector3(6.143879, 0, 18.88156), -6187876704752195578],
}
var failed := false
var visitor := CharacterBody3D.new()


func _initialize() -> void:
	run.call_deferred()
	create_timer(60.0).timeout.connect(func(): quit(1))


func check(condition: bool, issue: String) -> void:
	if not condition:
		failed = true
		push_error(issue)


func run() -> void:
	var collider := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.32
	shape.height = 1.86
	collider.shape = shape
	collider.position.y = shape.height * 0.5
	visitor.add_child(collider)
	root.add_child(visitor)
	for seed_value in LAYOUTS:
		var town := Node3D.new()
		root.add_child(town)
		visitor.position = Vector3.ZERO
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		await Market.new().build(town, Vector3.ZERO, rng)
		# The player may be registered after the scenery.
		if not visitor.is_in_group("local_player"):
			visitor.add_to_group("local_player")
		var expected: Array = LAYOUTS[seed_value]
		check(rng.state == expected[2], "Town stream changed for seed %s" % seed_value)
		await physics_frame
		check(get_nodes_in_group("vendor_sites").size() == 2, "Expected two vendors")
		for x in [-3.0, 0.0, 3.0]:
			var start := Transform3D(Basis.IDENTITY, Vector3(x, 0, 13))
			check(not visitor.test_move(start, Vector3.BACK * 12), "Market blocks the road")
		for i in 2:
			var shop := town.get_node(["Outfitter", "Provisions"][i]) as MeshInstance3D
			check(shop.position.is_equal_approx(expected[i]), "Stall moved for seed %s" % seed_value)
			check(shop.get_node("Inscription").text == shop.name, "Wrong shop sign")
			check(shop.get_node("Goods").mesh == (Market.FABRICS if i == 0 else Market.PROVISIONS),
					"Goods do not match sign")
			check(shop.get_node("Canvas").mesh == (Market.RED if i == 0 else Market.GREEN),
					"Wrong canopy")
			var site := shop.get_node("Vendor") as Marker3D
			check(site.is_in_group("vendor_sites") and site.position == Vector3.ZERO, "Vendor anchor")
			var actor := site.get_child(0) as Keeper
			check_outfit(actor, i == 0)
			check_clearance(shop)
			check_display(shop, i == 0)
			await approach(shop, actor, i == 0)
			if seed_value == 1:
				await check_gesture(shop, actor, i == 0)
		town.free()
		check(get_nodes_in_group("vendor_sites").is_empty(), "Stale marker on regeneration")
	visitor.free()
	if not failed:
		print("PASS: Market layouts, outfits, displays, clearance and greetings on both sides.")
	quit(1 if failed else 0)


func check_outfit(actor: Keeper, tailor: bool) -> void:
	var rig := actor.human.skeleton
	check(actor.human.equipment == 0, "Merchant equipped player armor")
	var part := rig.get_node("TailorDoublet" if tailor else "GrocerDress") as MeshInstance3D
	check(part.visible and part.mesh == (Keeper.DOUBLET if tailor else Keeper.KIRTLE), "Civilian outfit")
	check(part.skin == rig.get_node("Shirt").skin and part.get_node(part.skeleton) == rig, "Outfit binding")
	for item in ["Body", "Legs", "Feet", "Shirt", "Pants", "Hat", "Shoes"]:
		check(not rig.get_node(item).visible, "Unexpected layer " + item)
	for item in ["Face", "Hands", "Neck"]:
		check(rig.get_node(item).visible, "Missing " + item)


func check_clearance(shop: Node3D) -> void:
	var collision := KinematicCollision3D.new()
	for x in [-1.25, 0.0, 1.25]:
		var start := shop.global_transform.translated_local(Vector3(x, 0, 6))
		check(visitor.test_move(start, Vector3.FORWARD * 6, collision)
				and collision.get_collider() == shop.get_node("Counter"), "Expected the counter first")
		var stop := 6.0 + collision.get_travel().z
		check(stop > 1.91 and stop < 2.0, "Counter clearance does not match the sign")
		start = shop.global_transform.translated_local(Vector3(x, 0, -4))
		check(visitor.test_move(start, Vector3.BACK * 4, collision)
				and collision.get_collider() == shop.get_node("Back"), "Missing back wall")
		if x != 0.0:
			var side := shop.global_transform.translated_local(Vector3(x * 2.8, 0, -0.035))
			check(not visitor.test_move(side, Vector3.LEFT * x * 1.8), "Blocked side aisle")
			side.origin.x = shop.global_position.x + x
			check(visitor.test_move(side, Vector3.FORWARD, collision)
					and collision.get_collider().name.begins_with("Shelf"), "Walked through the wares")


func check_display(shop: Node3D, tailor: bool) -> void:
	var x := signf(shop.position.x) * 2.45
	var collision := KinematicCollision3D.new()
	var start := shop.global_transform.translated_local(Vector3(x, 0, 5))
	if not visitor.test_move(start, Vector3.FORWARD * 4, collision):
		check(false, "Missing barrel collision")
		return
	var casks: MeshInstance3D = collision.get_collider().get_parent()
	check(casks.mesh == Market.CASKS, "Barrels belong on the outside of the shop")
	check(casks.get_node("Display").mesh == (Market.BOOTS if tailor else Market.GRAIN),
			"Wrong sample on the barrels")


func approach(shop: Node3D, actor: Keeper, tailor: bool) -> void:
	var arm := actor.left_forearm if tailor else actor.right_forearm
	visitor.position = shop.global_position + Vector3(0, 0, -3)
	for i in 48:
		await process_frame
	check(arm.rotation.x < 0.5, "Greeted through the back wall")
	visitor.position = shop.global_position + Vector3(1, 0, 2.45)
	for i in 48:
		await process_frame
	check(arm.rotation.x > 1.0 and actor.head.rotation.y > 0.15, "Missing greeting or tracking")
	for i in 132:
		await process_frame
	check(arm.rotation.x < 0.5, "Gesture did not settle")
	visitor.position = shop.global_position + Vector3.BACK * 10
	for i in 5:
		await process_frame
	visitor.position = shop.global_position + Vector3(-1, 0, 2.45)
	for i in 48:
		await process_frame
	check(arm.rotation.x > 1.0 and actor.head.rotation.y < -0.15, "Did not greet a returning visitor")


# Sample the actual skin. At a steep viewing angle a wrist can clear the
# counter while the fingertips still sweep through the rearmost board.
func grip_points(part: MeshInstance3D, hand: String) -> PackedVector3Array:
	var surface := part.mesh.surface_get_arrays(0)
	var joints: PackedInt32Array = surface[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = surface[Mesh.ARRAY_WEIGHTS]
	var base: PackedVector3Array = surface[Mesh.ARRAY_VERTEX]
	var shapes := part.mesh.surface_get_blend_shape_arrays(0)
	var points := PackedVector3Array()
	for i in base.size():
		var bind := joints[4 * i]
		if weights[4 * i] < 0.999 or part.skin.get_bind_name(bind) != hand:
			continue
		var point := base[i]
		for j in shapes.size():
			var target: Vector3 = shapes[j][Mesh.ARRAY_VERTEX][i]
			point += (target - base[i]) * part.get_blend_shape_value(j)
		points.append(part.skin.get_bind_pose(bind) * point)
	check(not points.is_empty(), "Missing %s attachment on %s" % [hand, part.name])
	return points


func check_gesture(shop: Node3D, actor: Keeper, tailor: bool) -> void:
	var rig := actor.human.skeleton
	var garment := rig.get_node("TailorDoublet" if tailor else "GrocerDress")
	var free := "LeftHand" if tailor else "RightHand"
	var holding := "RightHand" if tailor else "LeftHand"
	var probes := {
		rig.find_bone(free): grip_points(rig.get_node("Hands"), free),
		rig.find_bone(holding): grip_points(garment, holding),
	}
	visitor.position = shop.global_position + Vector3.BACK * 40
	await process_frame
	await process_frame
	var arm := actor.left_forearm if tailor else actor.right_forearm
	check(arm.rotation.x < 0.5, "Interrupted greeting did not settle")
	visitor.position = shop.global_position + Vector3(-3.3 if tailor else 3.3, 0, 1.95)
	for frame in 123:
		await process_frame
		var base := shop.global_transform.affine_inverse() * rig.global_transform
		for bone: int in probes:
			var move := base * rig.get_bone_global_pose(bone)
			for point: Vector3 in move * probes[bone]:
				if point.z > 0.429 and point.y < 1.03:
					check(false, "%s clipped the counter on frame %d" % [rig.get_bone_name(bone), frame])
					return
		if frame == 48:
			check(arm.rotation.x > 1, "Missing side greeting")
