extends Node3D
## A streamed shell and its contents. The route retains ownership of the cache.

const Craft := preload("res://levels/world/architecture.gd")
const Embers := preload("res://levels/world/north_road/havens/embers.gd")
const Market := preload("res://levels/world/north_road/market.gd")
const Chest := preload("res://loot/loot_chest.tscn")
const Cache := preload("res://loot/farm_cache.gd")
const BEAM := Craft.OAK
const WOOD := Craft.PINE

var cache: Cache
var chest: StaticBody3D
var leaves: Array[StaticBody3D] = []
var _slide := 0.0


func _init(stock: Cache) -> void:
	cache = stock
	position = cache.origin
	name = "Barn"


func _ready() -> void:
	_shell()
	for side in [-1, 1]:
		_door(side)
	_slide = 0.0 if cache.locked else 1.0
	_move_doors()
	if not cache.gone():
		chest = Chest.instantiate()
		chest.position = Cache.CHEST + Vector3.UP * 0.02
		add_child(chest)
	cache.changed.connect(_show_stock)
	_show_stock()


func _show_stock() -> void:
	set_process(not cache.locked and _slide < 1.0)
	if chest:
		if cache.gone():
			chest.queue_free()
			chest = null
			_puff()
		else:
			chest.set_open(not cache.locked and cache.user != 0)


func _process(delta: float) -> void:
	_slide = move_toward(_slide, 1.0, delta / 1.12)
	_move_doors()
	if _slide >= 1.0:
		set_process(false)


func _move_doors() -> void:
	var x := 1.025 + 2.13 * smoothstep(0.0, 1.0, _slide)
	leaves[0].position.x = -x
	leaves[1].position.x = x


func _door(side: int) -> void:
	var door := Craft.new()
	door.box(Vector3.ZERO, Vector3(2.056, 3.36, 0.18), Color(BEAM, 0.55))
	for y in [-1.46, 1.43]:
		door.box(Vector3(0, y, 0.12), Vector3(2.04, 0.16, 0.09), WOOD)
		door.box(Vector3(side * 0.71, y, 0.18), Vector3(0.61, 0.12, 0.055), Craft.IRON)
	door.beam(Vector3(-side * 0.96, -1.42, 0.11), Vector3(side * 0.96, 1.36, 0.11), 0.135, WOOD)
	door.box(Vector3(-side * 0.8, -0.19, 0.17), Vector3(0.216, 0.29, 0.09), Craft.IRON)
	door.ring(Vector3(-side * 0.8, -0.255, 0.258), Basis.IDENTITY, 0.115, 0.024, Craft.BRASS)
	var leaf := Craft.solid(self, Vector3(0, 1.69, Cache.DOOR.z), Vector3(2.07, 3.38, 0.21), "BarnDoor")
	door.place(leaf, "Crossbrace")
	leaves.append(leaf)


func _puff() -> void:
	var smoke := CPUParticles3D.new()
	smoke.name = "ChestSmoke"
	smoke.position = Cache.CHEST + Vector3.UP * 0.28
	smoke.amount = 22
	smoke.lifetime = 1.12
	smoke.explosiveness = 0.95
	smoke.one_shot = true
	smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	smoke.emission_box_extents = Vector3(0.38, 0.14, 0.24)
	smoke.direction = Vector3.UP
	smoke.spread = 75
	smoke.gravity = Vector3.UP * 0.54
	smoke.initial_velocity_min = 0.18
	smoke.initial_velocity_max = 0.86
	smoke.scale_amount_min = 0.43
	smoke.scale_amount_max = 0.89
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var haze := QuadMesh.new()
	var cloud := ShaderMaterial.new()
	cloud.shader = preload("res://loot/smoke.gdshader")
	cloud.set_shader_parameter("clouds", preload("res://levels/world/weathering.tres"))
	haze.material = cloud
	smoke.mesh = haze
	smoke.color_ramp = Gradient.new()
	smoke.color_ramp.colors = PackedColorArray([Color("ffe2baff"), Color("c2bdd000")])
	smoke.finished.connect(smoke.queue_free)
	add_child(smoke)
	smoke.emitting = true


