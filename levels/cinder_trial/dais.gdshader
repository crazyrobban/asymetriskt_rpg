shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://levels/world/relief.gdshaderinc"

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec2 point;

void vertex() {
	point = VERTEX.xz;
}

float band(float x, float half_width, float aa) {
	return 1.0 - smoothstep(half_width - aa, half_width + aa, abs(x));
}

void fragment() {
	vec2 p = point;
	float r = length(p);
	float a = atan(p.x, p.y + 0.0001) / TAU;
	float aa = max(0.002, min(0.16, length(fwidth(p)) * 0.56));
	float rough = texture(grain, p * 0.236).r;
	float dust = texture(grain, p * 1.26).r;
	float fleck = texture(grain, p * 5.76 - 0.14).r;
	float stain = texture(grain, p * 0.078 + 0.28).r;
	float pits = texture(grain, p * vec2(0.283, 0.35) + 0.186 * (dust - 0.45)).r;
	// Staggered voussoirs meet across their short edges in each course.
	float ring = (r - 0.91) / 1.41;
	float row = floor(ring);
	float count = max(1.0, row * 5.0 + 8.0);
	float u = a * count + 0.41 * row;
	float shade = fract(sin(dot(vec2(row, floor(u + count)), vec2(91.23, 73.11))) * 4120.5);
	float joint = min(1.41 * (0.5 - abs(fract(ring) - 0.5)),
			max(0.1, r) * TAU / count * (0.5 - abs(fract(u) - 0.5)));
	if (row < 0.0) {
		joint = 0.91 - r;
		shade = 0.64;
	}
	joint += 0.042 * (rough - 0.55) + 0.056 * (pits - 0.52);
	float mortar = 1.0 - smoothstep(0.007 - aa, 0.021 + aa, joint);
	float bevel = smoothstep(0.005 - aa, 0.053 + aa, joint);
	float occlusion = smoothstep(0.0, 0.28, joint);
	float height = bevel * 0.022 + 0.012 * rough + 0.011 * pits + 0.006 * fleck;
	vec3 stone = mix(vec3(0.151, 0.156, 0.198), vec3(0.39, 0.382, 0.411), 0.57 * rough + 0.43 * shade);
	stone *= 0.73 + 0.28 * dust + 0.22 * stain;
	stone *= (0.80 + 0.2 * occlusion) * (1.0 - 0.63 * mortar);
	stone += vec3(0.085, 0.042, 0.026) * smoothstep(0.57, 0.85, stain);
	// Inlaid compass, crossed lozenges and narrow bronze edging.
	float track = min(abs(r - 3.73), min(abs(r - 8.0), abs(r - 15.01)));
	float borders = band(track - 0.127, 0.024, aa) + band(track, 0.051, aa);
	float teeth = 0.5 - abs(fract(a * 24.0) - 0.5);
	float diamond = abs(r - 7.61) + teeth * 0.72;
	float knot = band(diamond - 0.334, 0.028, aa);
	float ray = abs(fract(a * 12.0 + 0.5) - 0.5);
	float emblem = band(ray - 0.19 * abs(r - 3.52), 0.03 / max(r, 0.5), 0.36 * aa);
	emblem *= smoothstep(1.3, 1.5, r) * (1.0 - smoothstep(3.43, 3.52, r));
	float tendril = band(r - 1.47, 0.039, aa);
	float brass = clamp(borders + emblem + knot + tendril, 0., 1.);
	float wear = smoothstep(0.15, 0.43, pits * 0.72 + dust * 0.28);
	brass *= wear * (1.0 - smoothstep(0.047, 0.21, aa));
	height += 0.009 * brass;
	vec3 inlay = vec3(0.73, 0.48, 0.24) * (0.53 + 0.60 * rough);
	vec3 color = mix(stone, inlay, brass);
	float crack = band(pits - 0.66, 0.013, 0.005 + aa * 0.45) * smoothstep(0.62, 0.90, stain);
	float heat = smoothstep(14.55, 17.2, r) * (0.7 * mortar + crack * 2.4 + 0.18);
	heat *= 0.83 + 0.17 * sin(TIME * 1.66 + rough * 7.1);
	vec3 glow = heat * vec3(1.32, 0.214, 0.024);
	NORMAL = relief_normal(VERTEX, NORMAL, height * (1.0 - smoothstep(0.03, 0.15, aa)));
	METALLIC = mix(0.15, 0.75, brass);
	ROUGHNESS = clamp(0.44 + 0.38 * rough + 0.30 * mortar - 0.16 * brass, 0.25, 1.0);
	ALBEDO = OUTPUT_IS_SRGB ? color : pow(color, vec3(2.2));
	EMISSION = OUTPUT_IS_SRGB ? glow : pow(glow, vec3(2.2));
}
