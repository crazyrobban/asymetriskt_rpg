shader_type spatial;
render_mode cull_disabled, diffuse_burley;

#include "res://levels/world/relief.gdshaderinc"

// UV.x counts the spaces between fingers. UV.y runs from wrist to torn hem.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float charge : hint_range(0.0, 1.0);
uniform float fury : hint_range(0.0, 1.0);
uniform float ash : hint_range(0.0, 1.0);
uniform float awake = 1.0;

void fragment() {
	vec2 p = UV * vec2(0.74, 1.6);
	float rock = texture(grain, p).r;
	float fleck = texture(grain, p * vec2(4.0, 2.6) + 0.41).r;
	float finger = abs(fract(UV.x) - 0.5) * 2.0;
	float root = smoothstep(0.11, 0.56, UV.y);
	// Long, narrow tears in the stretched part of the skin widen on death.
	float tears = texture(grain, p * vec2(2.4, 0.74) + rock * 0.16).r;
	float flicker = texture(grain, p * vec2(0.83, 0.64) + vec2(0.0, TIME * 0.42)).r;
	float vein = 1.0 - smoothstep(0.002, 0.028, abs(rock + 0.095 * fleck - 0.57));
	float crease = cos(39.0 * UV.x + 2.4 * tears) * root;
	NORMAL = relief_normal(VERTEX, NORMAL, 0.014 * fleck + 0.006 * vein + 0.01 * crease);
	float hole = 0.72 - tears + (0.68 - UV.y) * 0.19 + (fleck - 0.5) * 0.3;
	float hem = 0.96 - UV.y + (rock - 0.5) * 0.22 + (fleck - 0.5) * 0.115;
	float edge = min(hem, hole + 0.23 * (1.0 - root) + 0.15 * pow(finger, 4.0)) - ash * 1.4;
	if (edge < 0.0) {
		discard;
	}
	float hot = 0.46 * charge + 0.54 * fury;
	float scorch = 1.0 - smoothstep(0.0, 0.115, edge);
	float fire = 1.0 - smoothstep(0.0, 0.035 + 0.012 * hot, edge);
	float spine = smoothstep(0.72, 1.0, finger);
	float gleam = pow(max(0.0, 0.31 + flicker), 2.0);
	vec3 skin = mix(vec3(0.023, 0.004, 0.014), vec3(0.28, 0.025, 0.016), rock * (1.0 - spine));
	skin *= 0.64 + fleck * 0.56 + 0.09 * crease;
	ALBEDO = OUTPUT_IS_SRGB ? pow(skin, vec3(0.55)) : skin;
	ROUGHNESS = 0.66;
	SPECULAR = 0.22;
	EMISSION = vec3(0.73, 0.055, 0.004) * (scorch + 0.12 * vein + 0.27 * hot + 0.07) * root * gleam;
	EMISSION += vec3(1.34, 0.064, 0.003) * vein * (1.0 - spine) * (0.28 + root) * fury * gleam;
	EMISSION += fire * mix(vec3(2.4, 0.19, 0.004), vec3(3.5, 1.42, 0.068), min(1.0, gleam + hot * 0.21));
	EMISSION *= mix(vec3(0.13, 0.033, 0.008), vec3(1.0), awake);
}
