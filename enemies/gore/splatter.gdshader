shader_type spatial;
render_mode cull_disabled;

// Project each impact into its bone's moving tangent frame. The small
// satellite drops and irregular edges stay fixed as the character turns.
uniform int count;
uniform vec3 centers[6];
uniform vec3 directions[6];
uniform vec3 normals[6];
varying vec3 world;

void vertex() {
	VERTEX += NORMAL * 0.001;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float stain = 0.0;
	for (int i = 0; i < count; i++) {
		vec3 offset = world - centers[i];
		if (abs(dot(offset, normals[i])) > 0.135) {
			continue;
		}
		vec2 p = vec2(dot(offset, cross(normals[i], directions[i])), dot(offset, directions[i]));
		if (dot(p, p) > 0.012) {
			continue;
		}
		float seed = float(i) * 2.7;
		float grain = sin(p.x*312.0 + seed) * sin(p.y*277.0);
		float edge = length(p * vec2(1.0, 0.82)) + grain * 0.004;
		float radius = 0.024 + 0.009 * sin(seed);
		for (int j = 0; j < 9; j++) {
			float angle = seed + float(j)*2.4;
			vec2 spot = vec2(cos(angle), sin(angle)) * (0.024 + float(j)*0.008);
			edge = min(edge, length(p - spot) + radius - 0.011 + float(j)*0.001);
		}
		stain = max(stain, 1.0 - edge/radius);
	}
	if (stain <= 0.0) {
		discard;
	}
	ALBEDO = mix(vec3(0.44, 0.004, 0.009), vec3(0.12, 0.001, 0.003), stain);
	EMISSION = ALBEDO * 0.17;
	ROUGHNESS = 0.19;
	SPECULAR = 0.66;
}
