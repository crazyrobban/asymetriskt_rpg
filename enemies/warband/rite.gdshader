shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, fog_disabled;

uniform bool raising = false;
uniform vec3 crystal;
uniform float height;
uniform float progress;

varying flat float kind;
varying flat float seed;
varying float strength;


void vertex() {
	kind = UV2.x;
	seed = UV2.y;
	float flash = max(0.0, progress - 1.0);
	float charge = min(progress, 1.0);
	strength = smoothstep(0.0, 0.13, charge);
	vec2 coord = UV * 2.0 - 1.0;
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = INV_VIEW_MATRIX[1].xyz;
	if (kind < 0.5) {
		float size = (raising ? 1.08 : 0.81) * (0.76 + 0.24 * charge + 0.44 * flash);
		VERTEX = vec3(coord.x, 0.0, coord.y) * size;
		strength *= 1.0 - smoothstep(0.05, 0.88, flash);
	} else if (kind < 1.5) {
		float t = fract(seed * 19.0 + progress * (raising ? 1.74 : 1.13));
		float angle = TAU * seed + 2.9 * t + progress * 2.4;
		float radius = (raising ? 0.67 : 0.49) * (1.0 - 0.54 * t + 0.37 * flash);
		float y = t * (0.42 + charge * 0.93 + 0.54 * flash);
		vec3 anchor = vec3(cos(angle) * radius, y, sin(angle) * radius);
		VERTEX = anchor + (right * coord.x * 0.031 + up * coord.y * 0.087) * (0.53 + seed);
		strength *= sin(PI * t) * (1.0 - smoothstep(0.24, 1.0, flash));
	} else if (kind < 2.5) {
		float t = UV.x;
		float angle = t * TAU * 1.66 + progress * 8.0 + PI * seed;
		vec3 end = vec3(0.0, height, 0.0);
		vec3 wave = vec3(cos(angle), sin(angle), sin(angle * 0.5)) * 0.10;
		vec3 arch = vec3(0.0, 0.34 + 0.21 * charge, 0.0) + wave;
		vec3 anchor = mix(crystal, end, t) + sin(PI * t) * arch;
		vec3 normal = cross(end - crystal, normalize(INV_VIEW_MATRIX[3].xyz - MODEL_MATRIX[3].xyz - anchor));
		vec3 across = normal / max(length(normal), 0.001);
		VERTEX = anchor + across * coord.y * (0.035 + 0.028 * charge);
		strength *= 1.0 - smoothstep(0.0, 0.16, flash);
	} else {
		VERTEX = crystal + (right * coord.x + up * coord.y) * (0.2 + charge * 0.19);
		strength *= 1.0 - smoothstep(0.0, 0.18, flash);
	}
}


void fragment() {
	vec3 base = raising ? vec3(1.0, 0.47, 0.075) : vec3(0.02, 0.93, 0.51);
	vec3 light = raising ? vec3(1.0, 0.91, 0.45) : vec3(0.64, 1.0, 0.89);
	vec2 p = UV * 2.0 - 1.0;
	vec3 tint = base;
	float coverage = 0.0;
	if (kind < 0.5) {
		float r = length(p);
		float aa = clamp(fwidth(r), 0.002, 0.036);
		float phase = atan(p.y, p.x) + 0.58 * progress;
		float sector = abs(fract(phase * 12.0 / TAU + 0.5) - 0.5);
		float ring = min(abs(r - 0.91), abs(r - 0.668));
		float rune = abs(abs(r - 0.789) + sector * 0.32 - 0.084);
		float small = abs(r - 0.526 - 0.066 * cos(phase * 6.0));
		float lines = min(ring, min(rune, small));
		float core = 1.0 - smoothstep(0.007, 0.011 + aa, lines);
		float haze = exp(-lines * 27.0);
		float shadow = 1.0 - smoothstep(0.85, 0.98, r);
		tint = mix(base * 0.09, base, haze);
		tint = mix(tint, light, core);
		coverage = min(1.0, 0.33 * shadow + haze * 0.69 + core);
	} else if (kind < 1.5) {
		float d = abs(p.x) + abs(p.y);
		tint = mix(base, light, 1.0 - smoothstep(0.1, 0.68, d));
		coverage = 1.0 - smoothstep(0.32, 0.98, d);
	} else if (kind < 2.5) {
		float pulse = pow(0.5 + 0.5 * cos(TAU * (UV.x * 2.0 - progress * 4.0)), 4.0);
		tint = mix(base, light, pulse + 0.24);
		coverage = pow(1.0 - abs(p.y), 2.0) * (0.71 + pulse * 0.53);
	} else {
		float ray = min(abs(p.x), abs(p.y));
		coverage = exp(-length(p) * 3.9) + exp(-ray * 52.0) * max(0.0, 1.0 - length(p));
		tint = light;
	}
	ALBEDO = tint;
	ALPHA = clamp(strength * coverage, 0.0, 1.0);
}
