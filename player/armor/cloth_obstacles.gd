extends RefCounted
## Gather nearby scenery in a single physics query per pose. Resolve
## the moving cloth against the solids in skeleton space. Static level
## geometry never applies forces to the player or to the camera.

# Leave room for the shader's small folds between simulated points.
const MARGIN := 0.019
const LIMIT := 12
const YIELD_DISTANCE := 0.018


class Obstacle:
	var from_rig: Transform3D
	var to_rig: Transform3D
	var outward: Vector3
	var bounds: Vector3
	var face: float
	var radius: float
	var sphere: bool

	func fit(body: Transform3D, collider: CollisionShape3D) -> bool:
		from_rig = collider.global_transform.affine_inverse() * body
		to_rig = from_rig.affine_inverse()
		var centre := from_rig * Vector3(0, 0.9, 0)
		var shape := collider.shape
		if shape is BoxShape3D:
			bounds = shape.size * 0.5
			# Use the face towards the wearer, even when a sharp turn
			# has carried a pleat right through a thin fence.
			centre.y = 0.0
			outward = centre - centre.clamp(-bounds, bounds)
			if outward.length_squared() < 0.0001:
				return false # Footing under the actor uses the floor plane.
			outward = outward.normalized()
			face = outward.abs().dot(bounds) + MARGIN
			# Pad the sides by one mesh cell. Extend the test behind
			# thin rails so a fast fold comes back to the near face.
			bounds += Vector3.ONE * 0.056 + outward.abs() * 0.52
			radius = 0.0
			return true
		sphere = shape is SphereShape3D
		if not sphere and not shape is CylinderShape3D:
			return false
		radius = shape.radius + MARGIN
		if not sphere:
			centre.y = 0.0
		bounds = Vector3(radius, radius if sphere else shape.height * 0.5 + MARGIN, radius)
		outward = centre.normalized()
		return centre.length_squared() >= radius * radius * 0.81

	func slide(p: Vector3) -> Vector3:
		var q := from_rig * p
		if absf(q.y) > bounds.y:
			return p
		if radius == 0.0:
			if absf(q.x) > bounds.x or absf(q.z) > bounds.z:
				return p
			var depth := face - q.dot(outward)
			return to_rig * (q + outward * depth) if depth > 0.0 else p
		var radial := q if sphere else Vector3(q.x, 0.0, q.z)
		if radial.length_squared() >= radius * radius:
			return p
		# Keep the hem on the near side as it slides around a trunk.
		radial += outward * maxf(0.0, 0.15 * radius - radial.dot(outward))
		var projected := radial.normalized() * radius
		if not sphere:
			projected.y = q.y
		return to_rig * projected


var _query := PhysicsShapeQueryParameters3D.new()
var _near: Array[Obstacle] = []
var count := 0


func _init() -> void:
	# Enclose the hem at full stride, including the tallest build.
	var box := BoxShape3D.new()
	box.size = Vector3(1.64, 1.56, 1.55)
	_query.shape = box
	_query.collision_mask = 1


func sample(body: Skeleton3D) -> void:
	count = 0
	if not Engine.is_in_physics_frame() or not body.is_inside_tree():
		return
	var frame := body.global_transform
	_query.transform = Transform3D(frame.basis.orthonormalized(), frame * Vector3(0, 0.91, 0.40))
	var space := body.get_world_3d().direct_space_state
	for hit in space.intersect_shape(_query, LIMIT):
		var solid := hit.collider as StaticBody3D
		if not solid:
			continue
		# The forest groups many trunks on one body.
		var owner := solid.shape_find_owner(hit.shape)
		var collider := solid.shape_owner_get_owner(owner) as CollisionShape3D
		if not collider:
			continue
		if count == _near.size():
			_near.append(Obstacle.new())
		if _near[count].fit(frame, collider):
			count += 1


func project(incoming: Vector3, contact: Vector3) -> Vector3:
	for i in count:
		var obstacle := _near[i]
		var p := obstacle.slide(contact)
		# Let cloth pinched between a raised leg and a post give a
		# little to keep it from snapping onto the far side.
		if obstacle.radius > 0.0 and p != contact \
				and contact.distance_squared_to(incoming) > YIELD_DISTANCE * YIELD_DISTANCE:
			p = obstacle.slide(incoming + (contact - incoming).limit_length(YIELD_DISTANCE))
		contact = p
	return contact
