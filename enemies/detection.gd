extends Node3D
## Range check for an enemy's detection origin. Both players and co-op replicas expose sneaking.

@export_range(0.0, 100.0, 0.1, "or_greater") var sight_range := 10.0
@export_range(0.0, 1.0) var sneak_multiplier := 0.5


func in_detection_range(target: Node3D) -> bool:
	var radius := sight_range * (sneak_multiplier if target.sneaking else 1.0)
	return global_position.distance_squared_to(target.global_position) <= radius * radius
