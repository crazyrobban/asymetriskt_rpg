shader_type spatial;
render_mode cull_disabled;
uniform sampler2D ripples : repeat_enable, filter_linear_mipmap;
uniform bool well = false;
varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	float t = TIME * 2.9;
	float r = length(local.xz);
	// Fold the pool into eight sectors. In each, waves spread from the
	// closest falling stream. Break up the reflections with two currents.
	float nearest = max(max(abs(local.x), abs(local.z)), dot(abs(local.xz), vec2(0.707107)));
	float distance_to_jet = sqrt(max(r * r + 1.86 * 1.86 - 3.72 * nearest, 0.0));
	float d = well ? length(local.xz - vec2(0.0, 0.094)) : (local.y < 1.0 ? distance_to_jet : r);
	float a = texture(ripples, local.xz * 0.43 + TIME * vec2(0.04, -0.07)).r;
	float b = texture(ripples, local.zx * 0.84 + TIME * vec2(-0.15, 0.02)).r;
	float wave = sin(29.0 * d - 2.2 * t + a * 4.0 + b);
	float foam = well ? 0.0 : clamp(1.3 - d * 3.7 + 0.34 * wave, 0.0, 1.0);
	float sheen = smoothstep(1.08, 1.69, a + 0.81 * b + 0.29 * wave);
	float flow = 0.44 + 0.27 * cos(local.y * 19.0 + t * 3.2 - r * 9.0 + a * 2.0);
	float shine = mix(0.69 * foam + 0.47 * sheen, flow, COLOR.r);
	float edge = smoothstep(0.68, 1.0, r / (well ? 1.07 : (local.y < 1.0 ? 2.13 : 0.94)));
	vec2 slope = 0.16 * vec2(a - b, wave * 0.38 + b - 0.5);
	NORMAL = normalize(NORMAL + vec3(slope, 0.0));
	float fresnel = pow(1.0 - clamp(abs(dot(VIEW, NORMAL)), 0.0, 1.0), 3.0);
	vec3 deep = mix(vec3(0.043, 0.18, 0.29), vec3(0.2, 0.58, 0.75), a + wave * 0.108);
	deep *= (1.0 - edge * 0.34) * (well ? 0.72 : 1.0);
	deep = mix(deep, vec3(0.69, 0.84, 0.93), fresnel * 0.61);
	vec3 water = mix(deep, vec3(0.87, 0.96, 0.97), shine);
	ALBEDO = OUTPUT_IS_SRGB ? water : pow(water, vec3(2.2));
	EMISSION = ALBEDO * 0.115;
	ROUGHNESS = 0.15 + 0.23 * foam;
}
