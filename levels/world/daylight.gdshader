shader_type sky;

// The cloud field and the distant ranges are fixed for the duration of a
// trip. Keeping TIME out of the sky lets Godot cache the radiance cubemap.
uniform sampler2D clouds : filter_linear_mipmap, repeat_enable;
uniform vec2 offset;
uniform float cover = 0.49;
uniform float overcast = 0.0;
uniform float squall = 0.0;
uniform float afternoon = 0.62;
uniform vec3 haze = vec3(0.61, 0.72, 0.82);

float detail(vec2 p) {
	return textureLod(clouds, p, 0.0).r;
}

float cloud(vec2 p) {
	return detail(p) * 0.68 + detail(p * 2.71 + 0.17) * 0.23 + detail(p * 6.43) * 0.09;
}

// Sample a ring so turning through north cannot reveal a wrap seam. Two
// overlapping silhouettes give a sense of depth through the mountain gates.
vec3 ranges(vec3 color, vec3 d, vec3 mist, vec3 light) {
	vec2 arc = normalize(d.xz);
	vec2 u = arc * 0.241 + offset;
	float spine = textureLod(clouds, u, 1.2).r;
	float ridge = textureLod(clouds, arc * 0.61 - offset, 1.6).r;
	float foot = detail(u * 6.71);
	float crest = 0.145 + 0.31 * (spine - 0.5) + 0.08 * (ridge - 0.48) + 0.024 * (foot - 0.5);
	float low = 0.082 + 0.17 * (detail(u * 1.47 + 0.39) - 0.47) + 0.028 * (foot - 0.52);
	float sheet = detail(arc * 1.47 + d.y * vec2(0.57, -0.71));
	float facet = detail(arc * 6.24 + d.y * vec2(-2.87, 2.98));
	float snow = smoothstep(0.13, 0.18, d.y + 0.19 * (sheet - 0.49) + 0.145 * (facet - 0.52));
	vec3 mountains = mix(mist * vec3(0.805, 0.863, 0.934), light, snow * 0.49);
	mountains += (sheet - 0.5) * 0.14 + (facet - 0.5) * 0.15;
	color = mix(color, mountains, smoothstep(-0.002, 0.0015, crest - d.y));
	color = mix(color, mist * vec3(0.776, 0.836, 0.902), smoothstep(-0.002, 0.0015, low - d.y));
	return mix(mist, color, smoothstep(-0.015, 0.112, d.y));
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float h = max(0.0, d.y);
	float sun = max(0.0, dot(d, LIGHT0_DIRECTION));
	float facing = max(0.0, dot(d.xz, LIGHT0_DIRECTION.xz));
	vec3 light = mix(vec3(1.0, 0.973, 0.913), vec3(1.0, 0.804, 0.59), afternoon);
	vec3 mist = mix(haze, light, facing * (0.25 + 0.32 * afternoon));
	vec3 blue = mix(vec3(0.395, 0.61, 0.747), vec3(0.041, 0.145, 0.302), sqrt(h));
	blue += vec3(0.15, 0.117, 0.07) * afternoon * facing;
	vec2 p = d.xz * (sqrt(h * h + 0.19) - h) * vec2(0.897, 1.075) + offset;
	float lace = detail(p * vec2(1.95, 4.65) - 0.42);
	blue = mix(blue, light, smoothstep(0.48, 0.81, lace) * 0.33);
	// The underside darkens with optical thickness. Light grazes the
	// cloud edges toward the sun rather than whitening the whole sky.
	float density = cloud(p + vec2(0.037, -0.039) * (lace - 0.5));
	float mask = smoothstep(cover - 0.05, cover + 0.106, density);
	float occluder = cloud(p + LIGHT0_DIRECTION.xz * 0.021);
	float thickness = smoothstep(cover - 0.063, cover + 0.18, 0.49 * density + 0.51 * occluder);
	float rim = clamp((density - occluder) * 3.2, 0.0, 1.0);
	vec3 shade = mix(vec3(0.413, 0.502, 0.626), vec3(0.435, 0.404, 0.466), afternoon);
	vec3 cotton = mix(light, shade, thickness);
	cotton += light * (0.55 * rim + 0.132 * (lace - 0.5));
	vec3 color = mix(blue, cotton, mask);
	color = mix(mist, color, smoothstep(-0.036, 0.312, h));
	float glow = 0.205 * pow(sun, 6.0) + 0.315 * pow(sun, 110.0) + 0.74 * pow(sun, 1110.0);
	color += light * glow * (1.0 - 0.61 * thickness);
	color += smoothstep(0.99983, 0.99991, sun) * (1.0 - 0.85 * mask);
	if (overcast > 0.) {
		float north = max(overcast - 1., 0.);
		vec3 daylight = mix(vec3(.84,.72,.55), vec3(.55,.65,.75), north);
		vec3 high = mix(vec3(.27,.29,.31), vec3(.095,.135,.18), north);
		float ceiling = smoothstep(cover - .18,cover + .18,density);
		vec3 shroud = mix(daylight, high, smoothstep(.01,.65,h) * .85 + ceiling * .15);
		shroud *= 1.09 - .56*ceiling + (density-occluder)*.86 + .21*(lace-.5);
		shroud += daylight*pow(sun,9.)*(.44 - .22*north)*(1. - .68*ceiling);
		color = mix(color, shroud, min(1., overcast)*(.85 + .15*north));
	}
	if (squall > 0.0) {
		float layer = cloud(p * 0.73 + vec2(0.17, 0.38));
		float dark = smoothstep(0.28, 0.80, density * 0.6 + layer * 0.4);
		float fringe = 0.9 * (density - occluder) + 0.17 * (lace - 0.5);
		vec3 gray = mix(vec3(0.51, 0.60, 0.68), vec3(0.115, 0.154, 0.198), sqrt(h));
		gray *= 1.23 - 0.65 * dark + fringe + (1.0 - squall) * 0.2;
		float bank = smoothstep(0.50 - 0.31 * squall, 0.78 - 0.35 * squall, layer + density * 0.18);
		color = mix(color, gray, clamp(squall * (0.66 + 0.88 * bank + 0.22 * squall), 0.0, 1.0));
		mist = mix(mist, vec3(0.40, 0.47, 0.53), squall);
	}
	if (h < 0.325 && d.y > -0.05) {
		color = ranges(color, d, mist, light);
	}
	COLOR = mix(vec3(0.24, 0.279, 0.336), color, smoothstep(-0.36, 0.0, d.y));
}
