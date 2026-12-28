extends SceneTree
## Convert the tavern pieces to single-surface ArrayMeshes. Resolve named skin
## weights against the imported avatar, so source bone order is irrelevant.

const Portrait := preload("res://tools/tavern/portrait.gd")
const Human := preload("res://player/human.gd")
const BASE := preload("res://player/human.glb")
const DIRECTORY := "res://assets/tavern/"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var model := BASE.instantiate()
	var skin: Skin = model.get_node("Rig/Skeleton3D/Shirt").skin
	var args := OS.get_cmdline_user_args()
	var meshes: Dictionary[String, ArrayMesh] = {}
	for piece in args.slice(1):
		meshes[piece] = _pack(args[0], piece, skin)
		if not meshes[piece]:
			push_error("Could not pack " + piece)
			model.free()
			quit(1)
			return
	if meshes.has("bartender"):
		model.set_script(Human)
		root.add_child(model)
		model.apply("Rogue", Portrait.Appearance.normalize("Rogue", Portrait.Astrid.LOOK))
		meshes["astrid"] = Portrait.bake(model.get_node("Rig/Skeleton3D/Face"))
	model.free()
	# Save at stable paths so the native resources keep their Godot UIDs.
	for piece in meshes:
		var path := DIRECTORY + piece + ".res"
		var error := ResourceSaver.save(meshes[piece], path, ResourceSaver.FLAG_COMPRESS)
		if error != OK:
			push_error("Could not save " + path + " (" + error_string(error) + ")")
			quit(1)
			return
	quit(1 if meshes.is_empty() else 0)


func _pack(directory: String, piece: String, skin: Skin) -> ArrayMesh:
	var f := FileAccess.open(directory.path_join(piece + ".data"), FileAccess.READ)
	if not f:
		return null
	var joints := f.get_line().split(" ", false)
	var count := f.get_32()
	var faces := f.get_32()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = f.get_buffer(count * 12).to_vector3_array()
	a[Mesh.ARRAY_NORMAL] = f.get_buffer(count * 12).to_vector3_array()
	a[Mesh.ARRAY_COLOR] = f.get_buffer(count * 16).to_color_array()
	a[Mesh.ARRAY_TEX_UV] = f.get_buffer(count * 8).to_vector2_array()
	a[Mesh.ARRAY_TEX_UV2] = f.get_buffer(count * 8).to_vector2_array()
	var transforms: Array[Transform3D] = []
	if not joints.is_empty():
		var names := PackedStringArray()
		for i in skin.get_bind_count():
			names.append(skin.get_bind_name(i))
			transforms.append(Transform3D.IDENTITY)
		var binds := PackedInt32Array()
		for joint in joints:
			if not names.has(joint):
				push_error("Missing joint " + joint)
				return null
			binds.append(names.find(joint))
		var indices := f.get_buffer(count * 16).to_int32_array()
		for i in indices.size():
			indices[i] = binds[indices[i]]
		a[Mesh.ARRAY_BONES] = indices
		a[Mesh.ARRAY_WEIGHTS] = f.get_buffer(count * 16).to_float32_array()
	a[Mesh.ARRAY_INDEX] = f.get_buffer(faces * 12).to_int32_array()
	if f.get_position() != f.get_length() or f.get_error() != OK:
		return null
	var builder := ImporterMesh.new()
	builder.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, null, piece)
	builder.generate_lods(52.0, 25.0, transforms)
	var lod_faces := PackedInt32Array()
	for i in builder.get_surface_lod_count(0):
		lod_faces.append(builder.get_surface_lod_indices(0, i).size() / 3)
	print(piece, "  ", count, " vertices  ", faces, " faces -> ", lod_faces)
	return builder.get_mesh()
