extends DirectionalLight3D
## Only lights authored to cast shadows opt in. Keep each scene's full draw distance.

@onready var full_distance := directional_shadow_max_distance


func _ready() -> void:
	get_node("/root/Preferences").applied.connect(_apply)
	_apply()


func _apply() -> void:
	var settings: Dictionary = get_node("/root/Preferences").values
	shadow_enabled = settings.shadows
	directional_shadow_mode = SHADOW_PARALLEL_4_SPLITS if settings.high_quality else SHADOW_ORTHOGONAL
	directional_shadow_max_distance = full_distance if settings.high_quality else minf(30.0, full_distance)
