extends Node3D
## Kestrel Court. Both practice and Highhaven use the same roof geometry.

const Budget := preload("res://levels/world/build_budget.gd")
const Craft := preload("res://levels/world/architecture.gd")
const Heraldry := preload("res://levels/world/north_road/heraldry.gd")
const DECK := 2.67
const EAST := 7.02
const WEST := 8.08
const GAP := 4.8
const DEPTH := 7.0
const MARKET := Vector3(15, 0, -24.95)
const BRASS := Craft.BRASS
const STONE := Craft.ASHLAR
const OAK := Craft.OAK
const TRIM := Craft.TRIM
const IRON := Craft.IRON
const COAL := Color("211e21")
const WALNUT := Color("784128", 0.55)
const GILT := Color("e6ad58", 0.72)
const RED := Color("8f3526")
const GREEN := Color("136058")

var build_on_ready := true


func _ready() -> void:
	if build_on_ready:
		build(Budget.new())


func build(budget: Budget) -> void:
	_storehouse()
	await budget.pause()
	_tower("WestTower", -1, 6.6, WEST, RED)
	await budget.pause()
	_tower("EastTower", 1, 7.6, EAST, GREEN)


static func climbable(parent: Node3D, center: Vector3, size: Vector3, label: String, surface: StringName) -> void:
	var body := Craft.solid(parent, center, size, label)
	body.add_to_group(&"climbable")
	body.set_meta(&"footstep_surface", surface)


func _building(label: String, x: float, width: float, height: float, surface: StringName) -> void:
	var size := Vector3(width, height + 0.32, DEPTH)
	var center := Vector3(x, height - size.y * 0.5, 0)
	climbable(self, center, size, label, surface)


func _storehouse() -> void:
	_building("Storehouse", 0.0, GAP, DECK, &"wood")
	var frame := Craft.new()
	frame.keep_at_distance = true
	frame.box(Vector3.UP * 1.12, Vector3(GAP, 2.89, DEPTH - 0.22), WALNUT)
	frame.box(Vector3.UP * (DECK - 0.064), Vector3(GAP, 0.104, DEPTH), OAK)
	frame.box(Vector3.UP * (DECK - 0.13), Vector3(GAP, 0.044, DEPTH), GILT)
	# Real board seams continue across the deck between the two towers.
	for i in 25:
		var tint := Craft.PINE.darkened(0.06 + 0.048 * ((i * 13) % 5))
		frame.box(Vector3(0, DECK - 0.012, (i - 12) * 0.28), Vector3(GAP, 0.024, 0.273), tint)
	for side: int in [-1, 1]:
		var z: float = side * (DEPTH * 0.5 - 0.066)
		frame.box(Vector3(0, 2.364, z), Vector3(GAP, 0.303, 0.125), OAK)
		for edge: int in [-1, 1]:
			for x in [1.01, 2.29]:
				frame.box(Vector3(x * edge, 1.09, z), Vector3(0.20, 2.48, 0.128), OAK)
				frame.box(Vector3(x * edge, 0.17, z), Vector3(0.23, 0.34, 0.133), IRON)
			frame.box(Vector3(0.466 * edge, 1.095, z), Vector3(0.906, 2.19, 0.075), Color("126459", 0.55))
			for y in [0.20, 1.99]:
				frame.box(Vector3(0.47 * edge, y, z + 0.045 * side), Vector3(0.92, 0.108, 0.035), IRON)
			frame.beam(Vector3(0.85 * edge, 0.21, z), Vector3(0.105 * edge, 1.97, z), 0.117, OAK)
			frame.ring(Vector3(0.17 * edge, 1.09, z + 0.053 * side), Basis.IDENTITY, 0.088, 0.018, GILT)
			_window(frame, Vector3(1.69 * edge, 1.37, z), Basis(Vector3.UP, PI if side < 0 else 0.0), 0.78)
	frame.keep_at_distance = false
	for x in [-2.26, -1.02, 1.02, 2.26]:
		for i in 24:
			frame.box(Vector3(x, DECK + 0.002, (i - 11.5) * 0.28), Vector3(0.024, 0.004, 0.024), IRON)
	for x in [-1.97, 1.97]:
		frame.box(Vector3(x, DECK, 0), Vector3(0.038, 0.009, DEPTH - 0.28), BRASS)
	crest(frame, Vector3(0, DECK + 0.006, 0), Basis(Vector3.RIGHT, -PI / 2), 0.84, GILT)
	frame.place(self, "TimberGallery")
	Heraldry.inscription(self, "Kestrel Court", Vector3(0, 2.361, DEPTH * 0.5 + 0.003), 2.76, 0.235, 0)


