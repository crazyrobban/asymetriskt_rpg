extends RefCounted
## A loading stage inside Dunmourn's south gate. The route turns with
## the street plan and leaves both the gate and the passage below open.

const ClimbPrompt := preload("res://player/climbing/prompt.gd")
const Court := preload("res://levels/rooftops/court.gd")
const Craft := Court.Craft
const Quarter := preload("res://levels/world/north_road/havens/quarter.gd")
const X := 13.42
const Z := 32.76
const STAGE := 2.93
const WALK := 7.72
const HALF_GAP := Court.GAP * 0.5
const OAK := Color("452f23", 0.6)
const PINE := Color("886144", 0.55)
const RED := Color("6b232a")
const GOLD := Color("d7a862", 0.72)


static func build(quarter: Quarter) -> void:
	var root := Node3D.new()
	root.name = "SouthLookout"
	root.position = quarter.point(X, Z)
	quarter.add_child(root)
	for end in [Vector3.LEFT, Vector3.RIGHT]:
		ClimbPrompt.mark(root, end * 3.6, -end)
	ClimbPrompt.mark(root, Vector3.UP * STAGE, Vector3.FORWARD, true)
	var m := Craft.new()
	m.keep_at_distance = true
	_staging(root, m)
	_walkway(root, m, quarter.side)
	m.place(root, "Hoarding").visibility_range_end = 145.0


static func _staging(root: Node3D, m: Craft) -> void:
	var deck := Vector3(0, STAGE, 0.28)
	var size := Vector3(7.2, 0.42, 5.6)
	Court.climbable(root, deck - Vector3.UP * 0.21, size, "LoadingBay", &"wood")
	m.box(deck - Vector3.UP * 0.254, size - Vector3(0, 0.088, 0.02), OAK)
	m.keep_at_distance = false
	for i in 20:
		var tint := PINE.darkened((i * 3 % 5) * 0.038)
		m.box(deck + Vector3(0, -0.05, (i - 9.5) * 0.28), Vector3(7.2, 0.10, 0.273), tint)
	m.keep_at_distance = true
	for side: int in [-1, 1]:
		var edge := deck + Vector3.RIGHT * 3.576 * side
		var facing := Basis(Vector3.UP, side * PI / 2.0)
		m.box(edge + Vector3.DOWN * 0.126, Vector3(0.052, 0.066, 5.59), GOLD)
		# A red fascia and inlaid brass chevrons repeat the kickboard colours.
		# Leave the street and handhold above them entirely clear.
		var fascia := Vector3(side * 3.594, STAGE - 0.281, 0)
		m.box(fascia, Vector3(0.026, 0.246, 3.94), RED)
		for j: int in [-1, 0, 1]:
			var p := fascia + facing.z * 0.015 + Vector3.BACK * j * 1.34
			for dx: int in [-1, 1]:
				m.box(p + facing.x * dx * 0.134, Vector3(0.31, 0.059, 0.015), GOLD,
						facing * Basis(Vector3.BACK, -dx * 0.42))
			for k: int in [-1, 1]:
				m.box(p + facing.x * k * 0.464, Vector3(0.29, 0.026, 0.015), GOLD, facing)
		for end: int in [-1, 1]:
			var foot := Vector3(side * 3.25, 0, end * 2.28)
			Craft.solid(root, foot + Vector3.UP * 1.26, Vector3(0.42, 2.56, 0.42), "Support")
			m.box(foot + Vector3.UP * 1.26, Vector3(0.32, 2.58, 0.32), OAK)
			m.box(foot + Vector3.UP * 0.21, Vector3(0.51, 0.53, 0.51), Craft.ASHLAR)
			for y in [0.59, 2.3]:
				m.box(foot + Vector3.UP * y, Vector3(0.36, 0.11, 0.36), Craft.IRON)
			m.beam(foot + Vector3.UP * 1.67, foot + Vector3(-side * 0.96, 2.61, 0), 0.18, OAK)
		m.lantern(Vector3(side * 3.24, 1.92, 1.88), 0.93)
	m.keep_at_distance = false
	Court.crest(m, Vector3.UP * (STAGE + 0.006), Basis(Vector3.RIGHT, -PI / 2), 0.82, GOLD)
	# A braced timber screen facing the battlements. There is room to kick
	# off the face, but the cap is too narrow to support a standing player.
	var back := Vector3(0, STAGE + 1.99, -HALF_GAP - 0.11)
	Court.climbable(root, back, Vector3(4.26, 3.98, 0.22), "Kickboard", &"wood")
	m.keep_at_distance = true
	m.box(back, Vector3(4.25, 3.98, 0.15), OAK)
	m.keep_at_distance = false
	for i in 15:
		m.box(back + Vector3((i - 7) * 0.28, 0, 0.069), Vector3(0.27, 3.94, 0.04), PINE.darkened(0.24))
	for side: int in [-1, 1]:
		m.box(back + Vector3(1.998 * side, 0, 0), Vector3(0.26, 4.15, 0.22), OAK)
		m.box(back + Vector3(0, 1.91 * side, 0), Vector3(4.32, 0.15, 0.22), Craft.IRON)
		m.box(back + Vector3(0, 1.216 * side, 0.1), Vector3(2.42, 0.069, 0.018), GOLD)
	m.box(back + Vector3.BACK * 0.091, Vector3(2.40, 2.43, 0.016), RED)
	Court.crest(m, back + Vector3.BACK * 0.102, Basis.IDENTITY, 0.96, GOLD)


static func _walkway(root: Node3D, m: Craft, side: int) -> void:
	# Continue along the original curtain wall between the gatehouse and
	# the corner tower. The plank surface meets the masonry at the rear.
	var center := Vector3((21.5 - X) * side, WALK, HALF_GAP + 1.98)
	Court.climbable(root, center - Vector3.UP * 0.28, Vector3(20.8, 0.56, 3.96), "WallWalk", &"wood")
	m.keep_at_distance = true
	m.box(center + Vector3.DOWN * 0.342, Vector3(20.8, 0.436, 3.96), OAK)
	m.keep_at_distance = false
	for i in 65:
		m.box(center + Vector3((i - 32) * 0.32, -0.062, 0), Vector3(0.313, 0.124, 3.96),
				PINE.darkened(0.18 + (i * 2 % 7) * 0.031))
	var edge := center + Vector3.FORWARD * 1.969
	m.box(edge + Vector3.DOWN * 0.164, Vector3(20.8, 0.069, 0.022), GOLD)
	for i in 13:
		var brace := edge + Vector3.RIGHT * (i - 6) * 1.602
		m.box(brace + Vector3(0, -0.453, 0.122), Vector3(0.29, 0.214, 0.25), Craft.IRON)
		m.beam(brace + Vector3(0, -0.54, 0.154), brace + Vector3(0, -1.61, 1.036), 0.21, OAK)
	# Match the alternating teeth in the existing rampart mesh.
	for bay in [16.14, 28.78]:
		for i in range(-3, 4):
			var x: float = bay + 1.811 * i
			if x < 11.1 or x > 31.9:
				continue
			var tooth := Vector3((x - X) * side, 8.04, 39.486 - Z)
			Craft.solid(root, tooth, Vector3(1.038, 0.8, 0.715), "Merlon")
