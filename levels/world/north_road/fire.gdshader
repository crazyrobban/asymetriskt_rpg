shader_type spatial;
render_mode unshaded, cull_disabled;
varying float height;

void vertex() {
	float t = TIME * 5.0 + dot(MODEL_MATRIX[3].xz, vec2(0.4, 0.73));
	if (COLOR.a < 0.95) {
		// Rising sparks share the fire mesh and draw call. A spark starts
		// and ends inside the plume or at zero size to hide the wrap.
		float seed = COLOR.a * 71.53;
		float u = fract(TIME * (0.45 + 0.23 * sin(seed)) + seed);
		VERTEX *= (1.0 - smoothstep(0.61, 1.0, u));
		VERTEX.y += 0.41 + 2.55 * u;
		VERTEX.xz += vec2(sin(seed + u * 4.0), cos(seed + u * 2.1)) * (0.33 + u * 0.42);
		VERTEX.x += 0.29 * u;
	} else {
		float tip = smoothstep(0.2, 1.35, VERTEX.y);
		float phase = t + VERTEX.z * 11.0 + VERTEX.x * 5.83;
		VERTEX.xz += tip * 0.18 * vec2(sin(phase) + 0.46, cos(phase + 2.0));
		VERTEX.y *= 1.0 + tip * 0.26 * sin(1.7 * t + VERTEX.x * 9.0);
	}
	height = VERTEX.y;
}

void fragment() {
	vec3 flame = mix(vec3(1.0, 0.83, 0.24), COLOR.rgb, smoothstep(0.11, 0.91, height));
	ALBEDO = flame * vec3(1.58, 1.12, 0.82);
}
