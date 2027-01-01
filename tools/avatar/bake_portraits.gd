extends SceneTree
## Refresh the named faces after rebuilding human.glb. This reuses each
## location's original sculpt without re-exporting any costumes.

const BASE := preload("res://player/human.glb")
const PORTRAITS := {
	"res://assets/tavern/astrid.res": preload("res://tools/tavern/portrait.gd"),
	"res://assets/havens/maren.res": preload("res://tools/havens/portrait.gd"),
}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for path: String in PORTRAITS:
		var model := BASE.instantiate() as Node3D
		var mesh: ArrayMesh = PORTRAITS[path].bake(model, root)
		model.free()
		var error := ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
		if error != OK:
			push_error("Cannot save %s (%s)" % [path, error_string(error)])
			quit(1)
			return
		print("Baked ", mesh.resource_name, " to ", path)
	quit()
