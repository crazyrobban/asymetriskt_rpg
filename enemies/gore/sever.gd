extends Node3D

const Blood := preload("res://enemies/gore/blood.gd")

static var _cap_mesh: SphereMesh


# The raider's head shares the torso mesh. Partition its indexed surfaces at
# the neck without changing the imported mesh used by the next spawn.
static func _torso(source: Mesh, head: bool) -> ArrayMesh:
	var result := ArrayMesh.new()
	for i in source.get_surface_count():
		var a := source.surface_get_arrays(i)
		var points: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var kept := PackedInt32Array()
		for j in range(0, indices.size(), 3):
			var y := points[indices[j]].y + points[indices[j + 1]].y + points[indices[j + 2]].y
			if (y > 3.0 * 0.55) == head:
				kept.append_array(indices.slice(j, j + 3))
		if kept.is_empty():
			continue
		a[Mesh.ARRAY_INDEX] = kept
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		result.surface_set_material(result.get_surface_count() - 1, source.surface_get_material(i))
	return result


static func _copy(source: MeshInstance3D, parent: Node3D, mesh: Mesh) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	parent.add_child(piece)
	piece.global_transform = source.global_transform
	return piece


static func _cap(parent: Node3D, point: Vector3, radius: float) -> void:
	# At this scale two default spheres cost more triangles than a whole imp.
	if not _cap_mesh:
		_cap_mesh = SphereMesh.new()
		_cap_mesh.radial_segments = 16
		_cap_mesh.rings = 8
		_cap_mesh.material = Blood.wet_material(Blood.DARK)
	var cap := MeshInstance3D.new()
	cap.mesh = _cap_mesh
	cap.scale = Vector3.ONE * (radius / _cap_mesh.radius)
	parent.add_child(cap)
	cap.global_position = point


func _ready() -> void:
	get_node("/root/Preferences").applied.connect(_settings)


func _settings() -> void:
	if not get_node("/root/Preferences").values.gore:
		queue_free()


