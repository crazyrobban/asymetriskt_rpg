shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform float phase;
uniform bool preview = false;

float hash21(vec2 p) {
	vec3 q = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise_at(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(cell), hash21(cell + vec2(1.0, 0.0)), f.x),
		mix(hash21(cell + vec2(0.0, 1.0)), hash21(cell + vec2(1.0)), f.x), f.y);
}

float flame(vec2 p) {
	return noise_at(p)*0.54 + noise_at(p*2.15)*0.28 + noise_at(p*4.45)*0.13 + noise_at(p*9.0)*0.05;
}

// Two intersecting circular arches form a lancet above straight jambs.
float arch(vec2 p) {
	vec2 q = vec2(abs(p.x) + 0.47, max(p.y - 1.37, 0.0));
	return max(length(q) - 1.24, -p.y);
}

void fragment() {
	vec2 p = vec2((UV.x - 0.5)*3.1, (1.0 - UV.y)*3.65 - 0.30);
	float d = arch(p);
	float t = TIME + phase;
	float aa = max(fwidth(d), 0.003);
	float outline = 1.0 - smoothstep(0.008, 0.008 + aa, abs(d));
	if (preview) {
		float guide = 1.0 - smoothstep(0.002, 0.002 + aa, abs(d + 0.048));
		ALBEDO = vec3(0.79, 0.53, 1.0);
		ALPHA = 0.09 * step(d, 0.0) + 0.72 * outline + 0.34 * guide;
	} else {
		vec2 uv = p * vec2(6.7, 2.8) - vec2(0.0, t * 3.0);
		float swirl = noise_at(uv * 0.48 + vec2(t*0.31, 0.0)) - 0.5;
		float fire = flame(uv + vec2(swirl * 2.25, 0.0));
		float edge = d + 0.019 * (fire - 0.5);
		float lift = max(p.y - 1.37, 0.0);
		float plume = arch(p - vec2(swirl * 0.12, max(0.0, fire - 0.32) * (0.25 + 0.55 * lift)));
		float heat = clamp(0.65 + 1.8 * (fire - 0.5) - 3.8 * abs(plume), 0.0, 1.0);
		float halo = exp(-abs(d)*8.0);
		float ring = exp(-abs(edge)*38.0);
		float core = 1.0 - smoothstep(-aa, aa, edge);
		vec2 r = (p - vec2(0.0, 1.13)) * vec2(1.34, 1.0);
		float a = atan(r.y, r.x) + length(r)*4.8 - t*0.85;
		float vortex = pow(noise_at(vec2(cos(a), sin(a))*2.0 + length(r)*3.0), 3.0);
		vec3 void_color = vec3(0.001, 0.0, 0.003) + vec3(0.19, 0.02, 0.37) * vortex * smoothstep(0.3, 1.2, length(r));
		vec3 color = mix(vec3(0.33, 0.019, 0.93), void_color, core);
		color += vec3(0.35, 0.02, 0.85) * halo;
		color += vec3(0.65, 0.15, 1.05) * heat * heat;
		color += vec3(1.1, 0.82, 1.2) * ring + vec3(0.5, 0.28, 0.6) * outline;
		float inner = 1.0 - smoothstep(0.0, aa + 0.005, abs(edge + 0.072));
		color += vec3(0.45, 0.20, 0.87) * inner * fire;
		ALBEDO = color;
		ALPHA = clamp(core + 0.48 * halo + ring + smoothstep(0.08, 0.72, heat), 0.0, 1.0);
	}
}
