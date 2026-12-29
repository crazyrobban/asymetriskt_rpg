extends SceneTree

const Surface := preload("res://tools/market/surface.gd")
const Portrait := preload("res://tools/havens/portrait.gd")
const Base := preload("res://player/human.glb")


func _initialize() -> void:
	_run.call_deferred()


func _save(piece: String, mesh: ArrayMesh) -> bool:
	var path := "res://assets/havens/" + piece + ".res"
	if not mesh or ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS) != OK:
		push_error("Could not build " + piece)
		return false
	return true


func _run() -> void:
	var model := Base.instantiate()
	var skin: Skin = model.get_node("Rig/Skeleton3D/Shirt").skin
	var args := OS.get_cmdline_user_args()
	var ok := true
	for piece in args.slice(1):
		ok = _save(piece, Surface.read(args[0], piece, skin)) and ok
		if piece == "mourning":
			ok = _save("maren", Portrait.bake(model, root)) and ok
	model.free()
	quit(0 if ok else 1)
