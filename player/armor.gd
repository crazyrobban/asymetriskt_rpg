extends MeshInstance3D
## Flat, low-poly shells over the fitted shirt. Sections use the avatar's bind
## coordinates in metres, so the existing skin moves them in every animation.
const GOLD := Color("e6b35a")
const INK := Color("242435")
const RED := Color("8c2429")
const CLOTH := Color("594582")
const BELT := Color("513223")

var _surface := SurfaceTool.new()
var _bind := {}
var _waist: Vector3
var _chest: Vector3
var _seat := 0.0
var _bulk: float
var lining := StandardMaterial3D.new()


func _init(item: String, shirt: MeshInstance3D, look: Dictionary) -> void:
	name = item
	skin = shirt.skin
	skeleton = shirt.skeleton
	for i in skin.get_bind_count():
		_bind[skin.get_bind_name(i)] = i
	var fit: float = look.fit / 100.0
	var female := float(look.gender == "Female")
	_bulk = look.fat / 100.0
	# Half-width, front depth and back depth. Allow room for the combined morphs.
	_waist = Vector3(0.18, 0.16, 0.114) + _bulk * Vector3(0.06, 0.072, 0.038)
	_waist += female * Vector3(-0.012, -0.02, 0.026)
	# Leave ease across the back of the fitted trousers as the hips
	# flex. Keep the existing belt size and avoid widening the hem.
	_seat = female * (0.023 + 0.031 * _bulk + 0.009 * fit)
	_chest = Vector3(0.206, 0.178, 0.138) + fit * Vector3(0.02, 0.035, 0.02)
	_chest += Vector3(0.015, 0.025, 0.01) * _bulk
	_chest.y += female * (look.breast_size * 0.00042 - 0.012)
	_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	match item:
		"Robes":
			lining.albedo_color = CLOTH
			_robe()
		"IronChain":
			lining.albedo_color = Color("677381")
			_mail(false)
		"IronScale":
			lining.albedo_color = Color("374254")
			_mail(true)
		"Oriental":
			lining.albedo_color = INK
			_samurai()
		"IronPlate", "SteelPlate":
			lining.albedo_color = Color("343944")
			_plate(item == "SteelPlate")
	var finish := StandardMaterial3D.new()
	finish.vertex_color_use_as_albedo = true
	finish.cull_mode = BaseMaterial3D.CULL_DISABLED
	finish.roughness = 0.86 if item == "Robes" else 0.52
	_surface.set_material(finish)
	_surface.generate_normals()
	mesh = _surface.commit()
	_surface.clear()


func hair_clearance() -> Vector2:
	# Front and back distances to the outside of the breastplate.
	return Vector2(_chest.y, _chest.z) * 1.08


func _robe() -> void:
	_band(1.09, 1.34, _waist, _chest, CLOTH)
	_band(1.34, 1.40, _chest, _chest * 0.94, CLOTH)
	_band(1.40, 1.49, _chest * 0.94, Vector3(0.115, 0.102, 0.11), INK)
	_band(1.486, 1.502, Vector3(0.12, 0.107, 0.115), Vector3(0.11, 0.104, 0.112), GOLD)
	_band(1.04, 1.092, _waist * 1.04, _waist * 1.04, GOLD)
	var hip := _waist + Vector3(0.05, 0.025, 0.047)
	var hem := hip + Vector3(0.078, 0.07, 0.098)
	hip.z += _seat
	if _seat > 0.0:
		var belt := hip.lerp(_waist, 0.40)
		belt.z += 0.028
		_band(0.92, 1.04, belt, _waist, CLOTH)
		_band(0.84, 0.92, hip, belt, CLOTH)
	else:
		_band(0.84, 1.04, hip, _waist, CLOTH)
	_band(0.53, 0.84, hip.lerp(hem, 0.52), hip, CLOTH)
	_band(0.29, 0.53, hem, hip.lerp(hem, 0.52), CLOTH)
	_band(0.265, 0.29, hem, hem, GOLD)
	_band(0.22, 0.265, hem, hem, INK)


func _mail(scales: bool) -> void:
	var iron := Color("788693") if scales else Color("626d78")
	_band(1.37, 1.485, _chest, Vector3(0.116, 0.11, 0.118), iron.darkened(0.25))
	if scales:
		for i in 6:
			var low := _waist.lerp(_chest, i / 6.0)
			var high := _waist.lerp(_chest, (i + 1) / 6.0)
			_band(1.052 + 0.06 * i, 1.115 + 0.06 * i, low * 1.09, high,
					iron.lightened((i % 2) * 0.13), 0.022)
	else:
		_band(1.03, 1.37, _waist, _chest, iron)
		# A few short scalloped rows distinguish the mail from a solid cuirass.
		for i in 4:
			var size := _waist.lerp(_chest, 0.62 + 0.10 * i)
			_band(1.24 + i * 0.034, 1.255 + i * 0.034, size * 1.035, size * 1.025,
					iron.lightened(0.18), 0.012, 0.0, 48)
		for side in [-1, 1]:
			_shoulder(side, 1.31, 1.33, 0.109, 0.108, BELT)
			_shoulder(side, 1.33, 1.46, 0.108, 0.088, iron)
			_shoulder(side, 1.46, 1.51, 0.088, 0.0, iron)
	_band(0.99, 1.04, _waist * 1.06, _waist * 1.06, BELT)
	var rim := _waist + Vector3(0.063, 0.048, 0.072)
	if _seat > 0.0:
		# A ring above the thigh hinge follows the hip during a crouch.
		var hip := rim.lerp(_waist, 0.43)
		hip.z += _seat + 0.015
		hip.y += 0.018
		rim.z += 0.3 * _seat
		rim.y += 0.021
		_band(0.895, 0.99, hip, _waist * 1.055, iron)
		_band(0.77, 0.895, rim, hip, iron)
	else:
		_band(0.77, 0.99, rim, _waist, iron)
	_band(0.745, 0.77, rim, rim, iron.darkened(0.4))


