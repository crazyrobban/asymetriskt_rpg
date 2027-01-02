shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D turbulence : repeat_enable, filter_linear_mipmap;
instance uniform vec2 flight = vec2(0., -1.);
varying vec3 particle;

void vertex() {
	// A bright core, a turbulent wake and a scattering of cooling sparks.
	vec3 dice = INSTANCE_CUSTOM.xyz;
	bool core = INSTANCE_ID == 0;
	bool spark = INSTANCE_ID > 12;
	float t = flight.x;
	float age = fract(t * (6.0 + 1.8 * dice.y) + INSTANCE_CUSTOM.w * 3.7);
	float angle = TAU * dice.x;
	vec2 radial = vec2(cos(angle), sin(angle));
	float width = mix(0.39, 0.12, age);
	vec3 point = MODEL_MATRIX[3].xyz;
	float fade = 1.0 - age;
	if (flight.y < 0.) {
		float trail = min(1.0, t * 18.0);
		vec3 shift = vec3(radial * (0.05 + age * (spark ? 0.24 : 0.08)), age * (spark ? 1.83 : 1.14) * trail);
		point += mat3(MODEL_MATRIX) * shift * float(!core);
		width = core ? 0.58 : (spark ? 0.015 + 0.036 * dice.y : width);
		fade = core ? 1.0 : fade;
	} else {
		float dt = flight.y;
		float y = dice.z * 2.0 - 1.0;
		vec3 scatter = vec3(radial * sqrt(1.0 - y*y), y);
		point += mat3(MODEL_MATRIX) * scatter * dt * (spark ? 3.61 : 1.32);
		point.y += dt * (spark ? 1.12 - 4.9 * dt : 0.81);
		width = core ? 0.86 + dt : (spark ? 0.041 : 0.32 + dt);
		fade = 1.0 - smoothstep(0.0, spark ? 0.42 : 0.29, dt);
		age = clamp(dt * 3.0, 0., 1.);
	}
	point += (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * width;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(point, 1.0);
	particle = vec3(fade, core ? 0.0 : age, dice.y);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float n = texture(turbulence, UV * 0.65 + vec2(particle.z, -TIME * 1.63)).r;
	float edge = r + (n - 0.5) * 0.55 * r;
	float heat = clamp(1.0 - 1.4 * edge - 0.65 * particle.y + n * 0.28, 0.0, 1.0);
	vec3 rgb = mix(vec3(0.74, 0.062, 0.009), vec3(1., 0.55, 0.035), smoothstep(.02, .54, heat));
	rgb = mix(rgb, vec3(1., .99, .66), smoothstep(.56, .9, heat));
	ALBEDO = OUTPUT_IS_SRGB ? rgb : pow(rgb, vec3(2.2));
	EMISSION = ALBEDO * (0.18 + heat * 1.35);
	ALPHA = (1.0 - smoothstep(0.25, 0.98, edge)) * particle.x;
}
