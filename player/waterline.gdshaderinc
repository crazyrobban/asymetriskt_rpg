// x is remaining moisture, y is the highest wet seam in character space.
instance uniform vec2 wading : instance_index(7) = vec2(0.);

float leg_film(float height, float grain) {
	float edge = wading.y + .055 * (grain - .5);
	return wading.x * (1. - smoothstep(edge - .08, edge + .032, height));
}
