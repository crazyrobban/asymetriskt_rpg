extends RefCounted
## One cycle covers wind-up, contact and recovery. Replicas only use the clock.

const IMPACT := 0.30
const RECOVERED := 0.8
const DAMAGE := 20
const REACH := 1.5
const CONTACT_SPEED := 5.0
const EFFECTIVE_MASS := 2.5

var cooldown: float
var progress := 1.0


func _init(base_class: String) -> void:
	cooldown = 0.40 if base_class == "Rogue" else 0.65


func start() -> void:
	progress = 0.0


func advance(delta: float) -> bool:
	var previous := progress
	progress = minf(1.0, progress + delta / cooldown)
	if is_equal_approx(progress, 1.0):
		progress = 1.0
	return previous < IMPACT and progress >= IMPACT


func strike(player: CharacterBody3D, forward: Vector3) -> void:
	# Resolve just one target at contact, not when the button was pressed.
	var closest: CharacterBody3D
	var distance := REACH
	for enemy in player.get_tree().get_nodes_in_group("enemies"):
		var offset: Vector3 = enemy.global_position - player.global_position
		var separation := offset.length()
		if enemy.health <= 0 or separation > distance or absf(offset.y) > 0.85:
			continue
		offset.y = 0.0
		if forward.dot(offset.normalized()) < 0.72:
			continue
		var ray := PhysicsRayQueryParameters3D.create(player.global_position + Vector3.UP,
			enemy.global_position + Vector3.UP, 1, [player.get_rid()])
		var hit := player.get_world_3d().direct_space_state.intersect_ray(ray)
		if hit.get("collider") == enemy:
			closest = enemy
			distance = separation
	if closest:
		closest.take_damage(DAMAGE, forward * CONTACT_SPEED, EFFECTIVE_MASS)
