extends SceneTree
## Drive the real skeleton through starts, turns and stops at both size limits.

const Model := preload("res://player/class_model.gd")
const Gear := preload("res://inventory/gear.gd")
const Cloak := preload("res://player/cloak.gd")
const HEM := Cloak.COUNT - 4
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
			actor.human.wear(Gear.ALL)
			exercise(actor, size)
			actor.free()
	if not failed:
		print("PASS: cloak attachment, inertia, leg clearance, settling, respawn and re-equipping")
	quit(1 if failed else 0)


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