static func _fall(enemy) -> Node3D:
	var remains = new()
	remains.name = "RaiderRemains"
	enemy.get_parent().add_child(remains)
	var fallen := Node3D.new()
	remains.add_child(fallen)
	fallen.global_transform = enemy.model.global_transform
	# Fall around the feet, starting at the actual prone or upright pose.
	var rest := Transform3D(enemy.global_basis.rotated(enemy.global_basis.x, -PI / 2),
			enemy.global_position + Vector3.UP * 0.185)
	var tween := fallen.create_tween()
	tween.tween_property(fallen, "global_transform", rest, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	remains.get_tree().create_timer(18.0, false).timeout.connect(remains.queue_free)
	return fallen


static func intact_raider(enemy) -> MeshInstance3D:
	var fallen := _fall(enemy)
	var torso: MeshInstance3D
	for node: MeshInstance3D in enemy.model.rig.find_children("*", "MeshInstance3D", true, false):
		var copy := _copy(node, fallen, node.mesh)
		if node == enemy.model.torso:
			torso = copy
	return torso


static func raider(enemy, part: String, velocity: Vector3) -> void:
	var model = enemy.model
	var head := part == "Head"
	var root: MeshInstance3D = model.torso if head else model.rig.get_node_or_null(part)
	if not root:
		root = model.rig.find_child(part, true, false)
	var cut := root.to_global(Vector3.UP * 0.55) if head else root.global_position
	var fallen := _fall(enemy)
	var remains := fallen.get_parent()
	var loose := RigidBody3D.new()
	loose.name = part
	loose.collision_layer = 0
	loose.collision_mask = Blood.FLOOR
	loose.continuous_cd = true
	loose.angular_damp = 5.0
	loose.linear_damp = 0.85
	remains.add_child(loose)
	var length := 0.76 if part.ends_with("Arm") else 0.89
	if part.ends_with("Forearm") or part.ends_with("Shin"):
		length *= 0.54
	var radius := 0.22 if head else 0.105
	var shape := CollisionShape3D.new()
	var hull := CapsuleShape3D.new()
	hull.radius = radius
	hull.height = radius * 2 if head else length
	shape.shape = hull
	loose.add_child(shape)
	loose.global_basis = root.global_basis.orthonormalized()
	loose.global_position = enemy.head_center() if head else root.to_global(Vector3.DOWN * length * 0.5)
	for node: MeshInstance3D in model.rig.find_children("*", "MeshInstance3D", true, false):
		if head and node == root:
			_copy(node, fallen, _torso(node.mesh, false))
			_copy(node, loose, _torso(node.mesh, true))
			continue
		var detached: bool = enemy.helmet_on and enemy.helmet.is_ancestor_of(node) if head else node == root or root.is_ancestor_of(node)
		_copy(node, loose if detached else fallen, node.mesh)
	_cap(loose, cut, 0.087)
	_cap(fallen, cut, 0.092)
	loose.linear_velocity = velocity.limit_length(4.0) + Vector3.UP * 2.4
	loose.angular_velocity = Vector3(4, 2, 6)
	Blood.ooze(remains, loose, cut)


# Only the mesh depends on the cut. Poses, attachments and wounds belong
# to individual imps. A weak reference lets the last body release its mesh.
static func split_skin(rig: Skeleton3D, joint: int) -> void:
	var body: MeshInstance3D = rig.get_node("Cinder")
	var variants: Dictionary = body.mesh.get_meta(&"_imp_cuts", {})
	var mesh: Mesh = variants[joint].get_ref() if variants.has(joint) else null
	if not mesh:
		mesh = _cut_mesh(body, rig, joint)
		variants[joint] = weakref(mesh)
		body.mesh.set_meta(&"_imp_cuts", variants)
	body.mesh = mesh
	var point := (rig.global_transform * rig.get_bone_global_pose(joint)).origin
	for bone in [joint, rig.get_bone_parent(joint)]:
		var attachment := BoneAttachment3D.new()
		rig.add_child(attachment)
		attachment.bone_idx = bone
		attachment.transform = rig.get_bone_global_pose(bone)
		_cap(attachment, point, 0.082 if rig.get_bone_name(joint) == &"Head" else 0.057)


# Keep each vertex on just one side of the disconnected imp joint. Remove
# bridging triangles so the original skin cannot stretch across the gap.
static func _cut_mesh(body: MeshInstance3D, rig: Skeleton3D, joint: int) -> Mesh:
	var detached := {}
	for i in body.skin.get_bind_count():
		var bone := rig.find_bone(body.skin.get_bind_name(i))
		if rig.get_bone_name(bone) == &"Hatchet":
			continue
		while bone >= 0 and bone != joint:
			bone = rig.get_bone_parent(bone)
		if bone == joint:
			detached[i] = true
	var result := ArrayMesh.new()
	for i in body.mesh.get_surface_count():
		var a := body.mesh.surface_get_arrays(i)
		var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var side := PackedByteArray()
		var blended := false
		for j in range(0, weights.size(), 4):
			if weights[j] == 1.0:
				side.append(int(detached.has(bones[j])))
				continue
			var amount := 0.0
			var fixed := 0.0
			for k in range(j, j + 4):
				if detached.has(bones[k]):
					amount += weights[k]
				else:
					fixed += weights[k]
			var loose := amount > fixed
			side.append(int(loose))
			if amount > 0.0 and fixed > 0.0:
				blended = true
				for k in range(j, j + 4):
					if detached.has(bones[k]) != loose:
						weights[k] = 0.0
					else:
						weights[k] /= amount if loose else fixed
		var indices: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var kept := 0
		for j in range(0, indices.size(), 3):
			var first := side[indices[j]]
			if first != side[indices[j + 1]] or first != side[indices[j + 2]]:
				continue
			if kept != j:
				indices[kept] = indices[j]
				indices[kept + 1] = indices[j + 1]
				indices[kept + 2] = indices[j + 2]
			kept += 3
		# Already separate pieces can keep the original mesh and its LODs.
		if not blended and kept == indices.size() and body.mesh.get_surface_count() == 1:
			return body.mesh
		if not kept:
			continue
		indices.resize(kept)
		a[Mesh.ARRAY_INDEX] = indices
		a[Mesh.ARRAY_WEIGHTS] = weights
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		result.surface_set_material(result.get_surface_count() - 1, body.mesh.surface_get_material(i))
	return result
