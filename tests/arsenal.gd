extends SceneTree
## Sample the actual skinned rig at both ends of the character size range.
const Gear := preload("res://inventory/gear.gd")
const Blade := preload("res://player/one_handed_blade.gd")
const Model := preload("res://player/class_model.gd")
const G := Gear.ITEMS
const KITS := {
	G.Sword: 0.962,
	G.Axe: 0.70,
	G.Mace: 0.816,
}
var failed := {}


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	if not ok and not failed.has(label):
		push_error(label)
		failed[label] = true


func run() -> void:
	for height in [160, 205]:
		var model := Model.new("Warrior", {"height": height, "fat": 100 if height == 205 else 0})
		root.add_child(model)
		for kit in KITS:
			model.human.wear(kit)
			check_kit(model, kit, KITS[kit])
		model.free()
	if failed.is_empty():
		print("PASS: %d weapon sets, breathing, four directions, grips and recovery" % KITS.size())
	quit(0 if failed.is_empty() else 1)


func check_kit(model: Model, kit: int, length: float) -> void:
	var human := model.human
	var rig := human.skeleton
	var name := str(kit) + " "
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
	for move in [Blade.Move.LEFT, Blade.Move.RIGHT, Blade.Move.OVERHEAD, Blade.Move.STAB]:
		var label: String = name + Blade.Move.keys()[move]
		var start: Vector3
		var finish: Vector3
		for i in 101:
			model.animate_motion(0, 0, false, false, i * 0.01, false, move)
			var pose := human.weapon.global_transform
			var tip := pose * (Vector3.UP * length)
			if i == 23:
				start = tip
			if i == 59:
				finish = tip
			var hand := rig.get_bone_global_pose(rig.find_bone("RightHand"))
			var palm := rig.to_global(hand * human.grip_offset(1.0))
			check(palm.distance_to(pose.origin) < 0.002, label + " grip")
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
