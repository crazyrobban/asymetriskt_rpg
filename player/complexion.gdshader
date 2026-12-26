shader_type spatial;

// Front projection baked in the rest pose. The pigment stays with each vertex
// through facial morphs, skinning, turns and the inventory camera.
uniform vec4 skin : source_color;
uniform int scar;
uniform float flush : hint_range(0.0, 1.0);
uniform float freckles : hint_range(0.0, 1.0);

float patch(vec2 p, vec2 center, vec2 radius) {
	return 1.0 - smoothstep(0.0, 1.0, length((p-center)/radius));
}

float spots(vec2 p) {
	vec2 cell = floor(p);
	vec3 r = fract(vec3(cell.xyx) * vec3(0.1031, 0.1030, 0.0973));
	r += dot(r, r.yzx + 33.33);
	r = fract((r.xxy + r.yzz) * r.zyx);
	float d = length(fract(p) - (0.25 + 0.5 * r.xy));
	float aa = max(fwidth(d), 0.018);
	float size = 0.06 + 0.115 * r.z;
	return (1.0 - smoothstep(size-aa, size+aa, d)) * smoothstep(0.22, 0.64, r.z);
}

void fragment() {
	vec2 p = (UV - vec2(0.5, 0.58)) * vec2(250.0, -250.0);
	vec2 side = vec2(abs(p.x), p.y);
	float cheek = patch(side, vec2(53.0, -14.0), vec2(44.0, 28.0));
	float bridge = patch(side, vec2(0.0, -16.0), vec2(26.0, 23.0));
	float socket = patch(side, vec2(36.0, 9.0), vec2(38.0, 21.0));
	float lip = patch(side, vec2(0.0, -68.0), vec2(27.0, 10.0));
	float warm = flush * (cheek + 0.56 * bridge);
	vec3 pigment = skin.rgb * (1.0 - 0.20 * socket - 0.18 * lip);
	pigment *= mix(vec3(1.0), vec3(1.04, 0.77, 0.74), warm);
	float marks = spots(p / 6.6) * min(1.0, 1.6 * (cheek + 0.58 * bridge));
	pigment *= 1.0 - freckles * marks * vec3(0.30, 0.40, 0.44);
	// A tapered, healed line with a pale rim. Measure in the bind-space UV.
	if (scar > 0) {
		bool nose = scar == 3;
		vec2 local = p;
		if (scar == 1) {
			local.x = -local.x;
		}
		vec2 start = nose ? vec2(-22.0, -11.0) : vec2(64.0, 1.0);
		vec2 cut = nose ? vec2(43.0, -12.0) : vec2(-20.0, -38.0);
		float t = clamp(dot(local-start, cut) / dot(cut,cut), 0.0, 1.0);
		float width = 4.0 * t * (1.0-t);
		float line = dot(local-start, normalize(vec2(-cut.y, cut.x))) + 0.5*sin(9.0*t);
		float groove = 1.0-smoothstep(0.0, 1.8, abs(line));
		float edge = 1.0-smoothstep(0.0, 1.6, abs(line-1.6*width));
		pigment = mix(pigment, pigment*vec3(0.85, 0.55, 0.51), groove*width);
		pigment = mix(pigment, vec3(1.0, 0.82, 0.75), edge*width*0.25);
	}
	ALBEDO = pigment;
	ROUGHNESS = 0.74 - 0.11 * bridge;
	SPECULAR = 0.24;
}
