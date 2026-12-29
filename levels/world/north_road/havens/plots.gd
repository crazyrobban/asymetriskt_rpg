extends RefCounted
## Half extents in metres for the level lots. The road, collision heightmap,
## paving and planting all consult the same footprint, including on a reroll.

const TOWN := "smithy"
const CITY := "citadel"
const CENTERS := ["market", TOWN, CITY]


static func extent(kind: String) -> Vector2:
	match kind:
		CITY:
			return Vector2(46, 52)
		TOWN:
			return Vector2(40, 43)
		_:
			return Vector2(25, 27)


static func paving(kind: String, delta: Vector2, lane: float, side: int) -> float:
	var p := delta.abs()
	var city := kind == CITY
	var main := city or kind == TOWN
	var reach := 41.0 if city else (32.0 if main else 17.0)
	var along := 1.0 - smoothstep(reach - 3.0, reach + 3.0, p.y)
	var width := lerpf(2.42, 4.1 if main else 3.0, along)
	var road := 1.0 - smoothstep(width - 0.9, width + 0.9, lane)
	if not along:
		return road
	# A broad cobbled street and two cross streets. Leave earth in the
	# churchyard and behind the houses, and keep the approaches walkable.
	var court := Vector2(10.5, 23.0) if main else Vector2(6.7, 10.5)
	var apron := 1.0 - smoothstep(0.0, 3.0, (p - court).max(Vector2.ZERO).length())
	if main:
		var alleys := 1.0 - smoothstep(1.7, 3.6, absf(p.y - 18.0))
		apron = maxf(apron, alleys * (1.0 - smoothstep(25.0, 30.0, p.x)))
	if city or kind == "burial":
		var soil := smoothstep(4.5, 6.1, delta.x * side)
		if city:
			soil *= 1.0 - smoothstep(11.0, 14.0, p.y)
		apron *= 1.0 - soil
	return maxf(road, apron * along)
