shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;

// A single batch is lit from below. Alpha is a surface code, not opacity.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 p;
varying vec3 face;

void vertex() {
	p = VERTEX;
	face = NORMAL;
}

vec3 molten(vec2 pos) {
	float t = TIME * 0.016;
	vec2 q = pos * 0.019;
	float slow = texture(grain, q + vec2(t, 0.0)).r;
	float flow = texture(grain, q * 1.64 + vec2(-t, slow * 0.31)).r;
	float foam = texture(grain, q * 5.38 + flow * 0.49 + vec2(t, t)).r;
	float pits = texture(grain, q * 12.6 - 0.32 * foam).r;
	float crust = 0.71 * slow + 0.29 * flow + 0.34 * (foam - 0.5) + 0.14 * (pits - 0.5);
	float cracks = 1.0 - smoothstep(0.005, 0.041, abs(crust - 0.43));
	float heat = smoothstep(0.48, 0.65, crust);
	vec3 melt = mix(vec3(0.14, 0.047, 0.071), vec3(0.88, 0.135, 0.014), heat);
	return melt + vec3(0.56, 0.26, 0.026) * (cracks + heat * foam);
}

void fragment() {
	vec3 smoke = vec3(0.321, 0.154, 0.178);
	float distance_to_eye = length(VERTEX);
	vec3 ink;
	if (COLOR.a < 0.08) {
		ink = mix(molten(p.xz), smoke, smoothstep(14.0, 95.0, distance_to_eye));
	} else {
		vec2 uv = vec2(p.x + p.z * 0.84, p.y);
		float dust = texture(grain, uv * vec2(0.063, 0.018)).r;
		float ash = texture(grain, uv * 0.18).r;
		float shade = clamp(dot(face, vec3(0.41, 0.65, -0.57)), 0.0, 1.0);
		float heat = 1.0 - smoothstep(-8.66, 0.36, p.y - dust * 2.8);
		ink = mix(vec3(0.041, 0.034, 0.074), vec3(0.156, 0.131, 0.198), shade * dust + ash * 0.32);
		ink *= 0.6 + 0.34 * COLOR.r;
		ink += vec3(0.65, 0.115, 0.024) * heat * (0.32 + 0.56 * dust);
		if (COLOR.a > 0.8) {
			float pulse = 0.72 + 0.12 * sin(TIME * 1.36 + floor(p.x) + 2.6 * p.y);
			ink = vec3(1., 0.327, 0.054) * (0.39 + 0.57 * ash) * pulse;
		}
		float haze = smoothstep(15., 87., distance_to_eye) * 0.63;
		smoke = mix(smoke, vec3(0.17, 0.126, 0.205), smoothstep(-5.6, 12.1, p.y));
		ink = mix(ink, smoke, haze);
	}
	ALBEDO = OUTPUT_IS_SRGB ? ink : pow(ink, vec3(2.2));
}
