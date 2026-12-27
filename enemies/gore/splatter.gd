extends RefCounted
## Remote companions have no physics colliders. Trace each travelling drop
## against the same animated body regions for local and remote players.

const Wounds := preload("res://enemies/gore/wounds.gd")
const REACH := 2.0
var _targets: Array[Dictionary] = []
var origin: Vector3


func _init(point: Vector3) -> void:
	origin = point


func update(tree: SceneTree) -> void:
	_targets.clear()
	for human in tree.get_nodes_in_group("blood_targets"):
		if not human.is_visible_in_tree() or origin.distance_to(human.global_position) > REACH + 1.0:
			continue
		var rig: Skeleton3D = human.skeleton
		var head := rig.find_bone("Head")
		var torso := rig.find_bone("Torso")
		var top := rig.get_bone_global_pose(head).origin
		var base := rig.get_bone_global_pose(torso).origin
		var shirt: MeshInstance3D = human.armor if human.armor else rig.get_node(
				"Shirt" if rig.get_node("Shirt").visible else "Body")
		var helmet: MeshInstance3D = human.armor_parts.get("Hat", rig.get_node("Face"))
		_region(rig, head, helmet, top + Vector3.UP * 0.065, 0.14)
		_region(rig, torso, shirt, base.lerp(top, 0.60), 0.205)
		_region(rig, torso, shirt, base.lerp(top, 0.15), 0.18)
		for side in ["Left", "Right"]:
			var arm := rig.find_bone(side + "Arm")
			var elbow := rig.find_bone(side + "Forearm")
			_region(rig, arm, shirt, rig.get_bone_global_pose(arm).origin.lerp(
					rig.get_bone_global_pose(elbow).origin, 0.42), 0.105)


func _region(rig: Skeleton3D, bone: int, mesh: MeshInstance3D, center: Vector3, radius: float) -> void:
	_targets.append({"bone": bone, "mesh": mesh, "center": rig.to_global(center),
			"radius": radius * rig.global_basis.x.length()})


func intercept(start: Vector3, end: Vector3) -> bool:
	var closest := INF
	var target: Dictionary
	var point: Vector3
	for region in _targets:
		var hit := Geometry3D.segment_intersects_sphere(start, end, region.center, region.radius)
		if hit.is_empty() or origin.distance_squared_to(hit[0]) > REACH * REACH:
			continue
		var distance := start.distance_squared_to(hit[0])
		if distance < closest:
			closest = distance
			target = region
			point = hit[0]
	if target.is_empty():
		return false
	Wounds.splash(target.mesh, target.bone, point, (start - end).normalized())
	return true
