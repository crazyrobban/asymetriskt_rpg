extends RefCounted
## High variant of the third swing. All keys are 60 Hz ticks from the
## underhand crest. Keep the same entry velocity and delay the landing.
const GATHER := 0.17
const LAND := 41
const DISTANCE := 0.45
const FINISH_TIMES := [100, 150, 350, 215, 230, 835]
const PELVIS := [
	[-1, Vector3(-0.022, 0.087, -0.42)], [0, Vector3(-0.015, 0.101, -0.42)],
	[4, Vector3(0.013, 0.159, -0.407)], [7, Vector3(0.033, 0.198, -0.379)],
	[11, Vector3(0.037, 0.102, -0.385)], [15, Vector3(0.01, -0.049, -0.425)],
	[19, Vector3(-0.006, -0.056, -0.41)], [28, Vector3(-0.025, -0.055, -0.389)],
	[37, Vector3(-0.044, -0.048, -0.325)], [41, Vector3(-0.055, -0.017, -0.27)],
	[47, Vector3(-0.094, 0.167, -0.342)], [53, Vector3(-0.105, 0.238, -0.426)],
	[62, Vector3(-0.091, 0.197, -0.444)], [72, Vector3(-0.072, 0.119, -0.368)],
	[85, Vector3(-0.082, 0.061, -0.218)], [97, Vector3(-0.005, 0.008, -0.039)], [102, Vector3.ZERO],
]
const HIP_TURN := [[0, -38], [7, -42], [16, -26], [31, 1], [41, 18], [51, 30], [62, 25], [84, 8], [102, 0]]
# The chest starts folding four frames before the shaft reverses.
const CHEST := [
	[-1, Vector3(14, 12.5, 24)], [0, Vector3(16.3, 10.7, 23)],
	[5, Vector3(28, 1, 21)], [13, Vector3(35, -16, 12)], [23, Vector3(41, -21, 6)],
	[28, Vector3(40, -17, 4)], [33, Vector3(24, -9, 2)], [38, Vector3(-5, 5, 0)],
	[42, Vector3(-28, 13, -2)], [47, Vector3(-51, 18, -5)], [53, Vector3(-63, 23, -8)],
	[62, Vector3(-56, 20, -7)], [74, Vector3(-31, 9, -4)], [92, Vector3(-12, -18, -6)],
]
const ELEVATION := [
	[-1, 96.9], [0, 99.6], [4, 108], [11, 124], [18, 147], [26, 169],
	[32, 177], [35, 173], [38, 150], [41, 105], [44, 54], [47, 14],
	[50, -9], [54, -16], [57, -15.5], [64, -13], [74, -4], [86, 20], [100, 23],
]
# Raise the close grip above the forehead. Drive it down and forward
# before the cutting edge catches up with the hands.
const HANDLE := [
	[-1, Vector3(0.089, 0.655, -0.017)], [0, Vector3(0.105, 0.653, 0.011)],
	[4, Vector3(0.146, 0.664, 0.096)], [12, Vector3(0.208, 0.765, 0.25)],
	[20, Vector3(0.181, 0.898, 0.355)], [27, Vector3(0.1, 0.945, 0.406)],
	[32, Vector3(0.035, 0.952, 0.329)], [36, Vector3(0.01, 0.957, 0.105)],
	[39, Vector3(0.037, 0.931, -0.16)], [41, Vector3(0.053, 0.807, -0.398)],
	[44, Vector3(0.08, 0.462, -0.643)], [47, Vector3(0.095, 0.202, -0.761)],
	[53, Vector3(0.099, 0.105, -0.785)], [59, Vector3(0.091, 0.084, -0.788)],
	[70, Vector3(0.051, 0.137, -0.564)], [82, Vector3(0.102, 0.205, -0.436)],
	[97, Vector3(0.195, 0.229, -0.34)],
]
