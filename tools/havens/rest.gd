extends SceneTree
## Pose four members of the watch once, offline. Export the visible clothing
## and the actual dressed skin including morphs, eyelid closure and hand curl.
## No skeleton, inventory, blink timers or physics bodies survive the bake.

const Fitting := preload("res://tools/havens/fitting.gd")
const Model := preload("res://player/class_model.gd")
const Gear := preload("res://inventory/gear.gd")
const KIT := Gear.ITEMS
const PROFILES := {
	"veteran": ["Bald", "Mustache", 181, 63, 54, KIT.IronScale|KIT.ScalePants|KIT.ScaleBoots],
	"watchman": ["Crop", "None", 176, 21, 33, KIT.IronChain|KIT.ChainPants|KIT.ChainBoots],
	"levy": ["Bald", "None", 173, 45, 28, KIT.Shirt|KIT.Pants|KIT.Shoes],
	"outrider": ["Bald", "Mustache", 179, 14, 74, KIT.IronChain|KIT.ChainPants|KIT.ChainBoots|KIT.ChainHelm],
}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	for key in args.slice(1):
		var stats: Array = PROFILES[key]
		var actor := Model.new("Warrior", {
			"hair": stats[0], "beard": stats[1], "height": stats[2],
			"fat": stats[3], "fit": stats[4], "eye_size": 46, "jaw": stats[3],
		})
		root.add_child(actor)
		actor.human.wear(stats[5])
		_pose(actor, key)
		var rig := actor.human.skeleton
		var file := FileAccess.open(args[0].path_join(key + ".skin"), FileAccess.WRITE)
		for piece in rig.get_children():
			if piece is MeshInstance3D and piece.visible and piece.name != &"Eyes":
				for i in piece.mesh.get_surface_count():
					_freeze(file, rig, piece, i)
		file.close()
		actor.free()
	quit()


func _pose(a: Model, key: String) -> void:
	a.gait = 0.0
	a.stride.pose(a, 0, 0, Vector3.ZERO, 1, Vector3.UP, 0)
	match key:
		"veteran":
			a.torso.rotation = Vector3(0.06, 0.08, 0.05)
			a.head.rotation = Vector3(-0.15, 0.84, -0.07)
			a.left_arm.rotation = Vector3(-0.07, 0.39, -0.194)
			a.left_forearm.rotation = Vector3(0.21, 0, 0)
			a.left_hand.rotation = Vector3(-0.09, 1.36, -0.14)
			a.right_arm.rotation = Vector3(-0.074, 0.242, 0.207)
			a.right_forearm.rotation = Vector3(1.334, 0.398, -0.33)
			a.right_hand.rotation = Vector3(0.21, 0, -0.042)
			a.left_thigh.rotation = Vector3(0.135, 0.26, -0.05)
			a.right_thigh.rotation = Vector3(0.21, -0.38, 0.13)
		"watchman":
			a.torso.rotation = Vector3(0.13, -0.18, -0.061)
			a.head.rotation = Vector3(-0.189, -0.638, -0.23)
			a.left_arm.rotation = Vector3(-0.217, -0.13, -0.319)
			a.left_forearm.rotation = Vector3(0.119, -0.36, 0.186)
			a.right_arm.rotation = Vector3(-0.16, -0.09, 0.374)
			a.right_forearm.rotation = Vector3(0.117, 0, 0)
			a.right_hand.rotation = Vector3(-0.16, 1.17, 0.24)
			a.left_thigh.rotation = Vector3(0.315, 0.42, -0.089)
			a.right_thigh.rotation = Vector3(0.134, -0.31, 0.074)
		"levy":
			a.torso.rotation = Vector3(0.008, 0.231, 0.047)
			a.head.rotation = Vector3(-0.089, -0.39, 0.091)
			a.left_arm.rotation = Vector3(-0.144, 0.026, -0.164)
			a.left_forearm.rotation = Vector3(0.189, 0, 0)
			a.left_hand.rotation = Vector3(0.15, -1.32, 0.07)
			a.right_arm.rotation = Vector3(-0.166, -0.06, 0.388)
			a.right_forearm.rotation = Vector3(0.226, -0.1, -0.01)
			a.left_thigh.rotation = Vector3(0.088, 0.29, -0.093)
			a.right_thigh.rotation = Vector3(0.175, -0.14, 0.014)
		"outrider":
			a.torso.rotation = Vector3(-0.04, 0.181, 0.09)
			a.head.rotation = Vector3(0.103, 1.18, -0.18)
			a.left_arm.rotation = Vector3(0.282, -0.185, -0.644)
			a.left_forearm.rotation = Vector3(0.24, -0.153, -1.18)
			a.right_arm.rotation = Vector3(0.17, -0.181, 0.491)
			a.right_forearm.rotation = Vector3(0.087, 0, 0.126)
			a.right_hand.rotation = Vector3(-0.13, -1.09, 0.1)
			a.left_thigh.rotation = Vector3(0.121, 0.286, -0.247)
			a.right_thigh.rotation = Vector3(0.082, -0.34, 0.156)
	a.left_shin.rotation = Vector3(-2.04*a.left_thigh.rotation.x, 0.19, 0.04)
	a.right_shin.rotation = Vector3(-2.04*a.right_thigh.rotation.x, -0.28, 0)
	a.human.pose_details(1.0, 0.0, 0.28)
	a.human.set_focus(0.21)
	a.human.apply_pose()
	a.human.shape_knees()
	for id in ["Face", "Lashes"]:
		var part := a.human.skeleton.get_node(id) as MeshInstance3D
		part.set_blend_shape_value(part.find_blend_shape_by_name("Blink"), 1.0)