func _tower(label: String, side: int, width: float, height: float, dye: Color) -> void:
	var x := side * (GAP + width) * 0.5
	var half := width * 0.5
	var m := Craft.new()
	var origin := Vector3.RIGHT * x
	_building(label, x, width, height, &"stone")
	m.keep_at_distance = true
	m.detail_size = 0.052
	m.box(Vector3.UP * (height * 0.5 - 0.26), Vector3(width - 0.16, height, DEPTH - 0.16), STONE)
	m.box(Vector3.UP * 0.19, Vector3(width, 0.86, DEPTH), STONE.darkened(0.25))
	for y in [0.65, 3.08, height - 0.62]:
		m.box(Vector3.UP * y, Vector3(width - 0.02, 0.19, DEPTH - 0.04), TRIM.darkened(0.12))
	m.box(Vector3.UP * (height - 0.36), Vector3(width - 0.04, 0.34, DEPTH - 0.03), dye)
	m.box(Vector3.UP * (height - 0.202), Vector3(width, 0.046, DEPTH), GILT)
	m.box(Vector3.UP * (height - 0.094), Vector3(width, 0.188, DEPTH), Color("a79f90", 0.2))
	# Dressing stays behind the collision face on both sides of the gap.
	for edge: int in [-1, 1]:
		var facing := Basis(Vector3.UP, edge * PI / 2.0)
		var inset := Vector3(edge * (half - 0.051), 0, 0)
		for z in [-2.46, 2.46]:
			for y in [1.64, height - 2.22]:
				_window(m, inset + Vector3(0, y, z), facing, 1.04)
		var band := inset + Vector3.UP * (DECK + 1.78)
		if edge == -side:
			m.box(band, Vector3(2.48, 2.36, 0.067), dye.darkened(0.34), facing)
			crest(m, band + facing.z * 0.036, facing, 0.96, GILT)
			for offset in [-1.14, 1.14]:
				m.box(band + Vector3.UP * offset, Vector3(2.47, 0.041, 0.087), BRASS, facing)
		else:
			_window(m, band, facing, 1.4)
		# Alternating long and short dressed stones at each corner.
		for z in [-1, 1]:
			var layers := roundi((height - 0.51) / 0.47)
			var course := (height - 0.51) / layers
			for i in layers:
				var broad := 0.432 if i % 2 == 0 else 0.288
				var block := Vector3(broad, course - 0.012, 0.72 - broad)
				var p := Vector3(edge * (half - block.x * 0.5), (i + 0.5) * course, z * (DEPTH - block.z) * 0.5)
				m.box(p, block, TRIM.darkened(0.15 + 0.042 * (i % 3)))
		_front(m, origin, width, height, edge, dye)
	_beacon(m, origin, Vector3(side * (half - 1.13), height, -2.29), dye)
	m.keep_at_distance = false
	_walkway(m, width, height, side, dye)
	m.place(self, label + "Masonry", origin)


func _walkway(m: Craft, width: float, height: float, side: int, dye: Color) -> void:
	var center := Vector3.UP * (height + 0.003)
	for edge: int in [-1, 1]:
		m.box(center + Vector3.RIGHT * edge * (width * 0.5 - 0.26), Vector3(0.085, 0.009, DEPTH - 0.43), dye)
		m.box(center + Vector3.BACK * edge * 3.24, Vector3(width - 0.56, 0.009, 0.085), dye)
		for z in [-3.24, 3.24]:
			m.box(center + Vector3(edge * (width * 0.5 - 0.26), 0, z), Vector3(0.201, 0.015, 0.201),
					BRASS, Basis(Vector3.UP, PI / 4))
	var medallion := center + Vector3.LEFT * side * 0.45
	m.taper(medallion, 1.225, 1.20, 0.006, dye, 24)
	crest(m, medallion + Vector3.UP * 0.011, Basis(Vector3.RIGHT, -PI / 2), 1.035, GILT)