func _wall(barn: Craft, p: Vector3, extent: Vector3, wood: Color) -> void:
	barn.box(p, extent, wood)
	barn.box(Vector3(p.x, 0.15, p.z), Vector3(extent.x + 0.13, 0.51, extent.z + 0.13), Craft.ASHLAR)
	Craft.solid(self, p, extent + Vector3(0.11, 0, 0.11), "BarnWall")


func _shell() -> void:
	var barn := Craft.new()
	var red := Color("913825", 0.55)
	var rim := Color("d6bc8e", 0.6)
	# Keep the central aisle level with the field. The south gable has
	# two narrow piers instead of one solid collision box across the door.
	for side in [-1, 1]:
		_wall(barn, Vector3(side * 4.93, 1.94, 0), Vector3(0.23, 4, 13.08), red)
		_wall(barn, Vector3(side * 3.53, 1.94, 6.54), Vector3(2.94, 4, 0.24), red)
	_wall(barn, Vector3(0, 1.94, -6.54), Vector3(10, 4, 0.24), red)
	barn.box(Vector3(0, 3.59, 6.54), Vector3(4.21, 0.38, 0.26), red)
	Craft.solid(self, Vector3(0, 3.65, 6.54), Vector3(4.26, 0.54, 0.3), "Lintel")
	barn.box(Vector3(0, 3.46, 6.82), Vector3(9.64, 0.15, 0.16), Craft.IRON)
	# Keep the threshold flush. Short boards and scattered straw break up the
	# long floor without giving the player any little edges to collide with.
	Craft.solid(self, Vector3(0, -0.07, 0), Vector3(9.8, 0.18, 13.27), "Floor")
	for i in 32:
		var y := 0.009
		var shade := Color("755540", 0.64).lightened(0.034 * (i % 3))
		barn.box(Vector3(0, y, -6.417 + i * 0.414), Vector3(9.8, 0.022, 0.411), shade)
	for i in 105:
		var x := 3.41 * sin(i * 2.67)
		var z := 5.86 * cos(i * 2.43)
		barn.box(Vector3(x, 0.024, z), Vector3(0.15 + 0.12 * sin(i * 0.44), 0.004, 0.016),
				Color("b99753"), Basis(Vector3.UP, i * 1.26))
	barn.box(Vector3.UP * 7.13, Vector3(0.26, 0.31, 14.68), BEAM)
	Craft.roof(self, Vector3.UP * 3.75, 5.57, 3.55, 14.33, false, 0.33)
	for side: int in [-1, 1]:
		var z := side * 6.54
		Craft.gable(self, Vector3(0, 3.89, z - side * 0.06), 5.0, 3.16, 0.21)
		barn.box(Vector3(side * 5.538, 3.565, 0), Vector3(0.17, 0.21, 14.54), BEAM)
		barn.triangle(Vector3(-5 * side, 3.9, z), Vector3(5 * side, 3.9, z), Vector3(0, 7, z), red)
		var inside := z - side * 0.12
		barn.triangle(Vector3(5 * side, 3.9, inside), Vector3(-5 * side, 3.9, inside),
				Vector3(0, 7, inside), Color("713923", 0.55))
		barn.box(Vector3(side * 2.7, 5.41, 0), Vector3(6.88, 0.33, 14.33), Craft.SLATE,
				Basis(Vector3.BACK, -side * 0.57))
		barn.box(Vector3(0, 3.86, z), Vector3(10.72, 0.29, 0.42), rim)
		barn.box(Vector3(0, 4.93, z), Vector3(1.86, 1.92, 0.24), BEAM)
		for slat in range(-3, 4):
			barn.box(Vector3(slat * 0.22, 4.89, z * 1.022), Vector3(0.165, 1.56, 0.09), WOOD)
		for half: int in [-1, 1]:
			barn.beam(Vector3(0, 7.1, z * 1.11), Vector3(half * 5.51, 3.61, z * 1.11), 0.21, rim)
			barn.box(Vector3(half * 2.08, 1.92, z), Vector3(0.26, 3.82, 0.38), rim)
			barn.lantern(Vector3(half * 4.59, 2.82, z * 1.11))
		barn.box(Vector3(0, 6.28, z + side * 0.31), Vector3(0.219, 0.19, 1.42), BEAM)
		barn.box(Vector3(0, 6.28, z + side * 0.877), Vector3(0.25, 0.24, 0.101), Craft.IRON)
		barn.ring(Vector3(0, 6.104, z + side * 0.88), Basis(Vector3.UP, PI if side < 0 else 0.0),
				0.15, 0.037, Craft.IRON)
		for half: int in [-1, 1]:
			barn.box(Vector3(half * 4.59, 3.25, z + side * 0.167), Vector3(0.107, 0.096, 0.57), Craft.IRON)
			barn.box(Vector3(half * 4.92, 1.99, z), Vector3(0.225, 3.97, 0.217), BEAM)
			barn.beam(Vector3(half * 2.11, 0.38, z), Vector3(half * 4.97, 3.84, z), 0.143, BEAM)
		for i in range(-3, 4):
			barn.box(Vector3(side * 5, 2, i * 2.13), Vector3(0.24, 4.1, 0.24), BEAM)
			if i < 3:
				barn.beam(Vector3(side * 5, 0.46, i * 2.13), Vector3(side * 5, 3.78, (i + 1) * 2.13), 0.16, BEAM)
				barn.box(Vector3(side * 5.07, 2.79, i * 2.13 + 1.07), Vector3(0.17, 0.87, 0.81), BEAM)
				for gap in [-0.18, 0.18]:
					barn.pane(Vector3(side * 5.175, 2.79, i * 2.13 + 1.07 + gap),
							Vector2(0.261, 0.635), Basis(Vector3.UP, side * PI * 0.5), Craft.AMBER)
	for z in [-4.3, 0.0, 4.3]:
		barn.box(Vector3(0, 3.84, z), Vector3(10, 0.19, 0.22), BEAM)
		for side in [-1, 1]:
			barn.beam(Vector3(0, 7.03, z), Vector3(side * 4.93, 3.86, z), 0.18, BEAM)
			barn.beam(Vector3(side * 3.72, 3.84, z), Vector3(side * 4.86, 2.48, z), 0.15, BEAM)
	for side in [-1, 1]:
		var lantern := Vector3(1.74 * side, 2.18, -5.91)
		barn.box(lantern + Vector3(0, 0.56, -0.29), Vector3(0.11, 0.11, 0.79), BEAM)
		barn.lantern(lantern, 1.17)
		Embers.lamp(self, lantern, 6.5, 1.64)
		for i in 3:
			var p := Vector3(3.82 * side, 0.0, -4.7 + i * 1.25)
			Market.barrel(barn, p, 1.12)
			Craft.column(self, p, 0.43, 1.12, "Barrel")
		for n in 2:
			var center := Vector3(3.62 * side, 0.43, 1.35 + n * 1.3)
			var extent := Vector3(1.73, 0.87, 1.19)
			var count := 2 if n == 0 else 1
			for i in count:
				var bale := center + Vector3.UP * 0.87 * i
				barn.box(bale, extent, Color("c79743", 0.48))
				for dx in [-0.56, 0.56]:
					barn.box(bale + Vector3.RIGHT * dx, Vector3(0.039, 0.89, 1.21), BEAM)
			Craft.solid(self, center + Vector3.UP * 0.435 * (count - 1),
					extent * Vector3(1, count, 1), "Bales")
	barn.place(self, "Stable")
