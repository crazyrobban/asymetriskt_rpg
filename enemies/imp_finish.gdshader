shader_type spatial;

// One vertex-painted surface. UV2 carries metalness and roughness.
// Reserve the high end of each channel for the mouth and eyes.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;

void fragment() {
	float texture_value = texture(grain, UV * 2.8).r - 0.5;
	vec3 pigment = COLOR.rgb * (1.0 + texture_value * 0.58);
	ROUGHNESS = clamp(UV2.y + 0.06 + texture_value * 0.31, 0.22, 0.88);
	METALLIC = UV2.x;
	// The importer simplifies away little teeth and pupils at distance.
	// Keep the same markings on the curved surfaces underneath them.
	if (UV2.x > 0.95) {
		METALLIC = 0.0;
		float point = abs(fract(14.0 * UV.x) - 0.5);
		float enamel = smoothstep(0.06, 0.24, abs(UV.y - 0.5) - 0.52 * point);
		enamel *= 1.0 - smoothstep(350.0, 675.0, VIEWPORT_SIZE.y * PROJECTION_MATRIX[1][1] / -VERTEX.z);
		pigment = mix(pigment, vec3(0.62, 0.39, 0.16), enamel);
	}
	float lit = step(0.95, UV2.y);
	if (lit > 0.0) {
		pigment *= smoothstep(0.018, 0.047, abs(UV.x - 0.45) + 0.2 * abs(UV.y - 0.5));
	}
	ALBEDO = OUTPUT_IS_SRGB ? pow(max(pigment, vec3(0.0)), vec3(0.59)) : pigment;
	EMISSION = lit * ALBEDO * 1.22;
}
