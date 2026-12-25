shader_type spatial;

varying vec2 meters;

void vertex() {
	meters = VERTEX.xz;
}

// Fade subpixel lines at grazing angles to avoid shimmering.
float grid(vec2 p, float width) {
	vec2 pixel = max(fwidth(p), vec2(0.0001));
	vec2 edge = abs(fract(p + 0.5) - 0.5);
	vec2 line = 1.0 - smoothstep(vec2(width) - pixel * 0.5, vec2(width) + pixel * 0.5, edge);
	line *= clamp(width * 3.0 / pixel, vec2(0.0), vec2(1.0));
	return max(line.x, line.y);
}

void fragment() {
	vec3 stone = vec3(0.235, 0.28, 0.325);
	float fine = grid(meters, 0.009);
	float major = grid(meters / 5.0, 0.003);
	ALBEDO = stone * (1.0 - 0.14 * fine - 0.17 * major);
	ROUGHNESS = 0.94;
}