func _front(m: Craft, origin: Vector3, width: float, height: float, side: int, dye: Color) -> void:
	var facing := Basis(Vector3.UP, PI if side < 0 else 0.0)
	var face := facing.z * (DEPTH * 0.5 - 0.053)
	var h := (height - 3.65) * 0.5
	var top := face + Vector3.UP * (3.15 + h)
	m.box(top, Vector3(width - 0.754, h * 2.0, 0.061), Color("d7b889"))
	for x: int in [-1, 1]:
		for offset in [1.18, width * 0.5 - 0.47]:
			m.box(top + Vector3.RIGHT * x * offset, Vector3(0.163, h * 2, 0.102), OAK)
		var outer := top + Vector3.RIGHT * x * (width * 0.25 + 0.35)
		for sign_y in [-1, 1]:
			m.beam(outer + Vector3(0.74 * x, (h - 0.15) * sign_y, 0),
					outer + Vector3(0, (h - 1.04) * sign_y, 0), 0.103, OAK)
		_window(m, outer + facing.z * 0.018, facing, 1.18)
		_window(m, face + Vector3(2.14 * x, 1.79, 0), facing, 1.07)
		# The lantern brackets flank the doorway at street level.
		var hook := face + Vector3(1.29 * x, 2.24, side * 0.14)
		m.box(hook, Vector3(0.095, 0.091, 0.37), IRON)
		m.lantern(hook + Vector3(0, -0.31, side * 0.105), 0.75)
	var entrance := face + facing.z * 0.043
	m.box(entrance + Vector3.UP, Vector3(1.50, 2.08, 0.026), WALNUT)
	m.arch(entrance + Vector3.UP * 2.05, 0.737, 0.189, 0.13, TRIM, 11)
	for i in range(-4, 5):
		var x := i * 0.164
		var length := sqrt(0.75 * 0.75 - x * x)
		m.box(entrance + Vector3(x, 2.04 + length * 0.5, 0), Vector3(0.16, length, 0.021), OAK)
	for y in [0.45, 1.83]:
		m.box(entrance + Vector3.UP * y, Vector3(1.66, 0.073, 0.073), IRON)
	var pole := face + Vector3(0, height - 0.94, side * 0.16)
	m.box(pole, Vector3(1.96, 0.086, 0.093), BRASS)
	Heraldry.banner(self, origin + pole + facing.z * 0.013, Vector2(1.54, h * 2.0 - 0.64), dye, facing.get_euler().y)


func _window(m: Craft, origin: Vector3, facing: Basis, s: float) -> void:
	var p := origin + facing.z * 0.006
	m.box(p, Vector3(0.78 * s, 1.26 * s, 0.055), OAK, facing)
	m.pane(p + facing.z * 0.029, Vector2(0.63, 1.08) * s, facing, Craft.GLASS)
	var grille := p + facing.z * 0.034
	for x in [-1, 0, 1]:
		m.box(grille + facing.x * x * 0.218 * s, Vector3(0.027 * s, 1.144 * s, 0.018), BRASS, facing)
	for y in [-0.28, 0.26]:
		m.box(grille + Vector3.UP * y * s, Vector3(0.662 * s, 0.02, 0.022), OAK, facing)
	for y in [-0.67, 0.67]:
		m.box(p + Vector3.UP * y * s, Vector3(0.93 * s, 0.09, 0.084), TRIM, facing)


static func crest(m: Craft, p: Vector3, facing: Basis, s: float, tint: Color) -> void:
	# Two swept wings frame a narrow tail. The same bird marks the jump wall,
	# its opposite handhold and the centre of each walkable roof.
	m.ring(p, facing, s, 0.015 * s, tint)
	m.ring(p + facing.z * 0.002, facing, 0.91 * s, 0.009 * s, BRASS)
	var edge := p + facing.z * 0.008
	m.box(edge + facing.y * 0.52 * s, Vector3(0.167 * s, 0.167 * s, 0.014), tint,
			facing * Basis(Vector3.BACK, PI / 4))
	for sign_x: int in [-1, 1]:
		var x := facing.x * s * sign_x
		var y := facing.y * s
		for i in 3:
			var a := edge + x * 0.072 + y * (0.32 - i * 0.231)
			var b := edge + x * (0.754 - 0.117 * i) + y * (0.415 - 0.296 * i)
			var c := edge + x * (0.556 - 0.117 * i) + y * (0.184 - 0.292 * i)
			var d := a - y * 0.166
			if sign_x > 0:
				m.quad(d, c, b, a, tint)
			else:
				m.quad(a, b, c, d, tint)
	m.triangle(edge + facing.y * 0.36 * s - facing.x * 0.064 * s, edge - facing.y * 0.744 * s,
			edge + facing.y * 0.36 * s + facing.x * 0.064 * s, tint)


func _beacon(m: Craft, origin: Vector3, p: Vector3, dye: Color) -> void:
	m.taper(p, 0.807, 0.65, 0.47, STONE, 8)
	m.taper(p + Vector3.UP * 0.44, 0.648, 0.54, 0.87, dye.darkened(0.2), 8)
	m.taper(p + Vector3.UP * 1.22, 0.75, 0.702, 0.16, TRIM, 8)
	m.lantern(p + Vector3.UP * 1.95, 1.58)
	for i in 8:
		var pole := p + Vector3.BACK.rotated(Vector3.UP, (i + 0.5) * PI / 4) * 0.577
		m.box(pole + Vector3.UP * 1.97, Vector3(0.1, 1.27, 0.1), OAK)
	m.taper(p + Vector3.UP * 2.53, 0.71, 0.89, 0.166, BRASS, 8)
	m.taper(p + Vector3.UP * 2.69, 0.936, 0.47, 0.53, Craft.SLATE, 8)
	m.taper(p + Vector3.UP * 3.17, 0.52, 0.09, 1.09, Craft.SLATE, 8)
	m.finial(p + Vector3.UP * 4.22, 0.146)
	Craft.column(self, origin + p, 0.745, 4.23, "Beacon")
