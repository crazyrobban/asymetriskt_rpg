shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, fog_disabled;

uniform sampler2D clouds : filter_linear_mipmap, repeat_enable;
uniform int shape;
uniform float age;
uniform float seed;
varying vec3 local;

void vertex() {
	local = VERTEX;
	if (shape == 0) {
		// Rising bell of hot gas and grit, in the unit cylinder.
		float h = VERTEX.y + 0.5;
		float arc = sin(PI * (h * 0.72 + age * 0.28));
		VERTEX.y = h * (0.25 + 0.75 * sin(pow(age, 0.58) * PI));
		VERTEX.y += age * age * 0.45;
		VERTEX.xz *= (1.0 - h * 0.77) * (0.41 + 0.61 * arc + 0.12 * sin(UV.x * TAU * 5.0));
	} else if (shape == 2) {
		VERTEX *= 0.96 + 0.085 * sin(VERTEX.y * 8.0 + VERTEX.x * 6.0 + TIME * 28.0);
	}
}

void fragment() {
	vec2 sample_at = vec2(local.x + local.z * 0.44 + seed, local.y * 0.69 - age);
	float n = texture(clouds, sample_at * 0.75).r;
	float grit = texture(clouds, sample_at * 2.19 - vec2(n * 0.29, age + 0.43)).r;
	float hot;
	float alpha;
	if (shape == 0) {
		float h = local.y + 0.5;
		float f = n * 1.08 + grit * 0.58 - 0.58 * age - h - 0.13;
		hot = smoothstep(0.06, 0.78, f);
		alpha = 0.64 * smoothstep(-0.12, 0.12, f) * (1.0 - smoothstep(0.0, 0.73, age));
	} else if (shape == 1) {
		float r = length(local.xz);
		float edge = 0.79 * (1.0 - pow(1.0 - age, 4.0));
		hot = 1.0 - smoothstep(0.0, 0.095, abs(edge - r + 0.031 * n));
		float dust = texture(clouds, local.xz * 1.6).r;
		alpha = (hot + 0.78 * dust * (1.0 - smoothstep(0.0, 1.0, r))) * (1.0 - age);
	} else {
		hot = smoothstep(0.22, 0.71, n + grit * 0.32);
		alpha = 1.0;
	}
	vec3 flame = mix(vec3(0.87, 0.033, 0.004), vec3(1.23, 0.38, 0.018), hot);
	ALBEDO = mix(flame, vec3(1.66, 0.88, 0.25), pow(hot, 4.0));
	ALPHA = min(1.0, alpha);
}
