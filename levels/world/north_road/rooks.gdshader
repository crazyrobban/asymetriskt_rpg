shader_type spatial;
render_mode unshaded, cull_disabled;

vec2 turn(vec2 p, float angle) {
	float c = cos(angle);
	float s = sin(angle);
	return vec2(c * p.x - s * p.y, s * p.x + c * p.y);
}

void vertex() {
	float seed = COLOR.a * TAU;
	float heading = COLOR.b * TAU + TIME * (0.32 + COLOR.r * 0.073);
	float wing = max(0.0, abs(VERTEX.x) - 0.065);
	// Glide between bursts of wing beats. The outer primaries follow the
	// forearm a little later and fold upwards during the recovery stroke.
	if (wing > 0.0) {
		float beat = TIME * (14.0 + 4.0 * COLOR.r) + seed;
		float flap = smoothstep(-0.2, 0.48, sin(TIME * 1.8 + seed));
		vec2 arm = turn(vec2(min(wing, 0.405), 0.0), 0.16 + 0.76 * sin(beat) * flap);
		arm += turn(vec2(max(0.0, wing - 0.405), 0.0), -0.18 + sin(beat - 0.87) * flap);
		VERTEX.x = sign(VERTEX.x) * (0.065 + arm.x);
		VERTEX.y += arm.y;
	}
	VERTEX.xy = turn(VERTEX.xy, 0.18 + 0.16 * sin(heading * 2.0));
	VERTEX.y += 4.0 * (COLOR.a - 0.5) + 1.32 * sin(heading * 1.94 + seed);
	VERTEX.x += 15.0 + COLOR.g * 7.0 + 2.6 * cos(heading * 1.36 + seed);
	VERTEX.xz = turn(VERTEX.xz, -heading);
}

void fragment() {
	vec3 plumage = vec3(0.12, 0.108, 0.135) + COLOR.a * 0.06;
	ALBEDO = OUTPUT_IS_SRGB ? plumage : pow(plumage, vec3(2.2));
}
