extends SceneTree
## Convert the tavern pieces to single-surface ArrayMeshes. Resolve named skin
## weights against the imported avatar, so source bone order is irrelevant.

const Portrait := preload("res://tools/tavern/portrait.gd")
const Surface := preload("res://tools/market/surface.gd")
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
		meshes[piece] = Surface.read(args[0], piece, skin)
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
