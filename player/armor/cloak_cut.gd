@tool
extends RefCounted
## Shared between the imported yoke and the live cloth simulation.
## t is the signed position from the centre to either shoulder.

static func width(fit: float, fat: float, female: bool) -> float:
	return 0.18 + 0.029 * fit + 0.01 * fat - (0.018 if female else 0.0)


static func pin(t: float, fit: float, fat: float, female: bool) -> Vector3:
	var z := (0.155 + 0.029 * fit + 0.012 * fat) * sqrt(1.0 - 0.58 * t * t)
	return Vector3(t * width(fit, fat, female), 1.42, z)
