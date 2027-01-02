shader_type spatial;
#include "relief.gdshaderinc"
#include "weather/ripples.gdshaderinc"
uniform float rain = 0.0;

uniform sampler2D reflection : filter_linear, repeat_disable;
uniform sampler2D current : filter_linear_mipmap, repeat_enable;
uniform float reflection_range = 112.0;
uniform vec4 rings[4]; // Contact XZ, age in [0,1], active.
varying vec2 world;

void vertex() {
	world = VERTEX.xz;
}

// All waves are evaluated in metres. Only the shading and mirror sample
// move, so the waterline stays attached to the collision grid and pilings.
void fragment() {
	vec2 lane = vec2(UV.x, UV.y);
	float bank = abs(lane.y);
	float detail = 1.0 - smoothstep(0.083, 0.41, length(fwidth(world)));
	float bend = sin(lane.y * 1.82 + 0.72 * sin(lane.x * 0.89 - TIME));
	vec2 drift = lane - vec2(TIME * 0.52, bend * 0.051);
	float swells = texture(current, drift * vec2(0.102, 0.171)).r;
	float seams = texture(current, (drift * vec2(0.269, 0.78)) + vec2(-0.027, 0.045) * TIME).r;
	float wave = sin(6.7 * drift.x + 3.48 * drift.y + 4.1 * swells);
	float riffle = sin(lane.y * 15.0 + 1.45 * sin(lane.x * 2.71 - TIME * 1.22) + TIME * 1.68);
	float height = (swells - 0.5) * 0.065 + wave * 0.0071;
	height += (seams - 0.5) * 0.014 + riffle * 0.0031;
	float wake = 0.0;
	for (int i = 0; i < 4; i++) {
		if (rings[i].w > 0.0) {
			float age = rings[i].z;
			vec2 delta = world - rings[i].xy - vec2(age * 0.31, 0.0);
			delta.y *= 1.08;
			float radius = length(delta) + (0.023 + age * 0.087) * (seams - 0.5) + 0.007 * riffle;
			float pulse = radius - age * 1.47;
			float fade = 1.0 - smoothstep(0.045, 0.89, age);
			float band = (1.0 - smoothstep(0.036, 0.26, abs(pulse))) * fade;
			height += 0.019 * band * cos(pulse * 43.0 + swells * 1.23);
			wake += band * (1.0 - smoothstep(0.008, 0.039, abs(pulse))) * smoothstep(0.28, 0.65, seams);
		}
	}
	float drops = 0.0;
	if (rain > .001 && detail > .001) {
		drops = rain * (1. - smoothstep(9., 25., length(VERTEX))) *
				(raindrop(world*1.53) + .73*raindrop(world.yx*2.28+3.46));
		height += .012 * drops;
	}
	vec3 up = VIEW_MATRIX[1].xyz;
	NORMAL = relief_normal(VERTEX, up, height * detail);
	vec2 offset = (NORMAL.xy - up.xy) * vec2(0.042, -0.024);
	vec2 uv = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y);
	vec2 edge = min(uv, 1.0 - uv);
	uv += offset * smoothstep(0.0, 0.041, min(edge.x, edge.y));
	vec3 mirror = texture(reflection, uv).rgb;
	float far_mix = smoothstep(reflection_range * 0.6, reflection_range, length(VERTEX));
	mirror = mix(mirror, vec3(0.319, 0.555, 0.756), far_mix);

	// Broken streaks of foam gather in the shallows. Give the centre a
	// deeper blue bed and let the reflected sky win at grazing angles.
	float edge_flow = bank + 0.64 * (swells - 0.5) + 0.113 * bend;
	float bars = smoothstep(2.4, 5.05, edge_flow);
	float crest = smoothstep(0.54, 0.77, seams + riffle * 0.065 + 0.048 * wave);
	float line = 1.0 - smoothstep(0.038, 0.17, abs(edge_flow - 4.77 + 0.46 * (seams - 0.5)));
	float foam = bars * (0.022 + 0.39 * crest + line * smoothstep(0.38, 0.77, swells)) * detail;
	foam = clamp(foam + wake * 0.47 + drops * 0.31, 0.0, 0.86);
	vec3 water = mix(vec3(0.035, 0.285, 0.487), vec3(0.197, 0.585, 0.693), bars);
	water += vec3(0.077, 0.16, 0.23) * (swells - 0.2) + vec3(0.045) * (seams - 0.5);
	float grazing = 1.0 - clamp(dot(VIEW, NORMAL), 0.0, 1.0);
	float strength = (0.25 + 0.63 * grazing * grazing) * (1.0 - foam);
	vec3 pigment = mix(water * (1.0 - strength), vec3(0.853, 0.951, 0.918), foam);
	ALBEDO = OUTPUT_IS_SRGB ? pigment : pow(max(pigment, vec3(0.0)), vec3(2.2));
	// The planar camera already returns a display-referred reflection.
	// Tint and weight it before converting to the linear scene buffer.
	vec3 reflected = mirror * strength * vec3(0.82, 0.94, 1.0);
	EMISSION = OUTPUT_IS_SRGB ? reflected : pow(max(reflected, vec3(0.0)), vec3(2.2));
	ROUGHNESS = 0.25 + 0.52 * foam;
	SPECULAR = 0.27;
}
