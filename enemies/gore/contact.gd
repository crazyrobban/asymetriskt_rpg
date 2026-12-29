extends RefCounted

const Gear := preload("res://inventory/gear.gd")
const Blade := preload("res://player/one_handed_blade.gd")
const Blood := preload("res://enemies/gore/blood.gd")
const Wounds := preload("res://enemies/gore/wounds.gd")
const Sever := preload("res://enemies/gore/sever.gd")
const EDGES := {
	Gear.ITEMS.Sword: Vector2(0.13, 0.832), Gear.ITEMS.Greatsword: Vector2(0.18, 1.39),
	Gear.ITEMS.Dagger: Vector2(0.15, 0.342), Gear.ITEMS.Axe: Vector2(0.095, 0.161),
	Gear.ITEMS.Greataxe: Vector2(0.12, 0.197),
}
# Segment endpoints in the moving joint's own frame and approximate radius.
const RAIDER := {
	"Torso": [0.02, 0.45, 0.21], "Head": [0.72, 0.79, 0.17],
	"Arm": [0.0, -0.31, 0.104], "Forearm": [0.0, -0.36, 0.086],
	"Thigh": [0.0, -0.43, 0.106], "Shin": [0.0, -0.43, 0.095],
}
const IMP := {
	"Hips": [0.0, 0.12, 0.12], "Spine": [0.0, 0.25, 0.14], "Head": [0.06, 0.24, 0.146],
	"Arm": [0.0, 0.22, 0.075], "Elbow": [0.0, 0.28, 0.072],
	"Thigh": [0.0, 0.22, 0.08], "Shin": [0.0, 0.22, 0.062],
}
const TRUNK := ["Torso", "Hips", "Spine"]

var part := ""
var center: Vector3
var radius: float
var surface: MeshInstance3D
var bone := -1
var _distance := INF


# The collider is one capsule. Resolve the closest posed segment at the
# contact point, including when a sweep has knocked the actor onto its back.
func locate(enemy, point: Vector3, head: bool, confirmed := "") -> void:
	if enemy.has_method("head_center"):
		var torso: MeshInstance3D = enemy.model.torso
		# Only classify locally when the host hasn't already named the part.
		# Measure in the animated torso frame so prone targets work too.
		var local := torso.to_local(point)
		var choice := confirmed
		if choice.is_empty():
			if local.y >= 0.46 and local.y <= 0.72 and absf(local.x) <= 0.22:
				choice = "Neck"
			elif head:
				choice = "Head"
		if choice == "Neck":
			part = choice
			center = torso.to_global(Vector3.UP * 0.55)
			surface = torso
			radius = 0.135
			return
		if choice == "Head":
			_consider(point, "Head", RAIDER.Head, torso.global_transform, torso)
			if enemy.helmet_on:
				surface = enemy.helmet.get_child(0)
				radius = 0.23
			return
		if choice in ["", "Torso"]:
			_consider(point, "Torso", RAIDER.Torso, torso.global_transform, torso)
			if local.y > 0.04:
				surface = enemy.cuirass.get_child(0)
		for side in ["Left", "Right"]:
			for limb in ["Arm", "Forearm", "Thigh", "Shin"]:
				var key: String = side + limb
				if choice == "" or key == choice:
					var node: MeshInstance3D = enemy.model.rig.find_child(key, true, false)
					_consider(point, key, RAIDER[limb], node.global_transform, node)
	else:
		var rig: Skeleton3D = enemy.rig
		var stature := rig.global_basis.get_scale().x
		for i in rig.get_bone_count():
			var key := String(rig.get_bone_name(i))
			var kind := key.get_slice(".", 0)
			if IMP.has(kind):
				var frame := rig.global_transform * rig.get_bone_global_pose(i)
				_consider(point, key, IMP[kind], frame, rig.get_node("Cinder"), i, stature)
		if part in ["Head", "Spine"]:
			var head_id := rig.find_bone("Head")
			var neck := rig.global_transform * rig.get_bone_global_pose(head_id)
			var local := neck.affine_inverse() * point
			if local.y >= -0.05 and local.y <= 0.12 and absf(local.x) <= 0.18:
				part = "Neck"
				bone = head_id
				center = neck.origin
				radius = 0.095 * stature


