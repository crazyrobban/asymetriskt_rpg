shader_type sky;
render_mode disable_fog;

uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
uniform float fury = 0.0;

// The black disc opens as the king roars. Echo the slit in his two main eyes.
vec3 iris(vec3 d, vec3 sun, vec3 sky_color) {
	vec3 east = normalize(cross(sun, vec3(0.0, 1.0, 0.0)));
	vec2 p = vec2(dot(east, d), dot(cross(east, sun), d)) / 0.076;
	float r = length(p);
	vec2 ray = p / max(0.001, r);
	float grain = textureLod(clouds, ray * 0.57 + r * 0.09, 1.0).r;
	float veins = textureLod(clouds, ray * 0.16 - r * 0.027, 1.0).r;
	float pupil = smoothstep(0.143, 0.205, abs(p.x) + 0.275 * p.y * p.y);
	float edge = 1.0 - smoothstep(0.68, 0.98, r);
	float streak = smoothstep(0.32, 0.71, grain + 0.29 * veins - 0.21 * r);
	vec3 gold = mix(vec3(0.53, 0.037, 0.032), vec3(1.57, 0.71, 0.08), streak);
	float lid = smoothstep(0.02, 0.13, 1.16 * fury - abs(p.y) - 0.70 * p.x * p.x);
	return mix(sky_color, gold * (0.31 + edge * 0.82) * pupil, lid * (1.0 - smoothstep(0.89, 1.0, r)));
}

vec3 mountains(vec3 sky_color, vec3 d) {
	vec2 arc = normalize(d.xz);
	// All octaves wrap around north. Broad ridges sit behind a second,
	// darker range with steep folds picked out by the eclipse.
	float peak = textureLod(clouds, arc * 0.26, 2.0).r;
	float cliff = textureLod(clouds, arc * 0.47 + 0.61, 1.5).r;
	float ridge = textureLod(clouds, arc * 1.49 + 0.28, 1.0).r;
	float crag = textureLod(clouds, arc * 5.61 + 0.22, 1.0).r;
	float far_line = -0.088 + 0.29 * peak + 0.082 * cliff + 0.044 * ridge + 0.016 * crag;
	float near_line = -0.076 + 0.225 * cliff + 0.068 * ridge + 0.017 * crag;
	vec2 band = arc * (1.6 + d.y * 0.48);
	float strata = textureLod(clouds, band, 1.4).r;
	float glint = textureLod(clouds, band * 2.15 + d.y, 1.0).r;
	float fold = smoothstep(0.32, 0.84, 0.65 * strata + 0.35 * glint);
	float rim = smoothstep(-0.14, 0.004, d.y - far_line);
	vec3 haze = vec3(0.38, 0.115, 0.103) * (1.0 - smoothstep(-0.16, 0.14, d.y));
	vec3 far_rock = vec3(0.232, 0.195, 0.28) + 0.079 * fold + 0.77 * haze;
	far_rock += vec3(0.26, 0.104, 0.038) * rim * fold;
	vec3 near_rock = vec3(0.102, 0.096, 0.17) + 0.065 * (1.0 - fold) + 0.73 * haze;
	sky_color = mix(far_rock, sky_color, smoothstep(far_line, far_line + 0.004, d.y));
	return mix(near_rock, sky_color, smoothstep(near_line, near_line + 0.003, d.y));
}

// An overcast sky behind the practice ring. The backlit cloud bank and
// narrow corona leave the brightest highlights for the moving weapons.
void sky() {
	vec3 d = normalize(EYEDIR);
	vec3 sun = normalize(vec3(-0.021, 0.284, -1.0));
	float r = length(d - sun);
	float h = clamp(d.y, 0., 1.);
	vec2 uv = d.xz / (0.46 + 0.9 * max(-0.33, d.y));
	float plume = texture(clouds, uv * vec2(0.69, 0.31)).r;
	float cloud = texture(clouds, uv * 1.24 + 0.28 * plume).r;
	float grit = texture(clouds, uv * 4.12 + 0.16 * cloud).r;
	float mist = smoothstep(0.22, 0.89, 0.71 * plume + 0.49 * cloud + 0.17 * grit);
	vec3 high = vec3(0.025, 0.054, 0.112);
	vec3 low = vec3(0.30, 0.225, 0.31);
	vec3 vault = mix(low, high, smoothstep(-0.04, 0.50, h));
	vault += vec3(0.18, 0.19, 0.27) * mist;
	vault += vec3(0.23, 0.075, 0.026) * pow(1.0 - h, 6.0);
	vault = mix(vault, vec3(0.34, 0.081, 0.093) * mist + vault * vec3(0.71, 0.52, 0.68), fury);
	float distance_to_rim = abs(r - 0.076);
	float halo = 0.029 / max(r - 0.036, 0.012);
	float corona = exp(-distance_to_rim * 195.0) + 0.84 * exp(-distance_to_rim * 48.0);
	vault += vec3(1.0, 0.32, 0.096) * halo * (1.0 - 0.69 * mist);
	vault *= smoothstep(0.073, 0.078, r) * 0.92 + 0.08;
	vault += vec3(1.1, 0.61, 0.18) * corona;
	if (fury > 0.0 && r < 0.083) {
		vault = iris(d, sun, vault);
	}
	vault = mix(vault, vec3(0.15, 0.146, 0.23), 0.52 * smoothstep(0.66, 1.0, mist));
	vault = mix(vault, vec3(0.44, 0.221, 0.228), 1.0 - smoothstep(-0.065, 0.145, d.y));
	if (d.y < 0.45 && d.y > -0.3) {
		vault = mountains(vault, d);
	}
	float edge = smoothstep(-0.036, 0.085, d.y);
	vault = mix(vec3(0.41, 0.229, 0.257), vault, edge);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	COLOR = pow(vault, vec3(1.27));
#else
	COLOR = pow(vault, vec3(2.72));
#endif
}
