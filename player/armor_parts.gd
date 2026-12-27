extends MeshInstance3D
## Rigid panels follow the limb bones. The fitted gloves, trousers and boots
## underneath still handle fingers, knees and toe movement.
const Gear := preload("res://inventory/gear.gd")
const COLORS := {
	"Shirt": ["80442a", "bf8845", "462719"],
	"IronChain": ["697581", "b3bec6", "454c56"],
	"IronScale": ["829bb4", "c0d3de", "354558"],
	"Oriental": ["92262c", "e6b35a", "242435"],
	"IronPlate": ["586370", "929eaa", "343944"],
	"SteelPlate": ["a6c1d5", "e6b35a", "515d70"],
}

var lining := StandardMaterial3D.new()
var _surface := SurfaceTool.new()
var _bind := {}
var _style: String
var _panel: Color
var _trim: Color
var _dark: Color
var _size: float


func _init(item: String, shirt: MeshInstance3D, look: Dictionary) -> void:
	name = item
	skeleton = shirt.skeleton
	skin = shirt.skin
	for i in skin.get_bind_count():
		_bind[skin.get_bind_name(i)] = i
	_style = Gear.ARMOR[item].style
	_panel = Color(COLORS[_style][0])
	_trim = Color(COLORS[_style][1])
	_dark = Color(COLORS[_style][2])
	_size = 1.0 + 0.0015 * look.fat + 0.0006 * look.fit
	lining.albedo_color = _dark
	_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	match Gear.slot(item):
		"Hat":
			_bone("Head")
			_helmet()
		"Gloves":
			for side in [-1, 1]:
				_bone("LeftForearm" if side < 0 else "RightForearm")
				_guard(side * (0.285 + look.fat * 0.00022), -0.028, 0.862, 1.018, 0.061, 0.074)
		"Pants":
			# Leave room at the outside of the fuller upper thigh.
			var width := 1.05 if look.gender == "Female" else 0.95
			for side in [-1, 1]:
				_bone("LeftThigh" if side < 0 else "RightThigh")
				_guard(side * 0.101, -0.016, 0.505, 0.775, 0.086, 0.109, 1.33, width)
		"Shoes":
			lining.albedo_color = _panel.darkened(0.25)
			for side in [-1, 1]:
				_bone("LeftShin" if side < 0 else "RightShin")
				_guard(side * 0.111, 0.018, 0.125, 0.455, 0.062, 0.086)
	var finish := StandardMaterial3D.new()
	finish.vertex_color_use_as_albedo = true
	finish.cull_mode = BaseMaterial3D.CULL_DISABLED
	finish.roughness = 0.55
	_surface.set_material(finish)
	_surface.generate_normals()
	mesh = _surface.commit()
	_surface.clear()


func _bone(key: String) -> void:
	_surface.set_bones(PackedInt32Array([_bind[key], 0, 0, 0]))
	_surface.set_weights(PackedFloat32Array([1, 0, 0, 0]))


func _guard(x: float, z: float, bottom: float, top: float, narrow: float, wide: float,
		depth := 1.12, width := 0.95) -> void:
	var center := Vector2(x, z)
	var size := Vector2(width, depth) * _size
	var rows := 1
	match _style:
		"Oriental": rows = 4
		"IronScale": rows = 3
		"IronChain": rows = 2
	for i in rows:
		var low := float(i) / rows
		var high := float(i + 1) / rows
		var r := lerpf(narrow, wide, low)
		var s := lerpf(narrow, wide, high)
		var color := _panel if i % 2 == 0 else _panel.darkened(0.23)
		if _style == "Oriental" and i % 2:
			color = _dark
		_section(center, lerpf(bottom, top, low), lerpf(bottom, top, high),
				size * r, size * s * 1.05, color)
	_section(center, top, top + 0.014, size * wide * 1.06, size * wide, _trim)
	_section(center, top + 0.014, top + 0.018, size * wide, size * wide * 0.68, _dark)
	_section(center, bottom - 0.012, bottom, size * narrow * 0.92, size * narrow, _dark)


func _helmet() -> void:
	var center := Vector2(0, -0.014)
	var brim := Vector2(0.115, 0.132)
	var cap := brim * 0.84
	_section(center, 1.697, 1.722, brim, brim, _trim)
	_section(center, 1.722, 1.782, brim, cap, _panel)
	_section(center, 1.782, 1.83, cap, Vector2(0.045, 0.056), _panel)
	_section(center, 1.83, 1.842, Vector2(0.045, 0.056), Vector2.ZERO, _trim)
	# Leave the face open. Only the rear and sides extend below the brow.
	var skirt := brim * (1.3 if _style == "Oriental" else 1.0)
	var base := 1.622 if _style == "Shirt" else 1.575
	_section(center, base, 1.697, skirt, brim, _panel, 3)
	_section(center, base - 0.012, base, skirt, skirt, _dark, 3)
	match _style:
		"Oriental":
			_section(center, 1.694, 1.722, brim * 1.32, brim, _dark)
			for side in [-1, 1]:
				_triangle(Vector3(0, 1.704, -0.176), Vector3(0, 1.75, -0.176),
						Vector3(side * 0.14, 1.855, -0.15), _trim)
		"IronPlate", "SteelPlate":
			_section(center, 1.587, 1.649, brim, brim * 1.08, _panel)
			_section(center, 1.649, 1.66, brim * 1.08, brim * 1.08, _dark)
		"IronChain", "IronScale":
			_section(Vector2(0, -0.144), 1.627, 1.715, Vector2(0.011, 0.01), Vector2(0.016, 0.01), _trim)


func _section(origin: Vector2, low: float, high: float, bottom: Vector2, top: Vector2,
		color: Color, opening := 0) -> void:
	for i in range(opening, 16 - opening):
		var a := Vector2.UP.rotated(i * TAU / 16.0)
		var b := Vector2.UP.rotated((i + 1) * TAU / 16.0)
		var p := origin + a * bottom
		var q := origin + b * bottom
		var r := origin + a * top
		var s := origin + b * top
		_triangle(Vector3(p.x, low, p.y), Vector3(q.x, low, q.y), Vector3(r.x, high, r.y), color)
		if top != Vector2.ZERO:
			_triangle(Vector3(r.x, high, r.y), Vector3(q.x, low, q.y), Vector3(s.x, high, s.y), color)


func _triangle(a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	_surface.set_color(color)
	_surface.add_vertex(a)
	_surface.add_vertex(b)
	_surface.add_vertex(c)
