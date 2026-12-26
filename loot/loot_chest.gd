extends StaticBody3D
## Visual state only. The hinge is the Lid mesh's local origin in the Blender model.

const OPEN_ANGLE := -105.0
const DURATION := 0.65

var is_open := false
var _progress := 0.0
@onready var _lid: MeshInstance3D = $Model/Lid


func _ready() -> void:
	set_process(is_open)


func set_open(open: bool) -> void:
	is_open = open
	set_process(true)


func _process(delta: float) -> void:
	# Reversing mid-swing retraces the same arc without snapping to either end.
	var target := 1.0 if is_open else 0.0
	_progress = move_toward(_progress, target, delta / DURATION)
	_lid.rotation_degrees.x = OPEN_ANGLE * smoothstep(0.0, 1.0, _progress)
	if _progress == target:
		set_process(false)