func _samurai() -> void:
	for i in 6:
		var low := _waist.lerp(_chest, i / 6.0)
		var high := _waist.lerp(_chest, (i + 1) / 6.0)
		_band(1.04 + i * 0.06, 1.09 + i * 0.06, low * 1.08, high * 1.04, RED)
		_band(1.09 + i * 0.06, 1.10 + i * 0.06, high * 1.04, high * 1.04, INK)
	_band(0.99, 1.04, _waist * 1.12, _waist * 1.12, GOLD)
	for i in 4:
		var size := _waist + Vector3(0.026, 0.023, 0.025) * (i + 1)
		_band(0.925 - i * 0.065, 0.99 - i * 0.065, size, size * 0.93, RED if i % 2 == 0 else INK)
	for side in [-1, 1]:
		for i in 4:
			var y := 1.49 - i * 0.064
			_shoulder(side, y - 0.072, y, 0.115, 0.094, RED if i % 2 == 0 else INK, i * 0.019)
		_shoulder(side, 1.49, 1.509, 0.1, 0.0, GOLD)


func _plate(steel: bool) -> void:
	var metal := Color("a6c1d5") if steel else Color("586370")
	var trim := GOLD if steel else Color("929eaa")
	_band(1.16, 1.34, _waist.lerp(_chest, 0.6), _chest * 1.08, metal)
	_band(1.34, 1.48, _chest * 1.08, Vector3(0.155, 0.115, 0.127), metal)
	_band(1.48, 1.50, Vector3(0.155, 0.115, 0.127), Vector3(0.12, 0.10, 0.11), trim)
	for i in 3:
		var low := _waist.lerp(_chest, i * 0.2)
		_band(1.01 + i * 0.05, 1.06 + i * 0.05, low * 1.09, low * 1.02, metal.darkened(0.15))
	_band(0.975, 1.01, _waist * 1.11, _waist * 1.11, trim)
	_band(0.86, 0.975, _waist + Vector3(0.061, 0.03, 0.065 + _seat), _waist * 1.08, metal)
	for side in [-1, 1]:
		_shoulder(side, 1.345, 1.37, 0.127, 0.125, trim)
		_shoulder(side, 1.37, 1.475, 0.125, 0.105, metal)
		_shoulder(side, 1.475, 1.525, 0.105, 0.036, metal)
		_shoulder(side, 1.525, 1.53, 0.036, 0.0, trim)


func _shoulder(side: int, low: float, high: float, r1: float, r2: float, color: Color, spread := 0.0) -> void:
	var extent := Vector3(1, 1.15, 1.15) * (1.0 + _bulk * 0.12)
	_band(low, high, extent * r1, extent * r2, color, 0.0, side * (0.233 + spread), 12)


# Each band is a pair of faceted elliptical rings. Alternate lower vertices
# form the pointed edges of the scales without a texture.
func _band(low: float, high: float, bottom: Vector3, top: Vector3, color: Color,
		notch := 0.0, shoulder := 0.0, count := 24) -> void:
	_surface.set_color(color)
	for i in count:
		for corner in [0, 1, 2, 2, 1, 3]:
			var step: int = i + (corner & 1)
			var angle := TAU * (step % count) / count
			var size := top if corner >= 2 else bottom
			var y := high if corner >= 2 else low - notch * (step % 2)
			var x := sin(angle)
			var z := -cos(angle)
			# Round the chest corners out to clear the fitted shirt at the armpits.
			if not shoulder and y > 1.10:
				z = signf(z) * pow(absf(z), 0.60)
			elif _seat > 0.0 and y < 0.99:
				# The tops of both thigh guards sit outboard of centre.
				z = signf(z) * pow(absf(z), 0.70)
			var p := Vector3(shoulder + x * size.x, y, z * (size.y if z < 0 else size.z))
			_skin_vertex(p, shoulder)
			_surface.add_vertex(p)


func _skin_vertex(p: Vector3, shoulder: float) -> void:
	if shoulder:
		_surface.set_bones(PackedInt32Array([_bind.LeftArm if shoulder < 0 else _bind.RightArm, 0, 0, 0]))
		_surface.set_weights(PackedFloat32Array([1, 0, 0, 0]))
	elif p.y < 0.95:
		# Blend both legs across the front and back seams of the skirt.
		var right := smoothstep(-0.15, 0.15, p.x)
		var leg := 1.0 - smoothstep(0.72, 0.95, p.y)
		var shin := 1.0 - smoothstep(0.28, 0.53, p.y)
		if shin > 0.0:
			_surface.set_bones(PackedInt32Array([_bind.LeftThigh, _bind.RightThigh, _bind.LeftShin, _bind.RightShin]))
			_surface.set_weights(PackedFloat32Array([(1.0 - right) * (1.0 - shin), right * (1.0 - shin),
					(1.0 - right) * shin, right * shin]))
		else:
			_surface.set_bones(PackedInt32Array([_bind.Hips, _bind.LeftThigh, _bind.RightThigh, 0]))
			_surface.set_weights(PackedFloat32Array([1.0 - leg, leg * (1.0 - right), leg * right, 0.0]))
	else:
		var torso := smoothstep(0.95, 1.10, p.y)
		_surface.set_bones(PackedInt32Array([_bind.Torso, _bind.Hips, 0, 0]))
		_surface.set_weights(PackedFloat32Array([torso, 1.0 - torso, 0.0, 0.0]))
