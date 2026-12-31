shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never;

// Counter-rotating bands of hourglasses around a still silhouette.
varying float level;

void vertex() {
	level = VERTEX.y;
}

void fragment() {
	float y = abs(level + 0.05);
	float arc = UV.x * 10.0 + sign(level) * TIME * 0.32;
	float x = abs(fract(arc) - 0.5);
	float h = abs(y - 0.29);
	float line = min(abs(h - 0.06), abs(h - 0.074));
	float rings = 1.0 - smoothstep(0.001, 0.006, line);
	float rune = abs(x - h * 5.0) * 0.19;
	float glyph = (1.0 - smoothstep(0.002, 0.009, rune)) * (1.0 - smoothstep(0.04, 0.047, h));
	glyph = max(glyph, (1.0 - smoothstep(0.001, 0.006, abs(h - 0.042))) * (1.0 - smoothstep(0.21, 0.26, x)));
	float edge = pow(1.0 - abs(dot(normalize(NORMAL), VIEW)), 3.0);
	float veil = (0.045 + 0.4 * edge) * (1.0 - smoothstep(0.39, 0.5, y));
	float shine = 0.26 * exp(-28.0 * h) + 0.69 * rings + 0.86 * glyph;
	ALBEDO = mix(vec3(0.035, 0.26, 0.71), vec3(0.63, 1.0, 1.0), min(1.0, shine));
	ALPHA = min(1.0, veil + shine);
}
