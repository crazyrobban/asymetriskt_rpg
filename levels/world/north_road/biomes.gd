extends RefCounted
## Each row covers 800 m. Its five ordered sites are spaced 160 m apart.
## A river reserves its own channel and deck. A market places a village and stalls.
## Crops and bridges share the 3 m lowland datum. Use LOWLAND or WOODS for these sites.

const LOWLAND := {"relief": 1.0, "rise": 0.0, "crags": 0.0, "scree": 0.0}
const WOODS := {"relief": 0.65, "rise": 0.0, "crags": 0.0, "scree": 0.0}
const ALPINE := {"relief": 1.4, "rise": 28.0, "crags": 44.0, "scree": 0.32}

# Density is the probability of filling a six-metre planting cell in full shade.
const OPEN := {"density": 0.24, "clearance": 9.0, "canopy": 0.0, "species": ["Oak", "Birch"]}
const GROVES := {"density": 0.65, "clearance": 9.0, "canopy": 0.0, "species": ["Oak", "Birch"]}
const RIVERSIDE := {"density": 0.65, "clearance": 9.0, "canopy": 0.0, "species": ["Oak", "Spruce"]}
const FOREST := {"density": 0.94, "clearance": 5.2, "canopy": 0.74, "species": ["Fir", "Spruce", "Oak"]}
const TREELINE := {"density": 0.38, "clearance": 7.0, "canopy": 0.24, "species": ["Spruce", "Fir"]}
const ORCHARD := {"density": 0.47, "clearance": 6.4, "canopy": 0.08, "species": ["Blossom", "Oak", "Birch"]}

# Each pass belongs to the zone on its north side. The two landscapes share
# its road, shoulder, and summit elevation. Width is the half-width of the cut.
const HEDGEROW := {"kind": "timber", "width": 16.0, "rise": 2.4, "ridge": 15.0}
const OLD_ROAD := {"kind": "ruin", "width": 7.5, "rise": 4.1, "ridge": 32.0}
const CITY_WALL := {"kind": "gatehouse", "width": 12.0, "rise": 3.2, "ridge": 25.0}
const NORTH_WALL := {"kind": "gatehouse", "width": 10.0, "rise": 4.4, "ridge": 35.0}
const HIGH_PASS := {"kind": "stones", "width": 7.5, "rise": 5.2, "ridge": 49.0}

const TRAILHEAD := "the_north_road"
# Empty string retains the original Visit Tavern arrival.
const STOPS := ["", "highhaven", "ashwick", "dunmourn"]

const SOUTH := [
	{"id": &"goldfields", "name": "Goldfields", "type": "Farmland", "danger": "Low",
		"terrain": LOWLAND, "trees": OPEN, "fields": true,
		"sites": ["wheat", "wheat", "pasture", "wheat", "wheat"]},
	{"id": &"alder_downs", "name": "Alder Downs", "type": "Farmland", "danger": "Low",
		"terrain": LOWLAND, "trees": GROVES, "fields": true, "entrance": HEDGEROW,
		"sites": ["barn", "pasture", "wagon", "barn", "pasture"]},
	{"id": &"reedford", "name": "Reedford", "type": "Farmland", "danger": "Medium",
		"terrain": LOWLAND, "trees": RIVERSIDE, "fields": true, "entrance": OLD_ROAD,
		"sites": ["camp", "wheat", "river", "camp", "pasture"]},
	{"id": &"highhaven", "name": "Highhaven", "type": "Sanctuary", "danger": "Safe",
		"terrain": LOWLAND, "trees": GROVES, "fields": true, "entrance": CITY_WALL,
		"sites": ["market", "orchard", "wheat", "well", "guardhouse"]},
	{"id": &"thornwood", "name": "Thornwood", "type": "Woodland", "danger": "Medium",
		"terrain": WOODS, "trees": FOREST, "fields": false, "entrance": NORTH_WALL,
		"sites": ["shelter", "grove", "river", "grove", "clearing"]},
	{"id": &"frostgate", "name": "Frostgate Pass", "type": "Mountain pass", "danger": "High",
		"terrain": ALPINE, "trees": TREELINE, "fields": false, "entrance": HIGH_PASS,
		"sites": ["cairn", "climb", "gate", "descent", "cairn"]},
]

# The two northern towns occupy the same 800 m strips as the original road.
# Keep the signed numbers of the original side roads even as the trunk grows.
const COPSE := {"density": 0.45, "clearance": 8.0, "canopy": 0.16, "species": ["Oak", "Spruce", "Birch"]}
const BURN := {"density": 0.23, "clearance": 10.0, "canopy": 0.05, "species": ["Fir", "Spruce"]}
const MARCHES := [
	{"id": &"ashwick", "name": "Ashwick", "type": "Sanctuary", "danger": "Safe", "hardship": 1,
		"terrain": LOWLAND, "trees": COPSE, "fields": false, "entrance": OLD_ROAD,
		"sites": ["kilns", "refuge", "smithy", "sawyard", "abbey"]},
	{"id": &"dunmourn", "name": "Dunmourn", "type": "Sanctuary", "danger": "Safe", "hardship": 2,
		"terrain": LOWLAND, "trees": BURN, "fields": false, "entrance": CITY_WALL,
		"sites": ["pickets", "infirmary", "citadel", "burial", "pyres"]},
]
const ZONES := SOUTH + MARCHES

# Distances north of the trailhead. Use gaps between sites, away from both
# bridge landings. The middle exit on each loop rejoins the zone it skirts.
const BYWAYS := [
	{"id": &"briar_glen", "name": "Briar Glen", "type": "Flower meadows", "danger": "Low",
		"side": -1, "exits": [160, 1120, 1760], "rise": 4.0, "trees": ORCHARD,
		"sights": ["apple", "hives", "stones"]},
	{"id": &"ember_ridge", "name": "Ember Ridge", "type": "Highlands", "danger": "High",
		"side": 1, "exits": [2240, 2560, 3360], "rise": 10.0, "trees": TREELINE,
		"sights": ["beacon", "quarry", "watch"]},
]
