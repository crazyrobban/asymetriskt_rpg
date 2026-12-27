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

const ZONES := [
	{"id": &"goldfields", "name": "Goldfields", "type": "Farmland", "danger": "Low",
		"terrain": LOWLAND, "trees": OPEN, "fields": true,
		"sites": ["wheat", "wheat", "pasture", "wheat", "wheat"]},
	{"id": &"alder_downs", "name": "Alder Downs", "type": "Farmland", "danger": "Low",
		"terrain": LOWLAND, "trees": GROVES, "fields": true,
		"sites": ["barn", "pasture", "wagon", "barn", "pasture"]},
	{"id": &"reedford", "name": "Reedford", "type": "Farmland", "danger": "Medium",
		"terrain": LOWLAND, "trees": RIVERSIDE, "fields": true,
		"sites": ["camp", "wheat", "river", "camp", "pasture"]},
	{"id": &"highhaven", "name": "Highhaven", "type": "Sanctuary", "danger": "Safe",
		"terrain": LOWLAND, "trees": GROVES, "fields": true,
		"sites": ["market", "pasture", "wheat", "pasture", "pasture"]},
	{"id": &"thornwood", "name": "Thornwood", "type": "Woodland", "danger": "Medium",
		"terrain": WOODS, "trees": FOREST, "fields": false,
		"sites": ["shelter", "grove", "river", "grove", "clearing"]},
	{"id": &"frostgate", "name": "Frostgate Pass", "type": "Mountain pass", "danger": "High",
		"terrain": ALPINE, "trees": TREELINE, "fields": false,
		"sites": ["cairn", "climb", "gate", "descent", "cairn"]},
]
