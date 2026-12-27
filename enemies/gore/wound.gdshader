shader_type spatial;
render_mode cull_disabled;

// Project a tapered cut onto the actual posed surface, also on the
// compatibility renderer where Decal nodes are unavailable.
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
	float distance_to_cut = 2.0;
	for (int i = 0; i < count; i++) {
		vec3 p = world - centers[i];
		float depth = dot(p, normals[i]);
		if (abs(depth) > 0.105) {
			continue;
		}
		float along = dot(p, directions[i]);
		float across = dot(p, cross(normals[i], directions[i]));
		float width = 0.018 + 0.0025*sin(along*183.0);
		float cut = abs(across)/width + pow(abs(along)*8.0, 2.0);
		distance_to_cut = min(distance_to_cut, cut);
	}
	if (distance_to_cut > 1.0) {
		discard;
	}
	ALBEDO = mix(vec3(0.25,0.002,0.006), vec3(0.76,0.012,0.025), distance_to_cut);
	EMISSION = ALBEDO * 0.28;
	ROUGHNESS = 0.18;
	SPECULAR = 0.65;
}
