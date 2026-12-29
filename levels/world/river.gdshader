shader_type spatial;

uniform sampler2D reflection : filter_linear, repeat_disable;
uniform float reflection_end;
varying vec2 world;

void vertex() {
	world = VERTEX.xz;
}

void fragment() {
	float t = TIME * 1.5;
	float v = sin(world.y*13.0 + 1.8*sin(world.x*1.7 - t) + t);
	float wave = sin(world.y*6.3 - t + 0.8*sin(world.x*1.1 - t));
	// Fade subpixel ripples before they can shimmer in the distance.
	float detail = 1.0 - smoothstep(0.10, 0.32, fwidth(world.y));
	v *= detail;
	wave *= detail;
	float foam = smoothstep(4.12,5.08,abs(UV.y) + 0.17*v);
	float sparkle = smoothstep(1.66,1.98,v+wave);
	vec3 water = mix(vec3(0.075,0.40,0.47),vec3(0.26,0.66,0.63),abs(UV.y)*0.22+wave*0.1);
	// Only perturb the reflected image. The shoreline stays fixed in world space.
	vec2 uv = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y);
	uv += vec2(wave, v + wave) * vec2(0.0011, 0.0025);
	NORMAL = VIEW_MATRIX[1].xyz;
	float grazing = 1.0 - clamp(dot(VIEW, NORMAL), 0.0, 1.0);
	float froth = clamp(foam * 0.60 + sparkle * 0.22, 0.0, 1.0);
	float strength = (0.32 + 0.54 * grazing * grazing) * (1.0 - froth);
	ALBEDO = mix(water * (1.0 - strength), vec3(0.84,0.96,0.90), froth);
	// At a distance the waterline is only a few pixels high. Blend to
	// the hazy sky colour before the shared mirror stops updating.
	float haze = smoothstep(reflection_end * 0.72, reflection_end, length(VERTEX));
	EMISSION = mix(texture(reflection, uv).rgb, vec3(0.52, 0.62, 0.7), haze) * strength;
	ROUGHNESS = 0.36;
	SPECULAR = 0.2;
}
