// Reuse the same screen-space sample on overlapping clothing, skin and props.
// This keeps the street opaque and makes each pixel fade only once.
bool outside_crowd(vec3 position_view, vec2 pixel) {
	float fade = smoothstep(82.0, 102.0, length(position_view));
	return fade > 0.0 && fract(52.982 * fract(dot(pixel, vec2(0.06711, 0.00584)))) < fade;
}