func _freeze(f: FileAccess, rig: Skeleton3D, piece: MeshInstance3D, surface: int) -> void:
	var attrs := Fitting.surface(piece, surface)
	var points: PackedVector3Array = attrs[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = attrs[Mesh.ARRAY_NORMAL]
	var matrices: Array[Transform3D] = []
	for i in piece.skin.get_bind_count():
		var bone := rig.find_bone(piece.skin.get_bind_name(i))
		matrices.append(rig.global_transform * rig.get_bone_global_pose(bone) * piece.skin.get_bind_pose(i))
	var bones: PackedInt32Array = attrs[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = attrs[Mesh.ARRAY_WEIGHTS]
	for i in points.size():
		var v := Vector3.ZERO
		var n := Vector3.ZERO
		for j in range(4*i,4*i+4):
			var t := matrices[bones[j]]
			v += t*points[i]*weights[j]
			n += t.basis*normals[i]*weights[j]
		points[i] = v
		normals[i] = n.normalized()
	var colors := PackedColorArray()
	colors.resize(points.size())
	colors.fill(Color.WHITE)
	if attrs[Mesh.ARRAY_COLOR] != null:
		colors = attrs[Mesh.ARRAY_COLOR]
	var uv := PackedVector2Array()
	uv.resize(points.size())
	if attrs[Mesh.ARRAY_TEX_UV] != null:
		uv = attrs[Mesh.ARRAY_TEX_UV]
	var indices: PackedInt32Array = attrs[Mesh.ARRAY_INDEX]
	if piece.name in [&"IronChain", &"IronScale"]:
		indices = Fitting.coat(points, normals, indices, colors, attrs[Mesh.ARRAY_TEX_UV2])
	elif indices.size() > 1500:
		var target := 0.13 if piece.name == &"Face" else 0.08
		indices = Fitting.simplify(points, normals, indices, target, 770)
	f.store_line(str(piece.name, " ", surface, " ", points.size(), " ", indices.size()))
	f.store_buffer(points.to_byte_array())
	f.store_buffer(normals.to_byte_array())
	f.store_buffer(colors.to_byte_array())
	f.store_buffer(uv.to_byte_array())
	f.store_buffer(indices.to_byte_array())
