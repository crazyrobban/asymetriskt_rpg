extends RefCounted
## A pair of handholds on a real, flat roof. Only authored structures opt in.
## Camera barriers, tree trunks, enemies and invisible map edges stay off limits.

const REACH := 1.94
const MIN_LIP := 0.32
const CLEARANCE := 0.41
const STEP_IN := 0.58
const HAND_SPAN := 0.32
const STEP := 0.38

var wall: StaticBody3D
var lip: Vector3
var normal: Vector3
var hang: Vector3
var stand: Vector3
var corner: Vector3
var wood := false
var open_below := false


func _ray(player: CharacterBody3D, start: Vector3, end: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(start, end, player.collision_mask, [player.get_rid()])
	return player.get_world_3d().direct_space_state.intersect_ray(query)


func _clear(player: CharacterBody3D, start: Vector3, end: Vector3) -> bool:
	var from := player.global_transform
	from.origin = start
	return not player.test_move(from, end - start, null, 0.002)


func _supports(player: CharacterBody3D, point: Vector3) -> bool:
	var inside := point - normal * 0.115
	var roof := _ray(player, inside + Vector3.UP * 0.15, inside + Vector3.DOWN * 0.15)
	if roof.get("collider") != wall or roof.normal.y < 0.98 or absf(roof.position.y - lip.y) > 0.03:
		return false
	var edge := point - Vector3.UP * 0.12
	var face := _ray(player, edge + normal * 0.15, edge - normal * 0.12)
	return face.get("collider") == wall and normal.dot(face.normal) > 0.98


func _set_edge(player, body: StaticBody3D, point: Vector3, outward: Vector3) -> bool:
	wall = body
	lip = point
	normal = outward
	var span := Vector3.UP.cross(normal) * HAND_SPAN
	if not _supports(player, lip - span) or not _supports(player, lip + span):
		return false
	# Height customisation changes the hanging pose, never the jump requirement.
	hang = lip + normal * CLEARANCE - Vector3.UP * (1.81 * player.model.rig.scale.y)
	corner = lip + normal * CLEARANCE + Vector3.UP * 0.025
	stand = lip - normal * STEP_IN + Vector3.UP * 0.025
	# An overhanging platform supports the hands but gives the boots
	# nothing to push against. Sample once per grip, including sidesteps.
	var shin := lip - Vector3.UP * 1.33
	open_below = _ray(player, shin + normal * 0.22, shin - normal * 0.14).is_empty()
	wood = wall.get_meta(&"footstep_surface", &"stone") == &"wood"
	var floor_hit := _ray(player, stand + Vector3.UP * 0.12, stand + Vector3.DOWN * 0.12)
	if floor_hit.get("collider") != wall or floor_hit.normal.y < 0.98:
		return false
	return _clear(player, hang, corner) and _clear(player, corner, stand)


func catch_from(player, body: StaticBody3D, surface: Vector3, outward: Vector3) -> bool:
	var feet: Vector3 = player.global_position
	var edge := feet - outward * outward.dot(feet - surface)
	var inside := edge - outward * 0.14
	var hit := _ray(player, inside + Vector3.UP * REACH, inside + Vector3.UP * MIN_LIP)
	if hit.get("collider") != body or hit.normal.y < 0.98:
		return false
	edge.y = hit.position.y
	return _set_edge(player, body, edge, outward) and _clear(player, feet, hang)


func lower_from(player, direction: Vector3) -> bool:
	var feet: Vector3 = player.global_position
	var floor_hit := _ray(player, feet + Vector3.UP * 0.12, feet - Vector3.UP * 0.15)
	var body = floor_hit.get("collider")
	if not body is StaticBody3D or not body.is_in_group(&"climbable"):
		return false
	var below := feet - Vector3.UP * 0.19
	var face := _ray(player, below + direction * 0.88, below)
	if face.get("collider") != body or absf(face.normal.y) > 0.05 or face.normal.dot(direction) < 0.64:
		return false
	var edge: Vector3 = feet + face.normal * face.normal.dot(face.position - feet)
	edge.y = floor_hit.position.y
	return _set_edge(player, body, edge, face.normal) and _clear(player, feet, stand) \
			and _clear(player, corner, hang)


func beside(player, other, side: int) -> bool:
	var next: Vector3 = other.lip + Vector3.UP.cross(other.normal) * STEP * side
	return _set_edge(player, other.wall, next, other.normal) and _clear(player, other.hang, hang)


func available(player: CharacterBody3D) -> bool:
	return is_instance_valid(wall) and wall.is_inside_tree() and _supports(player, lip)
