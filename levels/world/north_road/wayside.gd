extends RefCounted
## Small, non-interactive landmarks on the level plots beside both alternatives.
## Their local +Z always points at the track, including on the outside of a bend.

const Craft := preload("res://levels/world/architecture.gd")
const Heraldry := preload("res://levels/world/north_road/heraldry.gd")
const Market := preload("res://levels/world/north_road/market.gd")
const Trees := preload("res://levels/world/trees.gd")
const STONE := Craft.ASHLAR
const BEAM := Craft.OAK
const PLANK := Craft.PINE
const IRON := Craft.IRON
const ROPE := Color("bd9760")
const STRAW := Color("d29436")

var _plot := Node3D.new()
var _model := Craft.new()


func build(root: Node3D, site: Dictionary) -> void:
	_plot.name = site.kind.capitalize()
	_plot.position = Vector3(site.point.x, site.height, site.point.y)
	_plot.rotation.y = site.yaw
	root.add_child(_plot, true)
	match site.kind:
		"apple": _press()
		"hives": _apiary()
		"stones": _circle()
		"beacon": _signal()
		"quarry": _derrick()
		"watch": _tower(Heraldry.RIDGE)
		"guardhouse": _tower(Heraldry.HAVEN)
	_model.place(_plot, "Structure")


func _press() -> void:
	# Two uprights carry the crossbar and the spindle of the cider press.
	var blossom := Trees.new().broadleaf(false, true)
	for side: int in [-1, 1]:
		var tree := MeshInstance3D.new()
		tree.mesh = blossom
		tree.position = Vector3(3.82 * side, 0, -2.91)
		tree.scale = Vector3.ONE * 0.78
		tree.rotation.y = side * 0.74
		_plot.add_child(tree)
		Craft.column(_plot, tree.position, 0.22, 3.47, "FruitTree")
		var post := Vector3.RIGHT * 1.24 * side
		_model.box(post + Vector3.UP * 1.72, Vector3(0.35, 3.62, 0.39), BEAM)
		_model.box(post + Vector3.UP * 0.2, Vector3(0.42, 0.52, 1.83), BEAM)
		_model.beam(post + Vector3.UP * 1.93, post + Vector3.BACK * 0.86, 0.21, PLANK)
		for z in [-0.5, 0.4]:
			var keg := Vector3(2.31 * side, 0, z)
			Market.barrel(_model, keg, 1.1)
			Craft.column(_plot, keg, 0.39, 1.07, "Cask")
	_model.box(Vector3.UP * 3.06, Vector3(3.21, 0.46, 0.51), BEAM)
	_model.taper(Vector3.UP * 1.45, 0.147, 0.147, 2.64, PLANK)
	for j in 17:
		_model.taper(Vector3.UP * (1.72 + j * 0.14), 0.19, 0.16, 0.085, BEAM)
	_model.box(Vector3.UP * 3.83, Vector3(1.81, 0.13, 0.13), BEAM)
	_model.taper(Vector3.UP * 0.17, 0.98, 0.87, 0.29, STONE)
	_model.taper(Vector3.UP * 0.42, 0.81, 0.82, 0.77, PLANK, 16)
	_model.taper(Vector3.UP * 1.51, 0.78, 0.79, 0.17, BEAM)
	for i in [0.51, 1.05]:
		_model.taper(Vector3.UP * i, 0.84, 0.84, 0.086, IRON, 16)
	for i in 28:
		var fruit := Vector3.RIGHT.rotated(Vector3.UP, 2.4 * i) * sqrt(i / 28.0) * 0.71
		fruit.y = 1.33 - i * 0.005
		Trees.fruit(_model, fruit, 0.126, Market.FRUIT[1 if i % 4 == 0 else 0])
	Craft.solid(_plot, Vector3.UP * 1.48, Vector3(2.79, 3.1, 1.72), "Press")