func _consider(point: Vector3, key: String, segment: Array, frame: Transform3D,
		mesh: MeshInstance3D, index := -1, scale := 1.0) -> void:
	var closest := Geometry3D.get_closest_point_to_segment(point, frame * Vector3(0, segment[0], 0),
			frame * Vector3(0, segment[1], 0))
	# The segment endpoints already include the skeleton transform. The
	# radius also needs the imp's scale to put the wound on the skin.
	var width := float(segment[2]) * scale
	var separation := point.distance_to(closest) - width
	if separation < _distance:
		_distance = separation
		center = closest
		radius = width
		surface = mesh
		bone = index
		part = key


static func stain(blade: Node3D, weapon: int) -> void:
	if not blade:
		return
	var edge: MeshInstance3D = blade.get_child(0)
	var material := edge.material_overlay as ShaderMaterial
	if not material:
		material = ShaderMaterial.new()
		material.shader = preload("res://enemies/gore/blade.gdshader")
		material.set_shader_parameter("start", EDGES[weapon].x)
		material.set_shader_parameter("span", EDGES[weapon].y)
		material.set_shader_parameter("axe", weapon in [Gear.ITEMS.Axe, Gear.ITEMS.Greataxe])
		edge.material_overlay = material
		var prefs := edge.get_node("/root/Preferences")
		var refresh := func(): _update_stain(edge)
		prefs.applied.connect(refresh)
		edge.tree_exiting.connect(prefs.applied.disconnect.bind(refresh), CONNECT_ONE_SHOT)
	edge.set_meta("blood_hits", mini(8, edge.get_meta("blood_hits", 0) + 1))
	_update_stain(edge)


static func _update_stain(edge: MeshInstance3D) -> void:
	var enabled: bool = edge.get_node("/root/Preferences").values.gore
	var hits: int = edge.get_meta("blood_hits", 0)
	edge.material_overlay.set_shader_parameter("load_amount", 0.12 + hits * 0.11 if enabled else -1.0)


func show_hit(enemy, point: Vector3, travel: Vector3, axis: Vector3, blade: Node3D) -> void:
	var normal := point - center
	if normal.length_squared() < 0.00001:
		normal = -enemy.global_basis.z
	normal = normal.normalized()
	var origin := center + normal * radius
	var direction := travel.normalized()
	if direction.length_squared() < 0.01:
		direction = axis.normalized() if not axis.is_zero_approx() else Vector3.DOWN
	Blood.spray(enemy.get_tree().current_scene, origin, direction, travel.length())
	if enemy.health > 0:
		var tangent := direction if direction.slide(normal).length() > 0.2 else axis
		Wounds.mark(surface, bone, origin, normal, tangent)
	elif enemy.jugular_cut:
		# Aim the first pulse out of the wound toward the wielder, then let
		# gravity and the falling body carry the remaining drops to the floor.
		var outward: Vector3 = -enemy.global_basis.z
		if blade and blade.get_parent() is Skeleton3D:
			outward = blade.get_parent().global_position - enemy.global_position
			outward.y = 0.0
		if outward.is_zero_approx():
			outward = -enemy.global_basis.z
		outward = outward.normalized()
		var source: Node3D
		if bone < 0:
			surface = Sever.intact_raider(enemy)
			source = surface
		else:
			source = enemy.remains.neck_source()
		Wounds.mark(surface, bone, center + outward * radius, outward, travel)
		Blood.jet(enemy.get_tree().current_scene, source, center + outward * radius, outward)
	elif not enemy.severed.is_empty():
		if bone < 0:
			Sever.raider(enemy, part, travel)
		else:
			enemy.remains.sever(bone, travel)
