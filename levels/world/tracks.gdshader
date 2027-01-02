shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, fog_disabled;

uniform float now;
uniform float lifetime;
varying vec2 sole;
varying vec2 imprint;

void vertex() {
	float age = (now - INSTANCE_CUSTOM.x) / lifetime;
	imprint = vec2(1.0 - smoothstep(0.55, 1.0, age), INSTANCE_CUSTOM.y);
	sole = vec2(VERTEX.x * INSTANCE_CUSTOM.z, -VERTEX.z);
}

void fragment() {
	// Two pads pressed into the ground, with the arch on the inner edge.
	float toe = length((sole - vec2(-0.006, 0.058)) * vec2(1.0, 0.668)) - 0.059;
	float heel = length((sole - vec2(0.002, -0.084)) * vec2(1.0, 0.891)) - 0.049;
	float arch = length((sole - vec2(0.024, -0.014)) * vec2(1.0, 0.45)) - 0.023;
	// Break up the lip and soften the raised lower edge of the print.
	float grain = sin(sole.x * 214.0 + sole.y * 183.0) * sin(sole.y * 231.0 - sole.x * 72.0);
	float edge = min(arch, min(toe, heel)) + grain * 0.004;
	float aa = max(fwidth(edge), 0.004);
	float bed = 1.0 - smoothstep(-aa, aa, edge);
	float rim = 1.0 - smoothstep(0.005, 0.014 + aa, edge);
	float compacted = 1.0 - smoothstep(-0.022 - aa, -0.004 + aa, edge);
	// Attenuate the light already on the terrain. Even the rim can only
	// darken the surface, and a fully faded stamp multiplies by exactly one.
	vec3 tint = mix(vec3(0.63, 0.54, 0.46), vec3(0.57, 0.68, 0.79), imprint.y);
	tint += 0.093 * compacted + 0.053 * grain;
	float strength = mix(0.16 * rim, 1.0, bed) * imprint.x * (1.0 - smoothstep(5.5, 12.0, -VERTEX.z));
	vec3 shade = mix(vec3(1.0), tint, strength);
	ALBEDO = OUTPUT_IS_SRGB ? shade : pow(shade, vec3(2.2));
	ALPHA = 1.0;
}