func _apiary() -> void:
	for x in [-2.9, 2.9]:
		_model.box(Vector3(x, 1.47, 0), Vector3(0.21, 3.16, 0.21), BEAM)
		_model.lantern(Vector3(x, 2.47, 0.26))
	for side: int in [-1, 1]:
		var pitch := Basis(Vector3.RIGHT, 0.54 * side)
		_model.box(Vector3(0, 3.06, 0.75 * side), Vector3(6.72, 0.29, 1.85), STRAW, pitch)
		_model.box(Vector3(0, 2.59, 1.54 * side), Vector3(6.77, 0.18, 0.16), BEAM)
		_model.box(Vector3(2.21 * side, 0.31, 0), Vector3(0.26, 0.64, 1.06), BEAM)
	_model.box(Vector3(0, 0.67, 0), Vector3(5.89, 0.15, 1.3), PLANK)
	_model.box(Vector3(0, 3.56, 0), Vector3(6.81, 0.18, 0.36), BEAM)
	for i in range(-2, 3):
		var base := Vector3(i * 1.08, 0.725, 0)
		for j in 10:
			var r := 0.483 * sqrt(1.0 - j * j * 0.0099)
			_model.taper(base + Vector3.UP * j * 0.11, r, r - 0.026, 0.115, STRAW.darkened(0.09 * (j % 2)))
		_model.taper(base + Vector3.UP * 1.095, 0.21, 0.07, 0.15, ROPE)
		_model.box(base + Vector3(0, 0.2, 0.463), Vector3(0.21, 0.09, 0.035), IRON)
		_model.box(base + Vector3(0, 0.126, 0.519), Vector3(0.34, 0.047, 0.25), PLANK)
	Craft.solid(_plot, Vector3.UP * 0.97, Vector3(5.99, 2, 1.22), "Hives")


func _circle() -> void:
	for i in range(1, 10):
		var facing := Basis(Vector3.UP, i * TAU / 10)
		var p := facing * Vector3.BACK * 3.78
		var h := 4.65 if i in [4, 5, 6] else 2.85 + sin(5.2 * i)
		_model.taper(p - Vector3.UP * 0.31, 0.88, 0.57, h + 0.25, Color("696569"), 6)
		_model.crown(p + Vector3.UP * (h - 0.07), Vector3(0.61, 0.23, 0.63), Color("647039"))
		Craft.column(_plot, p, 0.68, h, "StandingStone")
		if i == 5:
			_model.box(p + Vector3.UP * 4.87 + Vector3.BACK * 0.24, Vector3(5.97, 0.79, 1.42), Color("756f69"))
			_model.box(p + Vector3(0, 3.37, 0.59), Vector3(0.56, 0.56, 0.23), Craft.BRASS, Basis(Vector3.BACK, PI / 4))
	_model.taper(Vector3.DOWN * 0.19, 1.09, 0.83, 0.96, STONE.darkened(0.24))
	_model.taper(Vector3.UP * 0.72, 1.1, 1.08, 0.23, Craft.TRIM)
	Craft.column(_plot, Vector3.ZERO, 1.03, 0.96, "Altar")


func _signal() -> void:
	_model.taper(Vector3.DOWN * 0.26, 2.5, 2.34, 0.67, STONE)
	_model.taper(Vector3.UP * 0.41, 1.91, 1.23, 4.12, STONE.darkened(0.16))
	_model.taper(Vector3.UP * 4.5, 1.34, 2.19, 0.86, IRON)
	_model.taper(Vector3.UP * 5.34, 2.31, 2.3, 0.26, Craft.BRASS)
	for i in 10:
		var q := Basis(Vector3.UP, i * TAU / 10)
		_model.beam(q * Vector3(0, 5.33, 1.98), q * Vector3(0, 6.74, 2.26), 0.11, IRON)
		_model.beam(q * Vector3(0, 6.37, 2.18), q * Vector3(1.28, 6.37, 1.76), 0.11, IRON)
	_model.taper(Vector3.UP * 5.57, 1.91, 1.39, 0.31, BEAM)
	light_fire(_plot, Vector3.UP * 5.68, 2.8)
	Craft.column(_plot, Vector3.ZERO, 1.88, 5.57, "SignalFire")
	Craft.column(_plot, Vector3.ZERO, 2.41, 0.44, "Plinth")


