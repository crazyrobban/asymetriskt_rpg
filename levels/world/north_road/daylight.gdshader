shader_type sky;

// Two layers of cumulus on a curved sky. No TIME dependency, so radiance
// only needs to be recalculated when the session seed changes.
uniform sampler2D clouds : filter_linear_mipmap, repeat_enable;
uniform vec2 offset;
uniform float cover = 0.48;

float cloud(vec2 p) {
	return textureLod(clouds, p, 0.0).r * 0.71 +
			textureLod(clouds, p * 3.04 + 0.17, 0.0).r * 0.29;
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float h = max(0.0, d.y);
	float sun = max(0.0, dot(d, LIGHT0_DIRECTION));
	vec3 horizon = mix(vec3(0.81, 0.82, 0.83), vec3(1., 0.85, 0.65), sun);
	vec3 blue = mix(vec3(0.53, 0.73, 0.82), vec3(0.055, 0.21, 0.42), sqrt(h));
	vec2 p = d.xz * (sqrt(h * h + 0.22) - h) * vec2(0.95, 1.1) + offset;
	float wisps = cloud(p * vec2(1.95, 4.65) - 0.42);
	blue = mix(blue, vec3(1.0, 0.91, 0.8), smoothstep(0.53, 0.78, wisps) * 0.31);
	float density = cloud(p);
	float overcast = smoothstep(cover - 0.028, cover + 0.105, density);
	float shadow = cloud(p + LIGHT0_DIRECTION.xz * 0.024);
	float thickness = smoothstep(cover, cover + 0.26, shadow + density * 0.19 - 0.075);
	vec3 cotton = mix(vec3(0.99, 0.956, 0.873), vec3(0.49, 0.59, 0.72), thickness);
	cotton += 0.46 * (density - shadow) + 0.07 * (wisps - 0.5);
	vec3 sky_color = mix(blue, cotton, overcast);
	sky_color = mix(horizon, sky_color, smoothstep(-0.045, 0.28, h));
	sky_color += vec3(1.0, 0.78, 0.47) * (pow(sun, 8.0) * 0.23 + pow(sun, 110.0) * 0.39);
	sky_color += smoothstep(0.9997, 0.9998, sun) * (1.0 - 0.85 * overcast);
	COLOR = mix(vec3(0.28, 0.30, 0.36), sky_color, smoothstep(-0.38, 0.0, d.y));
}
