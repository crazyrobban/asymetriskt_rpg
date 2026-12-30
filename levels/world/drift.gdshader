shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

// One box of airborne seeds wraps around the eye. Positions stay anchored
// in world space when turning. Fade before wrapping at the edge of the box.
varying vec4 drift_light;

void vertex() {
	vec3 eye = CAMERA_POSITION_WORLD;
	float snow = step(0.5, COLOR.a);
	float high = smoothstep(18.5, 27.0, eye.y);
	float amount = mix(1.0 - high, high, snow);
	float phase = COLOR.x * 17.31 + COLOR.z * 41.9;
	vec3 velocity = mix(vec3(0.44, -0.084, 0.21), vec3(1.04, -1.32, 0.53), snow);
	float t = TIME * (0.68 + COLOR.y * 0.63);
	vec3 drift = velocity * t;
	drift.y += 0.186 * sin(t * 1.43 + phase);
	drift.xz += vec2(0.48 * sin(t * 1.19 + phase), 0.51 * cos(t * 0.67 + phase));
	vec3 relative = mod(COLOR.rgb * 18.0 + drift - eye + 9.0, 18.0) - 9.0;
	float depth = length(relative);
	float visibility = smoothstep(0.9, 2.9, depth) * (1.0 - smoothstep(5.4, 8.9, depth));
	float span = mix(0.038, 0.063, snow) * (0.73 + 0.71 * COLOR.b);
	vec2 local = (UV - 0.5) * span * step(0.001, visibility * amount);
	vec3 point = eye + relative + INV_VIEW_MATRIX[0].xyz * local.x + INV_VIEW_MATRIX[1].xyz * local.y;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(point, 1.0);
	float flash = 0.54 + 0.41 * sin(phase + t * 2.48);
	vec3 tint = mix(vec3(1.0, 0.912, 0.539), vec3(0.857, 0.937, 1.0), snow);
	drift_light = vec4(tint, visibility * amount * mix(flash, 0.64, snow));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	ALBEDO = OUTPUT_IS_SRGB ? drift_light.rgb : pow(drift_light.rgb, vec3(2.2));
	ALPHA = drift_light.a * (1.0 - smoothstep(0.035, 0.81, dot(p, p)));
}