static func light_fire(parent: Node3D, base: Vector3, size: float) -> void:
	var flames := Craft.new()
	for i in 7:
		var offset := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 7) * 0.313
		flames.crown(offset + Vector3.UP * 0.41, Vector3(0.24, 0.62, 0.28), Color("e34613"), true)
		flames.crown(offset + Vector3.UP * 0.25, Vector3(0.26, 0.47, 0.27), Color("ffa91a"), true)
	flames.crown(Vector3.UP * 0.61, Vector3(0.32, 0.83, 0.29), Color("ffdd61"), true)
	for i in 27:
		var tint := Color("ff931a", (i + 1) / 31.0)
		flames.crown(Vector3.ZERO, Vector3(0.017, 0.039, 0.017), tint, true, 3)
	var fire := flames.place(parent, "Flames", base)
	fire.extra_cull_margin = size * 2.25
	fire.scale = Vector3.ONE * size
	var ember := ShaderMaterial.new()
	ember.shader = preload("res://levels/world/north_road/fire.gdshader")
	fire.material_override = ember
	fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var light := OmniLight3D.new()
	light.light_color = Color("ff922f")
	light.omni_range = 4 * size
	light.position = base + Vector3.UP * size
	light.distance_fade_enabled = true
	light.distance_fade_begin = 64
	parent.add_child(light)


func _derrick() -> void:
	var mast := Vector3.LEFT * 1.46
	_model.taper(mast - Vector3.UP * 0.28, 1.57, 1.24, 1.25, STONE)
	_model.taper(mast + Vector3.UP * 0.88, 0.35, 0.28, 7.08, BEAM)
	_model.box(mast + Vector3(1.27, 6.25, 0), Vector3(6.38, 0.42, 0.42), PLANK, Basis(Vector3.BACK, 0.22))
	_model.beam(mast + Vector3.UP * 2.12, Vector3(1.34, 6.62, 0), 0.32, BEAM)
	_model.beam(mast + Vector3.UP * 7.83, Vector3(2.66, 6.98, 0), 0.08, ROPE)
	_model.beam(Vector3(2.31, 6.84, 0), Vector3(2.31, 2.4, 0), 0.08, ROPE)
	_model.box(Vector3(2.31, 1.46, 0), Vector3(1.71, 0.72, 1.09), Color("898581"))
	for side: int in [-1, 1]:
		_model.beam(Vector3(2.31, 2.51, 0), Vector3(2.31 + side * 0.56, 1.81, 0), 0.075, ROPE)
		_model.box(Vector3(2.31 + side * 0.56, 1.46, 0), Vector3(0.095, 0.82, 1.17), ROPE)
		for j in 3:
			var p := Vector3(0.43 + j * 0.74, 0.41, side * 2.65)
			_model.box(p, Vector3(0.71, 0.88, 1.31), Color("726d67").lightened(0.078 * j))
		Craft.solid(_plot, Vector3(1.16, 0.42, side * 2.65), Vector3(2.21, 0.86, 1.34), "Slabs")
	Craft.solid(_plot, Vector3(2.31, 1.42, 0), Vector3(1.78, 0.78, 1.15), "Stone")
	Craft.column(_plot, mast, 1.38, 1, "Footing")
	Craft.column(_plot, mast, 0.39, 7.98, "Mast")


func _tower(dye: Color) -> void:
	_model.taper(Vector3.DOWN * 0.23, 3.14, 2.45, 6.62, STONE, 8)
	_model.taper(Vector3.UP * 6.3, 2.61, 3.44, 0.98, BEAM, 8)
	_model.taper(Vector3.UP * 7.21, 3.55, 3.55, 1.16, PLANK, 8)
	_model.taper(Vector3.UP * 10.04, 4.29, 0.12, 4.24, Craft.SLATE, 8)
	_model.finial(Vector3.UP * 14.19, 0.36)
	for i in 8:
		var q := Basis(Vector3.UP, i * TAU / 8)
		_model.box(q * Vector3(1.19, 8.52, 2.86), Vector3(0.25, 3.48, 0.25), BEAM, q)
		_model.box(q * Vector3(0, 8.41, 3.24), Vector3(2.86, 0.22, 0.27), BEAM, q)
		_model.box(q * Vector3(0, 4.76, 2.47), Vector3(0.27, 1.14, 0.16), IRON, q)
		if i % 2 == 0:
			Heraldry.banner(_plot, q * Vector3(0, 8.36, 3.44), Vector2(1.64, 3.33), dye, i * TAU / 8)
	_model.box(Vector3(0, 1.38, 2.85), Vector3(1.85, 2.98, 0.22), BEAM)
	_model.lantern(Vector3(1.11, 2.58, 2.95))
	Craft.column(_plot, Vector3.ZERO, 2.97, 8.28, "Keep")
